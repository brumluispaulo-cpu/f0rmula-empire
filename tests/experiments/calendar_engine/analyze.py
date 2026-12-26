"""Valida a evidência LAB-005 e gera tabelas e gráficos com a biblioteca padrão."""
import argparse
from collections import Counter
import csv
from hashlib import sha256
import gzip
from html import escape
from itertools import accumulate, groupby
import json
from pathlib import Path
import re
import shutil
from statistics import median
from tempfile import TemporaryDirectory

DAY = 86400
YEAR = 365 * DAY
SEEDS = (91037, 91039, 91043, 91049, 91057)
HORIZONS = (1, 5, 10, 30, 100)
MONTHS = (31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31)
SPORTS = ("preparacao", "treino_1", "treino_2", "quali", "corrida")
CLOSING = ("classificacao_anual", "premiacoes", "multas", "bonus",
           "envelhecimento", "transicoes", "contratos", "abertura")
ORDER = ("conclusao", "vencimento", "quitacao", "recuperacao", *CLOSING,
         "anuncio", "regulamento", "folha", "rivais", "automatico", *SPORTS, "gate_anual")
HEADERS = {
    "runs": "seed category stress horizon turns events gates progress_s snapshot_bytes digest now phase saves",
    "seasons": "seed category stress season events gates gp1 gp2 gp3 turns progress_s",
    "events": "seed category stress season id at kind gp_category gp track duration obligation",
    "timing": "seed category stress season batches p50_us p95_us p99_us max_us",
    "reference": "engine seconds events scanned elapsed_us",
}
DIGEST = re.compile(r"[a-f0-9]{64}")


def require(condition, message):
    if not condition:
        raise ValueError(message)


def payload(root, name):
    raw = root / f"{name}.csv"
    compressed = raw.with_suffix(".csv.gz")
    require(raw.exists() != compressed.exists(), f"{name}: esperado um CSV")
    return raw.read_bytes() if raw.exists() else gzip.decompress(compressed.read_bytes())


def read_set(root):
    marker = json.loads((root / "complete.json").read_bytes())
    require(set(marker) == {"schema", "sha256"} and type(marker["schema"]) is int
            and marker["schema"] == 1 and set(marker["sha256"]) == set(HEADERS), "manifesto incompatível")
    files = {}
    for name in HEADERS:
        data = payload(root, name)
        require(sha256(data).hexdigest() == marker["sha256"][name], f"{name}: SHA-256 divergente")
        require(data.endswith(b"\n"), f"{name}: fim de linha ausente")
        files[name] = data
    return files


def rows(files, name):
    source = csv.reader(files[name].decode("utf-8").splitlines(), strict=True)
    header = HEADERS[name].split()
    require(next(source, None) == header, f"{name}: cabeçalho")
    for line in source:
        require(len(line) == len(header), f"{name}: número de colunas")
        yield line


def keyed(files, name):
    result = {}
    for row in rows(files, name):
        key = nums(row[:4])
        require(key not in result, f"{name}: chave duplicada {key}")
        result[key] = row[4:]
    return result


def nums(fields):
    for value in fields:
        require(re.fullmatch(r"0|[1-9][0-9]*", value), f"inteiro inválido: {value!r}")
    return tuple(map(int, fields))


def expected_events(seed, stress, season):
    """Reconstrói as fixtures a partir do contrato deste experimento, sem chamar Godot."""
    base = (season - 1) * YEAR
    prefix = f"{season:03d}"
    events = []

    def add(event_id, at, kind, *data, debt=""):
        events.append((event_id, str(base + at), kind, *(map(str, data) if data else ("",) * 4), debt))

    state = seed + (season - 1) // 5
    while True:
        state = state * 48271 % 2147483647
        if state <= 2147483646 - 2147483646 % 48:
            break
    shift = (state - 1) % 48
    for category in range(1, 4):
        for slot in range(24):
            gp = slot + 1
            track = ((slot + 16 * (category - 1)) * 5 + shift) % 48 + 1
            sunday = 62 + slot * 39 // 23 * 7
            night = (track + category) % 7 == 0
            sessions = zip(SPORTS, (3, 2, 2, 1, 0), (9, 11, 15, 14, 20 if night else 14),
                           (0, 2100, 2100, 3540, 5400), strict=True)
            for kind, days, hour, length in sessions:
                add(f"{prefix}/{category}/{gp:02d}/{kind}", (sunday - days) * DAY + hour * 3600,
                    kind, category, gp, track, length)
    for month, offset in enumerate(accumulate(MONTHS, initial=0), 1):
        if month > 12:
            break
        for kind in ("folha", "rivais"):
            add(f"{prefix}/{kind}/{month:02d}", offset * DAY, kind)
        for index in range(8 if stress else 1):
            add(f"{prefix}/auto/{month:02d}/{index:02d}", offset * DAY + (index + 1) * 3701, "automatico")
    debt = f"{prefix}/fatura"
    add(f"{debt}/vencimento", 31 * DAY, "vencimento", debt=debt)
    add(f"{debt}/recuperacao", 121 * DAY, "recuperacao", debt=debt)
    if season % 2 == 0:
        add(f"{debt}/quitacao", 121 * DAY, "quitacao", debt=debt)
    for index in range(12 if stress else 2):
        add(f"fim/{prefix}-a{index:02d}", 49 * 3600 + 371 * index, "conclusao")
    if season % 5 == 0:
        add(f"{prefix}/anuncio", YEAR - DAY, "anuncio")
    if season > 1 and season % 5 == 1:
        add(f"{prefix}/regulamento", 0, "regulamento")
    if stress:
        add(f"{prefix}/gate_anual", YEAR - 7200, "gate_anual")
    for kind in CLOSING:
        add(f"{prefix}/{kind}", YEAR, kind)
    return sorted(events, key=lambda row: (int(row[1]), ORDER.index(row[2]), row[0]))


