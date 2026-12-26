"""Confere a execução dupla e produz o comprovante exigido para os lotes seguintes."""

from fase13_run import ROOT, BASE, REPLAY, validate, manifest
import pandas as pd
import analyze as a


def gate():
    assert __debug__
    assert "957 passed" in (ROOT / "contrato.log").read_text()
    local = (ROOT / "proprios.log").read_text()
    assert "Ran 107 tests" in local and local.rstrip().endswith("OK")
    assert "C3 determinismo OK" in (ROOT / "piloto.log").read_text()
    records = []
    for seed in ("530001", "530002"):
        p = BASE / seed
        assert manifest(p) == (p / "SHA256SUMS").read_text() == manifest(REPLAY / seed)
        df = pd.read_csv(p / "anual.csv.zst")
        validate(df)
        assert df.seed.eq(int(seed)).all()
        ev = pd.read_csv(p / "eventos.csv.zst")
        assert ev.adaptada.sum() == df.adaptadas_fabricadas.sum()
        assert ev[ev.etapa == "teste"].centavos.sum() == df.D_testes.sum()
        records.append(df)
    a.OUT = ROOT / "piloto"
    a.OUT.mkdir(exist_ok=True)
    x = pd.concat(records, ignore_index=True)
    a.health(x, a.championships(x))

    def read(path):
        return (
            pd.read_csv(path / "saude.csv")
            .set_index("seed")
            .drop(columns="arm")
            .astype(float)
        )

    delta = read(a.OUT) - read(ROOT.parent / "fase12/C2")
    half = 12.7062047364 * delta.std() / 2**0.5
    pd.DataFrame(
        dict(
            delta_media=delta.mean(),
            min95=delta.mean() - half,
            max95=delta.mean() + half,
            **{str(i): r for i, r in delta.iterrows()},
        )
    ).to_csv(a.OUT / "pareado.csv")
    (ROOT / "PORTAO").write_text(
        "PASSOU C3 A0 V2 · 530001 e 530002 · 8400 registros · D26-A · 107 locais · 957 externos\n"
        + "".join(manifest(BASE / str(i)) for i in (530001, 530002))
    )


if __name__ == "__main__":
    gate()
