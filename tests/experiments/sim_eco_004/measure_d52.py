"""Apenas leitura dos pilotos V2. C0 sempre vem da fase 11."""

import gzip
import hashlib
import sys
from pathlib import Path

import pandas as pd

import analyze
from verify import validate

BASE = Path("fase12")
ORIGINS = ("fabrica", "normal", "expresso", "usada", "emergencia")
SEEDS = (530001, 530002)
STATS = [
    "unidades",
    "gasto",
    "prazo",
    "instalacoes",
    "condicao",
    "conf",
    "falhas",
    "trocas",
    "evitadas",
    "kit",
    "kit_custo",
]


def audit(arm, path):
    assert arm in ("C1", "C2")
    out = BASE / arm
    dest = out / "dados"
    dest.mkdir(parents=True, exist_ok=True)
    files = sorted(path.glob("*.csv"))
    assert len(files) == 13
    with (out / "brutos.sha256").open("w") as log:
        for p in files:
            data = p.read_bytes()
            print(hashlib.sha256(data).hexdigest(), p.name, sep="  ", file=log)
            target = dest / (p.name + ".gz")
            target.write_bytes(gzip.compress(data, compresslevel=6, mtime=0))
            assert gzip.decompress(target.read_bytes()) == data
    frames = []
    for seed in SEEDS:

        def read(prefix, seed=seed):
            return pd.read_csv(path / f"{prefix}A0-{seed}.csv", low_memory=False)

        a = read("")
        validate(a)
        assert a.seed.eq(seed).all() and a.arm.eq("A0").all()
        frames.append(a)
        f = read("faltas-")
        key = ["year", "id", "gp"]
        assert len(f) == 48 * len(a) - a.starts.sum()
        assert (f.groupby(key).size() == 2).sum() == 24 * len(a) - a.gps.sum()
        l = read("logistica-")
        assert len(l) == 100800 and not l.duplicated(key).any()
        assert l.extras.eq(l.levadas + l.terra).all()
        e = read("acoes-")
        em = e[(e.kind == "emergencia") & (e.status == "ok")]
        assert not em.duplicated(key).any()
        assert not em.component.isin(["motor", "ers", "cambio"]).any()
        assert len(em) == read("contas-").emergencia_unidades.sum()
        print(arm, seed, "conservação, teto, largadas, logística e D42 OK", len(a))
    analyze.OUT = out
    data = pd.concat(frames, ignore_index=True)
    analyze.health(data, analyze.championships(data))


def load(arm):
    path = BASE / arm / "dados"
    df = (
        pd.concat(
            [
                pd.read_csv(path / f"contas-A0-{s}.csv.gz", low_memory=False)
                for s in SEEDS
            ],
            ignore_index=True,
        )
        .fillna(0)
        .copy()
    )
    if arm == "C1":
        for key in ("ofertadas", "compradas"):
            if key not in df:
                df[key] = 0
    assert df.vagas_amostras.eq(24).all()
    assert df.vagas_fracao.between(0, 24).all()
    assert df.ofertadas.eq(96 * (arm == "C2")).all()
    assert df.ofertadas.eq(df.compradas + df.expiradas).all()
    assert df.compradas.eq(df.get("usada_unidades", 0)).all()
    df["braco"] = arm
    df["janela"] = pd.cut(df.year, [0, 5, 20, 100], labels=["01–05", "06–20", "21–100"])
    return df


