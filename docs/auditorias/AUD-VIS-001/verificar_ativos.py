"""Verificação independente das cópias Git, dos ZIPs do Drive e das máscaras."""
import argparse
import csv
from collections import Counter
from hashlib import sha256
from io import BytesIO
import json
import re
from pathlib import Path
from zipfile import ZipFile

import numpy as np
from PIL import Image


def require(condition, context):
    if not condition:
        raise ValueError(context)


def by_name(paths):
    index = {}
    for path in paths:
        name = Path(path).name
        require(name not in index, f"Nome duplicado: {name}")
        index[name] = path
    return index


def check_blob(blob, record):
    name = record["file"]
    require(len(blob) == record["bytes"], f"Tamanho: {name}")
    require(sha256(blob).hexdigest() == record["sha256"], f"SHA-256: {name}")
    if "width" in record:
        with Image.open(BytesIO(blob)) as image:
            require(image.size == (record["width"], record["height"]), f"Dimensão: {name}")
            if "mode" in record:
                require(image.mode == record["mode"], f"Canais: {name}")
            image.verify()


def array(blob):
    with Image.open(BytesIO(blob)) as image:
        return np.asarray(image, dtype=np.int16)


def compare_manifests(root, archive, json_name, csv_name, sections, git_keys):
    manifest = json.loads((root / json_name).read_bytes())
    git_manifest_csv = (root / csv_name).read_bytes()
    require(json.loads(archive.read(json_name)) == manifest, f"JSON Drive difere: {root}")
    archive_csv = [p for p in archive.namelist() if Path(p).name == csv_name]
    if archive_csv:
        print(f"  CSV Git/Drive idêntico: {archive.read(archive_csv[0]) == git_manifest_csv}")
    else:
        print(f"  {csv_name} ausente do ZIP")
    items = manifest["items"]
    ids = {item.get("id", item.get("proposalId")) for item in items}
    require(len(ids) == len(items), f"IDs duplicados: {root}")
    git = by_name(p for p in root.rglob("*") if p.is_file() and p.suffix in {".svg", ".png"}
                  and (root.name == "propostas_r1" or "propostas_r1" not in p.parts))
    zipped = by_name(archive.namelist())
    records = {}
    compared = 0
    for item in items:
        for section in sections:
            for key, record in item[section].items():
                name = record["file"]
                check_blob(archive.read(zipped[name]), record)
                records[name] = record["sha256"]
                if git_keys(key):
                    check_blob(git[name].read_bytes(), record)
                    compared += 1
    rows = list(csv.DictReader(git_manifest_csv.decode().splitlines()))
    for field in ("path", "id"):
        require(len({row[field] for row in rows}) == len(rows), f"CSV duplicado: {field}")
    for row in rows:
        name = Path(row["path"]).name
        require(sha256(git[name].read_bytes()).hexdigest() == row["sha256"], f"CSV hash: {name}")
        if name in records:
            require(records[name] == row["sha256"], f"CSV diverge do JSON: {name}")
    print(f"  {len(items)} itens; {len(records)} arquivos JSON no ZIP; "
          f"{compared} cópias Git/ZIP; {len(rows)} linhas CSV verificadas")
    return manifest, git, zipped


