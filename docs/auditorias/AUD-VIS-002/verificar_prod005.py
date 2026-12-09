"""Verifica matrizes Drive e derivados Git do PROD-005; inventaria zonas de aplicação."""
import argparse
import csv
from hashlib import sha256
import json
from pathlib import Path

import numpy as np
from PIL import Image

SLOTS = ("primary", "secondary", "tertiary")


def require(condition, message):
    if not condition:
        raise ValueError(message)


def validate(path, record):
    raw = path.read_bytes()
    require(len(raw) == record["bytes"], f"Tamanho: {path}")
    require(sha256(raw).hexdigest() == record["sha256"], f"Hash: {path}")
    if "width" in record:
        with Image.open(path) as im:
            require((im.size, im.mode) == ((record["width"], record["height"]), record["mode"]),
                    f"Dimensão/modo: {path}")
            im.verify()


def pixels(path):
    with Image.open(path) as im:
        return np.array(im, dtype=np.uint8)


def mask_data(item, section, root, size, uniform):
    records = item[section]
    key = f"maskRgba{size}" if uniform else f"maskRgb{size}"
    packed = pixels(root / records[key]["file"])
    color = packed[:, :, :3]
    require(np.all(color.sum(axis=2, dtype=np.uint16) == 255), f"Soma de pesos: {key}")
    for i, slot in enumerate(SLOTS):
        channel = pixels(root / records[f"mask_{slot}_{size}"]["file"])
        require(np.any(channel) and np.array_equal(channel, color[:, :, i]), f"Canal {slot}: {key}")
    coverage = None
    if uniform:
        coverage = pixels(root / records[f"maskShape{size}"]["file"])
        require(np.array_equal(coverage, packed[:, :, 3]), f"Alfa diverge da shape: {key}")
        require(np.any(coverage == 0) and np.any(coverage == 255)
                and np.any((coverage > 0) & (coverage < 255)), f"Cobertura incompleta: {key}")
    return color, coverage


def max_derivation_error(hi, low):
    h, w = low.shape[:2]
    shape = (h, 4, w, 4) + low.shape[2:]
    averages = hi.reshape(shape).mean(axis=(1, 3))
    return float(np.abs(averages - low).max())


def overlap(coverage, zones, n):
    results = {}
    for view, rectangles in zones.items():
        index = 0 if view == "front" else 1
        for name, (u0, v0, u1, v1) in rectangles.items():
            xx = [round((index + u) * n / 2) for u in (u0, u1)]
            yy = [round(v * n) for v in (v0, v1)]
            crop = coverage[yy[0]:yy[1], xx[0]:xx[1]]
            results[f"{view}.{name}"] = round(100 * float(crop.mean()) / 255, 2)
    return results


def zone_weights(color, zones, size, uniform):
    values = {}
    order = ("front", "back") if uniform else ("left", "top", "right")
    for label, rectangles in zones.items():
        index = order.index(label)
        for zone, (u0, v0, u1, v1) in rectangles.items():
            if uniform:
                xs = [int((index + u) * size / 2) for u in (u0, u1)]
                ys = [int(v * size) for v in (v0, v1)]
            else:
                xs = [int(u * size) for u in (u0, u1)]
                ys = [int((index + v) * size / 3) for v in (v0, v1)]
            crop = color[ys[0]:ys[1], xs[0]:xs[1]]
            values[f"{label}.{zone}"] = (crop.mean(axis=(0, 1)) / 255 * 100).round(1)
    return values


def closest_pair(thumbnails):
    entries = list(thumbnails.items())
    candidates = []
    for index, (first_id, first) in enumerate(entries):
        for second_id, second in entries[index + 1:]:
            difference = float(np.abs(first - second).sum(axis=2).mean() / 510 * 100)
            candidates.append((difference, first_id, second_id))
    diff, first_id, second_id = min(candidates)
    return {"ids": [first_id, second_id], "diferenca_media_pct": round(diff, 2)}


