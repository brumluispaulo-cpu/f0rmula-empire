"""PROD-006: testes do pipeline de retratos (fixtures sintéticas; nenhum rosto é gerado).

python3 -B -m unittest discover -s tests -v   (a partir de artwork/prod_006_portraits/)
"""
import io
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "pipeline"))
import portrait_lib as pl  # noqa: E402

SPEC = pl.load_spec()


class T01Background(unittest.TestCase):
    def test_deterministic_and_matches_panel_corners(self):
        a = pl.make_background(256, SPEC)
        b = pl.make_background(256, SPEC)
        self.assertEqual(a.tobytes(), b.tobytes())
        corner = np.asarray(a)[:8, :8].reshape(-1, 3).mean(0)
        # cantos do painel ART-006 medidos em ~(10, 13, 17); tolerância de 8 níveis
        self.assertTrue(np.all(np.abs(corner - np.array([10, 13, 17])) < 8), corner)

    def test_center_brighter_than_corners(self):
        a = np.asarray(pl.make_background(256, SPEC), np.float64)
        self.assertGreater(a[70:90, 118:138].mean(), a[:16, :16].mean() + 10)

    def test_check_background_accepts_standard_and_rejects_other(self):
        bg = pl.make_background(512, SPEC)
        self.assertTrue(pl.check_background(bg, SPEC)[1])
        self.assertFalse(pl.check_background(Image.new("RGB", (512, 512), (90, 90, 90)), SPEC)[1])


class T02Recolor(unittest.TestCase):
    def setUp(self):
        h = w = 64
        grad = np.linspace(0.25, 0.75, w)  # sombreado do uniforme cinza (albedo 50%)
        self.rgb = np.repeat((np.tile(grad, (h, 1)) * 255)[..., None], 3, -1).astype(np.uint8)
        self.rgb[:, :8] = (200, 150, 120)  # "pele" fora do uniforme
        m = np.zeros((h, w, 3), np.uint8)
        m[:, 8:40, 0] = 255   # primary
        m[:, 40:56, 1] = 255  # secondary
        m[:, 56:, 2] = 255    # tertiary
        self.m = m
        self.cols = {"primary": "#123C8C", "secondary": "#F2C230", "tertiary": "#F2F2F2"}

    def test_outside_untouched(self):
        out = pl.recolor_uniform(self.rgb, self.m, self.cols)
        self.assertTrue(np.array_equal(out[:, :8], self.rgb[:, :8]))

    def test_mid_grey_gets_exact_slot_color(self):
        rgb = np.full((4, 4, 3), 128, np.uint8)  # luminância ≈ 0,502
        m = np.zeros((4, 4, 3), np.uint8)
        m[..., 0] = 255
        out = pl.recolor_uniform(rgb, m, self.cols)
        self.assertTrue(np.all(np.abs(out[0, 0].astype(int) - np.array([0x12, 0x3C, 0x8C])) <= 1), out[0, 0])

    def test_shading_preserved(self):
        out = pl.recolor_uniform(self.rgb, self.m, self.cols).astype(np.float64)
        lum = 0.2126 * out[..., 0] + 0.7152 * out[..., 1] + 0.0722 * out[..., 2]
        row = lum[0, 8:40]
        self.assertTrue(np.all(np.diff(row) >= -0.5), "o gradiente de sombreado deve continuar crescente")


class T03Derive(unittest.TestCase):
    def test_size_format_and_fidelity(self):
        rng = np.random.default_rng(1)
        base = np.asarray(pl.make_background(2048, SPEC), np.float64)
        base[600:1400, 700:1350] += rng.normal(0, 3, (800, 650, 1))
        master = Image.fromarray(np.clip(base, 0, 255).astype(np.uint8), "RGB")
        webp, small = pl.derive_android(master, SPEC)
        self.assertEqual(small.size, (512, 512))
        im = Image.open(io.BytesIO(webp))
        self.assertEqual(im.format, "WEBP")
        self.assertEqual(im.size, (512, 512))
        self.assertGreater(pl.psnr(np.asarray(im.convert("RGB")), np.asarray(small)), 38)

    def test_rejects_wrong_size(self):
        with self.assertRaises(ValueError):
            pl.derive_android(Image.new("RGB", (1024, 1024)), SPEC)


