"""Inspeciona os GLB publicados e mede costuras em todas as pinturas PROD-004."""
import argparse
from collections import Counter, defaultdict
from hashlib import sha256
from io import BytesIO
import json
from pathlib import Path
import struct

import numpy as np
from PIL import Image


def require(condition, context):
    if not condition:
        raise ValueError(context)


class Glb:
    def __init__(self, path):
        self.raw = path.read_bytes()
        magic, version, size, length, tag = struct.unpack_from("<4sIII4s", self.raw)
        require((magic, version, size, tag) == (b"glTF", 2, len(self.raw), b"JSON"), path)
        self.spec = json.loads(self.raw[20:20 + length])
        bin_size, bin_tag = struct.unpack_from("<I4s", self.raw, 20 + length)
        self.binary = self.raw[28 + length:]
        require(bin_size == len(self.binary) and bin_tag == b"BIN\0", path)

    def view(self, index):
        view = self.spec["bufferViews"][index]
        require(view["buffer"] == 0, "Buffer externo")
        start = view.get("byteOffset", 0)
        return self.binary[start:start + view["byteLength"]]

    def accessor(self, index):
        a = self.spec["accessors"][index]
        widths = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}
        types = {5123: "<u2", 5125: "<u4", 5126: "<f4"}
        data_type = np.dtype(types[a["componentType"]])
        width = widths[a["type"]]
        view = self.spec["bufferViews"][a["bufferView"]]
        require("sparse" not in a and not a.get("normalized", False), "Accessor inesperado")
        return np.ndarray((a["count"], width), data_type, self.view(a["bufferView"]),
                          offset=a.get("byteOffset", 0),
                          strides=(view.get("byteStride", width * data_type.itemsize), data_type.itemsize))


def transform(node):
    if "matrix" in node:
        return np.array(node["matrix"]).reshape((4, 4)).T
    x, y, z, w = node.get("rotation", (0, 0, 0, 1))
    matrix = np.eye(4)
    matrix[:3, :3] = np.array([
        [1 - 2 * (y*y + z*z), 2 * (x*y - z*w), 2 * (x*z + y*w)],
        [2 * (x*y + z*w), 1 - 2 * (x*x + z*z), 2 * (y*z - x*w)],
        [2 * (x*z - y*w), 2 * (y*z + x*w), 1 - 2 * (x*x + y*y)],
    ]) * np.array(node.get("scale", (1, 1, 1)))
    matrix[:3, 3] = node.get("translation", (0, 0, 0))
    return matrix


def world_primitives(glb):
    spec = glb.spec

    def walk(index, parent):
        node = spec["nodes"][index]
        world = parent @ transform(node)
        if "mesh" in node:
            for p in spec["meshes"][node["mesh"]]["primitives"]:
                yield node["name"], p, world
        for child in node.get("children", []):
            yield from walk(child, world)

    for index in spec["scenes"][spec.get("scene", 0)]["nodes"]:
        yield from walk(index, np.eye(4))


