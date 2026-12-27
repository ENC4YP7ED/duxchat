#!/usr/bin/env python3
"""Optional Telegram reader. Explicit one-shot reads; no login or mutation API."""
import argparse
import asyncio
import datetime
import json
import logging
import os
import re
import stat
import sys

MAX_ROWS = 50
MAX_CONFIG = 16384
MAX_BODY = 8192
MAX_PEER = 10**16
API_HASH = re.compile(r"[0-9a-fA-F]{32}\Z")
SESSION = re.compile(r"1[A-Za-z0-9_=-]{64,4095}\Z")

class ReaderError(Exception):
    pass

def text(value, limit=MAX_BODY):
    if not isinstance(value, str):
        return ""
    return "".join(c for c in value[:limit] if (ord(c) >= 32 or c in "\n\t")
                   and ord(c) not in (0x061c,0x200e,0x200f)
                   and not 0x202a <= ord(c) <= 0x202e
                   and not 0x2066 <= ord(c) <= 0x2069)

def peer_id(value):
    return type(value) is int and value != 0 and abs(value) <= MAX_PEER

def unique_object(pairs):
    out = {}
    for key, value in pairs:
        if key in out:
            raise ValueError("duplicate key")
        out[key] = value
    return out

def load_private_config(path):
    # Explicit file only, no session discovery or environment-based credentials.
    if not isinstance(path, str) or not path:
        raise ReaderError("A private configuration file is required.")
    fd = None
    try:
        fd = os.open(path, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK | os.O_CLOEXEC)
        info = os.fstat(fd)
        if (not stat.S_ISREG(info.st_mode) or info.st_uid != os.getuid()
                or info.st_mode & 0o077 or info.st_nlink != 1
                or info.st_size > MAX_CONFIG):
            raise ReaderError("Configuration must be a private, owner-only regular file.")
        raw = bytearray()
        while len(raw) <= MAX_CONFIG:
            part = os.read(fd, MAX_CONFIG + 1 - len(raw))
            if not part:
                break
            raw.extend(part)
        if len(raw) > MAX_CONFIG:
            raise ReaderError("Configuration is too large.")
        config = json.loads(raw, object_pairs_hook=unique_object,
                            parse_constant=lambda _: (_ for _ in ()).throw(ValueError()))
    except (OSError, ValueError, UnicodeError, RecursionError):
        raise ReaderError("Cannot read the selected private configuration.") from None
    finally:
        if fd is not None:
            os.close(fd)
    if not isinstance(config, dict) or set(config) != {"api_id","api_hash","session","expected_user_id"}:
        raise ReaderError("Invalid Telegram configuration fields.")
    api_id, api_hash, session, user = (config[k] for k in ("api_id","api_hash","session","expected_user_id"))
    if (type(api_id) is not int or not 1 <= api_id <= 2**31-1 or
            not isinstance(api_hash,str) or not API_HASH.fullmatch(api_hash) or
            not isinstance(session,str) or not SESSION.fullmatch(session) or
            not peer_id(user) or user < 0):
        raise ReaderError("Invalid Telegram configuration values.")
    return config

def make_client(config):
    # Telethon is deliberately optional and imported only for an explicit live read.
    try:
        from telethon import TelegramClient
        from telethon.sessions import StringSession
    except ImportError:
        raise ReaderError("Optional Telethon dependency is unavailable.") from None
    # StringSession is memory-only. No SQLite session file or session export.
    # This is not a security sandbox: Telethon has the authority of the linked device.
    return TelegramClient(StringSession(config["session"]), config["api_id"], config["api_hash"],
                          receive_updates=False, catch_up=False, auto_reconnect=False,
                          request_retries=0, connection_retries=0, flood_sleep_threshold=0,
                          timeout=5)

def dialogs_projection(dialogs):
    if len(dialogs)>MAX_ROWS:
        raise ReaderError("Too many Telegram dialogs returned.")
    rows=[]; seen=set()
    for dialog in dialogs:
        pid = getattr(dialog,"id",None)
        if not peer_id(pid) or pid in seen:
            continue
        seen.add(pid)
        unread=getattr(dialog,"unread_count",0)
        kind="group" if getattr(dialog,"is_group",False) else "channel" if getattr(dialog,"is_channel",False) else "direct"
        rows.append({"peer":str(pid),"name":text(getattr(dialog,"name",None),160) or "Unnamed chat",
                     "kind":kind,"unread_count":min(unread,9999) if type(unread) is int and unread >= 0 else 0})
    return rows

