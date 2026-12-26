"""Auditoria externa dos registros anuais do piloto e comparação integral dos bytes."""

from pathlib import Path
from hashlib import sha256
import sys
import pandas as pd
from model import first_year_cap, opening_cash

FILES = [f"A{a}-{s}.csv" for a in range(4) for s in (530001, 530002)]


def validate(df,years=100):
    assert len(df) == 42*years and not df.duplicated(["year", "id"]).any()
    assert set(df.year) == set(range(1, years+1)) and set(df.id) == set(range(42))
    assert df.seed.nunique() == df.arm.nunique() == 1
    assert (df.opening + df.income - df.expenses == df.cash).all()
    assert (
        (
            df[
                [
                    "opening",
                    "cash",
                    "income",
                    "expenses",
                    "materials",
                    "debt",
                    "arrears",
                    "assets",
                    "loans",
                    "spent",
                ]
            ]
            >= 0
        )
        .all()
        .all()
    )
    assert (df.income >= df.loans).all() and (df.spent <= df.cap).all()
    assert (df.status.eq("normal") == df.arrears.eq(0)).all()
    assert df.rep.between(0, 100).all() and df.gps.between(0, 24).all()
    assert df.starts.between(df.gps, 2 * df.gps).all()
    assert df.reducer.isin([10, 25, 50, 75, 90, 100]).all()
    if df.arm.iloc[0] == "A2":
        assert df.reducer.eq(100).all()
    assert df.loc[df.year > 1, "ignored"].eq(0).all()
    for cat, n in zip("BSG", (16, 14, 12)):
        ranks = df.loc[df.category == cat, ["year", "rank"]]
        assert (
            len(ranks) == years * n
            and not ranks.duplicated().any()
            and ranks["rank"].between(1, n).all()
        )
    groups = df.sort_values(["id", "year"]).groupby("id")
    for field in ["cohort", "age0"]:
        assert groups[field].nunique().eq(1).all()
    for event in ("crisis", "failure"):
        assert (
            groups[event].cummax()
            == df.loc[
                groups.obj.index, "ever_crisis" if event == "crisis" else "ever_failed"
            ]
        ).all()
    prior = groups.cash.shift()
    assert (prior.fillna(df.opening) == df.opening.loc[prior.index]).all()
    initial = df[df.year == 1]
    assert initial.profile.value_counts().tolist() == [7] * 6
    assert len(initial[(initial.age0 <= 2) & (initial.category == "B")]) == 6
    assert initial.loc[initial.id == 0, "age0"].item() == 0
    assert initial.loc[initial.id == 0, "profile"].item() == (
        "ineficiente" if df.arm.iloc[0] == "A3" else "equilibrada"
    )
    for row in df.itertuples():
        if row.year == 1:
            assert row.opening == opening_cash(row.category, row.age0, 1)
        assert row.cap == first_year_cap(
            row.category, row.age0 + row.year - 1, row.year
        )
    assert (df.failure <= df.crisis).all()


def verify(folder, replay):
    if not __debug__:
        raise RuntimeError("Executar sem -O")
    names = sorted(FILES + ["registros_financeiros.csv"])
    for source in (folder, replay):
        assert sorted(p.name for p in source.glob("*.csv")) == names
    financial = "registros_financeiros.csv"
    data = (folder / financial).read_bytes()
    assert data == (replay / financial).read_bytes()
    print(financial, 33600, len(data), sha256(data).hexdigest(), "OK")
    for name in FILES:
        p = folder / name
        df = pd.read_csv(p)
        assert name == f"{df.arm.iloc[0]}-{df.seed.iloc[0]}.csv"
        validate(df)
        data = p.read_bytes()
        assert data == (replay / name).read_bytes(), name
        print(name, len(df), len(data), sha256(data).hexdigest(), "OK")
    print("33600 registros, 9 pares idênticos byte a byte")


if __name__ == "__main__":
    verify(Path(sys.argv[1]), Path(sys.argv[2]))
