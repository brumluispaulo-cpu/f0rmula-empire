"""Reproduz tabelas, verifica os CSVs e gera os gráficos com a biblioteca padrão."""

import argparse
from collections import Counter, defaultdict
import csv
import gzip
from html import escape
import math
from pathlib import Path

IDENTITY = ("category", "investor_profile", "strategy", "seed")
REVENUE = ("investment", "sponsor", "tv", "race_prize", "championship", "investor_bonus")
EXPENSE = ("construction", "maintenance", "staff_in", "staff_out", "pilot_pay", "gp",
           "project", "investor_fine", "interest")
COLORS = {"category:f3000": "#176c63", "category:f2000": "#3468ad", "category:f1000": "#8b4582"}
SENSITIVITY_LABELS = {
    "sem_patrocinio": "Sem patrocínio",
    "renovacao_baixa": "Renovação 45%",
    "aporte_menor": "Aportes a 35%",
    "projetos_caros": "Projetos +75%",
    "receitas_publicas_indexadas": "Receitas públicas indexadas",
    "choque_comercial": "Choque comercial combinado",
}


def rows(folder, name):
    raw = folder / (name + ".csv")
    if raw.exists():
        with raw.open(newline="", encoding="utf-8") as stream:
            yield from csv.DictReader(stream)
    else:
        with gzip.open(raw.with_suffix(".csv.gz"), "rt", newline="", encoding="utf-8") as stream:
            yield from csv.DictReader(stream)


def cents(row, key):
    return int(row[key])


