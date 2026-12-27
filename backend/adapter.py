#!/usr/bin/env python3
"""DuxChat's local archive boundary; never invokes a remote or writable operation."""
import argparse
import json
import os
import re
import selectors
import shutil
import subprocess
import sys
import time

MAX_OUTPUT = 2 * 1024 * 1024
MAX_TEXT = 8192
MAX_ROWS = 50
MAX_CURSOR = 4096
ACCOUNT = re.compile(r"[A-Za-z0-9][A-Za-z0-9_.-]{0,62}\Z")
JID = re.compile(r"[0-9]{1,32}(?:[-:.][0-9]{1,32})?@(?:s\.whatsapp\.net|g\.us|lid|newsletter)\Z")

class AdapterError(Exception):
    pass

def bounded_text(value, size=MAX_TEXT):
    if not isinstance(value, str):
        return ""
    # No terminal control chars/bidi formatting in visible data. Plain text in QML.
    return "".join(c for c in value[:size] if (ord(c) >= 32 or c in "\n\t") and ord(c) not in (0x061c, 0x200e, 0x200f) and not 0x202a <= ord(c) <= 0x202e and not 0x2066 <= ord(c) <= 0x2069)

def valid_cursor(value):
    # Opaque upstream token; never decode or rewrite it. No flag/control characters.
    return isinstance(value, str) and 0 < len(value) <= MAX_CURSOR and all(
        c.isascii() and (c.isalnum() or c in ".-_~+/=") for c in value) and not value.startswith("-")

def build_command(binary, operation, account=None, default=False, chat=None, cursor=None):
    if cursor is not None and (operation != "messages" or not valid_cursor(cursor)):
        raise AdapterError("Invalid archive continuation.")

    if operation == "accounts":
        if account is not None or default or chat is not None:
            raise AdapterError("Account discovery does not select an account.")
        return [binary, "--read-only", "--json", "--timeout", "4s", "accounts", "list"]
    if bool(account is not None) == bool(default):
        raise AdapterError("Choose exactly one explicit account mode.")
    if account is not None and (not ACCOUNT.fullmatch(account) or ".." in account):
        raise AdapterError("Invalid account name.")
    args = [binary, "--read-only", "--json", "--timeout", "4s"]
    if account is not None:
        args += ["--account", account]
    if operation == "chats" and chat is None:
        return args + ["chats", "list", "--limit", str(MAX_ROWS)]
    if operation == "status" and chat is None:
        return args + ["doctor"]
    if operation == "messages" and isinstance(chat, str) and JID.fullmatch(chat):
        command = args + ["messages", "list", "--chat", chat, "--limit", str(MAX_ROWS)]
        if cursor is not None:
            command += ["--cursor", cursor]
        return command
    raise AdapterError("Unsupported operation or invalid chat identity.")

def run_bounded(args, timeout=6.0, cap=MAX_OUTPUT):
    env = os.environ.copy()
    # Do not silently select a store through an inherited override.
    env.pop("WACLI_STORE_DIR", None)
    env["WACLI_READONLY"] = "1"
    try:
        p = subprocess.Popen(args, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                             stderr=subprocess.DEVNULL, env=env)
    except OSError:
        raise AdapterError("wacli could not start.") from None
    deadline = time.monotonic() + timeout
    data = bytearray()
    try:
        with selectors.DefaultSelector() as sel:
            sel.register(p.stdout, selectors.EVENT_READ)
            while True:
                left = deadline - time.monotonic()
                if left <= 0 or not sel.select(left):
                    raise AdapterError("Local command timed out.")
                chunk = os.read(p.stdout.fileno(), min(65536, cap + 1 - len(data)))
                if not chunk:
                    break
                data.extend(chunk)
                if len(data) > cap:
                    raise AdapterError("Local response exceeded size limit.")
        try:
            status = p.wait(timeout=max(0.01, deadline-time.monotonic()))
        except subprocess.TimeoutExpired:
            raise AdapterError("Local command timed out.") from None
        return status, bytes(data)
    finally:
        if p.poll() is None:
            p.kill()
            p.wait()
        p.stdout.close()

