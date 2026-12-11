"""Run the original verifier with only G's TV and opening cash expectations."""
from run_g import CAPITAL, ORIGINAL, TV, sim

scenario = sim.SCENARIOS["receita_indexada"]
for name in ("controle_indexado", "G1", "G2", "G3"):
    sim.SCENARIOS[name] = scenario

path = ORIGINAL / "verify_results.py"
source = path.read_text()
replacements = {
    "tv_ref=data.tier.map({1:200_000_000,2:600_000_000,3:1_600_000_000})":
        "tv_ref=data.tier.map(dict(enumerate(TV, 1))) if scenario in ('G2','G3') else data.tier.map({1:200_000_000,2:600_000_000,3:1_600_000_000})",
    "verify(data.open_cash.eq(0),f\"{scenario}: saldo inicial\")":
        """expected = sim.ratio(sim.CAP[data.tier.to_numpy()-1], CAPITAL[data['size'].to_numpy()]) if scenario in ('G1','G3') else 0
            verify(data.open_cash.eq(expected),f"{scenario}: saldo inicial")""",
}
for before, after in replacements.items():
    assert source.count(before) == 1, before
    source = source.replace(before, after)
source = source.replace("prior=data", """verify(data.season.eq(raw_count // (n * 42)), f"{scenario}: ordem dos anos")
        verify(data.team.between(0, 41), f"{scenario}: equipe")
        if scenario != "controle_indexado":
            contribution = expected if prior is None else 0
            verify(data.opening_endowment.eq(contribution), f"{scenario}: dotação única")
            verify(data.experimental_opening_equity.eq(contribution), f"{scenario}: patrimônio de abertura")
        prior=data""")
exec(compile(source, str(path), "exec"), {"sim": sim, "TV": TV, "CAPITAL": CAPITAL})
