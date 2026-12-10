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
INACTIVE = DONE | {"publicada", "encerrada", "revogada"}
REGISTRY = ".project/authorizations.json"
REPO = "brumluispaulo-cpu/F-rmula-1000-manager"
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

def unique_object(pairs):
    result = {}
    for key, value in pairs:
        if key in result:
            raise ValueError("duplicate JSON key")
        result[key] = value
    return result

def positive_int(value):
    return type(value) is int and value > 0

def nonempty(value):
    return isinstance(value, str) and bool(value.strip())

def validate_policy(policy):
    if (not isinstance(policy, dict) or type(policy.get("schema")) is not int
            or policy["schema"] != 1 or policy.get("mode") not in ("observe", "enforce")
            or not isinstance(policy.get("tasks"), dict)):
        raise ValueError("invalid policy schema/mode/tasks")
    active_branches = set()
    active_prs = set()
    for task_id, task in policy["tasks"].items():
        if not ID.fullmatch(task_id) or not isinstance(task, dict):
            raise ValueError("invalid task record")
        if task.get("status") in INACTIVE:
            continue
        if (task.get("status") != "autorizada" or task.get("agent") not in AGENTS
                or task.get("action") not in ACTIONS or not nonempty(task.get("authorization_ref"))
                or not valid_path(task.get("branch")) or not positive_int(task.get("pr"))
                or not positive_int(task.get("author_id"))):
            raise ValueError("invalid active authorization")
        if task["branch"] in active_branches or task["pr"] in active_prs:
            raise ValueError("duplicate active branch or PR")
        active_branches.add(task["branch"])
        active_prs.add(task["pr"])
        for key in ("allow", "deny", "protected_exact", "dependencies"):
            values = task.get(key, [])
            if not isinstance(values, list) or any(not isinstance(v, str) for v in values):
                raise ValueError("invalid authorization list")
        if not task.get("allow") or any(
            not valid_path(rule.removesuffix("/"))
            for rule in task["allow"] + task.get("deny", [])
        ):
            raise ValueError("invalid/empty scope")
        if any(not valid_path(path) or path == REGISTRY for path in task.get("protected_exact", [])):
            raise ValueError("invalid protected path exception")
        if any(dep == task_id or dep not in policy["tasks"] for dep in task.get("dependencies", [])):
            raise ValueError("invalid dependency")
        sources = task.get("sources")
        if not isinstance(sources, dict) or not sources or any(
            not valid_path(path) or not SHA.fullmatch(str(oid)) for path, oid in sources.items()
        ):
            raise ValueError("invalid source references")

def authorization(policy, pr):
    for task_id, task in policy["tasks"].items():
        if (task["status"] == "autorizada" and task["branch"] == pr.get("branch")
                and task["pr"] == pr.get("number") and task["author_id"] == pr.get("author_id")):
            return task_id, task
    return None

def validate(policy, pr, changes, evidence):
    validate_policy(policy)
    errors = []
    if (pr.get("base") != "main" or pr.get("state") != "open"
            or not positive_int(pr.get("number")) or not positive_int(pr.get("author_id"))
            or not all(
                SHA.fullmatch(str(pr.get(key, ""))) for key in ("base_sha", "head_sha")
            )):
        errors.append("P01 invalid base, PR state or SHA")
    tasks = policy["tasks"]
    binding = authorization(policy, pr)
    if binding is None:
        errors.append("P02 no active authorization for branch, PR and author")
    if not changes or len(changes) != pr.get("changed_files") or len(changes) > 3000:
        errors.append("P03 incomplete or empty PR file inventory")
    if binding is None:
        return errors
    task_id, task = binding
    for dep in task.get("dependencies", []):
        if tasks.get(dep, {}).get("status") not in DONE:
            errors.append("P03 dependency not integrated/validated: " + str(dep))
    evidence_path = ".project/evidence/" + task_id + ".json"
    allowed = task.get("allow", [])
    denied = task.get("deny", [])
    manifest_changes = 0
    seen = set()
    for change in changes:
        name = change.get("filename")
        status = change.get("status")
        if valid_path(name) and name in seen:
            errors.append("P03 duplicate file in inventory")
        if valid_path(name):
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
            if path == REGISTRY:
                errors.append("P03 authorization registry requires separate administrative review")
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
                "authorization_ref": task["authorization_ref"], "pr": pr["number"],
                "base_sha": pr["base_sha"]}
    for key, value in expected.items():
        if type(evidence.get(key)) is not type(value) or evidence[key] != value:
            errors.append("P04 evidence mismatch: " + key)
    if evidence.get("sources") != task["sources"]:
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

def pr_snapshot(p):
    return {"number": p["number"], "author_id": p["user"]["id"], "state": p["state"],
            "branch": p["head"]["ref"], "head_repo": (p["head"]["repo"] or {}).get("full_name"),
            "base": p["base"]["ref"], "base_repo": p["base"]["repo"]["full_name"],
            "base_sha": p["base"]["sha"], "head_sha": p["head"]["sha"],
            "changed_files": p["changed_files"]}

