import datetime as dt
import hashlib
import unittest

from package_store import validate, TEAM, BUNDLE


class StoreTests(unittest.TestCase):
    def setUp(self):
        self.profile = {
            "Entitlements": {"com.apple.application-identifier": TEAM + "." + BUNDLE,
                             "com.apple.developer.team-identifier": TEAM},
            "Platform": ["OSX"], "TeamIdentifier": [TEAM],
            "ExpirationDate": dt.datetime.max, "DeveloperCertificates": [b"fixture"]
        }
        self.app = hashlib.sha1(b"fixture").hexdigest().upper()
        self.installer = "B" * 40
        self.identities = (f'1) {self.app} "Apple Distribution: Test ({TEAM})"\n'
                           f'2) {self.installer} "3rd Party Mac Developer Installer: Test ({TEAM})"')

    def test_valid(self):
        self.assertEqual(validate(self.profile, self.identities), (self.app, self.installer))

    def test_profile(self):
        for patch in [{"Platform": ["iOS"]}, {"TeamIdentifier": ["wrong"]},
                      {"DeveloperCertificates": [b"other"]}, {"ExpirationDate": dt.datetime.min},
                      {"ProvisionedDevices": ["test"]}, {"ProvisionsAllDevices": True}]:
            with self.subTest(field=list(patch)), self.assertRaises(ValueError):
                validate(dict(self.profile, **patch), self.identities)

    def test_rights(self):
        for patch in [{"com.apple.application-identifier": TEAM + ".sibling"},
                      {"com.apple.developer.team-identifier": "other"},
                      {"com.apple.security.get-task-allow": True}]:
            rights = dict(self.profile["Entitlements"], **patch)
            with self.subTest(field=list(patch)), self.assertRaises(ValueError):
                validate(dict(self.profile, Entitlements=rights), self.identities)

    def test_wrong_signer(self):
        for identities in [self.identities.splitlines()[0],
                           self.identities.replace("Apple Distribution", "Developer ID Application"),
                           self.identities.replace(TEAM, "OTHER")]:
            with self.assertRaises(ValueError):
                validate(self.profile, identities)


if __name__ == "__main__":
    unittest.main()
