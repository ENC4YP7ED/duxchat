import asyncio
import datetime
import importlib.util
import json
import os
from pathlib import Path
import tempfile
import sys
from types import SimpleNamespace as Obj
import unittest
from unittest.mock import patch

ROOT=Path(__file__).resolve().parents[1]
spec=importlib.util.spec_from_file_location("dux_telegram",ROOT/"backend/telegram_reader.py")
t=importlib.util.module_from_spec(spec);spec.loader.exec_module(t)
# Deliberately fake format-valid placeholders, never a real session or API hash.
CONFIG={"api_id":1,"api_hash":"0"*32,"session":"1"+"X"*120,"expected_user_id":42}
PEER=123
ENTITY=object()

class FakeClient:
    def __init__(self, *, authorized=True, identity=42, fail=False):
        self.authorized=authorized;self.identity=identity;self.fail=fail;self.calls=[]
    async def connect(self): self.calls.append("connect")
    async def is_user_authorized(self):
        self.calls.append("authorized");return self.authorized
    async def get_me(self):
        self.calls.append("identity");return Obj(id=self.identity)
    async def get_dialogs(self,*,limit):
        self.calls.append(("dialogs",limit))
        return [Obj(id=PEER,name="Fixture",unread_count=2,entity=ENTITY,is_group=False,is_channel=False),
                Obj(id=999,name="Other",unread_count=0,entity=object(),is_group=False,is_channel=False)]
    async def get_messages(self,entity,*,limit):
        self.calls.append(("messages",entity,limit))
        if self.fail: raise RuntimeError("PRIVATE_DIAGNOSTIC")
        return [Obj(chat_id=PEER,message="Newest",out=True,date=datetime.datetime(2026,1,1)),
                Obj(chat_id=999,message="wrong chat",out=False),
                Obj(chat_id=PEER,message="Earlier",out=False)]
    async def disconnect(self):self.calls.append("disconnect")

class TelegramTests(unittest.TestCase):
    def config_file(self,d,content=CONFIG):
        p=Path(d)/"telegram.json"
        p.write_text(json.dumps(content));p.chmod(0o600)
        return p

    def test_explicit_gate_and_demo_no_credentials(self):
        with patch.object(t,"load_private_config",side_effect=AssertionError("unexpected credential read")):
            with self.assertRaises(t.ReaderError):t.request("chats")
            self.assertEqual(len(t.request("chats",demo=True)["rows"]),2)
            with self.assertRaises(t.ReaderError):t.request("chats",demo=True,config_path="/not-used")

    def test_private_file_and_schema(self):
        with tempfile.TemporaryDirectory() as d:
            p=self.config_file(d)
            self.assertEqual(t.load_private_config(str(p)),CONFIG)
            p.chmod(0o644)
            with self.assertRaises(t.ReaderError):t.load_private_config(str(p))
            p.chmod(0o600)
            link=Path(d)/"link";link.symlink_to(p)
            with self.assertRaises(t.ReaderError):t.load_private_config(str(link))
            hard=Path(d)/"hard";os.link(p,hard)
            with self.assertRaises(t.ReaderError):t.load_private_config(str(p))
            hard.unlink()
            p.write_text('{"api_id":1,"api_id":2}')
            with self.assertRaises(t.ReaderError):t.load_private_config(str(p))

    def test_config_unsupported_fields(self):
        with tempfile.TemporaryDirectory() as d:
            p=self.config_file(d,{**CONFIG,"session_path":"/unsafe"})
            with self.assertRaises(t.ReaderError):t.load_private_config(str(p))

    def test_status_exact_identity_no_dialogs(self):
        f=FakeClient()
        result=asyncio.run(t.run_read(f,CONFIG,"status"))
        self.assertTrue(result["authorized"])
        self.assertEqual(f.calls,["connect","authorized","identity","disconnect"])

    def test_unlinked_or_wrong_identity_no_login_or_reads(self):
        for f in (FakeClient(authorized=False),FakeClient(identity=7)):
            with self.assertRaises(t.ReaderError):asyncio.run(t.run_read(f,CONFIG,"chats"))
            self.assertNotIn(("dialogs",50),f.calls)
            self.assertEqual(f.calls[-1],"disconnect")

    def test_exact_dialog_message_scope(self):
        f=FakeClient()
        result=asyncio.run(t.run_read(f,CONFIG,"messages",PEER))
        self.assertEqual([x["body"] for x in result["rows"]],["Earlier","Newest"])
        self.assertEqual(f.calls,["connect","authorized","identity",("dialogs",50),("messages",ENTITY,50),"disconnect"])
        self.assertEqual(set(result["rows"][0]),{"author","body","mine","at"})

    def test_missing_peer_no_lookup(self):
        f=FakeClient()
        with self.assertRaises(t.ReaderError):asyncio.run(t.run_read(f,CONFIG,"messages",456))
        self.assertFalse(any(isinstance(c,tuple) and c[0]=="messages" for c in f.calls))

    def test_no_write_operations(self):
        for op in ("send","login","start","auth","sync","read","download","delete"):
            with self.assertRaises(t.ReaderError):t.request(op,demo=True)

    def test_peer_validation(self):
        for peer in (True,0,"123",10**18,None):
            with self.assertRaises(t.ReaderError):t.request("messages",peer,demo=True)

    def test_fake_live_boundary_and_redaction(self):
        with tempfile.TemporaryDirectory() as d:
            p=self.config_file(d);f=FakeClient(fail=True)
            with self.assertRaises(t.ReaderError) as err:
                t.request("messages",PEER,live_read=True,config_path=str(p),factory=lambda _:f)
            self.assertNotIn("PRIVATE_DIAGNOSTIC",str(err.exception))
            self.assertEqual(f.calls[-1],"disconnect")

    def test_client_factory_only_documented_constructor_and_flags(self):
        calls=[]
        def string_session(value):
            calls.append(("session",value));return "in-memory-session"
        def telegram_client(session,api_id,api_hash,**options):
            calls.append(("client",session,api_id,api_hash,options));return object()
        modules={"telethon":Obj(TelegramClient=telegram_client),
                 "telethon.sessions":Obj(StringSession=string_session)}
        with patch.dict(sys.modules,modules):
            t.make_client(CONFIG)
        self.assertEqual(calls[0],("session",CONFIG["session"]))
        self.assertEqual(calls[1],("client","in-memory-session",CONFIG["api_id"],CONFIG["api_hash"],
            {"receive_updates":False,"catch_up":False,"auto_reconnect":False,"request_retries":0,
             "connection_retries":0,"flood_sleep_threshold":0,"timeout":5}))

    def test_project_private_fields_and_control_characters(self):
        rows=t.dialogs_projection([Obj(id=PEER,name="Fixture\u202e\x1b",unread_count=999999,phone="hidden",entity=ENTITY)])
        self.assertEqual(rows,[{"peer":str(PEER),"name":"Fixture","kind":"direct","unread_count":9999}])
        self.assertNotIn("hidden",json.dumps(rows))
        with self.assertRaises(t.ReaderError):t.dialogs_projection([Obj()]*51)

if __name__=="__main__":
    unittest.main()

