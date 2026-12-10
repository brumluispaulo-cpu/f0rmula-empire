#!/usr/bin/env python3
"""ORG-004: validate PR scope against trusted base authorization. Standard library only."""
import argparse
import base64
import json
import os
import re
import sys
import urllib.parse
import urllib.request

SHA = re.compile(r"[0-9a-f]{40}")
ID = re.compile(r"[A-Z][A-Z0-9-]{2,63}")
ACTIONS = {"documentar", "implementar", "corrigir", "auditar"}
AGENTS = {"FEM-CCH", "FEM-CCD", "FEM-CDX", "ChatGPT", "Grok"}
DONE = {"integrada", "validada"}
PROTECTED = (".github/", ".project/", "tools/governance/", "AGENTS.md",
             "CLAUDE.md", "GROK.md", "docs/REGRAS-OBRIGATORIAS.md",
             "docs/DECISOES-VIGENTES.md", "docs/CONTROLE-MESTRE.md",
             "docs/GDD-", "docs/REGISTRO-DE-DECISOES.md",
             "docs/PROCEDIMENTO-PROTECAO-MAIN.md")

def valid_path(path):
    return (isinstance(path, str) and bool(path) and not path.startswith("/")
            and "\\" not in path and all(ord(c) >= 32 for c in path)
            and all(p not in ("", ".", "..") for p in path.split("/")))

def match(path, rule):
    return path.startswith(rule) if rule.endswith("/") else path == rule

def validate(policy, pr, changes, evidence):
    errors = []
    if policy.get("schema") != 1 or policy.get("mode") not in ("observe", "enforce"):
        return ["P00 invalid policy schema/mode"]
    if pr.get("base") != "main" or not SHA.fullmatch(str(pr.get("base_sha", ""))) or not SHA.fullmatch(str(pr.get("head_sha", ""))):
        errors.append("P01 invalid base or SHA")
    tasks = policy.get("tasks", {})
    matches = [(k, v) for k, v in tasks.items() if v.get("branch") == pr.get("branch")]
    if len(matches) != 1:
        return errors + ["P02 no unique trusted authorization for branch"]
    task_id, task = matches[0]
    if not ID.fullmatch(task_id):
        return errors + ["P02 invalid task ID"]
    if (task.get("status") != "autorizada" or task.get("agent") not in AGENTS
            or task.get("action") not in ACTIONS or not task.get("authorization_ref")):
        errors.append("P02 task not authorized for writing")
    for dep in task.get("dependencies", []):
        if tasks.get(dep, {}).get("status") not in DONE:
            errors.append("P03 dependency not integrated/validated: " + str(dep))
    evidence_path = ".project/evidence/" + task_id + ".json"
    allowed = task.get("allow", [])
    denied = task.get("deny", [])
    if not allowed or any(not valid_path(x.rstrip("/")) for x in allowed + denied):
        errors.append("P03 invalid/empty scope")
    if not changes or len(changes) != pr.get("changed_files") or len(changes) > 3000:
        errors.append("P03 incomplete or empty PR file inventory")
    manifest_changes = 0
    seen = set()
    for change in changes:
        name = change.get("filename")
        status = change.get("status")
        if name in seen:
            errors.append("P03 duplicate file in inventory")
        seen.add(name)
        if status not in ("added", "modified", "removed", "renamed", "copied", "changed"):
            errors.append("P03 unknown change status")
        if status in ("renamed", "copied") and not change.get("previous_filename"):
            errors.append("P03 missing original path")
        paths = [name]
        if change.get("previous_filename"):
            paths.append(change["previous_filename"])
        for path in paths:
            if not valid_path(path):
                errors.append("P03 invalid changed path")
                continue
            if path == evidence_path:
                if path == name and status in ("added", "modified"):
                    manifest_changes += 1
                else:
                    errors.append("P03 evidence removed/renamed/copied")
                continue
            if any(match(path, r) for r in denied) or not any(match(path, r) for r in allowed):
                errors.append("P03 outside authorized scope: " + path)
            if any(path.startswith(p) if p.endswith("/") or p == "docs/GDD-" else path == p for p in PROTECTED):
                if path not in task.get("protected_exact", []):
                    errors.append("P03 protected governance path: " + path)
    if manifest_changes != 1:
        errors.append("P04 exactly one task evidence file required")
    if not isinstance(evidence, dict):
        return errors + ["P04 missing/invalid evidence"]
    expected = {"id": task_id, "agent": task.get("agent"), "action": task.get("action"),
                "authorization_ref": task.get("authorization_ref"), "base_sha": pr.get("base_sha")}
    for key, value in expected.items():
        if evidence.get(key) != value:
            errors.append("P04 evidence mismatch: " + key)
    if evidence.get("sources") != task.get("sources") or not isinstance(task.get("sources"), dict) or not task["sources"] or any(not valid_path(k) or not SHA.fullmatch(str(v)) for k, v in task["sources"].items()):
        errors.append("P04 source references absent or stale")
    for key in ("purpose", "result", "tests", "limitations", "handoff"):
        if not isinstance(evidence.get(key), str) or not evidence[key].strip():
            errors.append("P04 missing evidence field: " + key)
    if evidence.get("merge") is not False or evidence.get("apk") is not False:
        errors.append("P04 merge/APK not authorized by this PR check")
    return errors

