"""Builds TABELAS.md from results/tables. Every number in the report tables comes from these CSVs."""
from pathlib import Path

import pandas as pd

HERE = Path(__file__).resolve().parent
T = HERE / "results" / "tables"
HORIZONS = [1, 5, 10, 20, 30, 50, 100]
TIERS = ["Bronze", "Silver", "Gold"]
ARMS = ["principal", "controle_indexado", "progressao_categoria"]
SHORT = {"principal": "SIM-ECO-001", "controle_indexado": "Controle", "progressao_categoria": "002-D"}
COMP = {"efeito_isolado_D": "002-D − controle indexado", "D_vs_SIM_ECO_001": "002-D − SIM-ECO-001 principal",
        "efeito_indexacao": "controle indexado − SIM-ECO-001 principal"}
METRIC = {
    "real_cash": "Caixa real", "cash_nominal": "Caixa nominal", "real_profit": "Lucro real",
    "real_wealth": "Patrimônio real", "income_real": "Receita real", "expense_real": "Despesa real",
    "recurring_real": "Marketing+logística+combustível", "engineering_real": "Engenharia (US$ mi)",
    "engineering_cap_pct": "Engenharia (% teto)", "tech": "Capital técnico", "gps_started": "GPs disputados",
    "full_schedule_pct": "Calendário completo (%)", "insolvent_pct": "Insolvência no ano (%)",
    "expired_pct": "Atraso >90 dias (%)", "cap_pct": "Uso do teto (%)", "debt_real": "Dívida real",
    "borrowing_pct": "Tomou crédito (%)", "promotion_pct": "Promovidas (%)", "facilities": "Níveis de instalações",
    "profit_nominal": "Lucro nominal", "wealth_nominal": "Patrimônio nominal", "income_nominal": "Receita nominal",
    "expense_nominal": "Despesa nominal", "engineering_nominal": "Engenharia nominal", "debt_nominal": "Dívida nominal",
    "sponsor_real": "Patrocínio total real", "public_real": "TV + prêmios real",
}


def br(x, d=2):
    if pd.isna(x):
        return "—"
    return f"{x:,.{d}f}".replace(",", "X").replace(".", ",").replace("X", ".")


def table(header, rows):
    out = ["| " + " | ".join(header) + " |", "| " + " | ".join("---" for _ in header) + " |"]
    out += ["| " + " | ".join(str(c) for c in r) + " |" for r in rows]
    return "\n".join(out) + "\n"