def median(values):
    ordered = sorted(values)
    return (ordered[(len(ordered) - 1) // 2] + ordered[len(ordered) // 2]) // 2


def millions(value):
    return f"{value / 100_000_000:,.2f}"


def identity(row):
    return tuple(row[key] for key in IDENTITY)


def verify_frames(folder, name):
    totals = defaultdict(Counter)
    loans = Counter()
    previous = {}
    count = 0
    max_cap_basis_points = 0
    for row in rows(folder, name):
        count += 1
        key = (row["scenario"], *identity(row))
        value = {field: int(row[field]) for field in (
            *REVENUE, *EXPENSE, "opening_cash", "cash", "loan_in", "paid", "debt", "principal_paid",
            "cap", "cap_used", "cap_reserved", "interest_paid", "overdue",
        )}
        old_cash, old_debt, old_due = previous.get(key, (0, 0, 0))
        income = sum(value[field] for field in REVENUE)
        expense = sum(value[field] for field in EXPENSE)
        assert value["opening_cash"] == old_cash, key
        assert value["opening_cash"] + income + value["loan_in"] - value["paid"] == value["cash"], key
        assert old_debt + value["loan_in"] - value["principal_paid"] == value["debt"], key
        assert old_due + expense + int(row["principal_due"]) - value["paid"] == value["overdue"], key
        assert 0 <= value["cap_used"] + value["cap_reserved"] <= value["cap"], key
        if row["scenario"] == "base":
            max_cap_basis_points = max(max_cap_basis_points, value["cap_used"] * 10000 // value["cap"])
        previous[key] = value["cash"], value["debt"], value["overdue"]
        group = totals[row["scenario"], row["category"]]
        group.update(revenue=income, expense=expense, interest=value["interest"],
                     interest_paid=value["interest_paid"], loan_in=value["loan_in"])
        if value["loan_in"]:
            loans[key] += value["loan_in"]
    return count, totals, loans, max_cap_basis_points


def chart_start(width, height, title, subtitle):
    return [f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" viewBox="0 0 {width} {height}" role="img">',
            f"<title>{escape(title)}</title>", f"<desc>{escape(subtitle)}</desc>",
            f'<rect width="{width}" height="{height}" fill="#f8fafc"/>',
            '<g font-family="sans-serif" fill="#1c2b40">',
            label(32, 42, title, 24), label(32, 66, subtitle, 13, color="#46576c")]


def label(x, y, value, size=12, anchor="start", color="#1c2b40"):
    return (f'<text x="{x}" y="{y}" font-size="{size}" text-anchor="{anchor}" '
            f'fill="{color}">{escape(str(value))}</text>')


def finish(path, elements):
    path.write_text("\n".join([*elements, "</g>", "</svg>"]) + "\n", encoding="utf-8")


def cash_chart(out, base):
    title = "Caixa nominal mediano por categoria"
    parts = chart_start(920, 490, title, "Base experimental · US$ milhões · escalas logarítmicas · 50 trajetórias por categoria")
    lower, upper = 10, 100000
    horizons = [1, 5, 10, 30, 100]
    x_list = [110 + 350 * math.log10(year) for year in horizons]
    values = {cat: [median([cents(row, "cash") for row in base[h] if row["category"] == cat])
                    / 100_000_000 for h in horizons] for cat in COLORS}

    def y_coord(millions_value):
        scale = (math.log10(max(lower, millions_value)) - math.log10(lower)) / (math.log10(upper) - math.log10(lower))
        return 400 - scale * 292

    for tick in [10, 100, 1000, 10000, 100000]:
        y = y_coord(tick)
        parts.append(f'<line x1="94" y1="{y}" x2="845" y2="{y}" stroke="#c8d2de"/>')
        parts.append(label(83, y + 4, f"{tick:,}".replace(",", "."), 12, "end"))
    for x, year in zip(x_list, horizons):
        parts.append(label(x, 427, str(year), 14, "middle"))
    parts.append(label(466, 459, "Temporadas simuladas", 13, "middle"))
    for index, (cat, money) in enumerate(values.items()):
        color = COLORS[cat]
        points = [(x, y_coord(v)) for x, v in zip(x_list, money)]
        coords = " ".join(f"{x},{y:.2f}" for x, y in points)
        parts.append(f'<polyline points="{coords}" fill="none" stroke="{color}" stroke-width="3"/>')
        for x, y in points:
            parts.append(f'<circle cx="{x}" cy="{y:.2f}" r="5" fill="{color}"/>')
        parts.append(label(560 + index * 95, 89, cat.split(":")[-1].upper(), 14, color=color))
    finish(out / "caixa_por_categoria.svg", parts)


def sensitivity_chart(out, sensitivity):
    title = "Sensibilidade do caixa na F3000"
    parts = chart_start(940, 405, title, "Mediana das diferenças pareadas no ano 10 · US$ milhões nominais · 50 sementes")
    scale = max(abs(value) for value in sensitivity.values()) / 100_000_000
    center = 650
    parts.append(f'<line x1="{center}" y1="91" x2="{center}" y2="369" stroke="#52637a" stroke-width="1"/>')
    for index, (case, amount) in enumerate(sensitivity.items()):
        y = 108 + index * 44
        width = 300 * (amount / 100_000_000) / max(1, scale)
        x = min(center, center + width)
        color = "#a54b49" if amount < 0 else "#14746a"
        parts.append(label(32, y + 16, SENSITIVITY_LABELS[case], 14))
        parts.append(f'<rect x="{x:.2f}" y="{y}" width="{abs(width):.2f}" height="22" rx="3" fill="{color}"/>')
        parts.append(label(905, y + 16, f"{amount / 100_000_000:+.1f}".replace(".", ","), 13, "end"))
    finish(out / "sensibilidade_f3000.svg", parts)


def summarize(folder, output):
    monthly_count, monthly_totals, _, _ = verify_frames(folder, "monthly")
    annual_count, totals, loans, cap_max = verify_frames(folder, "annual")
    assert all(totals[key] == value for key, value in monthly_totals.items())
    base = defaultdict(list)
    variants = defaultdict(list)
    for row in rows(folder, "checkpoints"):
        horizon = int(row["horizon"])
        group = base[horizon] if row["scenario"] == "base" else variants[row["scenario"], horizon]
        group.append(row)
    checkpoints = sum(map(len, base.values())) + sum(map(len, variants.values()))
    assert len(base) == 5 and all(len(group) == 150 for group in [*base.values(), *variants.values()])
    print(f"CSV verificado: {monthly_count} meses, {annual_count} anos, {checkpoints} checkpoints")
    print(f"Maior consumo efetivo do teto (base): {cap_max / 100:.2f}%")
    print(f"Trajetórias base com crédito: {sum(key[0] == 'base' for key in loans)}")
    for horizon, group in sorted(base.items()):
        print("Base", horizon, dict(Counter(row["status"] for row in group)),
              ", ".join(cat + "=" + millions(median([cents(r, "cash") for r in group if r["category"] == cat]))
                        for cat in COLORS))
    print("Ano 10, caixa mediano F3000/F2000/F1000 (US$ mi), metas cumpridas/avaliadas até o ano 10")
    profiles = sorted({row["investor_profile"] for row in base[10]})
    for profile in profiles:
        selected = [row for row in base[10] if row["investor_profile"] == profile]
        print(profile, "/".join(millions(median([cents(row, "cash") for row in selected if row["category"] == cat]))
                                 for cat in COLORS),
              f"{sum(cents(r, 'goals_met') for r in selected)}/{sum(cents(r, 'goals_evaluated') for r in selected)}")
    print("Totais base por categoria até ano 100 (centavos)")
    for (case, cat), totals_by_category in totals.items():
        if case == "base":
            print(cat, dict(totals_by_category))
    print("Sensibilidade pareada, mediana delta caixa por categoria (US$ mi) e status")
    graph_values = {}
    for (case, horizon), group in variants.items():
        matched = {identity(row): row for row in base[horizon]}
        effects = {cat: median([cents(row, "cash") - cents(matched[identity(row)], "cash")
                                for row in group if row["category"] == cat]) for cat in COLORS}
        print(case, horizon, "/".join(millions(value) for value in effects.values()),
              dict(Counter((row["category"], row["status"]) for row in group)))
        if horizon == 10:
            graph_values[case] = effects["category:f3000"]
    cash_chart(output, base)
    sensitivity_chart(output, graph_values)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("csv_dir", type=Path)
    parser.add_argument("output_dir", type=Path)
    args = parser.parse_args()
    args.output_dir.mkdir(parents=True, exist_ok=True)
    summarize(args.csv_dir, args.output_dir)
