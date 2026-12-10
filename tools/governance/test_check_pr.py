import copy
import unittest
from check_pr import validate

class ControlTests(unittest.TestCase):
    def setUp(self):
        self.source = {"AGENTS.md": "a"*40}
        self.task = {"branch":"dev/011-base", "agent":"FEM-CCD", "action":"implementar",
                     "status":"autorizada", "authorization_ref":"creator-approved-record",
                     "dependencies":["DEV-010"], "allow":["core/"], "deny":["core/private/"],
                     "sources":self.source}
        self.policy = {"schema":1,"mode":"enforce","tasks":{"DEV-010":{"status":"validada"},"DEV-011":self.task}}
        self.pr = {"branch":"dev/011-base","base":"main","base_sha":"b"*40,"head_sha":"c"*40,"changed_files":2}
        self.files = [{"filename":"core/a.gd","status":"modified"},
                      {"filename":".project/evidence/DEV-011.json","status":"added"}]
        self.evidence = {"id":"DEV-011","agent":"FEM-CCD","action":"implementar",
                         "authorization_ref":"creator-approved-record","base_sha":"b"*40,
                         "sources":copy.deepcopy(self.source),"purpose":"base", "result":"implemented",
                         "tests":"reported", "limitations":"physical not tested","handoff":"review",
                         "merge":False,"apk":False}
    def check(self):
        return validate(self.policy,self.pr,self.files,self.evidence)
    def test_valid(self):
        self.assertEqual(self.check(),[])
    def test_unknown_branch(self):
        self.pr["branch"]="dev/unauthorized"
        self.assertTrue(self.check())
    def test_wrong_agent(self):
        self.evidence["agent"]="FEM-CDX"
        self.assertTrue(self.check())
    def test_dependency(self):
        self.policy["tasks"]["DEV-010"]["status"]="publicada"
        self.assertTrue(self.check())
    def test_outside_scope(self):
        self.files[0]["filename"]="ui/a.gd"
        self.assertTrue(self.check())
    def test_denied(self):
        self.files[0]["filename"]="core/private/a.gd"
        self.assertTrue(self.check())
    def test_rename(self):
        self.files[0].update(status="renamed",previous_filename="ui/a.gd")
        self.assertTrue(self.check())
    def test_missing_evidence(self):
        self.evidence=None
        self.assertTrue(self.check())
    def test_stale_source(self):
        self.evidence["sources"]["AGENTS.md"]="d"*40
        self.assertTrue(self.check())
    def test_stale_base(self):
        self.evidence["base_sha"]="d"*40
        self.assertTrue(self.check())
    def test_policy_tamper(self):
        self.task["allow"].append(".project/")
        self.files[0]["filename"]=".project/authorizations.json"
        self.assertTrue(self.check())
    def test_incomplete_inventory(self):
        self.pr["changed_files"]=3
        self.assertTrue(self.check())
    def test_merge_claim(self):
        self.evidence["merge"]=True
        self.assertTrue(self.check())
    def test_removed_evidence(self):
        self.files[1]["status"]="removed"
        self.assertTrue(self.check())
    def test_missing_authorization(self):
        self.task["authorization_ref"]=""
        self.assertTrue(self.check())
    def test_read_only_action(self):
        self.task["action"]="consulta"
        self.evidence["action"]="consulta"
        self.assertTrue(self.check())
    def test_duplicate_branch(self):
        self.policy["tasks"]["DEV-012"]=copy.deepcopy(self.task)
        self.assertTrue(self.check())

if __name__ == "__main__":
    unittest.main()
