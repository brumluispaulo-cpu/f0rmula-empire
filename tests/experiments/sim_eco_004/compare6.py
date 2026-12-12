"""Comparar amostras disponíveis sem preencher braços históricos ausentes."""

import gzip
from hashlib import sha256
from pathlib import Path

import pandas as pd

import analyze
from verify import FILES, validate

out = Path("fase6")
data = out / "dados"


def read(path):
    return pd.read_csv(path, low_memory=False)


def causes(f, b, version, arm, seed):
    f = f[f.category == "B"]
    assert len(f) == len(b) * 48 - b.starts.sum()
    assert not f.duplicated(["year", "id", "seat", "gp"]).any()
    return dict(
        base=version,
        arm=arm,
        seed=seed,
        ausencias=len(f),
        **f.cause.value_counts().to_dict(),
    )


def extract(version_id="45ccb7a"):
    final = []
    profile = []
    causes_list = []
    old = {}
    for version, folder in [("40d95be", "antes"), ("302114e", "depois")]:
        a = read(f"diag/{folder}/contas.csv.gz")
        old[version] = a
        f = read(f"diag/{folder}/faltas.csv.gz")
        for seed, b in a.query("category=='B'").groupby("seed"):
            causes_list.append(causes(f[f.seed == seed], b, version, "A0", seed))
    traces = []
    for name in FILES:
        a = read(data / name)
        validate(a)
        final.append(a)
        arm = a.arm.iloc[0]
        seed = a.seed.iloc[0]
        f = read(data / ("faltas-" + name))
        b = a[a.category == "B"]
        causes_list.append(causes(f, b, version_id, arm, seed))
        t = read(data / ("contas-" + name)).fillna(0)
        assert len(t) == 4200
        pick = lambda key, frame=t: frame.filter(regex="^" + key).sum().sum()
        traces.append(
            dict(
                arm=arm,
                seed=seed,
                pico=t.pico.max(),
                paralelos=(t.pico > 1).sum(),
                projetos=t.projects.sum(),
                alertas=pick("proxy_alertas"),
                observados=pick("observados"),
                universo=pick("universo"),
                **{k: t[k].sum() for k in t if k.startswith("mix_")},
                **{
                    str(n) + "m": (
                        t.get("preventivo_" + str(n), pd.Series([0])) > 0
                    ).sum()
                    for n in (12, 24, 36)
                },
            )
        )
        t[t.id == 0].filter(regex="^(arm|seed|year|category|career|proxy_.*)$").to_csv(
            out / ("proxy-" + name), index=False
        )
    pd.DataFrame(traces).fillna(0).to_csv(out / "politicas.csv", index=False)
    pd.DataFrame(causes_list).fillna(0).to_csv(out / "ausencias.csv", index=False)
    for version, x in [
        ("40d95be", pd.concat([read(Path("piloto") / k) for k in FILES])),
        ("302114e", old["302114e"]),
        (version_id, pd.concat(final)),
    ]:
        analyze.OUT = out / version
        analyze.OUT.mkdir(exist_ok=True)
        analyze.health(x, analyze.championships(x))
        for (arm, seed), g in x.groupby(["arm", "seed"]):
            b = g[g.category == "B"]
            for prof, q in g.groupby("profile"):
                gold = q[(q.category == "G") & (q.year > 50)]
                bronze = q[q.category == "B"]
                profile.append(
                    {
                        "base": version,
                        "arm": arm,
                        "seed": seed,
                        "perfil": prof,
                        "anos": len(q),
                        "bronze": len(bronze),
                        "gps": bronze.gps.mean(),
                        "gold": len(gold),
                        "titulos": (gold["rank"] == 1).sum(),
                        "projetos": q.projects.mean(),
                        "ausencias_b": 48 * len(b) - b.starts.sum(),
                    }
                )
    pd.DataFrame(profile).to_csv(out / "comparacao_perfis.csv", index=False)
    for key in ["metas", "saude"]:
        pd.concat(
            [
                read(out / v / (key + ".csv")).assign(base=v)
                for v in ["40d95be", "302114e", version_id]
            ]
        ).to_csv(out / (key + ".csv"), index=False)


def pack(replay, expected=25):
    files = sorted(data.glob("*.csv"))
    assert len(files) == expected
    with (out / "replay.log").open("w") as f:
        for p in files:
            raw = p.read_bytes()
            assert raw == (replay / p.name).read_bytes()
            print(sha256(raw).hexdigest(), p.name, "OK", file=f)
            p.with_suffix(".csv.gz").write_bytes(
                gzip.compress(raw, compresslevel=4, mtime=0)
            )


if __name__ == "__main__":
    import sys

    if len(sys.argv) > 1:
        pack(Path(sys.argv[1]))
    else:
        extract()
