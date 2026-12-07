"""Conferência dos CSVs e gráficos do LAB-004 usando apenas a biblioteca padrão."""

import argparse
from collections import Counter, defaultdict
import csv
import gzip
import hashlib
import json
from html import escape
from pathlib import Path
from statistics import mean, median

PROFILES = ("Inovadora", "Conservadora", "Agressiva", "Formadora", "Comercial", "Equilibrada")
SCENARIOS = ("semelhantes", "desiguais", "perda_patrocinio", "crise", "resultado_fraco", "conservadora_fixa")
HORIZONS = (1, 5, 10, 30)
MONTH_LENGTHS = (31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31)
DAYS = (0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334)
COLORS = ("#20726a", "#375c9f", "#b4564c", "#78528f", "#98741e", "#56667a")


FILES = ("decisions", "monthly", "timing", "history")
ADMIN = {"contratacao", "credito", "mudanca_perfil", "investidor", "patrocinio", "projeto",
         "pesquisa", "academia", "fabrica", "jovem", "reestruturar", "vender", "suspender_opcionais"}
EXECUTION = {"obra_concluida", "projeto_iniciado", "fabricacao", "projeto_concluido", "graduacao", "recuperacao"}


def stream_for(folder, name, binary=False):
    plain = folder / f"{name}.csv"
    options = {} if binary else {"encoding": "utf-8", "newline": ""}
    if plain.exists():
        return plain.open("rb" if binary else "r", **options)
    return gzip.open(plain.with_suffix(".csv.gz"), "rb" if binary else "rt", **options)


def verify_manifest(folder):
    marker = folder / "complete.json"
    check(marker.is_file(), "conjunto sem manifesto de conclusão")
    manifest = json.loads(marker.read_text(encoding="utf-8"))
    hashes = manifest.get("sha256", {})
    check(manifest.get("schema") == 2 and set(hashes) == set(FILES), "manifesto inválido")
    for name in FILES:
        with stream_for(folder, name, binary=True) as stream:
            digest = hashlib.file_digest(stream, "sha256").hexdigest()
        check(digest == hashes[name], f"hash divergente em {name}")


def read(folder, name):
    with stream_for(folder, name) as stream:
        for row in csv.DictReader(stream):
            check(None not in row and None not in row.values(), f"linha truncada ou excedente em {name}")
            yield row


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
        areas.append(text(32 + i * 156, 460, case.replace("_", " "), color=color))
    if technology:
        svg(output / "tecnologia_por_cenario.svg", "Evolução tecnológica na F3000",
            "Média do indicador experimental no fim de cada horizonte · cinco mundos até ano 10, um no ano 30", areas)
    else:
        svg(output / "caixa_por_cenario.svg", "Evolução do caixa na F3000",
            "Mediana em US$ milhões nominais no fim de cada horizonte · cinco mundos até ano 10, um no ano 30", areas)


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


def validate_event(row, observed):
    world, month, day, profile = (int(row[key]) for key in ("world", "month", "day", "profile"))
    check(month >= 1 and (world, month, row["team"]) in observed and 0 <= profile < len(PROFILES),
          "evento fora do mundo, mês, equipe ou perfil")
    action, reason, status = (row[key] for key in ("action", "reason", "status"))
    check(bool(reason), "decisão sem motivo")
    int(row["cents_or_indicator"])
    first = (month - 1) // 12 * 365 + DAYS[(month - 1) % 12] + 1
    check(first <= day < first + MONTH_LENGTHS[(month - 1) % 12], "evento fora do calendário")
    if action in ADMIN:
        check(status in ("aceita", "recusada") and day == first, "decisão administrativa inválida")
    else:
        check(action in EXECUTION and (status == "executada" or (action == "fabricacao" and status == "recusada")),
              "ação ou status desconhecido")
    if action == "recuperacao":
        check(reason in ("prazo_90_dias", "obrigacoes_regularizadas"), "motivo de recuperação inválido")
    return world, month, day, profile, action, status, reason