def unique_object(pairs):
    result = {}
    for key, value in pairs:
        if key in result:
            raise ValueError("duplicate key")
        result[key] = value
    return result

def decode_envelope(status, raw):
    if status != 0 and not raw:
        raise AdapterError("Local archive unavailable. Check the selected account and wacli setup.")
    try:
        data = json.loads(raw, object_pairs_hook=unique_object,
                          parse_constant=lambda _: (_ for _ in ()).throw(ValueError()))
    except (ValueError, UnicodeError, RecursionError):
        raise AdapterError("Invalid local CLI response.") from None
    if not isinstance(data, dict) or type(data.get("success")) is not bool:
        raise AdapterError("Unexpected local CLI response.")
    if status != 0 or not data["success"]:
        # Error strings may contain names, paths, or message material: do not relay them.
        raise AdapterError("Local archive unavailable. Check the selected account and wacli setup.")
    return data.get("data")

def row_list(value):
    if value is None:
        return []
    if not isinstance(value, list) or len(value) > MAX_ROWS:
        raise AdapterError("Unexpected local row collection.")
    if any(not isinstance(x, dict) for x in value):
        raise AdapterError("Unexpected local row shape.")
    return value

def clean_chats(data):
    result = []
    seen = set()
    for row in row_list(data):
        jid = row.get("jid")
        if not isinstance(jid, str) or not JID.fullmatch(jid) or jid in seen:
            continue
        seen.add(jid)
        count = row.get("unread_count", 0)
        result.append({"jid": jid, "name": bounded_text(row.get("name"), 160) or "Unnamed chat",
                       "kind": bounded_text(row.get("kind"), 24),
                       "unread": row.get("unread") is True,
                       "unread_count": min(count, 9999) if type(count) is int and count >= 0 else 0,
                       "pinned": row.get("pinned") is True})
    return {"rows": result, "scope": "local_archive"}

def clean_messages(data, chat):
    if not isinstance(data, dict):
        raise AdapterError("Invalid local message page.")
    result = []
    for row in row_list(data.get("messages")):
        # Never show cross-chat rows, even if an alias mapping is returned.
        if row.get("ChatJID") != chat:
            continue
        if row.get("deleted_at") is not None or row.get("Revoked") is True or row.get("DeletedForMe") is True:
            continue
        body = bounded_text(row.get("DisplayText")) or bounded_text(row.get("Text"))
        if not body and row.get("MediaType"):
            body = "[Media — preview not available]"
        if not body:
            continue
        result.append({"author": "You" if row.get("FromMe") is True else bounded_text(row.get("SenderName"), 160) or "Contact",
                       "body": body, "mine": row.get("FromMe") is True,
                       "at": bounded_text(row.get("Timestamp"), 64)})
    result.reverse()  # CLI defaults to newest first.
    src = data.get("source")
    last = bounded_text(src.get("last_sync_at"), 64) if isinstance(src, dict) else ""
    page = data.get("page")
    has_more = isinstance(page, dict) and page.get("has_more") is True
    token = page.get("next_cursor") if has_more else None
    # Older stores can return has_more without a cursor. Never synthesize one.
    if token not in (None, "") and not valid_cursor(token):
        raise AdapterError("Invalid archive continuation.")
    return {"rows": result, "scope": "local_archive", "last_sync_at": last,
            "has_more": has_more, "next_cursor": token or ""}

def clean_accounts(data):
    if not isinstance(data, dict):
        raise AdapterError("Invalid local account list.")
    # Allow bounded named accounts only. Store/config paths are never surfaced.
    rows = []
    seen = set()
    default_name = data.get("default_account")
    for row in row_list(data.get("accounts")):
        name = row.get("name")
        if not isinstance(name, str) or not ACCOUNT.fullmatch(name) or ".." in name:
            raise AdapterError("Invalid local account name.")
        if name in seen:
            raise AdapterError("Duplicate local account name.")
        seen.add(name)
        rows.append({"name": name, "default": name == default_name})
    if default_name and (not isinstance(default_name, str) or default_name not in seen):
        raise AdapterError("Configured default account is unavailable.")
    return {"rows": rows, "scope": "local_configuration"}

