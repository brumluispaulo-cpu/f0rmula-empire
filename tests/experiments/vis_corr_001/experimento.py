""" Geração, validação e comparativos de VIS-CORR-001. """
from collections import defaultdict
from hashlib import sha256
import json
from pathlib import Path
import struct
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import maximum_filter

from inspecionar_glb import Glb, inspect, measure_seam, world_primitives


SIZE = 640
BANDS = ("left", "top", "right")
CATEGORIES = ("bronze", "silver", "gold")
AREA_EPSILON = 1e-10
PALETTE = np.array([[25, 40, 71], [225, 173, 69], [236, 233, 219]]) / 255


def dump(path, data):
    path.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n")


def area_uv(triangles):
    a, b = np.moveaxis(triangles[..., 1:, :] - triangles[..., :1, :], -2, 0)
    return np.abs(a[..., 0] * b[..., 1] - a[..., 1] * b[..., 0]) / 2


def band_of(uv):
    return np.clip(np.floor(3 * uv.mean(axis=1)[:, 1]).astype(int), 0, 2)


def normalized(pixels):
    values = pixels.astype(np.uint16)
    delta = 255 - values.sum(axis=-1).astype(np.int16)
    # Os derivados consultados já têm soma 255 ou 256 nos pontos cobertos.
    assert np.max(np.abs(delta)) <= 1
    dominant = values.argmax(axis=-1, keepdims=True)
    selected = np.take_along_axis(values, dominant, axis=-1)
    np.put_along_axis(values, dominant, selected + delta[..., None], axis=-1)
    assert np.all(values.sum(axis=-1) == 255)
    return values.astype(np.uint8)


def mask_copy(path, target, symbol):
    mode = "RGBA" if symbol else "RGB"
    with Image.open(path) as image:
        pixels = np.array(image.convert(mode))
    fixed = pixels.copy()
    if symbol:
        covered = pixels[..., 3] > 0
        fixed[covered, :2] = normalized(pixels[covered, :2])
        assert np.array_equal(pixels[..., 2:], fixed[..., 2:])
        assert np.array_equal(pixels[~covered], fixed[~covered])
    else:
        fixed = normalized(pixels)
    report = {
        "sha256_origem": sha256(path.read_bytes()).hexdigest(),
        "texels_corrigidos": int(np.any(pixels != fixed, axis=-1).sum()),
        "delta_max_byte": int(np.abs(pixels.astype(int) - fixed).max()),
    }
    Image.fromarray(fixed).save(target)
    report["sha256_copia"] = sha256(target.read_bytes()).hexdigest()
    return report


def add_accessor(spec, binary, array, layout, target):
    while len(binary) % 4:
        binary.append(0)
    data = np.ascontiguousarray(array)
    spec["bufferViews"].append({
        "buffer": 0, "byteOffset": len(binary), "byteLength": data.nbytes, "target": target,
    })
    binary.extend(data.tobytes())
    component = {np.dtype("<f4"): 5126, np.dtype("<u2"): 5123}[data.dtype]
    accessor = {
        "bufferView": len(spec["bufferViews"]) - 1, "componentType": component,
        "count": len(data), "type": layout,
    }
    if layout == "SCALAR":
        accessor["min"], accessor["max"] = [int(data.min())], [int(data.max())]
    spec["accessors"].append(accessor)
    return len(spec["accessors"]) - 1


def pack_glb(spec, binary, target):
    while len(binary) % 4:
        binary.append(0)
    spec["buffers"][0]["byteLength"] = len(binary)
    source = json.dumps(spec, separators=(",", ":")).encode()
    source += b" " * (-len(source) % 4)
    target.write_bytes(
        struct.pack("<4sIII4s", b"glTF", 2, 28 + len(source) + len(binary), len(source), b"JSON")
        + source + struct.pack("<I4s", len(binary), b"BIN\0") + binary
    )