def validate(files, replay=False):
    last = 5 if replay else 100
    seeds = SEEDS[:1] if replay else SEEDS
    scenarios = [(seed, index % 3 + 1, stress) for index, seed in enumerate(seeds) for stress in (0, 1)]
    season_keys = {(*case, season) for case in scenarios for season in range(1, last + 1)}
    checkpoints = {(*case, year) for case in scenarios for year in HORIZONS if year <= last}
    seasons = keyed(files, "seasons")
    timing = keyed(files, "timing")
    runs = keyed(files, "runs")
    require(seasons.keys() == timing.keys() == season_keys, "cobertura anual incompleta")
    require(runs.keys() == checkpoints, "horizontes incompletos")

    trace = groupby(rows(files, "events"), key=lambda row: nums(row[:4]))
    distribution = {0: Counter(), 1: Counter()}
    previous_digests = set()
    for case in scenarios:
        total = [0] * 4
        gate_count = 120 + case[2]
        progress = sum(49 * 3600 + 371 * i for i in range(12 if case[2] else 2))
        for season in range(1, last + 1):
            key = (*case, season)
            event_key, group = next(trace, (None, ()))
            require(event_key == key, f"events: cobertura fora de ordem {key}")
            expected = expected_events(case[0], case[2], season)
            actual = [tuple(row[4:]) for row in group]
            require(actual == expected, f"events: conteúdo, data, ID ou ordem inválida em {key}")
            distribution[case[2]].update(row[2] for row in actual)
            events, gates, gp1, gp2, gp3, turns, progress_s = nums(seasons[key])
            require((events, gates, gp1, gp2, gp3, progress_s) ==
                    (len(actual), gate_count, 24, 24, 24, progress), f"seasons: contagem divergente {key}")
            require(turns >= (YEAR + 259199) // 259200, f"seasons: turnos insuficientes {key}")
            batches, p50, p95, p99, maximum = nums(timing[key])
            require(batches == turns + gates and p50 <= p95 <= p99 <= maximum,
                    f"timing: distribuição inválida {key}")
            total = [a + b for a, b in zip(total, (turns, events, gates, progress_s), strict=True)]
            if key in runs:
                a, b, c, d, size, digest, now, phase, saves = runs[key]
                require(list(nums((a, b, c, d))) == total and nums((size,))[0] > 0
                        and nums((now, saves)) == (season * YEAR, season * 24) and phase == "gerenciamento"
                        and DIGEST.fullmatch(digest) and digest not in previous_digests, f"runs: estado inválido {key}")
                previous_digests.add(digest)
    require(next(trace, None) is None, "events: linhas excedentes")
    reference = list(rows(files, "reference"))
    require(len(reference) == 2 and [row[0] for row in reference] == ["varredura", "cursor"], "reference: métodos")
    for row in reference:
        seconds, events, scanned, elapsed = nums(row[1:])
        require((seconds, events) == (YEAR, 404) and scanned >= events and elapsed > 0, "reference: métricas")
    return distribution, runs, timing


def compare_replay(full, replay):
    prefix = f"{SEEDS[0]},1,".encode()
    for name in ("runs", "seasons", "events"):
        expected = [full[name].splitlines(keepends=True)[0]]
        for line in full[name].splitlines(keepends=True)[1:]:
            if line.startswith(prefix) and int(line.split(b",", 4)[3]) <= 5:
                expected.append(line)
        require(b"".join(expected) == replay[name], f"replay diverge byte a byte: {name}")
    print("PASS replay byte a byte: runs, seasons e events (semente 91037, 5 temporadas, normal e estresse)")


def compare_original(original_root, round_two, mode):
    original = read_set(original_root / mode)
    for name in ("runs", "seasons", "events"):
        require(original[name] == round_two[name], f"{mode}: divergência com a primeira rodada em {name}")
    print(f"PASS {mode} da rodada 2 idêntico à rodada 1: runs, seasons e events")


def chart(path, title, unit, groups):
    width, row_height, pad = 840, 42, 185
    height = 115 + row_height * len(groups)
    top = max(max(values) for _, values in groups)
    parts = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" viewBox="0 0 {width} {height}" role="img">',
             f"<title>{escape(title)}</title>",
             f'<rect width="{width}" height="{height}" fill="#f5f7fb"/>',
             f'<text x="22" y="34" font-size="23" font-weight="bold">{escape(title)}</text>',
             f'<text x="22" y="59" font-size="13">{escape(unit)} · azul: normal · laranja: estresse</text>']
    for index, (label, values) in enumerate(groups):
        y = 78 + index * row_height
        parts.append(f'<text x="22" y="{y + 16}" font-size="14">{escape(label)}</text>')
        for offset, (color, value) in enumerate(zip(("#2364aa", "#a84717"), values, strict=True)):
            bar = round(value / top * 550)
            pos = y + offset * 16
            parts.extend((f'<rect x="{pad}" y="{pos}" width="{bar}" height="12" fill="{color}"/>',
                          f'<text x="{pad + bar + 5}" y="{pos + 11}" font-size="12">{value}</text>'))
    path.write_text("\n".join(parts + ["</svg>", ""]), encoding="utf-8")