def reports(df):
    pieces = []
    for kind in ORIGINS:
        x = df[["braco", "seed", "category", "year", "janela"]].copy()
        x["origem"] = kind
        for k in STATS:
            x[k] = df[kind + "_" + k].fillna(0) if kind + "_" + k in df else 0
        x["reposicoes"] = x.unidades - x.kit
        assert x.reposicoes.ge(0).all()
        x["usd_ano1"] = x.gasto / (100 * 1.03 ** (x.year - 1))
        x["reposicao_usd_ano1"] = (x.gasto - x.kit_custo) / (100 * 1.03 ** (x.year - 1))
        pieces.append(x)
    p = pd.concat(pieces, ignore_index=True)
    for label, extra in [
        ("anual", ["year"]),
        ("janelas", ["janela"]),
        ("divisoes", []),
        ("sementes", ["seed", "year"]),
    ]:
        keys = ["braco", "category"] + extra
        q = (
            p.groupby(keys + ["origem"], observed=True)[
                STATS + ["reposicoes", "usd_ano1", "reposicao_usd_ano1"]
            ]
            .sum()
            .reset_index()
        )
        for name, den in [
            ("conf", "instalacoes"),
            ("condicao", "instalacoes"),
            ("prazo", "unidades"),
        ]:
            q[name + "_media"] = q.pop(name) / q[den].replace(0, float("nan"))
        for name in ["reposicoes", "unidades", "usd_ano1"]:
            q["pct_" + name] = (
                100
                * q[name]
                / q.groupby(keys, observed=True)[name]
                .transform("sum")
                .replace(0, float("nan"))
            )
        q["dominancia"] = (q.origem == "usada") & (q.pct_reposicoes > 80)
        q = q.rename(
            columns={"gasto": "centavos_nominais", "kit_custo": "kit_centavos"}
        )
        q.to_csv(BASE / f"origens_{label}.csv", index=False, float_format="%.6f")
        w = df.groupby(keys, observed=True).agg(
            ofertadas=("ofertadas", "sum"),
            compradas=("compradas", "sum"),
            expiradas=("expiradas", "sum"),
            ocupacao=("vagas_ocupadas", "sum"),
            fracao=("vagas_fracao", "sum"),
            maximo=("vagas_max", "max"),
            amostras=("vagas_amostras", "sum"),
        )
        w["vagas_medias"] = w.pop("ocupacao") / w.amostras
        w["pct_ocupado"] = 100 * w.pop("fracao") / w.amostras
        w.to_csv(BASE / f"mercado_{label}.csv", float_format="%.6f")
        used = q[(q.origem == "usada") & (q.braco == "C2")]
        print(
            label, "dominância", q.dominancia.sum(), "máximo", used.pct_reposicoes.max()
        )
        if label == "divisoes":
            print(q.to_string(index=False), w.to_string())


def reference():
    old = Path("fase11/V2/dados")
    new = BASE / "C1/dados"
    for seed in SEEDS:
        name = f"contas-A0-{seed}.csv.gz"
        a = pd.read_csv(old / name, low_memory=False)
        b = pd.read_csv(new / name, low_memory=False)
        pd.testing.assert_frame_equal(a, b[a.columns], check_exact=True)
        print("C0=C1", seed, len(a), "linhas", len(a.columns), "campos históricos")
    for path in old.glob("*.csv.gz"):
        if not path.name.startswith("contas-"):
            assert gzip.decompress(path.read_bytes()) == gzip.decompress(
                (new / path.name).read_bytes()
            ), path
    print("11 CSVs originais idênticos após descompressão")


def compare():
    reference()
    reports(pd.concat([load(a) for a in ("C1", "C2")], ignore_index=True))
    for name in ("saude", "metas", "idade"):
        data = []
        for arm, path in [
            ("C0", Path("fase11/V2")),
            ("C1", BASE / "C1"),
            ("C2", BASE / "C2"),
        ]:
            table = pd.read_csv(path / f"{name}.csv")
            table.insert(0, "braco", arm)
            data.append(table)
        pd.concat(data, ignore_index=True).to_csv(BASE / f"d26_{name}.csv", index=False)
        if name == "saude":
            delta = []
            for a, b in [(1, 0), (2, 1)]:

                def numeric(i, data=data):
                    return (
                        data[i]
                        .set_index("seed")
                        .drop(columns=["arm", "braco", "age_B", "age_S", "age_G"])
                    )

                delta.append((numeric(a) - numeric(b)).assign(delta=f"C{a}-C{b}"))
            pd.concat(delta).to_csv(BASE / "d26_deltas.csv")


if __name__ == "__main__":
    if len(sys.argv) == 3:
        audit(sys.argv[1], Path(sys.argv[2]))
    else:
        compare()