def remap_triangle(points, previous, band):
    # Plano tangente isométrico, limitado ao entorno do centróide original.
    edges = np.roll(points, -1, axis=0) - points
    axis = max(edges, key=np.linalg.norm)
    axis /= np.linalg.norm(axis)
    normal = np.cross(points[1] - points[0], points[2] - points[0])
    normal /= np.linalg.norm(normal)
    coords = points @ np.array([axis, np.cross(normal, axis)]).T
    coords -= (coords.min(axis=0) + coords.max(axis=0)) / 2
    scale = min(0.14, 0.018 / np.abs(coords).max())
    coords *= scale
    lower = np.array([0, band / 3]) + 1 / 1024
    upper = np.array([1, (band + 1) / 3]) - 1 / 1024
    center = np.clip(previous.mean(axis=0), lower - coords.min(axis=0), upper - coords.max(axis=0))
    return coords + center


def seam_mip_error(seams, mask):
    """Compara os dois lados no mip usado pelo shader, em bilinear."""
    with Image.open(mask) as texture:
        mip = np.asarray(texture.resize((512, 512), Image.Resampling.BOX), dtype=np.float64)
    t = np.arange(1, 10)[:, None] / 10
    pairs = np.array([[t * b + (1 - t) * a for _, a, b, _ in pair] for pair in seams])
    xy = np.clip(pairs * len(mip) - .5, 0, len(mip) - 1)
    lower = xy.astype(int)
    upper = np.minimum(lower + 1, len(mip) - 1)
    offset = xy - lower
    tx, ty = offset[..., :1], offset[..., 1:]
    x, y = lower[..., 0], lower[..., 1]
    xx, yy = upper[..., 0], upper[..., 1]
    upper_row = (1 - tx) * mip[y, x] + tx * mip[y, xx]
    lower_row = (1 - tx) * mip[yy, x] + tx * mip[yy, xx]
    sample = (1 - ty) * upper_row + ty * lower_row
    weights = sample / sample.sum(axis=-1, keepdims=True)
    error = np.max(np.abs(weights[:, 0] - weights[:, 1]))
    assert error < .003, (mask, error)
    return round(float(error * 255), 5)


def draw_data(glb):
    for name, primitive, world in world_primitives(glb):
        attrs = primitive["attributes"]
        pos = glb.accessor(attrs["POSITION"])
        xyz = pos @ world[:3, :3].T + world[:3, 3]
        idx = glb.accessor(primitive["indices"]).reshape(-1, 3)
        material = glb.spec["materials"][primitive["material"]]["name"]
        yield name, primitive, xyz, idx, material


