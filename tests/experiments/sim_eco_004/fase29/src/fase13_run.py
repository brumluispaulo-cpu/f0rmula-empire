"""Lotes unitários A0, V2. A semente identifica o lote, nunca a ordem de execução."""

import csv, hashlib, sys, time, resource
from concurrent.futures import ProcessPoolExecutor, as_completed
from pathlib import Path
from bisect import bisect_left
import pandas as pd
import zstandard as z
import med01, sourcing
from pilot6 import Audit, world
from verify import validate
from financial import project
from race import DAYS

ROOT = Path("fase13")
BASE = ROOT / "lotes"
REPLAY = Path("/tmp/c3-replay")


class Observer(Audit):
    def __init__(self, stream):
        self.stream = stream
        super().__init__(self)
        med01.writer = self
        sourcing.observe_order = self.order
        self.emit(
            "ano",
            "id",
            "div",
            "gp",
            "dia",
            "carro",
            "componente",
            "etapa",
            "origem",
            "centavos",
            "motivo",
            "adaptada",
        )

    def emit(self, *fields):
        self.stream.write((",".join(map(str, fields)) + "\n").encode())

    def order(self, t, *args):
        self.team = t
        med01.observe(t, *args)

    def writerow(self, r):
        if r[0] == "seed":
            return
        t = self.team
        if len(r) == 18:
            reason = "abertura_D09" if r[-1] == "sem_projeto" else r[-1]
            if reason != "-":
                t.audit["motivo_" + reason] += 1
            self.emit(
                t.year,
                t.id,
                t.c,
                r[4],
                r[10],
                r[5],
                r[6],
                r[7],
                r[8],
                r[9],
                reason,
                int(t.design.get(r[6]) == "adaptado" and r[8] == "fabrica"),
            )
        else:
            cause = r[7]
            if cause == "sessao":
                cause += "_quebra" if t.cars[r[6] - 1].mech_failed else "_desgaste"
            t.audit["falta_" + cause] += 1

    def test(self, t, day, c, kind, scope, owner, price):
        self.emit(
            t.year,
            t.id,
            t.c,
            bisect_left(DAYS, day) + 1,
            day,
            0,
            c,
            "teste",
            kind,
            price,
            scope + "_" + owner,
            0,
        )

    def after(self, t, gp):
        self.team = t
        super().after(t, gp)
        t.express_log.clear()

    def annual(self, t, market):
        assert len(t.versions) == len(t.catalog["componentes"])
        for c, v in t.versions.items():
            if v:
                for k, a in t.catalog["componentes"][c].items():
                    f = a["faixas"][t.c]
                    assert f["min"] <= v[k] <= f["max"], (
                        t.seed,
                        t.year,
                        t.id,
                        c,
                        k,
                        v[k],
                        f,
                    )
                for k in ("confiabilidade", "durabilidade", "complexidade"):
                    assert 0 <= v[k] <= 100
        assert (
            sum(v for k, v in t.audit.items() if k.startswith("falta_"))
            == 48 - t.starts
        )
        super().annual(t, market)
        row = self.rows[-1]
        row.update({"nivel_" + k: v for k, v in t.f.items()})
        row["conhecimento"] = sum(x[0] for x in t.knowledge.values()) / len(t.knowledge)
        for i, g in enumerate(t.staff):
            row[f"quadro_{i}"] = len(g)
            row[f"potencial_{i}"] = sum(p.potential for p in g)


def manifest(folder):
    return "".join(
        hashlib.sha256(p.read_bytes()).hexdigest() + "  " + p.name + "\n"
        for p in sorted(folder.glob("*.zst"))
    )


def run(task):
    base, seed = task
    dest = base / str(seed)
    if dest.exists():
        assert manifest(dest) == (dest / "SHA256SUMS").read_text()
        validate(pd.read_csv(dest / "anual.csv.zst"))
        return
    start = time.monotonic(), time.process_time()
    tmp = base / ("tmp" + str(seed))
    tmp.mkdir(parents=True, exist_ok=True)
    with (
        (tmp / "eventos.csv.zst").open("wb") as f,
        z.ZstdCompressor(level=4).stream_writer(f) as out,
    ):
        obs = Observer(out)
        rows = list(world(seed, 0, 100, obs, "V2", "C3"))
    df = pd.DataFrame(obs.rows).fillna(0)
    assert len(rows) == len(df)
    df.to_csv(
        tmp / "anual.csv.zst", index=False, compression={"method": "zstd", "level": 6}
    )
    validate(pd.read_csv(tmp / "anual.csv.zst"))
    (tmp / "SHA256SUMS").write_text(manifest(tmp))
    rec = (
        ROOT
        / "telemetria"
        / ("original" if base == BASE else "repeticao")
        / f"{seed}.txt"
    )
    rec.parent.mkdir(parents=True, exist_ok=True)
    rec.write_text(
        "%.2f %.2f %d\n"
        % (
            time.monotonic() - start[0],
            time.process_time() - start[1],
            resource.getrusage(resource.RUSAGE_SELF).ru_maxrss,
        )
    )
    tmp.rename(dest)
    print(seed, base, rec.read_text(), flush=True)


def export(base):
    with (base / "registros_financeiros.csv").open("w") as out:
        w = None
        for seed in (530001, 530002):
            df = pd.read_csv(base / str(seed) / "anual.csv.zst", dtype=str)
            for row in df.to_dict("records"):
                data = project(row)
                if w is None:
                    w = csv.DictWriter(out, data, lineterminator="\n")
                    w.writeheader()
                w.writerow(data)


if __name__ == "__main__":
    assert __debug__
    pilot = sys.argv[1] == "piloto"
    if not pilot:
        assert sys.argv[1] == "integral" and (ROOT / "PORTAO").read_text().startswith(
            "PASSOU"
        )
    with ProcessPoolExecutor(2) as pool:
        for base in [BASE, REPLAY] if pilot else [BASE]:
            for seed in range(530001, 530003 if pilot else 530097, 2):
                tasks = {pool.submit(run, (base, i)): i for i in (seed, seed + 1)}
                for task in as_completed(tasks):
                    task.result()
                    nums = sorted(
                        p.name
                        for p in base.glob("[0-9]*")
                        if (p / "SHA256SUMS").exists()
                    )
                    status = "Em verificação" if pilot else "Aprovado"
                    progress = ROOT / "PROGRESSO.tmp"
                    progress.write_text(
                        f"# SIM-ECO-004 · C3 A0 V2\n\nFEM-CDX · 530001–530096. ChatGPT · 530097–530128 (32 mundos em 16 pares, Python 3.13.5, base 324dcb5). Recepção pendente do ZIP GPT-INT-A0. Após recebimento, validar todos e reproduzir somente as pontas 530097 e 530128.\n\nPortão · {status}. Série {base}. Último lote conferido {tasks[task]}.\n\n{len(nums)} mundos salvos, {len(nums) * 4200} registros.\n\n{', '.join(nums)}\n\nRetomar com `python -B fase13_run.py {sys.argv[1]}`.\n"
                    )
                    progress.replace(ROOT / "PROGRESSO.md")
            if pilot:
                export(base)
    if pilot:
        for seed in ("530001", "530002"):
            for p in (BASE / seed).glob("*.zst"):
                assert p.read_bytes() == (REPLAY / seed / p.name).read_bytes()
        assert (BASE / "registros_financeiros.csv").read_bytes() == (
            REPLAY / "registros_financeiros.csv"
        ).read_bytes()
        print("C3 determinismo OK")