def clean_status(data):
    if not isinstance(data, dict):
        raise AdapterError("Invalid local status.")
    return {"authenticated": data.get("authenticated") is True,
            "connected": data.get("connected") is True,
            "archive_available": not bool(data.get("store_error")),
            "state": "Session locked by another process" if data.get("lock_held") is True else "Local store",
            "scope": "local_archive"}

def project(operation, data, chat=None):
    if operation == "accounts":
        return clean_accounts(data)
    if operation == "chats":
        return clean_chats(data)
    if operation == "messages":
        return clean_messages(data, chat)
    if operation == "status":
        return clean_status(data)
    raise AdapterError("Unsupported operation.")

DEMO_CHAT = "11111111111@s.whatsapp.net"
DEMO_GROUP = "123456789-99@g.us"
def synthetic(operation, chat, cursor=None):
    if operation == "accounts" and chat is None:
        return {"accounts": [{"name": "sample-personal"}, {"name": "sample-work"}],
                "default_account": "sample-personal"}
    if operation == "chats" and chat is None:
        return [{"jid": DEMO_CHAT, "name": "Design lab", "kind": "dm", "unread": True, "unread_count": 2},
                {"jid": DEMO_GROUP, "name": "Weekend plans", "kind": "group", "pinned": True}]
    if operation == "messages" and chat in (DEMO_CHAT, DEMO_GROUP):
        if cursor is not None:
            if cursor != "demo-older-" + chat.split("@")[0]:
                raise AdapterError("Invalid synthetic continuation.")
            return {"messages":[{"ChatJID":chat,"FromMe":False,"SenderName":"Sample contact",
                        "DisplayText":"Earlier: the design notes are ready.","Timestamp":"2026-01-01T09:00:00Z"}],
                    "page":{"has_more":False},"source":{"scope":"local_archive","last_sync_at":None}}
        return {"messages": [
            {"ChatJID":chat,"FromMe":True,"DisplayText":"Sounds good — let’s do it.","Timestamp":"2026-01-01T10:02:00Z"},
            {"ChatJID":chat,"FromMe":False,"SenderName":"Sample contact","DisplayText":"A clean start for DuxChat.","Timestamp":"2026-01-01T10:00:00Z"}],
            "page":{"has_more":True,"next_cursor":"demo-older-" + chat.split("@")[0]},"source":{"scope":"local_archive","last_sync_at":None}}
    if operation == "status" and chat is None:
        return {"authenticated":False,"connected":False,"store_error":"Synthetic mode"}
    raise AdapterError("Unknown demo request.")

def request(operation, account=None, default=False, chat=None, demo=False, binary=None, cursor=None):
    if cursor is not None and (operation != "messages" or not valid_cursor(cursor)):
        raise AdapterError("Invalid archive continuation.")

    if demo:
        if account is not None or default:
            raise AdapterError("Demo mode cannot select an account.")
        return {"demo": True, **project(operation, synthetic(operation,chat,cursor),chat)}
    executable = binary or shutil.which("wacli")
    if not executable:
        raise AdapterError("wacli is not installed or not on PATH.")
    args = build_command(executable, operation, account, default, chat, cursor)
    status, raw = run_bounded(args)
    return {"demo": False, **project(operation, decode_envelope(status,raw),chat)}

def main():
    parser = argparse.ArgumentParser(description="DuxChat read-only archive adapter")
    parser.add_argument("operation", choices=("accounts","status","chats","messages"))
    group = parser.add_mutually_exclusive_group(required=False)
    group.add_argument("--demo", action="store_true")
    group.add_argument("--default", action="store_true")
    group.add_argument("--account")
    parser.add_argument("--chat")
    parser.add_argument("--cursor")
    args = parser.parse_args()
    try:
        body = request(args.operation, args.account, args.default, args.chat, args.demo, cursor=args.cursor)
        print(json.dumps({"ok":True,"data":body}, ensure_ascii=True, separators=(",",":")))
        return 0
    except AdapterError as exc:
        print(json.dumps({"ok":False,"error":str(exc)}, ensure_ascii=True))
        return 1

if __name__ == "__main__":
    sys.exit(main())

