import importlib.util
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location("dux_adapter", ROOT/"backend/adapter.py")
a = importlib.util.module_from_spec(spec); spec.loader.exec_module(a)
CHAT = "11111111111@s.whatsapp.net"

class CommandTests(unittest.TestCase):
    def test_named(self):
        self.assertEqual(a.build_command("/fixture/wacli","chats","lab"),[
            "/fixture/wacli","--read-only","--json","--timeout","4s","--account","lab","chats","list","--limit","50"])
    def test_default(self):
        self.assertEqual(a.build_command("wacli","status",default=True)[-1],"doctor")
    def test_message(self):
        self.assertEqual(a.build_command("wacli","messages",default=True,chat=CHAT)[-5:],
                         ["list","--chat",CHAT,"--limit","50"])
    def test_missing_mode(self):
        with self.assertRaises(a.AdapterError): a.build_command("wacli","status")
    def test_two_modes(self):
        with self.assertRaises(a.AdapterError): a.build_command("wacli","chats","lab",True)
    def test_injected_account(self):
        for name in ("--store","'; send","../data","lab..other","/tmp/x","x\n",""):
            with self.subTest(name=name), self.assertRaises(a.AdapterError):
                a.build_command("wacli","chats",name)
    def test_injected_chat(self):
        for chat in ("--limit","111;echo","/tmp/message","123@example.invalid","-123@g.us",""):
            with self.subTest(chat=chat), self.assertRaises(a.AdapterError):
                a.build_command("wacli","messages",default=True,chat=chat)
    def test_writes_absent(self):
        for action in ("send","sync","auth","delete","mark-read","media","search","history"):
            with self.subTest(action=action),self.assertRaises(a.AdapterError):
                a.build_command("wacli",action,default=True)

class ProjectionTests(unittest.TestCase):
    def test_chat_filter(self):
        out=a.clean_chats([{"jid":CHAT,"name":"Studio","unread":True,"unread_count":7,
                             "private":"secret","pinned":True}])
        self.assertEqual(out["rows"],[{"jid":CHAT,"name":"Studio","kind":"","unread":True,"unread_count":7,"pinned":True}])
    def test_bad_rows(self):
        self.assertEqual(a.clean_chats([{"jid":"bad"},{"jid":CHAT},{"jid":CHAT}])["rows"][0]["name"],"Unnamed chat")
        self.assertEqual(len(a.clean_chats([{"jid":CHAT},{"jid":CHAT}])["rows"]),1)
    def test_bounded_count(self):
        self.assertEqual(a.clean_chats([{"jid":CHAT,"unread_count":999999}])["rows"][0]["unread_count"],9999)
        self.assertEqual(a.clean_chats([{"jid":CHAT,"unread_count":True}])["rows"][0]["unread_count"],0)
    def test_null_collection(self):
        self.assertEqual(a.clean_chats(None)["rows"],[])
    def test_output_budget(self):
        with self.assertRaises(a.AdapterError): a.clean_chats([{}] * 51)
    def test_message_projection(self):
        row={"ChatJID":CHAT,"DisplayText":"<a href='evil'>hello</a>","FromMe":False,"SenderName":"Sample",
             "LocalPath":"/private/media","DirectPath":"sensitive","MsgID":"private"}
        out=a.clean_messages({"messages":[row],"page":{"has_more":True}},CHAT)
        self.assertEqual(out["rows"][0]["body"],row["DisplayText"])
        self.assertEqual(set(out["rows"][0]),{"author","body","mine","at"})
        self.assertTrue(out["has_more"])
    def test_deleted_and_cross_chat(self):
        out=a.clean_messages({"messages":[{"ChatJID":CHAT,"Text":"one","Revoked":True},
                                        {"ChatJID":"123@g.us","Text":"other"},
                                        {"ChatJID":CHAT,"Text":"two","deleted_at":"2026-01-01"},
                                        {"ChatJID":CHAT,"Text":"three"}]},CHAT)
        self.assertEqual([x["body"] for x in out["rows"]],["three"])
    def test_order_and_media(self):
        out=a.clean_messages({"messages":[{"ChatJID":CHAT,"Text":"new"},
                                        {"ChatJID":CHAT,"MediaType":"image"}],
                              "source":{"last_sync_at":"2026-01-01"}},CHAT)
        self.assertEqual([x["body"] for x in out["rows"]],["[Media — preview not available]","new"])
        self.assertEqual(out["last_sync_at"],"2026-01-01")
    def test_status_private_fields_discarded(self):
        out=a.clean_status({"authenticated":True,"connected":False,"lock_held":True,
                            "store_dir":"/private/path","store_error":"private message"})
        self.assertFalse(out["archive_available"])
        self.assertNotIn("private",json.dumps(out))
    def test_text_sanitization(self):
        self.assertEqual(a.bounded_text("x\u202e\u2069\x1b\x00y"),"xy")
        self.assertEqual(len(a.bounded_text("a"*9000)),8192)
    def test_malformed_envelopes(self):
        for raw in (b"nope",b'{"success":1}',b'{"success":true,"success":false}',b'{"success":true,"data":NaN}'):
            with self.subTest(raw=raw),self.assertRaises(a.AdapterError): a.decode_envelope(0,raw)
    def test_error_redaction(self):
        with self.assertRaises(a.AdapterError) as err:
            a.decode_envelope(1,b'{"success":false,"error":"private text"}')
        self.assertNotIn("private text",str(err.exception))
    def test_demo_never_spawns(self):
        with patch.object(a,"run_bounded",side_effect=AssertionError("unexpected shell")):
            self.assertTrue(a.request("chats",demo=True)["demo"])
            self.assertEqual(len(a.request("messages",chat=CHAT,demo=True)["rows"]),2)

class ProcessTests(unittest.TestCase):
    def test_bounded_stdout(self):
        with self.assertRaisesRegex(a.AdapterError,"size limit"):
            a.run_bounded([sys.executable,"-c","print('x'*10000)"],cap=64)
    def test_timeout(self):
        with self.assertRaisesRegex(a.AdapterError,"timed out"):
            a.run_bounded([sys.executable,"-c","import time; time.sleep(2)"],timeout=.05)
    def test_readonly_environment(self):
        with patch.dict(os.environ, {"WACLI_READONLY":"0","WACLI_STORE_DIR":"/forbidden"}):
            code,raw=a.run_bounded([sys.executable,"-c",
              "import os;print(os.getenv('WACLI_READONLY'));print(os.getenv('WACLI_STORE_DIR'))"])
        self.assertEqual((code,raw),(0,b"1\nNone\n"))
    def test_fake_cli_end_to_end(self):
        with tempfile.TemporaryDirectory() as d:
            f=Path(d)/"wacli"
            f.write_text("#!/usr/bin/env python3\nimport json,sys,os\n"
                "assert sys.argv[1:]==['--read-only','--json','--timeout','4s','--account','lab','chats','list','--limit','50']\n"
                "assert os.environ['WACLI_READONLY']=='1'\n"
                "print(json.dumps({'success':True,'data':[{'jid':'11111111111@s.whatsapp.net','name':'Fixture chat'}]}))\n")
            f.chmod(0o700)
            self.assertEqual(a.request("chats",account="lab",binary=str(f))["rows"][0]["name"],"Fixture chat")
    def test_cli_json(self):
        result=subprocess.run([sys.executable,str(ROOT/"backend/adapter.py"),"chats","--demo"],capture_output=True,check=True)
        self.assertTrue(json.loads(result.stdout)["ok"])

if __name__=="__main__":
    unittest.main()