def symbols(manifest, archive, zipped):
    totals = Counter()
    max_color_error = Counter()
    affected = Counter()
    visible_loss = Counter()
    for item in manifest["items"]:
        colors = np.array([hex_rgb(slot["sourceColor"]) for slot in item["slots"]])
        for size in (256, 512, 2048):
            files = item["files"]
            mask = array(archive.read(zipped[files[f"mask{size}"]["file"]]))
            rgba = array(archive.read(zipped[files[f"png{size}"]["file"]]))
            require(mask.shape == rgba.shape == (size, size, 4), "Símbolo fora de RGBA")
            alpha = mask[:, :, 3]
            require(np.array_equal(alpha, rgba[:, :, 3]), "Alfa difere do PNG colorido")
            require(np.any(alpha == 0) and np.any(alpha == 255) and np.any((alpha > 0) & (alpha < 255)),
                    "Cobertura integral, parcial e transparente esperadas")
            require(not np.any(mask[:, :, 2]) and not np.any(mask[alpha == 0, :3]),
                    "Canal B não nulo ou peso sob alfa zero")
            visible = mask[alpha > 0, :2]
            require(np.any(visible[:, 0]) and bool(np.any(visible[:, 1])) == (len(colors) == 2),
                    "Canais de máscara divergentes dos slots")
            sums = visible.sum(axis=1)
            require(np.all((sums >= 254) & (sums <= 256)), "Soma R+G fora de 255 ± 1")
            low, high = np.count_nonzero(sums == 254), np.count_nonzero(sums == 256)
            totals[size, 254] += int(low)
            totals[size, 256] += int(high)
            if low or high:
                ident = item.get("id", item.get("proposalId"))
                print(f"  {ident} {size}: soma 254={low}; soma 256={high}")
            prediction = visible[:, :len(colors)] @ colors / sums[:, None]
            covered_alpha = alpha[alpha > 0]
            error = np.abs(np.rint(prediction) - rgba[alpha > 0, :3]).max(axis=1)
            for threshold in (1, 64, 128, 255):
                bucket = error[covered_alpha >= threshold]
                max_color_error[size, threshold] = max(max_color_error[size, threshold], int(bucket.max()))
                affected[size, threshold] += int(np.count_nonzero(bucket > 3))
            weighted = error * covered_alpha / 255
            visible_loss[size] = max(visible_loss[size], float(weighted.max()))
            if size == 256 and error.max() > 32:
                i = error.argmax()
                y, x = np.argwhere(alpha > 0)[i]
                ident = item.get("id", item.get("proposalId"))
                print(f"  {ident} 256 ({x},{y}): erro RGB={error[i]:.0f}/255, alfa={covered_alpha[i]}/255")
    for size in (256, 512, 2048):
        print(f"  {size}: Σ254={totals[size, 254]}, Σ256={totals[size, 256]}, "
              f"erro RGB máximo ponderado pelo alfa={visible_loss[size]:.2f}/255")
        for threshold in (1, 64, 128, 255):
            print(f"    A >= {threshold}: erro RGB máximo={max_color_error[size, threshold]}/255, "
                  f"{affected[size, threshold]} texels com erro > 3/255")


def hex_rgb(color):
    return [int(color[i:i + 2], 16) for i in (1, 3, 5)]


def luminance(rgb):
    srgb = np.asarray(rgb) / 255.0
    linear = np.where(srgb <= 0.04045, srgb / 12.92, ((srgb + 0.055) / 1.055) ** 2.4)
    return linear @ [0.2126, 0.7152, 0.0722]


def contrast(first, second):
    return (np.maximum(first, second) + 0.05) / (np.minimum(first, second) + 0.05)


def inspect_numbers(manifest, git, lab, output):
    lab_assets = (lab / "lab_assets.gd").read_text()
    palette_lines = lab_assets.split("const PALETTES := [")[1].split("\n]")[0]
    palettes = [json.loads(line.strip().rstrip(",")) for line in palette_lines.splitlines() if line.strip()]
    backgrounds = ["#0E1726", "#F2F2F2", "#7A7A7A"]
    verdicts = Counter()
    symbol_lines = lab_assets.split("const SYMBOLS := [")[1].split("\n]")[0]
    layer_counts = [1 if value == "false" else 2 for value in re.findall(r'"two": (true|false)', symbol_lines)]
    for layers in layer_counts:
        for background in backgrounds:
            for palette in palettes[:2]:
                ratios = [contrast(luminance(hex_rgb(c)), luminance(hex_rgb(background)))
                          for c in palette["sym"][:layers]]
                verdicts["ok" if min(ratios) >= 3 else "invisível" if max(ratios) < 3 else "atenção"] += 1
    print(f"  Contraste símbolos ({len(layer_counts)} do LAB): {dict(verdicts)}")
    result = []
    for item in manifest["items"]:
        name = item["runtime"]["maskRgb1024"]["file"]
        image = array(git[name].read_bytes())
        for band_index, band in enumerate(("left", "top", "right")):
            u0, v0, u1, v1 = manifest["decalZones"]["zones"][band]["number"]
            x0, x1 = round(1024 * u0), round(1024 * u1)
            y0, y1 = round(1024 * (band_index + v0) / 3), round(1024 * (band_index + v1) / 3)
            zone = image[y0:y1, x0:x1]
            weights = zone / zone.sum(axis=2, keepdims=True)
            for palette in palettes:
                paint = luminance(weights @ np.array([hex_rgb(c) for c in palette["c"]]))
                low = float(np.mean(contrast(paint, luminance(hex_rgb(palette["num"]))) < 3))
                black = float(np.mean(contrast(paint, 0) < 3))
                white = float(np.mean(contrast(paint, 1) < 3))
                result.append((item["id"], band, palette["name"], low, black, white))
    with output.open("w", newline="") as file:
        writer = csv.writer(file, lineterminator="\n")
        writer.writerow(("id", "faixa", "paleta", "fracao_menor_3", "preto_menor_3", "branco_menor_3"))
        for ident, band, palette, *fractions in result:
            writer.writerow((ident, band, palette, *(f"{fraction:.6f}" for fraction in fractions)))
    print(f"  Números: {len(result)} zonas-paleta, {sum(row[3] > 0 for row in result)} com falha parcial/total, "
          f"{sum(row[3] == 1 for row in result)} com falha total, "
          f"{sum(min(row[4:]) > 0 for row in result)} com falha mesmo escolhendo preto/branco único")


