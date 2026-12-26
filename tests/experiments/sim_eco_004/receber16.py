"""Receber o ZIP GPT-INT-A0. Nenhuma simulação antes de validar os 32 lotes."""

from pathlib import Path, PurePosixPath
from zipfile import ZipFile
import sys
import hashlib
import shutil
from concurrent.futures import ProcessPoolExecutor

from fase13_run import ROOT, BASE, run, manifest
from relatorio14 import read

EXTERNAL = range(530097, 530129)
ENDS = (530097, 530128)
AUDIT = ROOT / "auditoria_externa"


def import_zip(path):
    assert __debug__ and (ROOT / "PORTAO").read_text().startswith("PASSOU")
    with ZipFile(path) as z:
        for seed in EXTERNAL:
            dest = BASE / str(seed)
            tmp = BASE / f"recebendo-{seed}"
            tmp.mkdir(exist_ok=True)
            for name in ("SHA256SUMS", "anual.csv.zst", "eventos.csv.zst"):
                match = [
                    p
                    for p in z.infolist()
                    if PurePosixPath(p.filename).parts[-2:] == (str(seed), name)
                ]
                assert len(match) == 1 and match[0].file_size < 100_000_000, (
                    seed,
                    name,
                    match,
                )
                with z.open(match[0]) as src, (tmp / name).open("wb") as dst:
                    shutil.copyfileobj(src, dst)
            assert manifest(tmp) == (tmp / "SHA256SUMS").read_text(), seed
            if dest.exists():
                assert manifest(dest) == manifest(tmp), seed
                for f in tmp.iterdir():
                    if f.name in ("SHA256SUMS", "anual.csv.zst", "eventos.csv.zst"):
                        f.unlink()
                tmp.rmdir()
            else:
                tmp.rename(dest)
            read(seed)
            print(
                seed,
                "ChatGPT · SHA-256, 4200 registros e verificações internas OK",
                flush=True,
            )
            (ROOT / "PROGRESSO.md").write_text(
                f"# C3 A0 V2 · divisão da série\n\nFEM-CDX 530001–530096. ChatGPT 530097–530128, recebidos e conferidos até {seed}. Comparação das extremidades pendente.\n"
            )
    with ProcessPoolExecutor(2) as pool:
        list(pool.map(run, [(AUDIT, i) for i in ENDS]))
    for seed in ENDS:
        for name in ("anual.csv.zst", "eventos.csv.zst", "SHA256SUMS"):
            x = (BASE / str(seed) / name).read_bytes()
            y = (AUDIT / str(seed) / name).read_bytes()
            print(
                seed,
                name,
                hashlib.sha256(x).hexdigest(),
                hashlib.sha256(y).hexdigest(),
                flush=True,
            )
            assert x == y, (seed, name)
    (ROOT / "PROGRESSO.md").write_text(
        "# C3 A0 V2 · 128 mundos verificados\n\nFEM-CDX 530001–530096. ChatGPT 530097–530128. Reprodução das duas pontas idêntica byte a byte.\n"
    )


if __name__ == "__main__":
    import_zip(Path(sys.argv[1]))