def verify_current_base(repo, sha):
    if api(repo, "/git/ref/heads/main")["object"]["sha"] != sha:
        raise ValueError("main advanced; rerun on current base")

def verify_inventory(files, count):
    names = [f["filename"] for f in files]
    if len(names) != count or any(not valid_path(name) for name in names) or len(set(names)) != count:
        raise ValueError("incomplete or duplicate PR file inventory")

def github_input(policy):
    validate_policy(policy)
    with open(os.environ["GITHUB_EVENT_PATH"], encoding="utf-8") as f:
        event = json.load(f)
    repo = os.environ["GITHUB_REPOSITORY"]
    if repo != REPO:
        raise ValueError("unexpected repository")
    old = event["pull_request"]
    number = old["number"]
    if not positive_int(number):
        raise ValueError("invalid PR number")
    endpoint = "/pulls/" + str(number)
    pr = pr_snapshot(api(repo, endpoint))
    if (pr["head_repo"] != repo or pr["base_repo"] != repo
            or (old["head"]["repo"] or {}).get("full_name") != repo
            or old["base"]["repo"]["full_name"] != repo):
        raise ValueError("foreign repository head/base")
    if (pr["number"] != number or not positive_int(pr["author_id"])
            or pr["state"] != "open" or pr["base"] != "main"
            or any(pr[key] != old[side][field] for key, side, field in (
                ("branch", "head", "ref"), ("base", "base", "ref"),
                ("head_sha", "head", "sha"), ("base_sha", "base", "sha"),
            ))
            or pr["base_sha"] != os.environ["TRUSTED_BASE_SHA"]
            or not all(SHA.fullmatch(pr[key]) for key in ("head_sha", "base_sha"))):
        raise ValueError("PR changed since event; rerun on current SHA")
    verify_current_base(repo, pr["base_sha"])
    count = pr["changed_files"]
    if not positive_int(count) or count > 3000:
        raise ValueError("PR file count outside supported range")
    files = []
    for page in range(1, (count + 99) // 100 + 1):
        batch = api(repo, f"{endpoint}/files?per_page=100&page={page}")
        if not isinstance(batch, list) or len(batch) != min(100, count - len(files)):
            raise ValueError("incomplete PR file page")
        files.extend(batch)
    verify_inventory(files, count)
    binding = authorization(policy, pr)
    evidence = None
    if binding:
        task_id, task = binding
        path = ".project/evidence/" + task_id + ".json"
        if any(f["filename"] == path and f["status"] in ("added", "modified") for f in files):
            obj = api(repo, "/contents/" + urllib.parse.quote(path, safe="/") + "?ref=" + pr["head_sha"])
            if (obj.get("type") != "file" or obj.get("encoding") != "base64"
                    or not positive_int(obj.get("size")) or obj["size"] > 65536):
                raise ValueError("unsupported evidence file")
            raw = base64.b64decode("".join(obj["content"].splitlines()), validate=True)
            if len(raw) != obj["size"]:
                raise ValueError("evidence size mismatch")
            evidence = json.loads(raw, object_pairs_hook=unique_object)
        for path, expected in task["sources"].items():
            obj = api(repo, "/contents/" + urllib.parse.quote(path, safe="/") + "?ref=" + pr["base_sha"])
            if obj.get("sha") != expected or obj.get("type") != "file":
                raise ValueError("trusted source changed; refresh authorization")
    if pr_snapshot(api(repo, endpoint)) != pr:
        raise ValueError("PR changed during file inventory")
    verify_current_base(repo, pr["base_sha"])
    return pr, files, evidence

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--policy", required=True)
    parser.add_argument("--fixture", help="offline JSON with pr, changes, evidence")
    args = parser.parse_args()
    try:
        with open(args.policy, encoding="utf-8") as f:
            policy = json.load(f, object_pairs_hook=unique_object)
        if args.fixture:
            with open(args.fixture, encoding="utf-8") as f:
                data = json.load(f)
            pr, changes, evidence = data["pr"], data["changes"], data["evidence"]
        else:
            pr, changes, evidence = github_input(policy)
        errors = validate(policy, pr, changes, evidence)
        result = "REVIEW_REQUIRED" if errors else "STRUCTURE_OK"
        print(json.dumps({"mode": policy["mode"], "pr": pr.get("number"),
                          "base": pr.get("base_sha"), "head": pr.get("head_sha"),
                          "result": result, "violations": errors}, ensure_ascii=True, indent=2))
        if not args.fixture and (summary := os.environ.get("GITHUB_STEP_SUMMARY")):
            with open(summary, "a", encoding="utf-8") as f:
                f.write(f"## {result} ({policy['mode']})\n\n"
                        f"PR #{pr['number']} · base `{pr['base_sha']}` · HEAD `{pr['head_sha']}`\n\n"
                        "Resultado estrutural. O aceite segue o procedimento manual.\n")
        return 1 if errors and (args.fixture or policy["mode"] == "enforce") else 0
    except Exception as exc:
        print("CONTROL_ERROR: " + type(exc).__name__, file=sys.stderr)
        return 2

if __name__ == "__main__":
    sys.exit(main())
