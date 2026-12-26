"""Testes negativos para a fronteira do verificador de evidências."""
import hashlib
import json
from pathlib import Path
import tempfile
import unittest

from analyze import FILES, read, validate_event, verify_manifest


class EvidenceTests(unittest.TestCase):
    def test_rejects_altered_event(self):
        event = dict(world="1", month="1", day="1", team="1-01", profile="0",
                     action="patrocinio", status="aceita", reason="contrato", cents_or_indicator="10")
        observed = {(1, 1, "1-01"): (0, False, 0, 0)}
        self.assertEqual(validate_event(event, observed)[4], "patrocinio")
        for change in ({"month": "13"}, {"day": "32"}, {"day": "2"}, {"profile": "7"},
                       {"team": "1-99"}, {"action": "inventada"}, {"status": "inventado"}):
            with self.subTest(change=change), self.assertRaises(SystemExit):
                validate_event(event | change, observed)

    def test_rejects_truncated_csv_with_or_without_updated_digest(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            hashes = {}
            for name in FILES:
                content = b"world,month\n1,1\n"
                (root / f"{name}.csv").write_bytes(content)
                hashes[name] = hashlib.sha256(content).hexdigest()
            marker = root / "complete.json"
            marker.write_text(json.dumps(dict(schema=2, sha256=hashes)), encoding="utf-8")
            verify_manifest(root)
            truncated = b"world,month\n1\n"
            (root / "decisions.csv").write_bytes(truncated)
            with self.assertRaises(SystemExit):
                verify_manifest(root)
            hashes["decisions"] = hashlib.sha256(truncated).hexdigest()
            marker.write_text(json.dumps(dict(schema=2, sha256=hashes)), encoding="utf-8")
            verify_manifest(root)
            with self.assertRaises(SystemExit):
                list(read(root, "decisions"))
            marker.unlink()
            with self.assertRaises(SystemExit):
                verify_manifest(root)


if __name__ == "__main__":
    unittest.main(verbosity=2)
