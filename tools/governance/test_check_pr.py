import base64
import contextlib
import copy
import io
import json
import os
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch
from urllib.error import HTTPError

from check_pr import REPO, github_input, main, validate

class ControlTests(unittest.TestCase):
    def setUp(self):
        self.source = {"AGENTS.md": "a"*40}
        self.task = {"branch":"dev/011-base", "agent":"FEM-CCD", "action":"implementar",
                     "status":"autorizada", "pr":81, "author_id":123, "authorization_ref":"creator-approved-record",
                     "dependencies":["DEV-010"], "allow":["core/"], "deny":["core/private/"],
                     "sources":self.source}
        self.policy = {"schema":1,"mode":"enforce","tasks":{"DEV-010":{"status":"validada"},"DEV-011":self.task}}
        self.pr = {"branch":"dev/011-base","number":81,"author_id":123,"state":"open","base":"main","base_sha":"b"*40,"head_sha":"c"*40,"changed_files":2}
        self.files = [{"filename":"core/a.gd","status":"modified"},
                      {"filename":".project/evidence/DEV-011.json","status":"added"}]
        self.evidence = {"id":"DEV-011","pr":81,"agent":"FEM-CCD","action":"implementar",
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
        self.assertIn("P02 no active authorization for branch, PR and author", self.check())
    def test_wrong_agent(self):
        self.evidence["agent"]="FEM-CDX"
        self.assertIn("P04 evidence mismatch: agent", self.check())
    def test_dependency(self):
        self.policy["tasks"]["DEV-010"]["status"]="publicada"
        self.assertIn("P03 dependency not integrated/validated: DEV-010", self.check())
    def test_outside_scope(self):
        self.files[0]["filename"]="ui/a.gd"
        self.assertIn("P03 outside authorized scope: ui/a.gd", self.check())
    def test_denied(self):
        self.files[0]["filename"]="core/private/a.gd"
        self.assertIn("P03 outside authorized scope: core/private/a.gd", self.check())
    def test_rename(self):
        self.files[0].update(status="renamed",previous_filename="ui/a.gd")
        self.assertIn("P03 outside authorized scope: ui/a.gd", self.check())
    def test_missing_evidence(self):
        self.evidence=None
        self.assertIn("P04 missing/invalid evidence", self.check())
    def test_stale_source(self):
        self.evidence["sources"]["AGENTS.md"]="d"*40
        self.assertIn("P04 source references absent or stale", self.check())
    def test_stale_base(self):
        self.evidence["base_sha"]="d"*40
        self.assertIn("P04 evidence mismatch: base_sha", self.check())
    def test_policy_tamper(self):
        self.task["allow"].append(".project/")
        self.files[0]["filename"]=".project/authorizations.json"
        self.assertIn("P03 authorization registry requires separate administrative review", self.check())
    def test_incomplete_inventory(self):
        self.pr["changed_files"]=3
        self.assertIn("P03 incomplete or empty PR file inventory", self.check())
    def test_merge_claim(self):
        self.evidence["merge"]=True
        self.assertIn("P04 merge/APK not authorized by this PR check", self.check())
    def test_removed_evidence(self):
        self.files[1]["status"]="removed"
        self.assertIn("P03 evidence removed/renamed/copied", self.check())
    def test_missing_authorization(self):
        self.task["authorization_ref"]=""
        with self.assertRaisesRegex(ValueError, "invalid active authorization"):
            self.check()
    def test_grok_active_authorization_is_rejected(self):
        self.task["agent"] = self.evidence["agent"] = "Grok"
        self.policy["mode"] = "observe"
        with self.assertRaisesRegex(ValueError, "invalid active authorization"):
            self.check()

    def test_inactive_grok_record_is_preserved(self):
        self.task.update(agent="Grok", status="revogada")
        self.assertIn("P02 no active authorization for branch, PR and author", self.check())

    def test_legacy_grok_document_is_protected(self):
        self.task["allow"].append("GROK.md")
        self.files[0]["filename"] = "GROK.md"
        self.assertIn("P03 protected governance path: GROK.md", self.check())

    def test_read_only_action(self):
        self.task["action"]="consulta"
        self.evidence["action"]="consulta"
        with self.assertRaisesRegex(ValueError, "invalid active authorization"):
            self.check()
    def test_duplicate_branch(self):
        self.policy["tasks"]["DEV-012"]=copy.deepcopy(self.task)
        with self.assertRaisesRegex(ValueError, "duplicate active branch or PR"):
            self.check()


    def test_wrong_pr_or_author(self):
        for key in ("number", "author_id"):
            with self.subTest(key=key), patch.dict(self.pr, {key: 999}):
                self.assertIn("P02 no active authorization for branch, PR and author", self.check())

    def test_closed_or_revoked_authorization(self):
        for status in ("encerrada", "revogada", "integrada", "validada"):
            with self.subTest(status=status), patch.dict(self.task, status=status):
                self.assertIn("P02 no active authorization for branch, PR and author", self.check())

    def test_manifest_cannot_name_another_pr(self):
        self.evidence["pr"] = 99
        self.assertIn("P04 evidence mismatch: pr", self.check())

    def test_registry_cannot_be_an_exception(self):
        self.task["protected_exact"] = [".project/authorizations.json"]
        with self.assertRaisesRegex(ValueError, "invalid protected path exception"):
            self.check()

    def test_registry_rename_is_protected(self):
        self.files[0].update(status="renamed", previous_filename=".project/authorizations.json")
        self.assertIn("P03 authorization registry requires separate administrative review", self.check())

    def mock_api_flow(self, *, count=2, final_change=None, final_base=None, bad_page=None,
                      fork=False, source_sha=None):
        pr = {"number": 81, "user": {"id": 123}, "state": "open", "changed_files": count,
              "head": {"ref": self.pr["branch"], "sha": self.pr["head_sha"],
                       "repo": {"full_name": "other/repo" if fork else REPO}},
              "base": {"ref": "main", "sha": self.pr["base_sha"], "repo": {"full_name": REPO}}}
        latest = copy.deepcopy(pr)
        if final_change:
            final_change(latest)
        files = self.files + [{"filename": f"core/{i}.gd", "status": "added"} for i in range(count - 2)]
        path = self.directory / "event.json"
        path.write_text(json.dumps({"pull_request": pr}), encoding="utf-8")
        ref = {"object": {"sha": self.pr["base_sha"]}}
        data = json.dumps(self.evidence).encode()
        responses = [("/pulls/81", pr), ("/git/ref/heads/main", ref)]
        for offset in range(0, count, 100):
            page = offset // 100 + 1
            batch = files[offset:offset + 100]
            if page == 2 and bad_page == "short":
                batch = []
            if page == 2 and bad_page == "duplicate":
                batch = [files[0]]
            responses.append((f"/pulls/81/files?per_page=100&page={page}", batch))
        if self.policy["tasks"]:
            responses += [
                ("/contents/.project/evidence/DEV-011.json?ref=" + self.pr["head_sha"],
                 {"type": "file", "encoding": "base64", "size": len(data),
                  "content": base64.b64encode(data).decode()}),
                ("/contents/AGENTS.md?ref=" + self.pr["base_sha"],
                 {"type": "file", "sha": source_sha or self.source["AGENTS.md"]}),
            ]
        responses += [("/pulls/81", latest),
                      ("/git/ref/heads/main", {"object": {"sha": final_base or self.pr["base_sha"]}})]

        def request(repo, endpoint):
            self.assertEqual(repo, REPO)
            expected, response = responses.pop(0)
            self.assertEqual(endpoint, expected)
            return response

        self.enterContext(patch.dict(os.environ, GITHUB_EVENT_PATH=str(path), GITHUB_REPOSITORY=REPO,
                                     TRUSTED_BASE_SHA=self.pr["base_sha"],
                                     GITHUB_STEP_SUMMARY=str(self.directory / "summary.md")))
        return self.enterContext(patch("check_pr.api", side_effect=request))

    def prepare_directory(self):
        self.directory = Path(self.enterContext(tempfile.TemporaryDirectory()))

    def test_api_paginates_and_reads_blobs_at_exact_revisions(self):
        self.prepare_directory()
        calls = self.mock_api_flow(count=101)
        pr, files, evidence = github_input(self.policy)
        self.assertEqual(len(files), 101)
        self.assertEqual(validate(self.policy, pr, files, evidence), [])
        self.assertEqual(calls.call_count, 8)

    def test_api_rejects_fork_before_loading_files(self):
        self.prepare_directory()
        calls = self.mock_api_flow(fork=True)
        with self.assertRaisesRegex(ValueError, "foreign repository"):
            github_input(self.policy)
        self.assertEqual(calls.call_count, 1)

    def test_api_rejects_incomplete_page(self):
        self.prepare_directory()
        self.mock_api_flow(count=101, bad_page="short")
        with self.assertRaisesRegex(ValueError, "incomplete PR file page"):
            github_input(self.policy)

    def test_api_rejects_duplicate_across_pages(self):
        self.prepare_directory()
        self.mock_api_flow(count=101, bad_page="duplicate")
        with self.assertRaisesRegex(ValueError, "duplicate PR file inventory"):
            github_input(self.policy)

    def test_api_rejects_head_change_during_inventory(self):
        self.prepare_directory()
        self.mock_api_flow(final_change=lambda latest: latest["head"].update(sha="d" * 40))
        with self.assertRaisesRegex(ValueError, "PR changed during file inventory"):
            github_input(self.policy)

    def test_api_rejects_count_change_during_inventory(self):
        self.prepare_directory()
        self.mock_api_flow(final_change=lambda latest: latest.update(changed_files=3))
        with self.assertRaisesRegex(ValueError, "PR changed during file inventory"):
            github_input(self.policy)

    def test_api_rejects_base_advance_during_inventory(self):
        self.prepare_directory()
        self.mock_api_flow(final_base="d" * 40)
        with self.assertRaisesRegex(ValueError, "main advanced"):
            github_input(self.policy)

    def test_api_rejects_base_ref_change_even_with_same_sha(self):
        self.prepare_directory()
        self.mock_api_flow(final_change=lambda latest: latest["base"].update(ref="other"))
        with self.assertRaisesRegex(ValueError, "PR changed during file inventory"):
            github_input(self.policy)

    def test_api_rejects_checkout_mismatch_before_reading_files(self):
        self.prepare_directory()
        calls = self.mock_api_flow()
        with patch.dict(os.environ, TRUSTED_BASE_SHA="d" * 40):
            with self.assertRaisesRegex(ValueError, "PR changed since event"):
                github_input(self.policy)
        self.assertEqual(calls.call_count, 1)

    def test_api_rejects_stale_source_blob(self):
        self.prepare_directory()
        self.mock_api_flow(source_sha="d" * 40)
        with self.assertRaisesRegex(ValueError, "trusted source changed"):
            github_input(self.policy)

    def run_cli(self, raw_policy=None):
        path = self.directory / "policy.json"
        path.write_text(raw_policy or json.dumps(self.policy), encoding="utf-8")
        out, err = io.StringIO(), io.StringIO()
        with (patch.object(sys, "argv", ["check_pr.py", "--policy", str(path)]),
              contextlib.redirect_stdout(out), contextlib.redirect_stderr(err)):
            code = main()
        return code, json.loads(out.getvalue()) if out.getvalue() else None, err.getvalue()

    def test_cli_observe_violation_exits_zero_with_visible_review_required(self):
        self.prepare_directory()
        self.policy.update(mode="observe", tasks={})
        self.mock_api_flow()
        code, report, err = self.run_cli()
        self.assertEqual((code, err), (0, ""))
        self.assertEqual(report["result"], "REVIEW_REQUIRED")
        self.assertEqual((report["base"], report["head"]), (self.pr["base_sha"], self.pr["head_sha"]))
        summary = (self.directory / "summary.md").read_text(encoding="utf-8")
        self.assertIn("REVIEW_REQUIRED (observe)", summary)

    def test_cli_enforce_violation_exits_one(self):
        self.prepare_directory()
        self.policy["tasks"] = {}
        self.mock_api_flow()
        code, report, err = self.run_cli()
        self.assertEqual((code, report["result"], err), (1, "REVIEW_REQUIRED", ""))

    def test_cli_valid_exits_zero(self):
        self.prepare_directory()
        self.mock_api_flow()
        code, report, err = self.run_cli()
        self.assertEqual((code, report["result"], err), (0, "STRUCTURE_OK", ""))

    def test_cli_operational_error_exits_two(self):
        self.prepare_directory()
        self.policy["mode"] = "observe"
        self.mock_api_flow(fork=True)
        self.assertEqual(self.run_cli(), (2, None, "CONTROL_ERROR: ValueError\n"))

    def test_cli_api_error_exits_two_without_response_details(self):
        self.prepare_directory()
        self.mock_api_flow()
        with patch("check_pr.api", side_effect=HTTPError(
                "https://api.github.com", 403, "private response", None, None)):
            self.assertEqual(self.run_cli(), (2, None, "CONTROL_ERROR: HTTPError\n"))

    def test_cli_duplicate_registry_key_exits_two_before_api(self):
        self.prepare_directory()
        with patch("check_pr.api") as api:
            self.assertEqual(
                self.run_cli('{"schema":1,"mode":"observe","tasks":{},"tasks":{}}'),
                (2, None, "CONTROL_ERROR: ValueError\n"),
            )
            api.assert_not_called()

if __name__ == "__main__":
    unittest.main()