def render(output, data):
    distribution, runs, timing = data
    output.mkdir(parents=True, exist_ok=True)
    groups = [
        ("Sessões e preparação", SPORTS), ("Folha e rivais", ("folha", "rivais")),
        ("Automáticos extras", ("automatico",)), ("Conclusões", ("conclusao",)),
        ("Obrigações", ("vencimento", "recuperacao", "quitacao")),
        ("Fechamento anual", CLOSING), ("Anúncio e aplicação", ("anuncio", "regulamento")),
        ("Gates anuais", ("gate_anual",)),
    ]
    chart(output / "eventos.svg", "Eventos por tipo e carga", "Total em 500 temporadas por carga",
          [(label, [sum(distribution[load][kind] for kind in kinds) for load in (0, 1)]) for label, kinds in groups])
    stats = [(label, [int(median(int(row[index]) for key, row in timing.items() if key[2] == load))
                      for load in (0, 1)]) for index, label in enumerate(("p50", "p95", "p99"), 1)]
    chart(output / "latencia.svg", "Latência por comando", "µs · mediana dos percentis de cada temporada", stats)
    with (output / "horizontes.csv").open("w", newline="", encoding="utf-8") as target:
        writer = csv.writer(target, lineterminator="\n")
        writer.writerow(HEADERS["runs"].split())
        writer.writerows([*key, *row] for key, row in sorted(runs.items()))
    for load in (0, 1):
        max_us = max(int(row[4]) for key, row in timing.items() if key[2] == load)
        selected = [row for key, row in runs.items() if key[2:] == (load, 100)]
        print(f"carga={load} eventos={distribution[load].total()} latências={[(label, vals[load]) for label, vals in stats]}"
              f" máximo_us={max_us} snapshot_bytes={min(int(r[4]) for r in selected)}..{max(int(r[4]) for r in selected)}")


def negative_tests(root, evidence):
    def reject(label, check):
        try:
            check()
        except (ValueError, OSError, EOFError, csv.Error):
            print(f"PASS evidência rejeitada: {label}")
        else:
            raise AssertionError(f"evidência corrompida aceita: {label}")

    with TemporaryDirectory() as temp:
        folder = Path(temp)
        for name in HEADERS:
            (folder / f"{name}.csv").write_bytes(evidence[name])
        shutil.copy(root / "complete.json", folder)
        (folder / "reference.csv").write_bytes(evidence["reference"][:-8])
        reject("truncamento com manifesto original", lambda: read_set(folder))
    source = evidence["events"].splitlines(keepends=True)
    for column, replacement, label in [(4, b"id adulterado", "ID inválido"), (5, b"-1", "data inválida"),
                                       (7, b"4", "categoria inválida")]:
        corrupt = source.copy()
        fields = corrupt[1].rstrip(b"\n").split(b",")
        fields[column] = replacement
        corrupt[1] = b",".join(fields) + b"\n"
        reject(label, lambda: validate({**evidence, "events": b"".join(corrupt)}, replay=True))
    reject("evento ausente", lambda: validate({**evidence, "events": b"".join(source[:1] + source[2:])}, replay=True))
    reject("contagem incompleta", lambda: validate({**evidence, "seasons": evidence["seasons"].splitlines(keepends=True)[0]}, replay=True))
    reject("estado inválido", lambda: validate({**evidence, "runs": evidence["runs"].replace(b",gerenciamento,", b",pausada,", 1)}, replay=True))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("evidence", type=Path)
    parser.add_argument("--replay", type=Path)
    parser.add_argument("--graphs", type=Path)
    parser.add_argument("--original", type=Path, help="evidências da primeira rodada contendo full e replay")
    args = parser.parse_args()
    full = read_set(args.evidence)
    stats = validate(full)
    if args.original:
        compare_original(args.original, full, "full")
    print("PASS manifesto e cobertura: 10 trajetórias, 1.000 temporadas, 50 checkpoints")
    if args.replay:
        replay = read_set(args.replay)
        validate(replay, replay=True)
        if args.original:
            compare_original(args.original, replay, "replay")
        compare_replay(full, replay)
        negative_tests(args.replay, replay)
    if args.graphs:
        render(args.graphs, stats)


if __name__ == "__main__":
    main()