def fix_model(original, target, frame):
    glb = Glb(original)
    spec = json.loads(json.dumps(glb.spec))
    records = []
    edges = defaultdict(list)
    for _, primitive, xyz, idx, material in draw_data(glb):
        if material != "car_livery":
            continue
        attrs = primitive["attributes"]
        old_uv = glb.accessor(attrs["TEXCOORD_0"])
        bands = band_of(old_uv[idx])
        repair = area_uv(old_uv[idx]) < AREA_EPSILON
        records.append((primitive, xyz, idx, old_uv, bands, repair))
        for row, triangle in enumerate(idx):
            for i, j in ((0, 1), (1, 2), (2, 0)):
                edge = np.rint(xyz[triangle[[i, j]]] * 100000).astype(int)
                edges[tuple(sorted(map(tuple, edge)))].append((bands[row], bool(repair[row])))

    seam_vertices = set()
    for edge, sides in edges.items():
        if len(sides) == 2 and (sides[0][0] != sides[1][0] or any(s[1] for s in sides)):
            seam_vertices.update(edge)

    binary = bytearray(glb.binary)
    added_bytes = 0
    diagnostic_seams = []
    replacements = {}
    for primitive, xyz, idx, uv, bands, repair in records:
        attrs = primitive["attributes"]
        key = attrs["POSITION"]
        assert key not in replacements
        assert set(attrs) == {"POSITION", "NORMAL", "TEXCOORD_0"}
        idx_new = idx.copy()
        duplicated = idx[repair].reshape(-1)
        idx_new[repair] = np.arange(len(xyz), len(xyz) + len(duplicated)).reshape(-1, 3)
        repaired_uv = [
            remap_triangle(xyz[triangle], uv[triangle], band)
            for triangle, band in zip(idx[repair], bands[repair])
        ]
        new_uv = np.concatenate([uv, np.asarray(repaired_uv).reshape(-1, 2)]).astype("<f4")
        assert np.all(area_uv(new_uv[idx_new]) >= AREA_EPSILON)
        assert np.array_equal(band_of(new_uv[idx_new]), bands)
        xyz_new = np.concatenate([xyz, xyz[duplicated]])
        marks = [tuple(row) in seam_vertices for row in np.rint(xyz_new * 100000).astype(int)]
        # UV2 guarda a projeção superior comum. COLOR.r marca vértices da costura.
        aux_uv = project(xyz_new, 1, frame)
        aux_uv[:, 1] = (1 + aux_uv[:, 1]) / 3
        aux_uv = np.clip(aux_uv, [0, 1 / 3 + .5 / 1024], [1, 2 / 3 - .5 / 1024]).astype("<f4")
        colors = np.ones((len(xyz_new), 4), dtype="<f4")
        colors[:, 0] = marks
        colors[:, 1] = 1
        colors[len(xyz):, 1] = 0  # Sem decalques no pequeno remapeamento tangente.
        positions = glb.accessor(attrs["POSITION"])
        normals = glb.accessor(attrs["NORMAL"])
        if len(duplicated):
            positions = np.concatenate([positions, positions[duplicated]])
            normals = np.concatenate([normals, normals[duplicated]])
        arrays = {"POSITION": positions, "NORMAL": normals, "TEXCOORD_0": new_uv,
                  "TEXCOORD_1": aux_uv, "COLOR_0": colors}
        # Verifica posições, normais, ordem e sentido de cada triângulo.
        for attr, values in (("POSITION", positions), ("NORMAL", normals)):
            assert np.array_equal(values[idx_new], glb.accessor(attrs[attr])[idx])
        new_attrs = {
            attr: add_accessor(spec, binary, values, f"VEC{values.shape[1]}", 34962)
            for attr, values in arrays.items()
        }
        p_acc = spec["accessors"][new_attrs["POSITION"]]
        p_acc["min"], p_acc["max"] = positions.min(axis=0).tolist(), positions.max(axis=0).tolist()
        added_bytes += len(duplicated) * 32 + len(xyz_new) * 24
        replacements[key] = (new_attrs, add_accessor(spec, binary, idx_new.flatten(), "SCALAR", 34963))

        for row, triangle in enumerate(idx_new):
            for i, j in ((0, 1), (1, 2), (2, 0)):
                corners = triangle[[i, j]]
                points = xyz_new[corners]
                coords = np.rint(points * 100000).astype(int)
                order = sorted(range(2), key=lambda k: tuple(coords[k]))
                edge = tuple(map(tuple, coords[order]))
                if len(edges[edge]) == 2 and (
                    edges[edge][0][0] != edges[edge][1][0] or any(s[1] for s in edges[edge])
                ):
                    assert colors[corners, 0].min() == 1
                    diagnostic_seams.append((edge, aux_uv[corners][order], int(bands[row]),
                                             float(np.linalg.norm(points[0] - points[1]))))

    for mesh in spec["meshes"]:
        for primitive in mesh["primitives"]:
            key = primitive["attributes"]["POSITION"]
            if key in replacements:
                primitive["attributes"], primitive["indices"] = replacements[key]

    # Remove views sem consumidores para que a cópia não carregue dois conjuntos de geometria.
    primitives = [p for mesh in spec["meshes"] for p in mesh["primitives"]]
    retained = sorted({i for p in primitives for i in (*p["attributes"].values(), p["indices"])})
    accessors = {index: new_index for new_index, index in enumerate(retained)}
    spec["accessors"] = [spec["accessors"][i] for i in retained]
    for primitive in primitives:
        primitive["attributes"] = {key: accessors[i] for key, i in primitive["attributes"].items()}
        primitive["indices"] = accessors[primitive["indices"]]
    used_views = sorted({item["bufferView"] for item in (*spec["accessors"], *spec["images"])})
    view_map = {index: new_index for new_index, index in enumerate(used_views)}
    packed = bytearray()
    packed_views = []
    for index in used_views:
        view = dict(spec["bufferViews"][index])
        start = view.get("byteOffset", 0)
        packed.extend(b"\0" * (-len(packed) % 4))
        view["byteOffset"] = len(packed)
        packed.extend(binary[start:start + view["byteLength"]])
        packed_views.append(view)
    spec["bufferViews"] = packed_views
    for item in (*spec["accessors"], *spec["images"]):
        item["bufferView"] = view_map[item["bufferView"]]
    pack_glb(spec, packed, target)

    paired = defaultdict(list)
    for edge, uv, band, length in diagnostic_seams:
        paired[edge].append((band, uv[0], uv[1], length))
    assert paired
    for entries in paired.values():
        assert len(entries) == 2
        assert np.allclose(entries[0][1:3], entries[1][1:3], atol=3e-6, rtol=0)
    stitches = [pair for pair in paired.values() if pair[0][0] != pair[1][0]]
    return added_bytes, stitches, len(paired)


