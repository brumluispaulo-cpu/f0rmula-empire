"""Auditoria do piloto A0 D41/D42 e comparação com a fase 8."""

from pathlib import Path
import sys
import pandas as pd
import analyze
import compare7
from verify import validate
from engineering import DATA
from simulate import cost

OUT = Path("fase10")
GP = ["seed", "year", "category", "id", "gp"]
CAR = GP + ["seat"]
SEEDS = (530001, 530002)


def check(folder):
    def read(name):
        return pd.concat(
            [pd.read_csv(folder / f"{name}A0-{s}.csv") for s in SEEDS],
            ignore_index=True,
        )

    compare7.DATA = folder
    pd.concat([compare7.audit(f"A0-{s}.csv") for s in SEEDS]).to_csv(
        OUT / "transportadoras.csv", index=False
    )
    a = read("")
    f = read("faltas-")
    l = read("logistica-").set_index(GP)
    t = read("trocas-")
    act = read("acoes-")
    assert not f.duplicated(CAR).any()
    assert (
        t.anterior.eq(0).all() and t.condicao.between(0, 100, inclusive="right").all()
    )
    assert t.origem.eq("estoque").eq(t.sessao.eq("TL1")).all()
    assert not t.duplicated(CAR + ["sessao", "componente"]).any()
    cargo = t[t.origem.eq("transportada")].groupby(GP).size()
    rem = act[act.kind == "sobras"].set_index(GP)
    assert rem.index.is_unique and len(rem) == len(l) == 201600
    unused = rem.status.str.count(r"\|").add(1).fillna(0)
    assert (unused + cargo.reindex(unused.index, fill_value=0)).eq(l.levadas).all()
    print("sobras", unused.groupby(["seed", "category"]).sum())
    saved = act[act.kind == "evitada"]
    assert not saved.duplicated(CAR).any()
    assert saved.set_index(CAR).index.intersection(f.set_index(CAR).index).empty
    assert saved.status.ne("emergencia").sum() == t.evitada.sum()
    orders = act[~act.kind.isin(["sobras", "evitada"])].copy()
    orders["usd"] = orders.price / (100 * 1.03 ** (orders.year - 1))
    orders["fracao"] = orders.price / orders.value
    ok = orders[orders.status == "ok"]
    assert (ok.price < ok.value).all() and ok.price.gt(0).all()
    em = ok[ok.kind == "emergencia"]
    assert not em.duplicated(GP).any() and em.session.isin(["TL2", "Q", "GP"]).all()
    assert not em.component.isin(["motor", "cambio", "ers"]).any()
    for (cat, y, c), g in em.groupby(["category", "year", "component"]):
        i = "BSG".index(cat)
        mat = DATA[c][5] + i * (2 if c in ("motor", "chassi") else 1)
        assert g.price.eq(
            2 * cost(DATA[c][2] * 1500 * (1, 3, 8)[i] + mat * 15000, int(y))
        ).all()
    assert (
        saved[saved.status == "emergencia"]
        .set_index(CAR)
        .index.isin(em.set_index(CAR).index)
        .all()
    )
    assert ok[ok.kind == "normal"].days.ge(7).all()
    assert ok[ok.kind == "expresso"].days.between(4, 6).all()
    k = ["seed", "category"]
    orders.groupby(k + ["kind", "status"]).agg(
        n=("gp", "size"),
        usd_cotados=("usd", "sum"),
        preco_sobre_valor=("fracao", "median"),
    ).to_csv(OUT / "pedidos.csv")
    saved.groupby(k + ["status"]).size().rename("evitadas").to_csv(OUT / "evitadas.csv")
    unused.groupby(k).sum().rename("sobras").to_csv(OUT / "sobras.csv")
    print(
        "Bronze",
        orders.query('category=="B"')
        .groupby(["kind", "status"])
        .agg(n=("gp", "size"), usd=("usd", "sum"), fracao=("fracao", "median"))
        .to_string(),
    )
    print(saved.groupby(k + ["status"]).size().to_string())
    history = []
    for seed, x in a.groupby("seed"):
        validate(x)
        miss = f[f.seed == seed]
        assert len(miss) == 48 * len(x) - x.starts.sum()
        assert (miss.groupby(GP).size() == 2).sum() == 24 * len(x) - x.gps.sum()
        for ver, folder2, ext in [
            ("0432e1e=f28f0dd", Path("fase8/dados"), ".gz"),
            ("D41+D42", folder, ""),
        ]:

            def raw(prefix):
                return pd.read_csv(
                    folder2 / f"{prefix}A0-{seed}.csv{ext}", low_memory=False
                ).fillna(0)

            accounts = raw("contas-")
            fail = raw("faltas-")
            swaps = raw("trocas-")
            annual = accounts.groupby("year").crisis.mean().loc[5:]
            for cat, g in accounts.groupby("category"):
                fails = fail[fail.category == cat]
                real = 100 * 1.03 ** (g.year - 1)
                pieces = (
                    g[["D_externa", "D_fabricacao", "D_materiais", "D_reparos"]].sum(
                        axis=1
                    )
                    / real
                )
                history.append(
                    dict(
                        base=ver,
                        seed=seed,
                        category=cat,
                        gps=g.gps.median(),
                        ge22=g.gps.ge(22).sum(),
                        largadas=g.starts.sum(),
                        ausencias=len(fails),
                        crises=g.crisis.sum(),
                        anos=g.groupby("year").crisis.sum().gt(0).sum(),
                        acima10=annual.gt(0.1).sum(),
                        pecas_usd=pieces.mean(),
                        logistica_usd=(g.D_logistica / real).mean(),
                        evitadas=swaps[swaps.category == cat].evitada.sum()
                        if ext
                        else len(saved[(saved.seed == seed) & (saved.category == cat)]),
                        **fails.cause.value_counts().to_dict(),
                    )
                )
    h = pd.DataFrame(history).fillna(0)
    print(h[h.category == "B"].to_string(index=False))
    h.to_csv(OUT / "comparacao.csv", index=False)
    analyze.OUT = OUT
    analyze.health(a, analyze.championships(a))
    print("OK", len(a), "equipes-ano", len(l), "equipes-GP")


if __name__ == "__main__":
    check(Path(sys.argv[1]))