def inspect_part(source, drive, settings):
    folder, low_n, high_n, png_dir, svg_dir, json_dir = settings
    path = source / folder
    manifest = json.loads((path / "manifest.json").read_bytes())
    require(json.loads((drive / json_dir / "manifest.json").read_bytes()) == manifest,
            f"Manifestos Git/Drive distintos: {folder}")
    entries, high_png, matches = 0, 0, 0
    zones_mixed = zones_count = 0
    details = []
    thumbnails = {}
    seen = set()
    uniform = folder == "uniforms"
    for item in manifest["items"]:
        require(item["id"] not in seen, f"ID duplicado: {item['id']}")
        seen.add(item["id"])
        for section in ("master", "runtime"):
            for record in item[section].values():
                name = record["file"]
                if name.endswith(".svg"):
                    validate(drive / svg_dir / name, record)
                    validate(path / "svg" / name, record)
                    matches += 1
                elif section == "master":
                    validate(drive / png_dir / name, record)
                    high_png += 1
                else:
                    validate(path / f"png_{low_n}" / name, record)
                entries += 1
        hi, a_hi = mask_data(item, "master", drive / png_dir, high_n, uniform)
        lo, a_lo = mask_data(item, "runtime", path / f"png_{low_n}", low_n, uniform)
        derivation = max_derivation_error(hi, lo)
        require(derivation <= 1.01, f"Derivação de cor: {item['id']} {derivation}")
        block = high_n // 256
        thumbnails[item["id"]] = hi.reshape(256, block, 256, block, 3).mean(axis=(1, 3))
        regions = item["decalZones"] if uniform else manifest["decalZones"]["zones"]
        areas = zone_weights(lo, regions, low_n, uniform)
        published = item["zoneSlotCoveragePct"]
        require(areas.keys() == published.keys(), f"Zonas divergentes: {item['id']}")
        for label, weights in areas.items():
            expected = np.array([published[label][slot] for slot in SLOTS])
            require(np.max(np.abs(weights - expected)) <= 0.11, f"Peso da zona: {item['id']} {label}")
        mixed = sum(bool(np.max(weights) < 90) for weights in areas.values())
        zones_mixed += mixed
        zones_count += len(areas)
        detail = {"id": item["id"], "derivacao_cor_max": derivation, "zonas_mistas": mixed}
        if uniform:
            detail["alpha_zero_rgb_nao_primaria_master"] = int(np.count_nonzero(
                (a_hi == 0) & (hi[:, :, 0] != 255)))
            detail["alpha_zero_rgb_nao_primaria_runtime"] = int(np.count_nonzero(
                (a_lo == 0) & (lo[:, :, 0] != 255)))
            detail["derivacao_alfa_max"] = max_derivation_error(a_hi, a_lo)
            require(detail["derivacao_alfa_max"] <= 0.51, f"Derivação alfa: {item['id']}")
            detail["zona_alfa_media_pct"] = overlap(a_lo, item["decalZones"], low_n)
        details.append(detail)
    for p in (drive / png_dir).glob("*.png"):
        with Image.open(p) as im:
            require(im.size == (high_n, high_n), f"Dimensões MASTER: {p}")
            im.verify()
    ref = manifest["approvedReference"]["panel"]
    raw = (drive / "7" / Path(ref["drivePath"]).name).read_bytes()
    require(sha256(raw).hexdigest() == ref["sha256"] and len(raw) == ref["bytes"], "Painel de origem")
    return {"itens": len(seen), "registros_json": entries, "png_master_json": high_png,
            "svg_nos_dois": matches, "zonas_mistas_de_total": [zones_mixed, zones_count],
            "painel_sha256": ref["sha256"], "pares_mais_proximos": closest_pair(thumbnails), "dados": details}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("prod005", type=Path)
    parser.add_argument("drive", type=Path)
    parser.add_argument("metadata", type=Path)
    args = parser.parse_args()
    source, drive = args.prod005, args.drive
    meta_verified = 0
    for row in json.loads(args.metadata.read_text()):
        contents = (drive / str(row["group"]) / row["name"]).read_bytes()
        require(int(row["size"]) == len(contents), f"Tamanho do Drive: {row['name']}")
        if row["sha256"]:
            require(sha256(contents).hexdigest() == row["sha256"], f"SHA do Drive: {row['name']}")
            meta_verified += 1
    csv_raw = (source / "MANIFEST.csv").read_bytes()
    require((drive / "6" / "MANIFEST.csv").read_bytes() == csv_raw, "CSV Git/Drive difere")
    rows = list(csv.DictReader(csv_raw.decode().splitlines()))
    require(len({r["id"] for r in rows}) == len(rows), "IDs duplicados no CSV")
    for row in rows:
        p = source / row["path"].removeprefix("assets/")
        require(sha256(p.read_bytes()).hexdigest() == row["sha256"], f"CSV: {p}")
        svg = drive / ("2" if "helmets/" in row["path"] else "3") / p.name
        if p.suffix == ".svg":
            require(svg.read_bytes() == p.read_bytes(), f"SVG Git/Drive diverge: {p}")
    out = {"linhas_CSV": len(rows), "sha256_metadata_drive_verificado": meta_verified}
    for part in (("helmets", 512, 2048, "0", "2", "4"), ("uniforms", 1024, 4096, "1", "3", "5")):
        out[part[0]] = inspect_part(source, drive, part)
    print(json.dumps(out, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