def project(xyz, band, frame):
    # glTF do #71: nariz em +Z, esquerda do carro em +X. Godot reorienta o modelo.
    u = (frame["x_nose"] - xyz[:, 2]) / frame["L"]
    v = .5 - xyz[:, 0] / frame["W"] if band == 1 else (frame["z_top"] - xyz[:, 1]) / frame["H"]
    return np.column_stack((u, v))


def raster(glb, frame, band):
    """Projeção ortográfica com z-buffer, incluindo peças que ocluem decalques."""
    depth = np.full((SIZE, SIZE), -np.inf)
    uv_image = np.zeros((SIZE, SIZE, 2), dtype=np.float32)
    shared_image = np.zeros_like(uv_image)
    weights = np.zeros((SIZE, SIZE, 2), dtype=np.float32)
    surface = np.zeros((SIZE, SIZE), dtype=np.uint8)
    for _, primitive, xyz, indices, material in draw_data(glb):
        attrs = primitive["attributes"]
        proj = project(xyz, band, frame) * SIZE
        height = xyz[:, 1] if band == 1 else xyz[:, 0] * (1 if band == 0 else -1)
        paint = material == "car_livery"
        uv = glb.accessor(attrs["TEXCOORD_0"])
        active_bands = band_of(uv[indices])
        has_correction = "TEXCOORD_1" in attrs
        if has_correction:
            shared = glb.accessor(attrs["TEXCOORD_1"])
            colors = np.frombuffer(glb.view(glb.spec["accessors"][attrs["COLOR_0"]]["bufferView"]),
                                   dtype="<f4").reshape(-1, 4)
        for ti, triangle in enumerate(indices):
            coords = proj[triangle]
            matrix = (coords[1:] - coords[0]).T
            if abs(np.linalg.det(matrix)) < 1e-9:
                continue
            lo = np.maximum(0, np.floor(coords.min(axis=0)).astype(int))
            hi = np.minimum(SIZE, np.ceil(coords.max(axis=0)).astype(int))
            if np.any(hi <= lo):
                continue
            xx, yy = np.meshgrid(np.arange(lo[0], hi[0]), np.arange(lo[1], hi[1]))
            screen = np.stack([xx + .5, yy + .5], axis=-1)
            b = (screen - coords[0]) @ np.linalg.inv(matrix).T
            bary = np.concatenate([1 - b.sum(axis=-1, keepdims=True), b], axis=-1)
            z = bary @ height[triangle]
            update = (bary.min(axis=-1) >= -1e-8) & (z > depth[yy, xx])
            yy, xx, z, bary = yy[update], xx[update], z[update], bary[update]
            depth[yy, xx] = z
            surface[yy, xx] = 1 if material == "car_trim" else 2
            weights[yy, xx] = 0
            if paint:
                surface[yy, xx] = 3 + active_bands[ti]
                uv_image[yy, xx] = bary @ uv[triangle]
                weights[yy, xx, 1] = 1
                if has_correction:
                    shared_image[yy, xx] = bary @ shared[triangle]
                    weights[yy, xx] = bary @ colors[triangle, :2]
    return surface, uv_image, shared_image, weights