def api(repo, path):
    token = os.environ["GH_TOKEN"]
    req = urllib.request.Request("https://api.github.com/repos/" + repo + path,
        headers={"Authorization": "Bearer " + token, "Accept": "application/vnd.github+json",
                 "X-GitHub-Api-Version": "2022-11-28"})
    with urllib.request.urlopen(req, timeout=30) as response:
        return json.load(response)

def github_input(policy):
    with open(os.environ["GITHUB_EVENT_PATH"], encoding="utf-8") as f:
        event = json.load(f)
    repo = os.environ["GITHUB_REPOSITORY"]
    if repo != "brumluispaulo-cpu/F-rmula-1000-manager":
        raise ValueError("unexpected repository")
    old = event["pull_request"]
    number = int(old["number"])
    p = api(repo, "/pulls/" + str(number))
    if (p["head"]["sha"] != old["head"]["sha"] or p["base"]["sha"] != old["base"]["sha"]
            or p["base"]["sha"] != os.environ["TRUSTED_BASE_SHA"]):
        raise ValueError("PR changed during check; rerun on current SHA")
    if p["head"]["repo"] is None or p["head"]["repo"]["full_name"] != repo:
        raise ValueError("foreign repository head not authorized")
    pr = {"branch": p["head"]["ref"], "base": p["base"]["ref"], "base_sha": p["base"]["sha"],
          "head_sha": p["head"]["sha"], "changed_files": p["changed_files"]}
    if not 0 < pr["changed_files"] <= 3000:
        raise ValueError("PR file count outside supported range")
    files = []
    for page in range(1, (pr["changed_files"] + 99) // 100 + 1):
        files.extend(api(repo, "/pulls/%d/files?per_page=100&page=%d" % (number, page)))
    matches = [k for k, v in policy.get("tasks", {}).items() if v.get("branch") == pr["branch"]]
    evidence = None
    if len(matches) == 1 and ID.fullmatch(matches[0]):
        path = ".project/evidence/" + matches[0] + ".json"
        if any(f["filename"] == path and f["status"] in ("added", "modified") for f in files):
            obj = api(repo, "/contents/" + urllib.parse.quote(path) + "?ref=" + pr["head_sha"])
            if obj.get("encoding") != "base64" or obj.get("size", 0) > 65536:
                raise ValueError("unsupported evidence file")
            evidence = json.loads(base64.b64decode(obj["content"], validate=False))
    if len(matches) == 1:
        for path, expected in policy["tasks"][matches[0]].get("sources", {}).items():
            obj = api(repo, "/contents/" + urllib.parse.quote(path) + "?ref=" + pr["base_sha"])
            if obj.get("sha") != expected or obj.get("type") != "file":
                raise ValueError("trusted source changed; refresh authorization")
    current = api(repo, "/pulls/" + str(number))
    if current["head"]["sha"] != pr["head_sha"] or current["base"]["sha"] != pr["base_sha"] or current["changed_files"] != pr["changed_files"]:
        raise ValueError("PR changed during file inventory")
    return pr, files, evidence

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--policy", required=True)
    parser.add_argument("--fixture", help="offline JSON with pr, changes, evidence")
    args = parser.parse_args()
    try:
        with open(args.policy, encoding="utf-8") as f:
            policy = json.load(f)
        if args.fixture:
            with open(args.fixture, encoding="utf-8") as f:
                data = json.load(f)
            pr, changes, evidence = data["pr"], data["changes"], data["evidence"]
        else:
            pr, changes, evidence = github_input(policy)
        errors = validate(policy, pr, changes, evidence)
        print(json.dumps({"mode": policy.get("mode"), "head": pr.get("head_sha"),
                          "result": "REVIEW_REQUIRED" if errors else "STRUCTURE_OK",
                          "violations": errors}, ensure_ascii=True, indent=2))
        # Observe mode never represents approval. Offline fixtures always fail on violations.
        return 1 if errors and (args.fixture or policy.get("mode") != "observe") else 0
    except Exception as exc:
        # Do not print tokens or HTTP response bodies.
        print("CONTROL_ERROR: " + type(exc).__name__, file=sys.stderr)
        return 2

if __name__ == "__main__":
    sys.exit(main())