class T04Framing(unittest.TestCase):
    def test_panel_like_metrics_pass(self):
        # métricas típicas do painel ART-006 (calibração) passam
        m = pl.framing_metrics((674, 145, 700, 700), 2048, 2048)
        self.assertEqual(pl.check_framing(m, SPEC), [])

    def test_off_center_and_tiny_face_fail(self):
        m = pl.framing_metrics((100, 900, 300, 300), 2048, 2048)
        issues = pl.check_framing(m, SPEC)
        self.assertTrue(any("faceCx" in i for i in issues))
        self.assertTrue(any("faceH" in i for i in issues))
        self.assertTrue(any("eyeLineEst" in i for i in issues))


class T05Assignment(unittest.TestCase):
    def test_deterministic_and_no_repeat_in_context(self):
        cands = [f"face:{i:04d}" for i in range(1, 97)]
        a = pl.assign_identity("person:000123", cands, set())
        self.assertEqual(a, pl.assign_identity("person:000123", cands, set()))
        taken = set()
        for k in range(60):  # uma equipe grande: nenhuma identidade repetida
            c = pl.assign_identity(f"person:{k:06d}", cands, taken)
            self.assertNotIn(c, taken)
            taken.add(c)

    def test_trait_distance(self):
        w = {"a": 1, "b": 1}
        self.assertEqual(pl.trait_distance({"a": 1, "b": "x"}, {"a": 1, "b": "x"}, w), 0)
        self.assertEqual(pl.trait_distance({"a": 1, "b": "x"}, {"a": 4, "b": "y"}, w), 1)


class T06Planner(unittest.TestCase):
    def test_plan_is_deterministic_balanced_and_distinct(self):
        with tempfile.TemporaryDirectory() as td1, tempfile.TemporaryDirectory() as td2:
            for td in (td1, td2):
                subprocess.run([sys.executable, "-B", str(ROOT / "pipeline" / "p1_plan.py"), td, "--n", "40", "--seed", "7"],
                               check=True, capture_output=True)
            a = json.loads((Path(td1) / "_plan.json").read_text())
            b = json.loads((Path(td2) / "_plan.json").read_text())
            self.assertEqual(a, b)
            st = json.loads((Path(td1) / "plan_stats.json").read_text())
            self.assertEqual(st["presentation"]["feminina"], st["presentation"]["masculina"])
            self.assertLessEqual(max(st["skinToneBand"].values()) - min(st["skinToneBand"].values()), 1)
            self.assertGreaterEqual(st["minPairwiseTraitDistance"], SPEC["qc"]["traitDistanceMin"])
            self.assertEqual(len(a["pilot"]), 12)
            self.assertEqual(len({p["faceId"] for p in a["pilot"]}), 12)


class T07Compose(unittest.TestCase):
    def test_layers_compose_and_recolor(self):
        sys.path.insert(0, str(ROOT / "pipeline"))
        from p3_compose import compose
        s = 2048
        head = Image.new("RGBA", (s, s), (0, 0, 0, 0))
        head.paste((200, 160, 130, 255), (824, 300, 1224, 800))
        body = Image.new("RGBA", (s, s), (0, 0, 0, 0))
        body.paste((128, 128, 128, 255), (400, 1100, 1648, 2048))
        masks = Image.new("RGB", (s, s), (0, 0, 0))
        masks.paste((255, 0, 0), (400, 1100, 1648, 2048))
        out = compose(head, body, masks, {"primary": "#B3121F", "secondary": "#F2F2F2", "tertiary": "#14171B"}, SPEC)
        px = np.asarray(out)
        self.assertTrue(np.all(np.abs(px[1500, 1000].astype(int) - [0xB3, 0x12, 0x1F]) <= 2), px[1500, 1000])
        self.assertTrue(np.array_equal(px[500, 1000], [200, 160, 130]))
        self.assertTrue(pl.check_background(out, SPEC)[1])


if __name__ == "__main__":
    unittest.main()