def bounds(rect):
    return np.rint(np.array(rect) * SIZE).astype(int)


def cover(visible, rect):
    x0, y0, x1, y1 = bounds(rect)
    return float(visible[y0:y1, x0:x1].mean())


def decal_aspect(path):
    with Image.open(path) as image:
        return image.width / image.height


def fit(rect, span, ratio):
    x0, y0, x1, y1 = rect
    width, height = (x1 - x0) * span[0], (y1 - y0) * span[1]
    kx = min(1, ratio * height / width)
    ky = min(1, width / height / ratio)
    dx, dy = (x1 - x0) * (1 - kx) / 2, (y1 - y0) * (1 - ky) / 2
    return [x0 + dx, y0 + dy, x1 - dx, y1 - dy]


def search(available, original, span, ratio, window, desired_width):
    # Busca com razão física fixa e margem entre decalques.
    table = np.pad(available.astype(np.int32), ((1, 0), (1, 0))).cumsum(0).cumsum(1)
    x0, y0, x1, y1 = bounds(window)
    center = (np.array(original[:2]) + original[2:]) / 2
    for width in range(int(round(desired_width * SIZE)), 7, -1):
        height = max(4, round(width * span[0] / span[1] / ratio))
        if width > x1 - x0 or height > y1 - y0:
            continue
        xs, ys = np.meshgrid(np.arange(x0, x1 - width + 1), np.arange(y0, y1 - height + 1))
        count = (table[ys + height, xs + width] - table[ys, xs + width]
                 - table[ys + height, xs] + table[ys, xs])
        valid = count >= .985 * width * height
        if not np.any(valid):
            continue
        dx = (xs + width / 2) / SIZE - center[0]
        dy = (ys + height / 2) / SIZE - center[1]
        score = np.where(valid, dx ** 2 + dy ** 2 + (1 - count / (width * height)) * .02, np.inf)
        index = np.unravel_index(np.argmin(score), score.shape)
        x, y = xs[index], ys[index]
        # Preserva exatamente a razão física, apesar da busca em pixels inteiros.
        return fit([x / SIZE, y / SIZE, (x + width) / SIZE, (y + height) / SIZE], span, ratio)
    raise ValueError(f"Sem área segura em {window}")