def main():
    h = pd.read_csv(T / "horizontes.csv")
    p = pd.read_csv(T / "diferencas_pareadas.csv")
    md = ["# SIM-ECO-002-D — Tabelas\n",
          "Gerado por `write_tables_d.py` a partir de `results/tables/*.csv`. Valores monetários em US$ milhões; "
          "reais em dólares da primeira temporada. Distribuição entre equipes-temporada: P50 [P05; P95]. "
          "Diferenças pareadas: média das diferenças por semente (128 mundos), IC95% por reamostragem de mundos "
          "(2.000 réplicas, semente 530900 + ano), P05/P50/P95 das 128 diferenças.\n"]

    md.append("## A. Distribuição por categoria e horizonte (equipes-temporada)\n")
    for m in ["real_cash", "cash_nominal", "real_wealth", "wealth_nominal", "real_profit", "profit_nominal",
              "income_real", "income_nominal", "expense_real", "expense_nominal", "sponsor_real", "public_real",
              "gps_started", "engineering_real", "engineering_nominal", "cap_pct", "debt_real", "debt_nominal", "tech"]:
        md.append(f"### {METRIC[m]}\n")
        rows = []
        for tier in TIERS:
            for s in HORIZONS:
                r = h[(h.segment == "tier") & (h.value == tier) & (h.season == s)].set_index("arm")
                rows.append([tier, s] + [f"{br(r.loc[a, m + '_p50'])} [{br(r.loc[a, m + '_p05'])}; {br(r.loc[a, m + '_p95'])}]"
                                         for a in ARMS])
        md.append(table(["Categoria", "Ano"] + [SHORT[a] for a in ARMS], rows))

    md.append("### Taxas por categoria (% das equipes no ano)\n")
    rows = []
    for tier in TIERS:
        for s in HORIZONS:
            r = h[(h.segment == "tier") & (h.value == tier) & (h.season == s)].set_index("arm")
            rows.append([tier, s] + [" / ".join(br(r.loc[a, k + "_mean"], 1) for a in ARMS)
                                     for k in ("full_schedule_pct", "insolvent_pct", "expired_pct", "borrowing_pct")])
    md.append("Cada célula: SIM-ECO-001 / controle / 002-D.\n\n")
    md.append(table(["Categoria", "Ano", "Calendário completo", "Insolvência iniciada", "Atraso >90 dias",
                     "Tomou crédito"], rows))

    for comp in COMP:
        md.append(f"## B. Diferenças pareadas por semente — {COMP[comp]}\n")
        for m in ["real_cash", "real_wealth", "real_profit", "recurring_real", "engineering_real",
                  "engineering_cap_pct", "tech", "gps_started", "full_schedule_pct", "insolvent_pct", "expired_pct",
                  "cap_pct", "debt_real", "borrowing_pct", "promotion_pct", "income_real", "expense_real",
                  "cash_nominal", "wealth_nominal", "profit_nominal", "income_nominal", "expense_nominal",
                  "engineering_nominal", "debt_nominal", "sponsor_real", "public_real"]:
            rows = []
            for tier in ["todas"] + TIERS:
                seg = "geral" if tier == "todas" else "tier"
                for s in HORIZONS:
                    r = p[(p.comparison == comp) & (p.segment == seg) & (p.value == tier) & (p.season == s) &
                          (p.metric == m)]
                    if r.empty:
                        continue
                    r = r.iloc[0]
                    rows.append([tier, s, br(r.control_mean), br(r.treated_mean), br(r.mean_diff),
                                 f"{br(r.lo95)}; {br(r.hi95)}", br(r.p05), br(r.p50), br(r.p95),
                                 f"{br(r['min'])} ({int(r.seed_min)})", f"{br(r['max'])} ({int(r.seed_max)})"])
            md.append(f"### {METRIC[m]}\n")
            md.append(table(["Categoria", "Ano", "Base", "Comparado", "Média Δ", "IC95%", "P05", "P50", "P95",
                             "Mín. Δ (semente)", "Máx. Δ (semente)"], rows))
        if comp != "efeito_isolado_D":
            continue
        md.append(f"### Por porte e perfil administrativo — {COMP[comp]}\n")
        rows = []
        for seg in ("size", "policy", "categoria_porte", "categoria_perfil"):
            for value in sorted(p[(p.segment == seg)].value.unique()):
                for s in (10, 30, 100):
                    cells = []
                    for m in ("real_cash", "engineering_real", "gps_started", "expired_pct"):
                        r = p[(p.comparison == comp) & (p.segment == seg) & (p.value == value) & (p.season == s) &
                              (p.metric == m)].iloc[0]
                        cells.append(f"{br(r.mean_diff)} [{br(r.lo95)}; {br(r.hi95)}]")
                    rows.append([value, s] + cells)
        md.append(table(["Segmento", "Ano", "Δ caixa real", "Δ engenharia", "Δ GPs", "Δ atraso >90 d (pp)"], rows))

    c = pd.read_csv(T / "concentracao_pareada.csv")
    md.append("## C. Concentração de riqueza e de títulos (pareada por semente)\n")
    rows = []
    for comp in COMP:
        for _, r in c[(c.comparison == comp) & c.metric.isin(["gini_cash", "top20_share"]) &
                      c.horizon.isin(["10", "30", "50", "100"])].iterrows():
            rows.append([COMP[comp], r.horizon, {0: "Mundo", 1: "Bronze", 2: "Silver", 3: "Gold"}[r.tier], r.metric,
                         br(r.control_p50, 3), br(r.treated_p50, 3), br(r.mean_diff, 3), f"{br(r.lo95, 3)}; {br(r.hi95, 3)}"])
    md.append(table(["Comparação", "Ano", "Grid", "Métrica", "P50 base", "P50 comparado", "Média Δ", "IC95%"], rows))
    rows = []
    for comp in COMP:
        for _, r in c[(c.comparison == comp) & c.metric.isin(["unique_champions", "top_title_share", "title_hhi"])].iterrows():
            rows.append([COMP[comp], r.horizon, TIERS[int(r.tier) - 1], r.metric, br(r.control_p50, 3),
                         br(r.treated_p50, 3), br(r.mean_diff, 3), f"{br(r.lo95, 3)}; {br(r.hi95, 3)}"])
    md.append("### Títulos por grid e janela de temporadas\n")
    md.append(table(["Comparação", "Janela", "Categoria", "Métrica", "P50 base", "P50 comparado", "Média Δ", "IC95%"], rows))

    d = pd.read_csv(T / "dominantes.csv")
    md.append("## D. Crescimento das equipes dominantes (anos 50→100, mesma categoria nos dois marcos)\n")
    md.append("`campeas_recorrentes`: dez títulos ou mais entre os anos 51 e 100.\n\n")
    md.append(table(["Braço", "Coorte", "Categoria", "Equipes", "Caixa 50 P50", "Caixa 100 P50", "Δ P05", "Δ P50",
                     "Δ P95", "Caixa sobe (%)"],
                    [[SHORT[r.arm], r.cohort, TIERS[r.tier - 1], r.teams, br(r.cash50_p50), br(r.cash100_p50),
                      br(r.delta_cash_p05), br(r.delta_cash_p50), br(r.delta_cash_p95), br(r.cash_rises_pct, 1)]
                     for _, r in d.iterrows()]))

    s = pd.read_csv(T / "sobrevivencia.csv")
    md.append("## E. Sobrevivência de equipes pequenas e do jogador marcado (acumulado até o horizonte)\n")
    md.append("`Nunca >90 d`: sem atraso superior a 90 dias desde o ano 1. `Chegou ao Silver/Gold`: subiu ao menos uma vez "
              "a partir do Bronze/Silver. O jogador marcado sai do campeonato no primeiro atraso >90 dias em Bronze "
              "(`encerramento`); o simulador o mantém no grid para comparabilidade.\n\n")
    rows = []
    for _, r in s[(s["size"].isin(["pequena", "jogador_marcado"])) & s.season.isin([5, 10, 30, 50, 100])].iterrows():
        rows.append([SHORT[r.arm], r["size"], r.starting_tier, r.season, r.teams, br(r.never_expired_pct, 1),
                     br(r.full_schedule_at_horizon_pct, 1), br(r.gps_at_horizon_p50, 0), br(r.reached_silver_pct, 1),
                     br(r.reached_gold_pct, 1), br(r.cash_at_horizon_p50),
                     br(r.get("game_over_proxy_pct"), 1)])
    md.append(table(["Braço", "Porte", "Início", "Ano", "Equipes", "Nunca >90 d (%)", "Calendário completo (%)",
                     "GPs P50", "Chegou ao Silver (%)", "Chegou ao Gold (%)", "Caixa real P50", "Encerramento (%)"], rows))

    pr = pd.read_csv(T / "promocoes.csv")
    md.append("## F. Promoções por categoria de origem (total nos 128 mundos no ano)\n")
    rows = []
    for tier in ["Bronze", "Silver"]:
        for season in HORIZONS:
            g = pr[(pr.tier == tier) & (pr.season == season)].set_index("arm")
            rows.append([tier, season] + [int(g.loc[a, "promoted"]) for a in ARMS])
    md.append(table(["Origem", "Ano"] + [SHORT[a] for a in ARMS], rows))

    f = pd.read_csv(T / "fluxos.csv")
    md.append("## G. Receitas e despesas detalhadas (média real por equipe, US$ mi)\n")
    for season in (10, 30, 100):
        g = f[(f.season == season) & f.arm.isin(["controle_indexado", "progressao_categoria"])]
        piv = g.pivot_table(index=["kind", "item"], columns=["tier", "arm"], values="mean_real")
        rows = []
        for (kind, item), r in piv.iterrows():
            cells = []
            for tier in TIERS:
                a, b = r[(tier, "controle_indexado")], r[(tier, "progressao_categoria")]
                cells.append(f"{br(a)} → {br(b)} ({'+' if b - a >= 0 else ''}{br(b - a)})")
            if all(abs(r[(t, x)]) < .005 for t in TIERS for x in ("controle_indexado", "progressao_categoria")):
                continue
            rows.append([kind, item] + cells)
        md.append(f"### Ano {season}: controle → 002-D (Δ), valores reais\n")
        md.append(table(["Tipo", "Item"] + TIERS, rows))
        npiv = g.pivot_table(index=["kind", "item"], columns=["tier", "arm"], values="mean_nominal")
        rows = []
        for (kind, item), r in npiv.iterrows():
            if all(abs(r[(t, x)]) < .005 for t in TIERS for x in ("controle_indexado", "progressao_categoria")):
                continue
            rows.append([kind, item] + [f"{br(r[(t, 'controle_indexado')])} → {br(r[(t, 'progressao_categoria')])}"
                                        for t in TIERS])
        md.append(f"### Ano {season}: controle → 002-D, valores nominais\n")
        md.append(table(["Tipo", "Item"] + TIERS, rows))

    e = pd.read_csv(T / "engenharia_acumulada.csv")
    md.append("## H. Investimento acumulado em engenharia em 100 anos, por categoria inicial e porte (US$ mi reais)\n")
    md.append(table(["Braço", "Início", "Porte", "Equipes", "P05", "P50", "P95", "Recorrentes P50", "GPs P50"],
                    [[SHORT[r.arm], r.starting_tier, r["size"], r.teams, br(r.engineering_100y_p05),
                      br(r.engineering_100y_p50), br(r.engineering_100y_p95), br(r.recurring_100y_p50), br(r.gps_100y_p50, 0)]
                     for _, r in e.iterrows()]))

    x = pd.read_csv(T / "extremos.csv")
    md.append("## I. Casos extremos reproduzíveis (equipe-temporada)\n")
    rows = [[SHORT[r.arm], r.season, r.metric, r.side, br(r.value), int(r.seed), int(r.team), TIERS[int(r.tier) - 1],
             r["size"], r.policy, int(r.position)] for _, r in x[x.season.isin([30, 100])].iterrows()]
    md.append(table(["Braço", "Ano", "Métrica", "Lado", "Valor", "Semente", "Equipe", "Categoria", "Porte", "Perfil",
                     "Posição"], rows))
    ia = pd.read_csv(T / "indicadores_a_pareados.csv")
    md.append("## J. Indicadores da estratégia A (por mundo, pareados por semente)\n")
    md.append("Uma observação por mundo e horizonte. `P50 base/comparado`: mediana entre os 128 mundos. "
              "Pequenas = porte 0. Obrigações vencidas = equipes com `arrears > 0` no fim do ano.\n\n")
    names = {"arrears_pct": "Obrigações vencidas (%)", "small_arrears_pct": "Pequenas com obrigações vencidas (%)",
             "small_ever_expired_pct": "Pequenas que já passaram de 90 d (%)",
             "small_full_schedule_pct": "Pequenas com calendário completo (%)",
             "full_schedule_pct": "Calendário completo (%)", "gini_wealth": "Gini do patrimônio real (mundo)",
             "top4_wealth_share": "Fatia das 4 mais ricas (%)", "richest_real_wealth": "Patrimônio da mais rica",
             "median_real_wealth": "Patrimônio mediano", "investor_real": "Aporte de investidor (média)",
             "investor_fine_real": "Multa de investidor (média)", "gold_investor_real": "Aporte de investidor Gold",
             "gold_investor_fine_real": "Multa de investidor Gold"}
    for comp in COMP:
        rows = []
        for m, label in names.items():
            for season in (1, 10, 30, 50, 100):
                r = ia[(ia.comparison == comp) & (ia.metric == m) & (ia.season == season)]
                if r.empty:
                    continue
                r = r.iloc[0]
                d = 3 if m == "gini_wealth" else 2
                rows.append([label, season, br(r.control_p50, d), br(r.treated_p50, d), br(r.mean_diff, d),
                             f"{br(r.lo95, d)}; {br(r.hi95, d)}"])
        md.append(f"### {COMP[comp]}\n")
        md.append(table(["Indicador", "Ano", "P50 base", "P50 comparado", "Média Δ", "IC95%"], rows))
    w = pd.read_csv(T / "titulos_janelas.csv")
    md.append("### Janelas de títulos e perfil da equipe com mais títulos\n")
    tw = w[w.window != "patrimonio_ano100"]
    md.append(table(["Braço", "Janela", "Categoria", "Campeões distintos P50", "Maior fatia P50", "Maior fatia P95",
                     "HHI P50", "Dominante pequena (%)", "Dom. conservadora (%)", "Dom. equilibrada (%)",
                     "Dom. agressiva (%)", "Dom. ineficiente (%)", "Patrimônio do dominante no ano 100 P50"],
                    [[SHORT[r.arm], r.window, r.tier, br(r.distinct_champions_p50, 1), br(r.max_share_p50, 3),
                      br(r.max_share_p95, 3), br(r.hhi_p50, 3), br(r.dominant_small_pct, 1),
                      br(r.dominant_conservadora_pct, 1), br(r.dominant_equilibrada_pct, 1),
                      br(r.dominant_agressiva_pct, 1), br(r.dominant_ineficiente_pct, 1),
                      br(r.dominant_real_wealth_100_p50)] for _, r in tw.iterrows()]))
    pw = w[w.window == "patrimonio_ano100"]
    md.append("### Patrimônio real mediano no ano 100 por perfil e categoria\n")
    md.append(table(["Braço", "Categoria", "Perfil", "Equipes", "Patrimônio P50"],
                    [[SHORT[r.arm], r.tier, r.policy, int(r.teams), br(r.real_wealth_p50)] for _, r in pw.iterrows()]))
    (HERE / "TABELAS.md").write_text("\n".join(md))
    print("TABELAS.md:", sum(len(x) for x in md), "caracteres")


if __name__ == "__main__":
    main()