def inspect(glb):
    vertices = []
    tri_by_material = Counter()
    topology = Counter()
    edge_bands = defaultdict(list)
    uv_zero = Counter()
    errors = Counter()
    density = defaultdict(list)
    surfaces = 0
    storage = 0
    mesh_names = set()
    for name, p, world in world_primitives(glb):
        surfaces += 1
        mesh_names.add(name)
        require(p.get("mode", 4) == 4, "Primitiva fora de TRIANGLES")
        attrs = p["attributes"]
        mat = glb.spec["materials"][p["material"]]["name"]
        xyz = glb.accessor(attrs["POSITION"]) @ world[:3, :3].T + world[:3, 3]
        normals = glb.accessor(attrs["NORMAL"])
        uv = glb.accessor(attrs["TEXCOORD_0"])
        idx = glb.accessor(p["indices"]).reshape(-1, 3)
        require(np.isfinite(xyz).all() and np.isfinite(uv).all() and np.isfinite(normals).all(), "NaN")
        require(np.max(idx) < len(xyz), "Índice fora de faixa")
        require(len(xyz) == len(uv) == len(normals), "Atributos truncados")
        storage += (len(xyz) * 32 + idx.nbytes)
        vertices.extend(xyz)
        tri_by_material[mat] += len(idx)
        if "TEXCOORD_1" in attrs:
            errors["superficies_com_uv2"] += 1
        for indices in idx:
            points = xyz[indices]
            texels = uv[indices]
            pos = [tuple(np.rint(v * 100000).astype(int)) for v in points]
            topology[(mat, tuple(sorted(pos)))] += 1
            d3 = np.cross(points[1] - points[0], points[2] - points[0])
            area3 = np.linalg.norm(d3) / 2
            errors["triangulos_3d_degenerados"] += int(area3 < 1e-9)
            u, v = texels[1] - texels[0], texels[2] - texels[0]
            area_uv = abs(float(u[0] * v[1] - u[1] * v[0])) / 2
            uv_zero[mat] += int(area_uv < 1e-10)
            if mat != "car_livery":
                continue
            errors["triangulos_fora_uv"] += int(texels.min() < -1e-6 or texels.max() > 1 + 1e-6)
            band = min(2, max(0, int(texels[:, 1].mean() * 3)))
            errors["triangulos_cruzando_faixas"] += int(
                texels[:, 1].min() < band / 3 - 1e-6 or texels[:, 1].max() > (band + 1) / 3 + 1e-6)
            if area3 > 1e-9:
                density[band].append(1024 * np.sqrt(area_uv / area3))
            for i, j in ((0, 1), (1, 2), (2, 0)):
                if pos[i] > pos[j]:
                    i, j = j, i
                length = float(np.linalg.norm(points[i] - points[j]))
                if length > 1e-7:
                    edge_bands[(pos[i], pos[j])].append((band, texels[i], texels[j], length))
    bounds = np.array([np.min(vertices, axis=0), np.max(vertices, axis=0)])
    seams = [e for e in edge_bands.values() if len(e) == 2 and e[0][0] != e[1][0]]
    textures = []
    for img in glb.spec["images"]:
        raw = glb.view(img["bufferView"])
        with Image.open(BytesIO(raw)) as image:
            textures.append({"nome": img["name"], "dimensao": image.size,
                             "sha256": sha256(raw).hexdigest()})
            image.verify()
    result = {
        "sha256": sha256(glb.raw).hexdigest(), "bytes": len(glb.raw),
        "malhas_instanciadas": len(mesh_names), "superficies": surfaces, "materiais_tri": tri_by_material,
        "dimensoes_XYZ_m": np.round(bounds[1] - bounds[0], 4).tolist(), "y_min": round(bounds[0, 1], 6),
        "bytes_atributos_indices": storage, "diagnostico": errors, "uv_area_zero_por_material": uv_zero,
        "densidade_UV_p10_px_m": {k: round(np.percentile(v, 10), 2) for k, v in density.items()},
        "arestas_entre_faixas": len(seams), "arestas_pintaveis_com_mais_dois_lados": sum(
            len(e) > 2 for e in edge_bands.values()), "texturas": textures,
    }
    return result, topology, seams


def measure_seam(seams, path):
    with Image.open(path) as source:
        pixels = np.asarray(source.convert("RGB"), dtype=np.float64)
    length, unequal, weighted = 0, 0, 0

    def sample(a, b, t):
        uv = a + (b - a) * t
        x, y = np.clip((uv * len(pixels)).astype(int), 0, len(pixels) - 1)
        pixel = pixels[y, x]
        return pixel / pixel.sum()

    for left, right in seams:
        weight = left[3] / 9
        for t in np.arange(1, 10) / 10:
            a = sample(left[1], left[2], t)
            b = sample(right[1], right[2], t)
            length += weight
            unequal += weight * (a.argmax() != b.argmax())
            weighted += weight * np.abs(a - b).sum() / 2
    require(length > 0, "Costura vazia")
    return {"dominante_diferente_pct": round(100 * unequal / length, 2),
            "diferenca_media_pesos_pct": round(100 * weighted / length, 2)}


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("models", type=Path)
    cli.add_argument("masks", type=Path)
    args = cli.parse_args()
    out = {}
    for category in ("bronze", "silver", "gold"):
        variants = {}
        topologies = {}
        for variant in ("modular", "merged"):
            path = args.models / f"empire_{category}_lab_{variant}.glb"
            rec, tris, seams = inspect(Glb(path))
            topologies[variant] = tris
            variants[variant] = rec
        variants["triangulos_com_mesmas_posicoes_e_materiais"] = topologies["modular"] == topologies["merged"]
        variants["diferenca_contagem_triangulos_modular_mesclado"] = sum(
            (topologies["modular"] - topologies["merged"]).values())
        variants["comprimento_costura_m"] = round(sum(a[3] for a, _ in seams), 3)
        variants["costuras"] = {p.name: measure_seam(seams, p)
                                for p in sorted(args.masks.glob("*_mask_rgb_1024.png"))}
        out[category] = variants
    print(json.dumps(out, indent=2, ensure_ascii=False))


if __name__ == "__main__":
    main()