def choose_zones(before, after, frame, band, originals, aspects):
    span = (frame["L"], frame["W"] if band == 1 else frame["H"])
    aspect = {key: (1 / value if band == 1 else value) for key, value in aspects.items()}
    old = {key: fit(rect, span, aspect[key]) for key, rect in originals.items()}
    new = old.copy()
    visible_before = (before[0] == 3 + band) & (before[3][..., 1] > .5)
    visible_after = (after[0] == 3 + band) & (after[3][..., 1] > .5)
    available = visible_after.copy()
    changed = {}
    if band == 1:
        changed["sponsor_main"] = ([.21, .23, .73, .77], .17)
    else:
        changed = {
            "team_symbol": ([.47, .16, .84, .65], .074),
            "sponsor_main": ([.36, .43, .63, .97], .17),
            "sponsor_nose": ([.19, .19, .39, .92], .10),
        }

    def reserve(rect):
        x0, y0, x1, y1 = bounds(rect)
        gap = 5
        available[max(0, y0-gap):y1+gap, max(0, x0-gap):x1+gap] = False

    for key, rect in old.items():
        if key not in changed:
            reserve(rect)
    for key, (window, maximum) in changed.items():
        new[key] = search(available, old[key], span, aspect[key], window, maximum)
        reserve(new[key])

    result = {}
    for key, rect in old.items():
        pre, post = cover(visible_before, rect), cover(visible_after, new[key])
        if key in changed:
            assert post > .965, (BANDS[band], key, pre, post)
            assert post >= pre - .025, (BANDS[band], key, pre, post)
            x0, y0, x1, y1 = new[key]
            assert np.isclose((x1 - x0) * span[0] / ((y1 - y0) * span[1]), aspect[key])
        result[key] = {"antes": rect, "copia": new[key],
                       "cobertura_antes_pct": round(pre * 100, 2),
                       "cobertura_copia_pct": round(post * 100, 2),
                       "area_projetada_antes_cm2": round((rect[2]-rect[0]) * (rect[3]-rect[1])
                                                        * span[0] * span[1] * 10000, 1),
                       "area_projetada_copia_cm2": round((new[key][2]-new[key][0]) * (new[key][3]-new[key][1])
                                                       * span[0] * span[1] * 10000, 1)}
    return result


def image_array(path, mode):
    with Image.open(path) as image:
        return np.array(image.convert(mode))


def linear(srgb):
    return np.where(srgb <= .04045, srgb / 12.92, ((srgb + .055) / 1.055) ** 2.4)


def contrast_art(path, target):
    pixels = image_array(path, "RGBA")
    alpha = pixels[..., 3]
    # Dois traços neutros externos, com expansão em texels e silhueta original no topo.
    inner = maximum_filter(alpha, size=(7, 7))
    outer = maximum_filter(alpha, size=(13, 13))
    layer = np.empty_like(pixels)
    layer[..., :3] = np.where((inner > 0)[..., None], 0, 255)
    layer[..., 3] = outer
    canvas = Image.alpha_composite(Image.fromarray(layer), Image.fromarray(pixels))
    assert np.array_equal(np.array(canvas)[alpha == 255], pixels[alpha == 255])
    assert np.all(np.asarray(canvas)[..., 3] >= alpha)
    canvas.save(target)
    return canvas


def palette_image(raster_data, masks, band):
    surface, uv, shared, colors = raster_data
    yy, xx = np.where(surface >= 3)
    image = np.full((SIZE, SIZE, 3), [25, 27, 31], dtype=np.uint8)
    image[surface == 1] = [72, 73, 77]
    image[surface == 2] = [106, 107, 111]

    def sample(coords):
        at = np.clip((coords * len(masks)).astype(int), 0, len(masks) - 1)
        result = masks[at[:, 1], at[:, 0]].astype(float)
        return result / result.sum(axis=-1, keepdims=True)

    weights = sample(uv[yy, xx])
    mix = np.clip(colors[yy, xx, 0], 0, 1)
    mix = (mix * mix * (3 - 2 * mix))[:, None]
    selected = mix[:, 0] > 0
    weights[selected] = (1 - mix[selected]) * weights[selected] + mix[selected] * sample(shared[yy[selected], xx[selected]])
    image[yy, xx] = np.rint((weights @ PALETTE) * 255).astype(np.uint8)
    return Image.fromarray(image).convert("RGBA")


def draw_decals(canvas, raster_data, zones, band, field, images, annotate):
    visible = (raster_data[0] == 3 + band) & (raster_data[3][..., 1] > .5)
    for key, data in zones.items():
        x0, y0, x1, y1 = bounds(data[field])
        texture = images[key]
        if band == 1:
            texture = texture.transpose(Image.Transpose.TRANSVERSE)
        if band == 2:
            texture = texture.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        texture = texture.resize((x1 - x0, y1 - y0), Image.Resampling.LANCZOS)
        rgba = np.array(texture)
        rgba[..., 3] *= visible[y0:y1, x0:x1]
        canvas.alpha_composite(Image.fromarray(rgba), (x0, y0))
        if annotate:
            colors = {"number": "#5ac6ff", "team_symbol": "#f087ed",
                      "sponsor_main": "#68df9f", "sponsor_nose": "#f8af65"}
            ImageDraw.Draw(canvas).rectangle((x0, y0, x1, y1), outline=colors[key], width=2)
    return canvas


