import importlib.util
from pathlib import Path
import tempfile
import unittest

ROOT=Path(__file__).resolve().parents[1]
spec=importlib.util.spec_from_file_location("dux_page_adapter",ROOT/"backend/adapter.py")
a=importlib.util.module_from_spec(spec);spec.loader.exec_module(a)
CHAT=a.DEMO_CHAT

class PaginationTests(unittest.TestCase):
    def test_exact_command_keeps_scope(self):
        args=a.build_command("wacli","messages",account="lab",chat=CHAT,cursor="v1.ABC_123")
        self.assertEqual(args,["wacli","--read-only","--json","--timeout","4s","--account","lab","messages","list","--chat",CHAT,"--limit","50","--cursor","v1.ABC_123"])

    def test_invalid_tokens_rejected(self):
        for token in ("", "a\n", "--limit", "ab;cd", "a b", "a"*4097, 42):
            with self.subTest(token=token), self.assertRaises(a.AdapterError):
                a.build_command("wacli","messages",account="lab",chat=CHAT,cursor=token)

    def test_cursor_on_other_operation_rejected(self):
        for op in ("accounts","chats","status","send"):
            with self.subTest(op=op), self.assertRaises(a.AdapterError):
                a.request(op,demo=True,cursor="valid")

    def test_no_cursor_legacy_and_final_page(self):
        for page in ({"has_more":True},{"has_more":True,"next_cursor":""},{"has_more":False,"next_cursor":"ignored"}):
            self.assertEqual(a.clean_messages({"messages":[],"page":page},CHAT)["next_cursor"],"")

    def test_bad_upstream_cursor(self):
        with self.assertRaises(a.AdapterError):
            a.clean_messages({"messages":[],"page":{"has_more":True,"next_cursor":"\nprivate"}},CHAT)

    def test_fake_cli_continuation(self):
        with tempfile.TemporaryDirectory() as d:
            f=Path(d)/"wacli"
            f.write_text("#!/usr/bin/env python3\nimport sys,json\n"
                         "assert sys.argv[1:]==['--read-only','--json','--timeout','4s','--account','lab','messages','list','--chat','11111111111@s.whatsapp.net','--limit','50','--cursor','v1.page']\n"
                         "print(json.dumps({'success':True,'data':{'messages':[{'ChatJID':'11111111111@s.whatsapp.net','Text':'older'},{'ChatJID':'999@g.us','Text':'outside'}],'page':{'has_more':False}}}))\n")
            f.chmod(0o700)
            result=a.request("messages",account="lab",chat=CHAT,cursor="v1.page",binary=str(f))
            self.assertEqual([x["body"] for x in result["rows"]],["older"])

    def test_demo_pages_bind_chat(self):
        first=a.request("messages",demo=True,chat=CHAT)
        self.assertTrue(first["has_more"])
        token=first["next_cursor"]
        older=a.request("messages",demo=True,chat=CHAT,cursor=token)
        self.assertEqual(len(older["rows"]),1)
        self.assertFalse(older["has_more"])
        with self.assertRaises(a.AdapterError):
            a.request("messages",demo=True,chat=a.DEMO_GROUP,cursor=token)

if __name__=="__main__":
    unittest.main()
