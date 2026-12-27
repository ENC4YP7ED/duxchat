import importlib.util
import json
import os
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location("dux_accounts_adapter", ROOT/"backend/adapter.py")
a = importlib.util.module_from_spec(spec); spec.loader.exec_module(a)

class AccountTests(unittest.TestCase):
    def test_exact_discovery_command(self):
        self.assertEqual(a.build_command("wacli", "accounts"),
                         ["wacli","--read-only","--json","--timeout","4s","accounts","list"])

    def test_selection_forbidden_for_discovery(self):
        for opts in ({"account":"lab"}, {"default":True}, {"chat":"11111111@g.us"}):
            with self.subTest(opts=opts), self.assertRaises(a.AdapterError):
                a.build_command("wacli","accounts",**opts)

    def test_private_paths_never_projected(self):
        data={"accounts":[{"name":"lab","configured_store":"private","store_dir":"private","default":False},
                          {"name":"demo","default":True}],"config_path":"private","default_account":"lab"}
        result=a.clean_accounts(data)
        self.assertEqual(result["rows"],[{"name":"lab","default":True},{"name":"demo","default":False}])
        self.assertNotIn("private",json.dumps(result))

    def test_missing_legacy_config(self):
        self.assertEqual(a.clean_accounts({"accounts":None})["rows"],[])

    def test_invalid_or_duplicate_fail_closed(self):
        for data in ({"accounts":[{"name":"../../escape"}]},
                     {"accounts":[{"name":"lab"},{"name":"lab"}]},
                     {"accounts":[{"name":"lab"}],"default_account":"missing"},
                     {"accounts":[{}]*51}, []):
            with self.subTest(data=data), self.assertRaises(a.AdapterError):
                a.clean_accounts(data)

    def test_demo_is_never_external(self):
        with patch.object(a,"run_bounded",side_effect=AssertionError("unexpected external call")):
            out=a.request("accounts",demo=True)
            self.assertTrue(out["demo"])
            self.assertEqual(len(out["rows"]),2)

    def test_fake_cli(self):
        with tempfile.TemporaryDirectory() as d:
            f=Path(d)/"wacli"
            f.write_text("#!/usr/bin/env python3\nimport sys,json,os\n"
                         "assert sys.argv[1:]==['--read-only','--json','--timeout','4s','accounts','list']\n"
                         "assert os.environ['WACLI_READONLY']=='1'\n"
                         "print(json.dumps({'success':True,'data':{'accounts':[{'name':'lab','store_dir':'secret'}],'default_account':'lab'}}))\n")
            f.chmod(0o700)
            self.assertEqual(a.request("accounts",binary=str(f))["rows"],[{"name":"lab","default":True}])

if __name__=="__main__":
    unittest.main()
