"""Audit GitHub metadata only. No credential retrieval, signing or dispatch."""
import json
import subprocess
import sys

REPO = "connectwithprakash/diskard"
OWNER = 27925069
SIGNING = ("diskard-match-setup", "diskard-store", "diskard-developer-id")
SECRETS = {"MATCH_GIT_URL", "MATCH_PASSWORD", "MATCH_GIT_BASIC_AUTHORIZATION",
           "APP_STORE_CONNECT_API_KEY"}
VARIABLES = {"ASC_KEY_ID", "ASC_ISSUER_ID"}


def query(path, select="."):
    return json.loads(subprocess.check_output(
        ["gh", "api", f"repos/{REPO}/{path}", "--jq", select], text=True
    ))


def audit(name, get=query):
    if name not in (*SIGNING, "diskard-github-release"):
        raise ValueError("Unknown deployment environment")
    base = "environments/" + name
    policy = get(base)
    rules = policy.get("protection_rules", [])
    reviewers = {(item["type"], item["reviewer"]["id"])
                 for rule in rules if rule["type"] == "required_reviewers"
                 for item in rule["reviewers"]}
    errors = []
    if reviewers != {("User", OWNER)}:
        errors.append("owner approval rule differs")
    branches = policy.get("deployment_branch_policy") or {}
    if not branches.get("custom_branch_policies"):
        errors.append("missing custom branch policy")
    else:
        policies = get(base + "/deployment-branch-policies")
        if policies["total_count"] != 1 or [
            (p["type"], p["name"]) for p in policies["branch_policies"]
        ] != [("branch", "main")]:
            errors.append("expected only the main branch")
    secret_names = set(get(base + "/secrets?per_page=100", "[.secrets[].name]"))
    if name in SIGNING:
        variables = set(get(base + "/variables?per_page=100", "[.variables[].name]"))
        for label, missing in (("secrets", SECRETS - secret_names),
                               ("variables", VARIABLES - variables)):
            if missing:
                errors.append("missing " + label + " " + ", ".join(sorted(missing)))
    elif SECRETS & secret_names:
        errors.append("unexpected Apple secrets in the GitHub promotion environment")
    return errors


def main():
    blocked = False
    for name in (*SIGNING, "diskard-github-release"):
        errors = audit(name)
        print(name, "; ".join(errors) or "metadata matches")
        blocked |= bool(errors)
    workflows = query("actions/workflows?per_page=100",
                      '[.workflows[] | select(.state=="active") | .path]')
    if ".github/workflows/apple-delivery.yml" not in workflows:
        print("Apple delivery workflow is not active on the default branch")
        blocked = True
    print("This check does not authenticate to Match or Apple.")
    return int(blocked)


if __name__ == "__main__":
    sys.exit(main())
