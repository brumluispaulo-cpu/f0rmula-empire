"""Correspondência de chaves e limites de cobertura, sem intervenção."""

from collections import Counter
import pandas as pd
from report_sessions import load
from session_a0 import SEEDS, OUT, m

KEY = ["seed", "year", "id", "gp", "seat"]
GP = KEY[:-1]
ANNUAL = KEY[:3]


def pair(folder, prefix):
    return pd.concat(
        [
            pd.read_csv(f"{folder}/dados/{prefix}A0-{seed}.csv.gz", low_memory=False)
            for seed in SEEDS
        ],
        ignore_index=True,
    )


def history():
    baseline = pd.read_csv("diag/depois/faltas.csv.gz")
    previous = pd.read_csv("diag/depois/contas.csv.gz", low_memory=False)
    versions = [("302114e", baseline, previous)] + [
        (v, pair(d, "faltas-"), pair(d, "contas-"))
        for d, v in [("fase6", "45ccb7a"), ("fase7", "6880044")]
    ]
    stats = []
    cross = []
    for i, (version, f, a) in enumerate(versions):
        b = a.query("category=='B'")
        sessions = f.query("category=='B' and cause=='sessao'")
        stats.append(
            dict(
                base=version,
                entradas=b.starts.sum() + len(sessions),
                largadas=b.starts.sum(),
                sessao=len(sessions),
                logistica=(f.query("category=='B'").cause == "caixa_logistica").sum(),
                km=b.km.sum(),
                reparos14k=b.filter(regex="^reparo_").sum().sum() * 14000 / b.km.sum(),
                trocas14k=b.filter(regex="^troca_").sum().sum() * 14000 / b.km.sum(),
            )
        )
        for old, prior, teams in versions[:i]:
            obs = (
                sessions[KEY]
                .merge(teams[ANNUAL + ["category"]], on=ANNUAL, validate="m:1")
                .merge(prior[KEY + ["cause"]], how="left", on=KEY, validate="1:1")
            )
            obs["cause"] = obs.cause.fillna("largou")
            obs["origem"] = obs.cause.where(obs.category == "B", "outra_divisao")
            print(old, version, obs.origem.value_counts().to_dict())
            cross.append(
                obs.groupby(["seed", "category", "cause"])
                .size()
                .rename("n")
                .reset_index()
                .assign(antes=old, depois=version)
            )
    pd.concat(cross).to_csv(OUT / "transicoes.csv", index=False)
    print(pd.DataFrame(stats).to_string(index=False))


def inventory():
    f = load("eventos", "csv.gz")
    log = pair("fase7", "logistica-")
    x = f.merge(
        log[GP + ["empresa", "extras", "levadas", "terra"]], on=GP, validate="m:1"
    )
    assert len(x) == len(f) and x.empresa.notna().all() and x.extras.eq(x.estoque).all()
    x["vagas"] = [
        m.logistics_capacity(e, c)["extras"] - n
        for e, c, n in zip(x.empresa, x.category, x.levadas)
    ]
    assert x.vagas.ge(0).all()
    x["principal"] = x.extras_mesmo_tipo.gt(0)

    # Mesmo sem manifesto, se há mais unidades do tipo que vagas perdidas,
    # alguma necessariamente viajou.
    def ensured(row):
        if not row.todas:
            return False
        stock = {
            k: int(v)
            for k, v in (part.split("=") for part in row.estoque_por_tipo.split("|"))
        }
        return all(stock[k] > row.terra for k in row.zeradas.split("|"))

    x["embarcadas"] = [ensured(r) for r in x.itertuples()]
    x["estoque_positivo"] = x.estoque.gt(0)
    x["livre"] = x.vagas.gt(0)
    x["cobre305"] = x.autonomia_min_km.gt(305)
    x.groupby(
        [
            "category",
            "seed",
            "periodo",
            "causa",
            "empresa",
            "estoque_positivo",
            "livre",
        ],
        observed=True,
    ).agg(
        n=("seat", "size"),
        alguma=("alguma", "sum"),
        principal=("principal", "sum"),
        todas=("todas", "sum"),
        embarcadas=("embarcadas", "sum"),
        cobre305=("cobre305", "sum"),
    ).to_csv(OUT / "estoque.csv")
    b = x.query("category=='B'")
    print(pd.crosstab(b.estoque_positivo, b.livre, margins=True))
    print(
        b.groupby(["causa"]).agg(
            n=("id", "size"),
            alguma=("alguma", "sum"),
            principal=("principal", "sum"),
            todas=("todas", "sum"),
            embarcadas=("embarcadas", "sum"),
            cobre305=("cobre305", "sum"),
        )
    )
    print(pd.crosstab(b.todas, b.livre))
    print(b[["principal", "alguma", "todas", "embarcadas", "cobre305"]].sum())
    print("completo e tudo embarcado", sum((b.todas == 1) & (b.terra == 0)))
    print("GP distintos", len(b.drop_duplicates(GP)))
    b[
        KEY
        + [
            "sessao",
            "empresa",
            "estoque",
            "levadas",
            "terra",
            "vagas",
            "principal",
            "alguma",
            "todas",
            "embarcadas",
            "cobre305",
        ]
    ].to_csv(OUT / "cobertura.csv", index=False)
    print(
        "equipes-GP",
        pd.crosstab(
            b.drop_duplicates(GP).estoque_positivo, b.drop_duplicates(GP).livre
        ),
    )
    print("com estoque e sem encaixe", sum((b.alguma == 0) & b.estoque_positivo))
    print("completa sem certeza", sum((b.todas == 1) & ~b.embarcadas))
    print(
        "unicas",
        len(b.drop_duplicates(["seed", "id"])),
        len(b[b.livre].drop_duplicates(["seed", "id"])),
        len(b[b.estoque_positivo].drop_duplicates(["seed", "id"])),
    )
    conflicts = 0
    for _, g in b[b.todas.eq(1) & b.duplicated(GP, keep=False)].groupby(GP):
        if len(g) < 2:
            continue
        need = Counter("|".join(g.zeradas).split("|"))
        stock = {
            k: int(v)
            for k, v in (
                pair.split("=") for pair in g.estoque_por_tipo.iloc[0].split("|")
            )
        }
        conflicts += int(any(stock[k] < n for k, n in need.items()))
    print("conflitos", conflicts)


if __name__ == "__main__":
    history()
    inventory()