def contrast_comparison(images, protected, target):
    palette = np.array([[242, 242, 242], [14, 23, 38], [234, 172, 53], [40, 60, 105]])
    sheet = Image.new("RGB", (720, 310), (26, 28, 32))
    draw = ImageDraw.Draw(sheet)
    draw.text((10, 8), "Número e símbolo | original / dois contornos externos", fill="white")
    results = {}
    for i, background in enumerate(palette):
        for j, key in enumerate(("number", "team_symbol")):
            x, y = i * 180 + 9, j * 137 + 30
            for k, source in enumerate((images, protected)):
                block = Image.new("RGBA", (78, 113), (*background, 255))
                sprite = source[key].copy()
                sprite.thumbnail((64, 64), Image.Resampling.LANCZOS)
                block.alpha_composite(sprite, ((78 - sprite.width) // 2, (113 - sprite.height) // 2))
                sheet.paste(block, (x + 80 * k, y))
            luminance = linear(background / 255) @ [.2126, .7152, .0722]
            sprite = np.asarray(images[key])
            ink = linear(sprite[sprite[..., 3] == 255, :3] / 255) @ [.2126, .7152, .0722]
            ratio = (np.maximum(luminance, ink) + .05) / (np.minimum(luminance, ink) + .05)
            best = np.maximum((ink + .05) / .05, 1.05 / (ink + .05))
            results[f"{key}_{i}"] = {
                "pct_nucleo_original_abaixo_de_3_1": round(100 * (ratio < 3).mean(), 2),
                "limite_melhor_preto_ou_branco": round(float(best.min()), 3),
            }
    sheet.save(target)
    return results


def main(source, out):
    models = source / "tests/experiments/vis_car_models"
    prod003 = source / "artwork/prod_003_team_symbols"
    prod004 = source / "artwork/prod_004_liveries"
    frames = json.loads((models / "evidence/blender_metrics.json").read_text())["cars"]
    catalogue = json.loads((prod004 / "manifest.json").read_text())
    symbols = json.loads((prod003 / "manifest.json").read_text())
    for folder in ("glb", "masks", "evidence", "decals"):
        (out / folder).mkdir(exist_ok=True)

    report = {"modelos": {}, "mascaras": {}, "contraste": {}}
    ids = {"pinturas": {}, "simbolos": {}, "carros": {}}
    painting_paths = []
    for data, catalog, input_dir, key in (
        ("pinturas", catalogue, prod004 / "png_1024", lambda item: item["runtime"]["maskRgb1024"]),
        ("simbolos", symbols, prod003 / "png_256", lambda item: item["files"]["mask256"]),
    ):
        for item in catalog["items"]:
            meta = key(item)
            path = input_dir / meta["file"]
            copy = out / "masks" / path.name
            row = mask_copy(path, copy, data == "simbolos")
            assert row["sha256_origem"] == meta["sha256"]
            report["mascaras"][item["id"]] = row
            ids[data][item["id"]] = f"masks/{copy.name}"
            if data == "pinturas":
                painting_paths.append(path)
    assert len(ids["pinturas"]) == 10 and len(ids["simbolos"]) == 30
    assert sum(row["texels_corrigidos"] for key, row in report["mascaras"].items()
               if key.startswith("team_symbol:")) == 14
    assert sum(row["texels_corrigidos"] for key, row in report["mascaras"].items()
               if key.startswith("livery:")) == 2146

    decals = {
        "number": models / "decals/decal_number_07.png",
        "team_symbol": prod003 / "png_256/team_symbol_01_lion_256.png",
        "sponsor_main": models / "decals/decal_sponsor_generic.png",
        "sponsor_nose": models / "decals/decal_sponsor_generic.png",
    }
    aspects = {key: decal_aspect(path) for key, path in decals.items()}
    images = {key: Image.fromarray(image_array(path, "RGBA")) for key, path in decals.items()}
    protected = images.copy()
    for key in ("number", "team_symbol"):
        protected[key] = contrast_art(decals[key], out / "decals" / f"{key}_contornos.png")
    report["contraste"] = contrast_comparison(images, protected, out / "evidence" / "contraste.png")

    before_mask = next(path for path in painting_paths if "06_" in path.name)
    palette_before = image_array(before_mask, "RGB")
    palette_after = image_array(out / "masks" / before_mask.name, "RGB")
    zones = {}
    for category in CATEGORIES:
        frame = frames[category]["livery_frame_m"]
        ids["carros"][frames[category]["id"]] = {}
        report["modelos"][category] = {}
        for variant in ("merged", "modular"):
            old_path = models / "glb" / f"empire_{category}_lab_{variant}.glb"
            new_path = out / "glb" / f"empire_{category}_corr_{variant}.glb"
            extra, corrected_seams, total = fix_model(old_path, new_path, frame)
            source_glb, fixed_glb = Glb(old_path), Glb(new_path)
            pre, old_topology, original_seams = inspect(source_glb)
            post, new_topology, _ = inspect(fixed_glb)
            assert old_topology == new_topology
            for field in ("materiais_tri", "superficies", "malhas_instanciadas", "dimensoes_XYZ_m", "texturas"):
                assert pre[field] == post[field]
            assert post["uv_area_zero_por_material"]["car_livery"] == 0
            assert post["diagnostico"]["triangulos_cruzando_faixas"] == 0
            assert len(original_seams) == len(corrected_seams)
            ids["carros"][frames[category]["id"]][variant] = f"glb/{new_path.name}"
            report["modelos"][category][variant] = {
                "antes": pre, "copia": post, "bytes_adicionais_atributos_indices": extra,
                "arestas_validadas": total, "arestas_entre_faixas_validadas": len(corrected_seams),
                "costuras": {
                    p.name: {
                        "antes": measure_seam(original_seams, p),
                        "copia_coordenadas_comuns": measure_seam(
                            corrected_seams, out / "masks" / p.name),
                        "delta_max_mip1_em_255": seam_mip_error(corrected_seams, out / "masks" / p.name),
                    } for p in painting_paths
                },
            }
            if variant != "merged":
                continue
            zones[category] = {}
            sheet = Image.new("RGB", (2 * SIZE, 3 * 385), (25, 27, 31))
            draw = ImageDraw.Draw(sheet)
            for band, view in enumerate(BANDS):
                before = raster(source_glb, frame, band)
                after = raster(fixed_glb, frame, band)
                zone = choose_zones(before, after, frame, band, catalogue["decalZones"]["zones"][view], aspects)
                zones[category][view] = zone
                for col, (field, data, palette, artwork) in enumerate(
                    (("antes", before, palette_before, images), ("copia", after, palette_after, protected))
                ):
                    scene = palette_image(data, palette, band)
                    draw_decals(scene, data, zone, band, field, artwork, True)
                    if band == 2:
                        scene = scene.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
                    # A escala física em Y difere da escala normalizada de atlas.
                    height = 335 if band == 1 else 290
                    sheet.paste(scene.resize((SIZE, height), Image.Resampling.LANCZOS), (col * SIZE, band * 385 + 23))
                    draw.text((col * SIZE + 10, band * 385 + 5),
                              f"{category} | {view} | {field} | Horizonte", fill="white")
            sheet.save(out / "evidence" / f"{category}_antes_depois.png")

    dump(out / "ids.json", ids)
    dump(out / "zonas.json", zones)
    dump(out / "evidence" / "metricas.json", report)


if __name__ == "__main__":
    main(Path(sys.argv[1]), Path(sys.argv[2]))