def messages_projection(messages, peer):
    if len(messages)>MAX_ROWS:
        raise ReaderError("Too many Telegram messages returned.")
    rows=[]
    for msg in messages:
        if getattr(msg,"chat_id",None)!=peer:
            continue
        body=text(getattr(msg,"message",None))
        if not body and getattr(msg,"media",None):
            body="[Media — not downloaded]"
        if not body:
            continue
        date=getattr(msg,"date",None)
        stamp=date.isoformat() if isinstance(date,datetime.datetime) else ""
        mine=getattr(msg,"out",False) is True
        rows.append({"author":"You" if mine else "Telegram contact","mine":mine,"body":body,"at":stamp})
    return list(reversed(rows))

def validate_operation(operation, peer):
    if operation not in ("status","chats","messages"):
        raise ReaderError("Unsupported Telegram read.")
    if operation=="messages":
        if not peer_id(peer):
            raise ReaderError("Select an exact Telegram dialog.")
    elif peer is not None:
        raise ReaderError("Unexpected Telegram dialog selection.")

async def run_read(client, config, operation, peer=None):
    validate_operation(operation, peer)
    try:
        await client.connect()
        if not await client.is_user_authorized():
            raise ReaderError("Selected Telegram session is not authorized. No login attempted.")
        identity=await client.get_me()
        if getattr(identity,"id",None)!=config["expected_user_id"]:
            raise ReaderError("Selected Telegram identity does not match the configuration.")
        if operation=="status":
            return {"authorized":True,"scope":"telegram_server_read"}
        dialogs=await client.get_dialogs(limit=MAX_ROWS)
        if operation=="chats":
            return {"rows":dialogs_projection(dialogs),"scope":"telegram_server_read"}
        if len(dialogs)>MAX_ROWS:
            raise ReaderError("Too many Telegram dialogs returned.")
        # Avoid name/phone lookup and cross-account fallback. Resolve only selected exact ID
        # from this bounded current list and pass its associated entity.
        matches=[d for d in dialogs if getattr(d,"id",None)==peer]
        if len(matches)!=1 or getattr(matches[0],"entity",None) is None:
            raise ReaderError("Selected Telegram dialog unavailable. Reload the dialog list.")
        messages=await client.get_messages(matches[0].entity,limit=MAX_ROWS)
        return {"rows":messages_projection(messages,peer),"scope":"telegram_server_read"}
    finally:
        await asyncio.wait_for(client.disconnect(),timeout=3)

DEMO_PEER = 123456789
def demo_read(operation, peer=None):
    validate_operation(operation,peer)
    if operation=="status":
        return {"authorized":False,"scope":"telegram_demo"}
    if operation=="chats":
        return {"rows":[{"peer":str(DEMO_PEER),"name":"Telegram design lab","kind":"direct","unread_count":1},
                        {"peer":"-100123456789","name":"Prototype group","kind":"group","unread_count":0}],
                "scope":"telegram_demo"}
    if peer not in (DEMO_PEER,-100123456789):
        raise ReaderError("Unknown synthetic Telegram dialog.")
    return {"rows":[{"author":"Telegram contact","body":"Synthetic Telegram preview. No connection made.","mine":False,"at":""},
                    {"author":"You","body":"Only fixture messages exist here.","mine":True,"at":""}],
            "scope":"telegram_demo"}

def request(operation, peer=None, *, demo=False, live_read=False, config_path=None, factory=make_client):
    validate_operation(operation,peer)
    if demo:
        if live_read or config_path is not None:
            raise ReaderError("Demo mode cannot read credentials or connect.")
        return demo_read(operation,peer)
    if live_read is not True:
        raise ReaderError("Live Telegram reads require explicit consent.")
    config=load_private_config(config_path)
    try:
        return asyncio.run(asyncio.wait_for(run_read(factory(config),config,operation,peer),timeout=15))
    except ReaderError:
        raise
    except Exception:
        # Remote exceptions can contain session details, names or paths.
        raise ReaderError("Telegram read failed or timed out. No retry attempted.") from None

def main():
    parser=argparse.ArgumentParser(description="Optional DuxChat Telegram reader")
    parser.add_argument("operation",choices=("status","chats","messages"))
    mode=parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--demo",action="store_true")
    mode.add_argument("--live-read",action="store_true")
    parser.add_argument("--config")
    parser.add_argument("--peer",type=int)
    args=parser.parse_args()
    # Do not log library exceptions or remote payloads.
    logging.disable(logging.CRITICAL)
    try:
        result=request(args.operation,args.peer,demo=args.demo,live_read=args.live_read,config_path=args.config)
        print(json.dumps({"ok":True,"data":result},ensure_ascii=True,separators=(",",":")))
        return 0
    except ReaderError as exc:
        print(json.dumps({"ok":False,"error":str(exc)},ensure_ascii=True))
        return 1

if __name__=="__main__":
    sys.exit(main())

