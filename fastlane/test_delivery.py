import base64
import hashlib
import os
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

import delivery as d
import check_environments as audit


class Delivery(unittest.TestCase):
    def test_environment_metadata(self):
        policy = dict(deployment_branch_policy=dict(custom_branch_policies=True),
                      protection_rules=[dict(type="required_reviewers", reviewers=[
                          dict(type="User", reviewer=dict(id=audit.OWNER))])])
        branch = dict(type="branch", name="main")
        names = set(audit.SECRETS)

        def get(path, select=None):
            if select:
                self.assertIn(".name", select)
                return names if "secrets" in path else audit.VARIABLES
            if path.endswith("/deployment-branch-policies"):
                return dict(total_count=1, branch_policies=[branch])
            return policy

        for environment in audit.SIGNING:
            self.assertEqual(audit.audit(environment, get), [])
        self.assertTrue(audit.audit("diskard-github-release", get))
        names.remove("MATCH_PASSWORD")
        self.assertEqual(audit.audit("diskard-store", get), ["missing secrets MATCH_PASSWORD"])
        names.clear()
        self.assertEqual(audit.audit("diskard-github-release", get), [])
        branch["type"] = "tag"
        self.assertTrue(audit.audit("diskard-github-release", get))
        branch["type"] = "branch"
        policy["protection_rules"] = []
        self.assertTrue(audit.audit("diskard-github-release", get))

    def test_dispatch(self):
        sha = "f" * 40
        env = dict(GITHUB_SHA=sha, GITHUB_REPOSITORY=d.REPO, GITHUB_EVENT_NAME="workflow_dispatch",
                   GITHUB_REF="refs/heads/main", OPERATION="check", CONFIRM="check " + sha)
        self.assertEqual(d.check_request(env), "check")
        for key, value in dict(GITHUB_REF="refs/heads/test", GITHUB_REPOSITORY="other/repo",
                               GITHUB_EVENT_NAME="push", GITHUB_SHA="0" * 40,
                               OPERATION="github-publish", CONFIRM="check").items():
            with self.subTest(key=key), self.assertRaises(ValueError):
                d.check_request(dict(env, **{key: value}))

    def test_source(self):
        data = dict(id=d.QA, draft=True, assets=[dict(id=d.ASSET, name=d.ZIP, digest="sha256:" + d.SHA)])
        d.check_source(data)
        for change in [dict(id=2), dict(draft=False), dict(assets=[])]:
            with self.assertRaises(ValueError):
                d.check_source(dict(data, **change))
        data["assets"][0]["digest"] = "other"
        with self.assertRaises(ValueError):
            d.check_source(data)

    def test_roundtrip(self):
        for fault in ("extra", "corrupt", "swapped", "qa", "none"):
            with self.subTest(fault=fault), tempfile.TemporaryDirectory() as tmp:
                work = Path(tmp)
                assets = [dict(id=i, name=n, digest=str(i)) for i, n in enumerate([d.ZIP, d.ZIP+".sha256"])]
                for a in assets:
                    (work/a["name"]).write_bytes(a["name"].encode())
                digest = hashlib.sha256(d.ZIP.encode()).hexdigest()
                (work / (d.ZIP + ".sha256")).write_text(f"{digest}  {d.ZIP}\n")
                calls = []
                def api(path, *args):
                    calls.append((path, args))
                    if path == f"{d.API}/{d.QA}":
                        return dict(id=d.QA, draft=True, assets=[dict(id=d.ASSET, name=d.ZIP, digest="sha256:" + digest)])
                    if "/commits/" in path:
                        return {"sha": d.SOURCE}
                    if "/matching-refs/" in path:
                        return []
                    if path.startswith("https:"):
                        return {}
                    if "PATCH" in args:
                        return dict(draft=False, tag_name=d.TAG, html_url="fixture")
                    items = list(assets)
                    if fault == "extra":
                        items.append(dict(name="internal.zip"))
                    if fault == "swapped" and calls.count((d.API + "/42", ())) == 2:
                        items[0] = dict(items[0], id=9)
                    return dict(id=d.QA if fault == "qa" else 42, draft=True, tag_name=d.TAG,
                                target_commitish=d.SOURCE, prerelease=False, assets=items)
                def download(index, path):
                    path.write_bytes(b"wrong" if fault == "corrupt" else (work/assets[index]["name"]).read_bytes())
                def anonymous(cmd):
                    self.assertEqual(cmd[0], "curl")
                    return (work / cmd[-1].split("/")[-1]).read_bytes()
                with patch.object(d, "api", api), patch.object(d, "download", download), patch.object(
                        d, "SHA", digest), patch.object(d.subprocess, "check_output", anonymous):
                    if fault == "none":
                        d.publish(work)
                    else:
                        with self.assertRaises(ValueError):
                            d.publish(work)
                mutations = [(path, args) for path, args in calls if "PATCH" in args]
                self.assertEqual(len(mutations), int(fault == "none"))
                for path, args in mutations:
                    self.assertEqual(path, d.API + "/42")
                    self.assertIn("make_latest=false", args)

    def test_store_validation_cannot_upload(self):
        with tempfile.TemporaryDirectory() as tmp, patch.dict(os.environ, {
            "ASC_KEY_ID": "A"*10, "ASC_ISSUER_ID": "b"*36,
            "APP_STORE_CONNECT_API_KEY": base64.b64encode(b"test").decode()
        }), patch.object(d.subprocess, "run") as run, patch.object(Path, "glob", return_value=[Path(tmp)/"test.pkg"]):
            d.apple("store-validate")
            run.assert_called_once()
            self.assertIn("--validate-app", run.call_args.args[0])
            self.assertNotIn("--upload-app", run.call_args.args[0])
            self.assertFalse(Path(run.call_args.kwargs["env"]["API_PRIVATE_KEYS_DIR"]).exists())


if __name__ == "__main__":
    unittest.main()
