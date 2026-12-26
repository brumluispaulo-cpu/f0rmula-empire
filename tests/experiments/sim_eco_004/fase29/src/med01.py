"""Observação de pedidos em C1 e C2 e conferência com o piloto sem observador."""

import csv
import gzip
import sys
from pathlib import Path

import sourcing as src
from pilot_d40 import main
from prevention import costs, funds
from race import DAYS

ROOT = Path("fase12")
HEADER = [
    "seed",
    "ano",
    "equipe",
    "divisao",
    "gp",
    "carro",
    "tipo",
    "etapa",
    "origem",
    "custo_centavos",
    "dia",
    "dias_ate_gp",
    "dias_ate_zero",
    "prazo_fabrica",
    "projeto",
    "livres",
    "motivo",
    "detalhe",
]
writer = None
handle = None


def reason(kind, valid, days, duration, free, space, within, materials, cheapest):
    if kind not in ("normal", "expresso", "emergencia"):
        return "-", "-"
    if kind == "emergencia":
        return "g", "D42_circuito"
    if not valid:
        return "g", "sem_projeto"
    if duration > days:
        return "a", "prazo"
    if free <= 0:
        return "b", "capacidade"
    if space <= 0:
        return "d", "vagas"
    if not materials:
        return "e", "materiais"
    if not within:
        return "c", "caixa_trava_ou_teto"
    if cheapest:
        return "f", "custo_efetivo"
    return "g", "desempate_desembolso"


def observe(
    t, seat, c, day, target, stage, kind, price, assembly, minimum=None, value=None
):
    global writer, handle
    if writer is None:
        # Um processo por semente. Escrita sem buffers pendentes ao finalizar.
        handle = (ROOT / t.market_arm / f"med01-{t.seed}.csv").open("w", buffering=1)
        writer = csv.writer(handle, lineterminator="\n")
        writer.writerow(HEADER)
    gp = DAYS.index(target)
    left = target - day
    next_zero = DAYS[gp + 1] - day if stage == "prevencao" and gp < 23 else ""
    level = t.f["fabrica"]
    free = (__import__("model").slots(level)) - sum(
        x > day for x in t.factory
    )
    fab, units, base = costs(t, c)
    duration = (
        base * (1, 1.1, 1.2)[t.i] * (1 - 0.004 * (t.skill[2]["velocidade"] - 50))
        + assembly
    )
    valid = bool(t.versions[c])
    within = materials = cheapest = True
    if kind in ("normal", "expresso") and valid and duration <= left and free > 0:
        mat = max(0, units - t.materials) * 15000
        budget = t.available() if minimum is None else min(value - 1, funds(t, minimum))
        materials = mat == 0 or t.cost(mat) <= budget
        within = t.cost(fab + mat) <= budget
        cheapest = (
            price * t.versions[c]["confiabilidade"] * (.5+t.versions[c]["durabilidade"]/100) <= t.cost(fab + units * 15000) * 50
        )
    code, detail = reason(
        kind,
        valid,
        left,
        duration,
        free,
        src.capacity(t) - src.occupied(t),
        within,
        materials,
        cheapest,
    )
    writer.writerow(
        [
            t.seed,
            t.year,
            t.id,
            t.c,
            gp + 1,
            seat + 1,
            c,
            stage,
            kind,
            price,
            day,
            left,
            next_zero,
            round(duration, 6),
            int(valid),
            free,
            code,
            detail,
        ]
    )


if __name__ == "__main__":
    from multiprocessing import set_start_method

    set_start_method("fork")
    arm = sys.argv[1]
    assert arm in ("C1", "C2")
    folder = Path(sys.argv[2])
    src.observe_order = observe
    main(folder, "V2", arm)
    files = sorted(folder.glob("*.csv"))
    assert len(files) == 13
    for f in files:
        assert f.read_bytes() == gzip.decompress(
            (ROOT / arm / "dados" / (f.name + ".gz")).read_bytes()
        ), f
    print(arm, "MED-01", len(files), "CSVs inalterados")
    for seed in [530001, 530002]:
        source = ROOT / arm / f"med01-{seed}.csv"
        out = source.with_suffix(".csv.gz")
        out.write_bytes(gzip.compress(source.read_bytes(), compresslevel=6, mtime=0))
        assert gzip.decompress(out.read_bytes()) == source.read_bytes()
