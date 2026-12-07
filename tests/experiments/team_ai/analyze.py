"""Conferência dos CSVs e gráficos do LAB-004 usando apenas a biblioteca padrão."""

import argparse
from collections import Counter, defaultdict
import csv
import gzip
from html import escape
from pathlib import Path
from statistics import mean, median

PROFILES = ("Inovadora", "Conservadora", "Agressiva", "Formadora", "Comercial", "Equilibrada")
SCENARIOS = ("semelhantes", "desiguais", "perda_patrocinio", "crise", "resultado_fraco")
HORIZONS = (1, 5, 10, 30)
DAYS = (0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334)
COLORS = ("#20726a", "#375c9f", "#b4564c", "#78528f", "#98741e")


def read(folder, name):
    plain = folder / f"{name}.csv"
    if plain.exists():
        with plain.open(newline="", encoding="utf-8") as stream:
            yield from csv.DictReader(stream)
    else:
        with gzip.open(plain.with_suffix(".csv.gz"), "rt", newline="", encoding="utf-8") as stream:
            yield from csv.DictReader(stream)


def check(ok, reason):
    if not ok:
        raise SystemExit(f"Verificação reprovada: {reason}")


def percentile(values, percent):
    ordered = sorted(values)
    return ordered[(len(ordered) * percent + 99) // 100 - 1]


def text(x, y, label, *, size=14, color="#22344a", align="start"):
    return (f'<text x="{x}" y="{y}" font-size="{size}" fill="{color}" text-anchor="{align}">'
            f'{escape(str(label))}</text>')


def svg(out, title, subtitle, shapes):
    frame = ['<svg xmlns="http://www.w3.org/2000/svg" width="980" height="490" role="img">',
             f"<title>{escape(title)}</title>",
             '<rect width="980" height="490" fill="#f8fafc"/>',
             '<g font-family="sans-serif">',
             text(32, 42, title, size=24), text(32, 67, subtitle, color="#54677e")]
    out.write_text("\n".join([*frame, *shapes, "</g></svg>"]) + "\n", encoding="utf-8")


def evolution_chart(output, evolution, technology=False):
    areas = []
    aggregate = mean if technology else median
    divisor = 1 if technology else 100_000_000
    series = {case: [aggregate(evolution[case, year]) / divisor for year in HORIZONS] for case in SCENARIOS}
    top = max(1, max(max(points) for points in series.values()) * 1.1)
    for step in range(6):
        y = 385 - step * 49
        areas.append(f'<line x1="90" x2="900" y1="{y}" y2="{y}" stroke="#d5dfe9"/>')
        areas.append(text(78, y + 4, round(top * step / 5), align="end"))
    for x, year in zip((115, 330, 565, 855), HORIZONS):
        areas.append(text(x, 416, f"{year} temporada(s)", align="middle"))
    for i, (case, points) in enumerate(series.items()):
        color = COLORS[i]
        xy = [(x, 385 - value * 245 / top) for x, value in zip((115, 330, 565, 855), points)]
        coordinates = " ".join(f"{x},{y:.2f}" for x, y in xy)
        areas.append(f'<polyline points="{coordinates}" fill="none" stroke="{color}" stroke-width="3"/>')
        for x, y in xy:
            areas.append(f'<circle cx="{x}" cy="{y:.2f}" r="5" fill="{color}"/>')
        areas.append(text(32 + i * 185, 460, case.replace("_", " "), color=color))
    if technology:
        svg(output / "tecnologia_por_cenario.svg", "Evolução tecnológica na F3000",
            "Média do indicador experimental no fim de cada horizonte · cinco mundos por ponto", areas)
    else:
        svg(output / "caixa_por_cenario.svg", "Evolução do caixa na F3000",
            "Mediana em US$ milhões nominais no fim de cada horizonte · cinco mundos por ponto", areas)


def profile_chart(output, profiles, exposure):
    shapes = []
    values = [(profiles[i, "projeto"], profiles[i, "jovem"], profiles[i, "patrocinio"]) for i in range(6)]
    ceiling = max(100 * sum(counts) / exposure[i] for i, counts in enumerate(values)) * 1.1
    for i, counts in enumerate(values):
        y = 111 + 52 * i
        shapes.append(text(34, y + 19, PROFILES[i]))
        x = 174.0
        for count, color in zip(counts, COLORS):
            width = 690 * (100 * count / exposure[i]) / ceiling
            shapes.append(f'<rect x="{x:.2f}" y="{y}" width="{width:.2f}" height="26" fill="{color}"/>')
            x += width
        shapes.append(text(x + 8, y + 18, f"{100 * sum(counts) / exposure[i]:.1f}".replace(".", ",")))
    for i, name in enumerate(("Projetos", "Jovens", "Patrocínios")):
        shapes.append(text(176 + i * 170, 458, name, color=COLORS[i]))
    svg(output / "perfil_acoes.svg", "Ações aceitas por perfil vigente",
        "Projetos, novos jovens financiados e patrocínios por 100 equipes-mês · todos os cenários", shapes)


def analyze(folder, output):
    cycles = {}
    durations = defaultdict(list)
    cohort = Counter()
    for row in read(folder, "timing"):
        world, month, horizon = (int(row[key]) for key in ("world", "month", "horizon"))
        identity = (row["scenario"], horizon, int(row["seed"]))
        prior = cycles.get(world, (identity, 0))
        check(prior == (identity, month - 1) and month <= horizon * 12, "benchmark fora de sequência")
        cycles[world] = (identity, month)
        durations[horizon].append(int(row["cycle_us"]))
    for (case, horizon, _seed), month in cycles.values():
        check(month == horizon * 12, "horizonte incompleto")
        cohort[case, horizon] += 1
    check(cohort == Counter({(case, horizon): 5 for case in SCENARIOS for horizon in HORIZONS}), "matriz de mundos")
    check(len({identity[2] for identity, _ in cycles.values()}) == 100, "sementes reutilizadas")

    evolution = defaultdict(list)
    technology = defaultdict(list)
    exposure = Counter()
    monthly_counts = Counter()
    yearly = {}
    state = {}
    supervision = set()
    cleared = set()
    initial_profile = {}
    endpoints = defaultdict(list)
    invest_by_profile = Counter()
    for row in read(folder, "monthly"):
        world, month, profile = (int(row[key]) for key in ("world", "month", "profile"))
        identity, max_month = cycles[world]
        case, horizon, seed = identity
        check((row["scenario"], int(row["horizon"]), int(row["seed"])) == identity, "metadados inconsistentes")
        key = (world, row["team"])
        cash = int(row["cash"])
        opening = int(row["cash_open"])
        check(0 <= cash == opening + int(row["credits"]) - int(row["debits"]), "conservação de caixa")
        check(0 <= int(row["used"]) + int(row["reserved"]) <= int(row["cap"]), "consumo e reserva de teto")
        check(0 <= int(row["pilots"]) <= 3 and 0 <= int(row["youth"]) <= 4, "vagas")
        previous = state.get(key, (0, opening))
        check(previous == (month - 1, opening) and month <= max_month, "ciclo da equipe fora de sequência")
        state[key] = (month, cash)
        monthly_counts[world, month, int(row["tier"]), int(row["active_tier"])] += 1
        exposure[profile] += 1
        invest_by_profile[profile] += int(row["investment"])
        if month == 1:
            initial_profile[key] = profile
        if month == horizon * 12:
            group = (case, horizon, int(row["tier"]), initial_profile[key])
            endpoints[group].append((cash, int(row["tech"]), int(row["debt"]), int(row["supervised"]),
                                     int((case, key) in supervision or int(row["supervised"]) > 0),
                                     int(row["recoveries"])))
        if int(row["supervised"]):
            supervision.add((case, key))
        if int(row["recoveries"]):
            cleared.add((case, key))
        if month == horizon * 12 and row["tier"] == "1":
            evolution[case, horizon].append(cash)
            technology[case, horizon].append(int(row["tech"]))
        if month % 12 == 0:
            yearly[world, row["team"], month // 12] = (row["rank"], row["titles"], row["profile"])
    check(len(state) == 4100 and all(cycles[w][1] == month for (w, _team), (month, _) in state.items()),
          "equipes preservadas até o horizonte")
    check(len(monthly_counts) == sum(map(len, durations.values())) * 3, "três divisões a cada ciclo")
    for (_world, _month, tier, active), count in monthly_counts.items():
        check(count == (16, 14, 12)[tier - 1] - int(tier == active), "grids regulamentares e vaga pública")

    histories = set()
    for row in read(folder, "history"):
        item = (int(row["world"]), row["team"], int(row["year"]))
        check(item not in histories and yearly.get(item) == (row["rank"], row["titles"], row["profile"]),
              "histórico anual coerente")
        histories.add(item)
    check(histories == yearly.keys(), "histórico anual completo")

    decisions = Counter()
    accepted = Counter()
    scenarios = Counter()
    hires = set()
    projects = {}
    recovery_entries = set()
    recovery_returns = set()
    for row in read(folder, "decisions"):
        world, month, day, profile = (int(row[key]) for key in ("world", "month", "day", "profile"))
        case = cycles[world][0][0]
        check((world, row["team"]) in state, "decisão sem equipe")
        action, reason, status = (row[key] for key in ("action", "reason", "status"))
        check(bool(reason), "decisão sem motivo")
        if status != "executada":
            first = (month - 1) // 12 * 365 + DAYS[(month - 1) % 12] + 1
            check(day == first, "decisão administrativa fora do dia mensal")
        if action == "contratacao" and status == "aceita":
            identity = world, reason.rsplit("_", 1)[0]
            check(identity not in hires, "profissional contratado duas vezes")
            hires.add(identity)
        if status == "executada" and action in ("projeto_iniciado", "fabricacao", "projeto_concluido"):
            key = (world, row["team"], reason.split("_", 1)[0])
            expected = {"projeto_iniciado": None, "fabricacao": "projeto_iniciado", "projeto_concluido": "fabricacao"}
            check(projects.get(key) == expected[action], "etapas do projeto fora de ordem")
            projects[key] = action
        if action == "recuperacao" and status == "executada":
            if reason == "prazo_90_dias":
                recovery_entries.add((case, (world, row["team"])))
            elif reason == "obrigacoes_regularizadas":
                recovery_returns.add((case, (world, row["team"])))
        decisions[profile, action, status] += 1
        scenarios[case, action, status] += 1
        if status == "aceita":
            accepted[profile, action] += 1

    with (output / "por_perfil.csv").open("w", newline="", encoding="utf-8") as stream:
        writer = csv.writer(stream, lineterminator="\n")
        writer.writerow(["profile", "team_months", "action", "status", "count"])
        for (profile, action, status), count in sorted(decisions.items()):
            writer.writerow([PROFILES[profile], exposure[profile], action, status, count])
    with (output / "por_cenario.csv").open("w", newline="", encoding="utf-8") as stream:
        writer = csv.writer(stream, lineterminator="\n")
        writer.writerow(["scenario", "action", "status", "count"])
        for (case, action, status), count in sorted(scenarios.items()):
            writer.writerow([case, action, status, count])
    with (output / "evolucao_perfil_inicial.csv").open("w", newline="", encoding="utf-8") as stream:
        writer = csv.writer(stream, lineterminator="\n")
        writer.writerow(["scenario", "horizon", "tier", "initial_profile", "n", "cash_median_cents",
                         "tech_mean", "debt_max_cents", "supervised_end", "supervised_ever", "recoveries"])
        for (case, horizon, tier, profile), metrics in sorted(endpoints.items()):
            cash, tech, debts, current, ever, recoveries = zip(*metrics)
            writer.writerow([case, horizon, tier, PROFILES[profile], len(metrics), int(median(cash)),
                             f"{mean(tech):.3f}", max(debts), sum(current), sum(ever), sum(recoveries)])
    print(f"{len(cycles)} mundos, {sum(map(len, durations.values()))} ciclos, {sum(exposure.values())} equipes-mês")
    print(f"{len(histories)} registros de histórico e {sum(decisions.values())} decisões/eventos")
    for horizon, times in durations.items():
        print(f"{horizon:2} temporadas | n={len(times)} | p50={percentile(times, 50)} µs | "
              f"p95={percentile(times, 95)} µs | p99={percentile(times, 99)} µs | máx={max(times)} µs")
    check(supervision <= recovery_entries and recovery_returns == cleared, "supervisão e histórico mensal coerentes")
    print("Equipes-mundo supervisionadas:", dict(Counter(case for case, _ in recovery_entries)))
    print("Equipes-mundo com regularização:", dict(Counter(case for case, _ in recovery_returns)))
    print("Contratações:", len(hires))
    print("Perfil, exposição, projetos, jovens, patrocínios, contratações, investimento em centavos")
    for profile, name in enumerate(PROFILES):
        print(name, exposure[profile], *(accepted[profile, key] for key in
              ("projeto", "jovem", "patrocinio", "contratacao")), invest_by_profile[profile])
    evolution_chart(output, evolution)
    evolution_chart(output, technology, technology=True)
    profile_chart(output, accepted, exposure)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("csv", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)
    analyze(args.csv, args.output)
