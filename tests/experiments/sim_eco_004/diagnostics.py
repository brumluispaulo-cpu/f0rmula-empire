"""Tabulações reproduzíveis de apoio ao diagnóstico D26."""

from pathlib import Path
import pandas as pd
from verify import FILES, validate


def audit(source):
    validate(source)
    data = source.sort_values(["id", "year"]).copy()
    prev = data.groupby("id")
    data["principal_due"] = prev.debt.shift(fill_value=0) + data.loans - data.debt
    assert (data.principal_due >= 0).all()
    assert (data.principal_due <= data.expenses + data.arrears).all()
    assert (data.income >= data.loans).all()
    assert (data.groupby("id").gold.cummax() == data.gold).all()
    assert (data.loc[data.category == "G", "gold"] == 1).all()
    assert data.loc[data.year == 1, "reducer"].eq(100).all()
    assert data.groupby("id").early.nunique().eq(1).all()
    assert not data.loc[data.id != 0, "career"].astype(str).ne("False").any()
    rank = data.category.map({"B": 0, "S": 1, "G": 2})
    diff = rank.groupby(data.id).diff().fillna(0)
    assert diff.abs().le(1).all()
    assert diff.groupby(data.year).sum().eq(0).all()
    assert diff.eq(1).groupby([data.year, data.category]).sum().le(1).all()
    data["promotion"] = diff.eq(1)
    data["demotion"] = diff.eq(-1)
    data["use"] = data.spent / data.cap
    return data


def main():
    frames = [audit(pd.read_csv(Path("piloto") / name)) for name in FILES]
    x = pd.concat(frames, ignore_index=True)
    bronze = x[x.category == "B"].copy()
    bronze["faixa"] = bronze.gps.ge(22).map({True: "22–24", False: "0–21"})
    segments = bronze.groupby(["arm", "faixa"]).agg(
        observacoes=("id", "size"),
        gps_mediana=("gps", "median"),
        uso_teto_mediano=("use", "median"),
        crise=("crisis", "mean"),
        insolvencia=("failure", "mean"),
        caixa_real_mediano=("real", "median"),
        quebras_media=("breaks", "mean"),
    )
    segments.to_csv("tables/participacao.csv", float_format="%.9g")
    seasons = x.groupby(["arm", "seed", "year"]).agg(
        crises=("crisis", "sum"),
        insolvencias=("failure", "sum"),
        acum_crise=("ever_crisis", "sum"),
        acum_insolvencia=("ever_failed", "sum"),
        normais=("status", lambda v: v.eq("normal").sum()),
        promocoes_entrada=("promotion", "sum"),
        rebaixamentos_entrada=("demotion", "sum"),
        credito=("loans", "sum"),
        principal_vencido=("principal_due", "sum"),
        divida=("debt", "sum"),
    )
    seasons.to_csv("tables/fluxo.csv")
    print(
        x.groupby("arm")[
            ["crisis", "failure", "incidents", "breaks", "projects", "built"]
        ]
        .sum()
        .to_string()
    )
    print("T100 por mundo")
    print(seasons.xs(100, level="year").to_string())
    print("Primeira insolvência da equipe 0")
    print(
        x[(x.id == 0) & x.failure.eq(1)].groupby(["arm", "seed"]).year.min().to_string()
    )
    print("Caixa real mediano T100 (US$ milhões)")
    print(
        (x[x.year == 100].groupby(["arm", "category"]).real.median() / 1e8)
        .unstack()
        .round(4)
        .to_string()
    )
    print(segments.round(6).to_string())


if __name__ == "__main__":
    main()