def analyze(folder, output):
    verify_manifest(folder)
    cycles = {}
    durations = defaultdict(list)
    cohort = Counter()
    for row in read(folder, "timing"):
        world, month, horizon = (int(row[key]) for key in ("world", "month", "horizon"))
        identity = (row["scenario"], horizon, int(row["seed"]), int(row["active_tier"]))
        check(identity[3] in (1, 2, 3) and 0 <= int(row["cycle_us"]), "metadados de benchmark")
        prior = cycles.get(world, (identity, 0))
        check(prior == (identity, month - 1) and month <= horizon * 12, "benchmark fora de sequência")
        cycles[world] = (identity, month)
        durations[horizon].append(int(row["cycle_us"]))
    pairs = defaultdict(set)
    for (case, horizon, seed, active), month in cycles.values():
        check(month == horizon * 12, "horizonte incompleto")
        cohort[case, horizon] += 1
        pairs[case].add((seed, active, horizon))
    check(cohort == Counter({(case, horizon): n for case in SCENARIOS for horizon, n in [(10, 4), (30, 1)]}), "matriz de mundos")
    check(len(pairs["semelhantes"]) == 5 and all(len({key[0] for key in values}) == 5 and values == pairs["semelhantes"] for values in pairs.values()), "pareamento de sementes, categoria e horizonte")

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
    observed = {}
    cutoff_rows = {}
    closing_ranks = defaultdict(set)
    for row in read(folder, "monthly"):
        world, month, profile = (int(row[key]) for key in ("world", "month", "profile"))
        identity, max_month = cycles[world]
        case, horizon, seed, active = identity
        check((row["scenario"], int(row["horizon"]), int(row["seed"]), int(row["active_tier"])) == identity, "metadados inconsistentes")
        key = (world, row["team"])
        cash = int(row["cash"])
        opening = int(row["cash_open"])
        check(0 <= cash == opening + int(row["credits"]) - int(row["debits"]), "conservação de caixa")
        check(0 <= int(row["used"]) + int(row["reserved"]) <= int(row["cap"]), "consumo e reserva de teto")
        check(0 <= int(row["pilots"]) <= 3 and 0 <= int(row["youth"]) <= 4, "vagas")
        debt, debt_open, overdue, overdue_open, used, cap_open = (int(row[k]) for k in
            ("debt", "debt_open", "overdue", "overdue_open", "used", "cap_open"))
        check(debt == debt_open + int(row["borrowed"]) - int(row["principal_paid"]) >= 0, "conservação de dívida")
        check(overdue == overdue_open + int(row["billed"]) - int(row["settled"]) >= 0, "conservação de obrigações")
        check(used == cap_open + int(row["regulated_spent"]) >= 0, "conservação do teto consumido")
        check(all(0 <= int(row[field]) <= 100_000_000_000_000 for field in
            ("borrowed", "principal_paid", "billed", "settled", "credits", "debits", "reserved",
             "cash_open", "debt_open", "overdue_open", "cap_open", "regulated_spent")), "domínio financeiro")
        tier = int(row["tier"])
        check(tier in (1, 2, 3) and 0 <= profile < len(PROFILES)
              and row["team"] in {f"{tier}-{i:02d}" for i in range(1, (16, 14, 12)[tier - 1] + 1 - int(tier == active))},
              "equipe ou perfil fora do domínio")
        previous = state.get(key, (0, opening, 0, 0, 0))
        check(previous[:4] == (month - 1, opening, debt_open, overdue_open) and month <= max_month
              and cap_open == (0 if (month - 1) % 12 == 0 else previous[4]), "ciclo da equipe fora de sequência")
        state[key] = (month, cash, debt, overdue, used)
        check(row["supervised"] in ("0", "1"), "regime desconhecido")
        observed[world, month, row["team"]] = (profile, row["supervised"] == "1", int(row["recoveries"]), int(row["produced"]))
        monthly_counts[world, month, int(row["tier"]), int(row["active_tier"])] += 1
        exposure[profile] += 1
        invest_by_profile[profile] += int(row["investment"])
        if month == 1:
            initial_profile[key] = int(row["initial_profile"])
        check(0 <= initial_profile[key] < len(PROFILES) and int(row["initial_profile"]) == initial_profile[key], "perfil inicial mutável")
        if month % 12 == 0 and month // 12 in HORIZONS:
            group = (case, month // 12, tier, initial_profile[key])
            endpoints[group].append((cash, int(row["tech"]), int(row["debt"]), int(row["supervised"]),
                                     int((case, key) in supervision or int(row["supervised"]) > 0),
                                     int(row["recoveries"])))
        if int(row["supervised"]):
            supervision.add((case, key))
        if int(row["recoveries"]):
            cleared.add((case, key))
        if month % 12 == 0 and month // 12 in HORIZONS:
            year_cut = month // 12
            cutoff_rows[case, seed, active, year_cut, row["team"]] = (
                cash, int(row["tech"]), debt, profile, int(row["recoveries"]))
            if tier == 1:
                evolution[case, year_cut].append(cash)
                technology[case, year_cut].append(int(row["tech"]))
        if month % 12 == 0:
            ranks = closing_ranks[world, month, tier]
            rank = int(row["rank"])
            check(1 <= rank <= (16, 14, 12)[tier - 1] and rank not in ranks, "classificação anual impossível")
            ranks.add(rank)
            yearly[world, row["team"], month // 12] = (row["rank"], row["titles"], row["profile"])
    check(len(state) == 41 * len(cycles) and all(cycles[w][1] == value[0] for (w, _team), value in state.items()),
          "equipes preservadas até o horizonte")
    check(len(monthly_counts) == sum(map(len, durations.values())) * 3, "três divisões a cada ciclo")
    for (_world, _month, tier, active), count in monthly_counts.items():
        check(count == (16, 14, 12)[tier - 1] - int(tier == active), "grids regulamentares e vaga pública")

    histories = set()
    closing_pilots = defaultdict(set)
    for row in read(folder, "history"):
        item = (int(row["world"]), row["team"], int(row["year"]))
        check(item not in histories and yearly.get(item) == (row["rank"], row["titles"], row["profile"]),
              "histórico anual coerente")
        pilots = row["pilots"].split("|") if row["pilots"] else []
        owned = closing_pilots[item[0], item[2]]
        check(len(pilots) <= 3 and len(set(pilots)) == len(pilots) and not owned.intersection(pilots),
              "pilotos anuais incompatíveis com exclusividade")
        owned.update(pilots)
        histories.add(item)
    check(histories == yearly.keys(), "histórico anual completo")

    decisions = Counter()
    accepted = Counter()
    scenarios = Counter()
    hires = set()
    projects = {}
    recovery_entries = set()
    recovery_returns = set()
    event_state = {}
    last_day = {}
    changed = Counter()
    entries_by_team = Counter()
    for row in read(folder, "decisions"):
        world, month, day, profile, action, status, reason = validate_event(row, observed)
        case = cycles[world][0][0]
        check(last_day.get(world, 0) <= day, "eventos fora de ordem")
        last_day[world] = day
        key = (world, month, row["team"])
        team_key = (world, row["team"])
        previous = observed.get((world, month - 1, row["team"]), (initial_profile[team_key], False, 0, 0))
        live_profile, supervised, returns, produced = event_state.get(key, previous)
        check(live_profile == profile, "perfil do evento diverge do perfil vigente")
        current = live_profile
        if action == "mudanca_perfil":
            current = int(row["cents_or_indicator"])
            check(0 <= current < len(PROFILES) and current != live_profile and status == "aceita", "transição inválida")
            changed[world, row["team"]] += 1
        if action == "recuperacao":
            enters = reason == "prazo_90_dias"
            check(enters != supervised, "transição de recuperação inválida")
            supervised = enters
            returns += int(not enters)
            entries_by_team[case, team_key] += int(enters)
        if action == "projeto_concluido":
            produced += 1
        event_state[key] = (current, supervised, returns, produced)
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

    check(event_state == observed, "projeção dos eventos não reproduz perfil, recuperação e produção mensais")
    check(supervision <= recovery_entries and recovery_returns == cleared, "supervisão e histórico mensal coerentes")
    with (output / "pareamento.csv").open("w", newline="", encoding="utf-8") as stream:
        writer = csv.writer(stream, lineterminator="\n")
        writer.writerow(["scenario", "seed", "active_tier", "year", "team", "cash_delta_cents",
                         "tech_delta", "debt_delta_cents", "profile_base", "profile_case", "recoveries_delta"])
        effects = defaultdict(list)
        for (case, seed, active, year, team), val in sorted(cutoff_rows.items()):
            if case == "semelhantes":
                continue
            base = cutoff_rows["semelhantes", seed, active, year, team]
            delta = [val[i] - base[i] for i in (0, 1, 2, 4)]
            writer.writerow([case, seed, active, year, team, *delta[:3], base[3], val[3], delta[3]])
            if year == 10 and team.startswith("1-"):
                effects[case].append(delta)
        print("Ano 10, F3000, mediana delta de caixa US$ mi / tecnologia / dívida US$ mi")
        for case, data in effects.items():
            cash, tech, debt, _ = zip(*data)
            print(case, round(median(cash) / 100_000_000, 3), median(tech), round(median(debt) / 100_000_000, 3))
    print("Mudanças de perfil:", sum(changed.values()), "| reincidentes:", sum(n > 1 for n in entries_by_team.values()))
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