def liveries(manifest, archive, zipped):
    for size, section in ((1024, "runtime"), (4096, "master")):
        sums = Counter()
        for item in manifest["items"]:
            files = item[section]
            rgb = array(archive.read(zipped[files[f"maskRgb{size}"]["file"]]))
            require(rgb.shape == (size, size, 3), "Máscara de pintura fora de RGB")
            for slot_index, slot in enumerate(("primary", "secondary", "tertiary")):
                channel = array(archive.read(zipped[files[f"mask_{slot}_{size}"]["file"]]))
                require(np.array_equal(channel, rgb[:, :, slot_index]), f"Canal divergente: {item['id']} {slot}")
                require(np.any(channel), f"Canal vazio: {item['id']} {slot}")
            weight = rgb.sum(axis=2)
            require(np.all(np.abs(weight - 255) <= (size == 1024)), "Soma RGB inválida")
            for value in range(254, 257):
                sums[value] += int(np.count_nonzero(weight == value))
        print(f"  {size} (10 padrões): Σ254={sums[254]}, Σ255={sums[255]}, Σ256={sums[256]}")


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    for arg in ("pr63", "pr67", "lab", "zip63", "zipr1", "zip67", "contraste"):
        cli.add_argument(arg, type=Path)
    args = cli.parse_args()
    manifests = [
        ("PROD-003", args.pr63, args.zip63, "manifest.json", "MANIFEST.csv", ("files",), symbols),
        ("PROD-003 R1", args.pr63 / "propostas_r1", args.zipr1, "manifest_r1.json", "MANIFEST_R1.csv",
         ("files",), symbols),
        ("PROD-004", args.pr67, args.zip67, "manifest.json", "MANIFEST.csv", ("master", "runtime"), liveries),
    ]
    git_indexes = []
    for label, root, zip_path, js, cs, sections, pixel_check in manifests:
        print(f"{label} — ZIP SHA-256 {sha256(zip_path.read_bytes()).hexdigest()}")
        with ZipFile(zip_path) as archive:
            require(archive.testzip() is None, f"CRC do ZIP: {label}")
            git_keys = lambda key: key == "svg" or "256" in key or "1024" in key
            manifest, git, zipped = compare_manifests(root, archive, js, cs, sections, git_keys)
            pixel_check(manifest, archive, zipped)
        git_indexes.append(git)
    copies = 0
    for directory, index in zip(("prod003", "prod004"), (git_indexes[0], git_indexes[2])):
        folder = args.lab / directory
        for row in csv.DictReader((folder / "PROVENIENCIA.csv").read_text().splitlines()):
            name = row["arquivo"]
            blob = (folder / name).read_bytes()
            require(blob == index[name].read_bytes(), f"Cópia LAB difere do Git: {name}")
            require(sha256(blob).hexdigest() == row["sha256"], f"CSV LAB hash: {name}")
            copies += 1
    print(f"VIS-LAB-001: {copies} cópias idênticas às fontes Git e ao CSV de proveniência")
    inspect_numbers(manifest, git, args.lab, args.contraste)


if __name__ == "__main__":
    main()
