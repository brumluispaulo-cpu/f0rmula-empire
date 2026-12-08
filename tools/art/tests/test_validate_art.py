"""TEC-003 — testes dirigidos do validador de recursos gráficos (T01–T04).

Lotes sintéticos em diretórios temporários; nenhuma arte real, nenhuma rede.
Execução: python3 -B -m unittest discover -s tools/art/tests -v
"""

from __future__ import annotations

import contextlib
import hashlib
import io
import json
import os
import socket
import struct
import subprocess
import sys
import tempfile
import unittest
import zlib

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(AQUI))
import validate_art as va  # noqa: E402

SCRIPT = os.path.join(os.path.dirname(AQUI), "validate_art.py")
REPO = os.path.dirname(os.path.dirname(os.path.dirname(AQUI)))
CAB = ",".join(va.COLUNAS)


def chunk(tipo: bytes, corpo: bytes) -> bytes:
    return struct.pack(">I", len(corpo)) + tipo + corpo + struct.pack(">I", zlib.crc32(tipo + corpo) & 0xFFFFFFFF)


def png(w: int, h: int, cor: int = 6, prof: int = 8, extra: bytes = b"", trns: bool = False) -> bytes:
    ihdr = struct.pack(">IIBBBBB", w, h, prof, cor, 0, 0, 0)
    corpo = chunk(b"IHDR", ihdr)
    if cor == 3:
        corpo += chunk(b"PLTE", b"\x00\x00\x00")
    if trns:
        corpo += chunk(b"tRNS", b"\x00")
    corpo += extra + chunk(b"IDAT", zlib.compress(b"\x00")) + chunk(b"IEND", b"")
    return va.PNG_SIG + corpo


SVG_OK = b'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><path d="M0 0h64v64z" fill="#111827"/></svg>'


def sha(b: bytes) -> str:
    return hashlib.sha256(b).hexdigest()


class Lote:
    """Lote sintético num diretório temporário."""

    def __init__(self, base: str) -> None:
        self.raiz = base

    def gravar(self, rel: str, dados: bytes) -> bytes:
        caminho = os.path.join(self.raiz, *rel.split("/"))
        os.makedirs(os.path.dirname(caminho), exist_ok=True)
        with open(caminho, "wb") as f:
            f.write(dados)
        return dados

    def manifesto(self, linhas: list[list[str]], cab: str = CAB) -> None:
        texto = cab + "\n" + "".join(",".join(l) + "\n" for l in linhas)
        self.gravar("assets/MANIFEST.csv", texto.encode("utf-8"))

    @staticmethod
    def linha(path: str, dados: bytes, id_: str, status: str = "rascunho", **kw: str) -> list[str]:
        v = {"path": path, "id": id_, "versao": "1", "status": status, "origem": "criador",
             "licenca": "própria", "sha256": sha(dados), "fonte_externa_sha256": "",
             "substitui": "", "aprovacao": "", "observacao": ""}
        v.update(kw)
        return [v[c] for c in va.COLUNAS]


def codigos(r: dict, sev: str | None = None) -> list[str]:
    return [a["codigo"] for a in r["achados"] if sev is None or a["severidade"] == sev]


def achados_de(r: dict, caminho: str) -> list[str]:
    return [a["codigo"] for a in r["achados"] if a["caminho"] == caminho]


def hash_arvore(raiz: str) -> dict[str, str]:
    out = {}
    for d, pastas, arqs in os.walk(raiz):
        pastas.sort()
        for a in sorted(arqs):
            p = os.path.join(d, a)
            if os.path.islink(p):
                out[os.path.relpath(p, raiz)] = "link:" + os.readlink(p)
            else:
                with open(p, "rb") as f:
                    out[os.path.relpath(p, raiz)] = sha(f.read())
    return out


def lote_valido(l: Lote) -> None:
    arquivos = {
        "assets/README.md": b"# assets\n",
        "assets/brand/logo/brand_logo_horizontal_color.svg": SVG_OK,
        "assets/brand/logo/brand_logo_horizontal_color_1024.png": png(1024, 256),
        "assets/brand/android/android_icon_main_192.png": png(192, 192, cor=2),
        "assets/brand/android/android_icon_adaptive_fg_432.png": png(432, 432),
        "assets/brand/android/android_icon_adaptive_bg_432.png": png(432, 432, cor=2),
        "assets/brand/android/android_icon_monochrome_432.png": png(432, 432),
        "assets/brand/splash/splash_logo_1024.png": png(1024, 512),
        "assets/ui/backgrounds/bg_menu_empresa_1920x1080.png": png(1920, 1080, cor=2),
        "assets/track/track_car_white_64.png": png(64, 64),
        "assets/symbols/symbol_shield_01.svg": SVG_OK,
        "assets/fonts/Exemplo-Regular.woff2": b"wOF2 sintetico",
        "assets/LICENSES/Exemplo-OFL.txt": b"licenca sintetica",
        "assets/brand/logo/brand_logo_horizontal_color.svg.import": b"[remap]\n",
    }
    linhas = []
    for n, (rel, dados) in enumerate(sorted(arquivos.items())):
        l.gravar(rel, dados)
        if va.auxiliar(rel):
            continue
        lic = "SIL OFL 1.1" if rel.endswith(".woff2") else "própria"
        linhas.append(Lote.linha(rel, dados, "ART-T%02d" % n, status="aprovado", aprovacao="PR-teste", licenca=lic))
    l.manifesto(linhas)


class Base(unittest.TestCase):
    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()
        self.lote = Lote(self._tmp.name)

    def tearDown(self) -> None:
        for d, _, arqs in os.walk(self._tmp.name):
            os.chmod(d, 0o755)
            for a in arqs:
                p = os.path.join(d, a)
                if not os.path.islink(p):
                    os.chmod(p, 0o644)
        self._tmp.cleanup()

    def validar(self, **orc: int) -> dict:
        return va.validar(self.lote.raiz, orc)

    def cli(self, *args: str) -> subprocess.CompletedProcess:
        return subprocess.run([sys.executable, "-B", SCRIPT, "--raiz", self.lote.raiz, *args],
                              capture_output=True, text=True, timeout=60)


class T01LoteEAusencia(Base):
    def test_lote_valido_sem_erros_e_saida_zero(self) -> None:
        lote_valido(self.lote)
        r = self.validar()
        self.assertEqual(codigos(r, "erro"), [], r["achados"])
        self.assertEqual(r["codigo_saida"], 0)
        self.assertEqual(r["resultado"], "sem_impedimentos")
        self.assertEqual(len(r["inventario"]["artes"]), 11)
        self.assertNotIn("nenhuma_arte_final", codigos(r))
        p = self.cli()
        self.assertEqual(p.returncode, 0, p.stdout + p.stderr)
        self.assertIn("SEM_IMPEDIMENTOS (saída 0)", p.stdout)

    def test_ausencia_de_artes_e_de_assets(self) -> None:
        r = self.validar()
        self.assertEqual(r["codigo_saida"], 0)
        self.assertIn("assets_ausente", codigos(r, "info"))
        self.assertIn("nenhuma_arte_final", codigos(r, "info"))
        self.lote.gravar("assets/README.md", b"x")
        r = self.validar()
        self.assertEqual((r["codigo_saida"], codigos(r, "erro")), (0, []))
        self.assertIn("nenhuma_arte_final", codigos(r, "info"))

    def test_json_deterministico_e_codigo_de_saida(self) -> None:
        lote_valido(self.lote)
        self.lote.gravar("assets/ui/backgrounds/bg_ruim_1921x1080.png", png(1921, 1080, cor=2))
        a, b = self.cli("--json"), self.cli("--json")
        self.assertEqual(a.returncode, 1)
        self.assertEqual(a.stdout, b.stdout)
        r = json.loads(a.stdout)
        self.assertNotIn(self.lote.raiz, a.stdout)
        for chave in ("formato", "perfil", "perfil_normativo", "resultado", "codigo_saida", "contagem",
                      "achados", "nao_verificado", "pendencias_manuais", "inventario", "orcamento", "limitacoes"):
            self.assertIn(chave, r)
        ordem = {s: n for n, s in enumerate(va.SEVERIDADES)}
        chaves = [(ordem[x["severidade"]], x["caminho"], x["codigo"], x["mensagem"]) for x in r["achados"]]
        self.assertEqual(chaves, sorted(chaves))
        self.assertEqual(r["resultado"], "com_impedimentos")
        self.assertFalse(r["perfil_normativo"])
        h1, h2 = self.cli(), self.cli()
        self.assertEqual(h1.stdout, h2.stdout)
        self.assertIn("ERRO", h1.stdout)
        self.assertIn("Não verificado automaticamente", h1.stdout)


class T02FormatosENomes(Base):
    def r_de(self, rel: str, dados: bytes) -> list[str]:
        self.lote.gravar(rel, dados)
        return achados_de(va.validar(self.lote.raiz, {}), rel)

    def test_nomes(self) -> None:
        self.assertIn("nome_invalido", self.r_de("assets/ui/icons/Icon-Finance.svg", SVG_OK))
        self.assertIn("nome_invalido", self.r_de("assets/ui/icons/ícone.svg", SVG_OK) + achados_de(
            va.validar(self.lote.raiz, {}), "assets/ui/icons/\\xedcone.svg"))
        self.assertIn("nome_com_versao", self.r_de("assets/ui/icons/logo_v2_final.svg", SVG_OK))
        self.assertIn("extensao_edicao_proibida", self.r_de("assets/brand/logo/brand_logo.psd", b"8BPS"))
        self.assertIn("extensao_edicao_proibida", self.r_de("assets/models/carro.blend", b"BLENDER"))
        self.assertIn("extensao_nao_suportada", self.r_de("assets/ui/icons/icon_x.jpg", b"\xff\xd8"))
        self.assertIn("nome_pasta", self.r_de("assets/UI/icon_x.svg", SVG_OK))
        self.assertNotIn("nome_invalido", self.r_de("assets/fonts/Exemplo-Bold.woff2", b"w"))
        self.assertIn("caminho_inseguro", self.r_de("assets/fonts/exemplo bold.woff2", b"w"))

    def test_nomes_hostis_nao_chegam_ao_terminal(self) -> None:
        base = os.path.join(os.fsencode(self.lote.raiz), b"assets")
        os.makedirs(base)
        for nome in (b"a\x1b[31mb.png", b"\xff.png", b"c\x07.svg"):
            with open(os.path.join(base, nome), "wb") as f:
                f.write(b"x")
        for args in ((), ("--json",)):
            p = subprocess.run([sys.executable, "-B", SCRIPT, "--raiz", self.lote.raiz, *args],
                               capture_output=True, timeout=60, env=dict(os.environ, LC_ALL="C.UTF-8", PYTHONIOENCODING="utf-8"))
            self.assertEqual(p.returncode, 1, p.stderr)
            self.assertNotIn(b"\x1b", p.stdout)
            self.assertNotIn(b"\x07", p.stdout)
            self.assertNotIn(b"\xff", p.stdout)
            p.stdout.decode("utf-8")
        r = va.validar(self.lote.raiz, {})
        self.assertEqual(sorted(a["caminho"] for a in r["achados"] if a["codigo"] == "nome_invalido"),
                         ["assets/\\xff.png", "assets/a\\x1b[31mb.png", "assets/c\\x07.svg"])
        self.assertEqual(r["inventario"]["artes"], [])

    def test_dimensoes(self) -> None:
        self.assertIn("dimensao_icone", self.r_de("assets/brand/android/android_icon_main_192.png", png(190, 192)))
        self.assertIn("dimensao_nome", self.r_de("assets/brand/android/android_icon_main_192.png", png(190, 192)))
        self.assertIn("dimensao_icone", self.r_de("assets/brand/android/android_icon_adaptive_fg_432.png", png(431, 432)))
        self.assertIn("dimensao_nome", self.r_de("assets/ui/illustrations/ilu_vazio_256x128.png", png(256, 120)))
        self.assertNotIn("dimensao_nome", self.r_de("assets/portraits/portrait_driver_base_03.png", png(256, 256)))
        fundo = self.r_de("assets/ui/backgrounds/bg_menu_x_1918x1080.png", png(1918, 1080, cor=2))
        self.assertIn("dimensao_fundo", fundo)
        self.assertIn("dimensao_multiplo_4", fundo)
        self.assertNotIn("dimensao_fundo", self.r_de("assets/ui/backgrounds/bg_menu_y_2400x1080.png", png(2400, 1080, cor=2)))

    def test_alfa(self) -> None:
        self.assertIn("alfa_ausente", self.r_de("assets/brand/splash/splash_logo_1024.png", png(1024, 512, cor=2)))
        self.assertIn("alfa_ausente", self.r_de("assets/track/track_car_white_64.png", png(64, 64, cor=0)))
        trns = self.r_de("assets/brand/logo/brand_symbol_512.png", png(512, 512, cor=3, trns=True))
        self.assertIn("alfa_trns", trns)
        self.assertNotIn("alfa_ausente", trns)
        self.assertNotIn("alfa_ausente", self.r_de("assets/brand/android/android_icon_main_192.png", png(192, 192, cor=2)))
        r = va.validar(self.lote.raiz, {})
        pend = {(p["caminho"], p["verificacao"]) for p in r["nao_verificado"]}
        self.assertIn(("assets/brand/logo/brand_symbol_512.png", "alfa_real"), pend)
        self.assertIn(("assets/brand/android/android_icon_main_192.png", "fundo_opaco"), pend)

    def test_png_metadados_basicos(self) -> None:
        def montar(cor: int, prof: int, *chunks: bytes) -> bytes:
            corpo = chunk(b"IHDR", struct.pack(">IIBBBBB", 64, 64, prof, cor, 0, 0, 0)) + b"".join(chunks)
            return va.PNG_SIG + corpo + chunk(b"IEND", b"")

        idat = chunk(b"IDAT", zlib.compress(b"\x00"))
        plte = chunk(b"PLTE", b"\x00" * 9)
        negativos = {
            "tRNS repetido": montar(2, 8, chunk(b"tRNS", b"\x00" * 6), chunk(b"tRNS", b"\x00" * 6), idat),
            "tRNS curto em cinza": montar(0, 8, chunk(b"tRNS", b"\x00"), idat),
            "tRNS curto em RGB": montar(2, 8, chunk(b"tRNS", b"\x00" * 2), idat),
            "tRNS com canal alfa": montar(6, 8, chunk(b"tRNS", b"\x00" * 6), idat),
            "tRNS antes do PLTE": montar(3, 8, chunk(b"tRNS", b"\x00"), plte, idat),
            "tRNS maior que a paleta": montar(3, 8, plte, chunk(b"tRNS", b"\x00" * 4), idat),
            "PLTE em cinza": montar(0, 8, plte, idat),
            "PLTE em cinza com alfa": montar(4, 8, plte, idat),
            "PLTE grande para 1 bit": montar(3, 1, plte, idat),
            "gAMA depois do PLTE": montar(3, 8, plte, chunk(b"gAMA", b"\x00" * 4), idat),
            "gAMA com tamanho errado": montar(6, 8, chunk(b"gAMA", b"\x00" * 3), idat),
            "sRGB e iCCP juntos": montar(6, 8, chunk(b"sRGB", b"\x00"), chunk(b"iCCP", b"p\x00\x00x"), idat),
            "sRGB inválido": montar(6, 8, chunk(b"sRGB", b"\x09"), idat),
            "pHYs depois do IDAT": montar(6, 8, idat, chunk(b"pHYs", b"\x00" * 9)),
            "bKGD com tamanho errado": montar(6, 8, chunk(b"bKGD", b"\x00" * 2), idat),
            "hIST sem PLTE": montar(2, 8, chunk(b"hIST", b"\x00" * 2), idat),
        }
        for n, (caso, dados) in enumerate(negativos.items()):
            with self.subTest(caso):
                self.assertIn("png_metadados", self.r_de("assets/track/track_meta_%02d.png" % n, dados))
        positivos = [
            montar(2, 8, chunk(b"gAMA", b"\x00" * 4), chunk(b"sRGB", b"\x00"), chunk(b"tRNS", b"\x00" * 6),
                   chunk(b"pHYs", b"\x00" * 9), idat, chunk(b"tEXt", b"k\x00v")),
            montar(3, 8, plte, chunk(b"tRNS", b"\x00" * 3), chunk(b"bKGD", b"\x00"), chunk(b"hIST", b"\x00" * 6), idat),
            montar(3, 2, chunk(b"PLTE", b"\x00" * 12), idat),
            montar(0, 16, chunk(b"tRNS", b"\x00" * 2), chunk(b"bKGD", b"\x00" * 2), idat),
        ]
        for n, dados in enumerate(positivos):
            with self.subTest(positivo=n):
                cods = self.r_de("assets/portraits/portrait_ok_%02d.png" % n, dados)
                self.assertFalse([c for c in cods if c.startswith("png_")], cods)

    def test_png_invalido_ou_truncado(self) -> None:
        bom = png(64, 64)
        casos = {
            "png_assinatura": b"GIF89a" + bom[6:],
            "png_truncado": bom[:-5],
            "png_crc": bom[:20] + bytes([bom[20] ^ 1]) + bom[21:],
            "png_ihdr": png(64, 64, cor=2, prof=4),
            "png_chunk_critico": png(64, 64, extra=chunk(b"ABCD", b"x")),
            "png_limite": png(64, 64, extra=chunk(b"tEXt", b"x" * (va.LIMITES["png_chunk_meta_bytes"] + 1))),
        }
        for n, (cod, dados) in enumerate(casos.items()):
            rel = "assets/track/track_marker_%d.png" % n
            with self.subTest(cod):
                self.assertIn(cod, self.r_de(rel, dados))
        enorme = va.PNG_SIG + chunk(b"IHDR", struct.pack(">IIBBBBB", 100000, 4, 8, 6, 0, 0, 0))
        self.assertIn("png_limite", self.r_de("assets/track/track_big.png", enorme + chunk(b"IEND", b"")))
        self.assertIn("png_dados_extras", self.r_de("assets/track/track_tail.png", bom + b"lixo"))
        sem_idat = va.PNG_SIG + chunk(b"IHDR", struct.pack(">IIBBBBB", 4, 4, 8, 6, 0, 0, 0)) + chunk(b"IEND", b"")
        self.assertIn("png_estrutura", self.r_de("assets/track/track_vazio.png", sem_idat))

    def test_svg(self) -> None:
        casos = {
            "svg_texto": b'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 8 8"><text>Oi</text></svg>',
            "svg_dtd": b'<?xml version="1.0"?><!DOCTYPE svg [<!ENTITY x SYSTEM "file:///etc/passwd">]><svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 8 8">&x;</svg>',
            "svg_script": b'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 8 8"><script>alert(1)</script></svg>',
            "svg_foreign_object": b'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 8 8"><foreignObject/></svg>',
            "svg_imagem": b'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 8 8"><image href="data:image/png;base64,AA"/></svg>',
            "svg_referencia_externa": b'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" viewBox="0 0 8 8"><use xlink:href="http://127.0.0.1:9/x.svg#a"/></svg>',
            "svg_viewbox": b'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 0 8"><path d="M0 0"/></svg>',
            "svg_mal_formado": b'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 8 8"><path></svg>',
            "svg_instrucao": b'<?xml-stylesheet href="http://127.0.0.1:9/a.css"?><svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 8 8"/>',
            "svg_recurso_nao_suportado": b'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 8 8"><filter id="f"/><mask id="m"/><pattern id="p"/></svg>',
            "svg_codificacao": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 8 8"/>'.encode("utf-16"),
        }
        for n, (cod, dados) in enumerate(casos.items()):
            with self.subTest(cod):
                self.assertIn(cod, self.r_de("assets/ui/icons/icon_caso_%02d.svg" % n, dados))
        estilo = b'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 8 8"><style>@import url(http://127.0.0.1:9/a.css);</style><path style="fill:url(http://127.0.0.1:9/g)"/></svg>'
        self.assertIn("svg_css_nao_validavel", self.r_de("assets/ui/icons/icon_estilo.svg", estilo))
        evento = b'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 8 8" onload="x()"/>'
        self.assertIn("svg_script", self.r_de("assets/ui/icons/icon_evento.svg", evento))
        for vb in (b"0 0 nan 8", b"0 0 inf 8", b"0 0 8", b"a b c d", b"0 0 -8 8"):
            with self.subTest(vb=vb):
                self.assertIn("svg_viewbox", self.r_de("assets/ui/icons/icon_vb.svg", b'<svg xmlns="http://www.w3.org/2000/svg" viewBox="' + vb + b'"/>'))
        cabeca = b'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" viewBox="0 0 8 8">'
        css_negativos = {
            "escape": (b'<style>.a{fill:u\\72l(http://127.0.0.1:9/g)}</style>', "svg_css_nao_validavel"),
            "comentario": (b'<style>.a{fill:url/**/(http://127.0.0.1:9/g)}</style>', "svg_css_nao_validavel"),
            "import": (b'<style>@import "http://127.0.0.1:9/a.css";</style>', "svg_css_nao_validavel"),
            "font-face": (b'<style>@font-face{font-family:x}</style>', "svg_css_nao_validavel"),
            "image-set": (b'<style>.a{fill:image-set("http://127.0.0.1:9/i.png" 1x)}</style>', "svg_css_nao_validavel"),
            "url com espaco": (b'<style>.a{fill:url (#g)}</style>', "svg_css_nao_validavel"),
            "estilo com escape": (b'<path style="fill:u\\72l(#g)" d="M0 0"/>', "svg_css_nao_validavel"),
            "estilo externo": (b'<path style="fill:URL( http://127.0.0.1:9/g )" d="M0 0"/>', "svg_css_nao_validavel"),
            "entidade numerica": (b'<path fill="&#117;rl(http://127.0.0.1:9/g)" d="M0 0"/>', "svg_referencia_externa"),
            "atributo externo": (b'<path fill="url(\'http://127.0.0.1:9/g\')" d="M0 0"/>', "svg_referencia_externa"),
            "url interna com sobra": (b'<path fill="url(#g) url(http://127.0.0.1:9/h)" d="M0 0"/>', "svg_referencia_externa"),
            "xml:base": (b'<g xml:base="http://127.0.0.1:9/"><use href="#g"/></g>', "svg_referencia_externa"),
            "href com espaco": (b'<use href="#g x"/>', "svg_referencia_externa"),
            "href relativo": (b'<use xlink:href="outro.svg#g"/>', "svg_referencia_externa"),
        }
        for n, (caso, (trecho, cod)) in enumerate(css_negativos.items()):
            with self.subTest(caso):
                self.assertIn(cod, self.r_de("assets/ui/icons/icon_css_%02d.svg" % n, cabeca + trecho + b"</svg>"))
        css_ok = cabeca + (b'<defs><linearGradient id="g.1:a"/></defs><style>.a{fill:url(#g.1:a);stroke:#111827}</style>'
                           b'<path class="a" style="fill:url( \'#g.1:a\' );opacity:0.5" fill="URL(#g.1:a)" d="M0 0"/>'
                           b'<use xlink:href="#g.1:a"/></svg>')
        self.assertEqual(self.r_de("assets/ui/icons/icon_css_ok.svg", css_ok), ["arte_nao_inventariada"])
        interno = b'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 8 8"><defs><linearGradient id="g"/></defs><path fill="url(#g)" d="M0 0"/><use href="#g"/></svg>'
        self.assertEqual(self.r_de("assets/ui/icons/icon_interno.svg", interno), ["arte_nao_inventariada"])

    def test_nenhum_acesso_externo(self) -> None:
        tentativas: list[tuple] = []
        original = socket.socket.connect

        def bloqueado(sock, endereco):  # pragma: no cover - só executa se houver tentativa
            tentativas.append(endereco)
            raise OSError("rede bloqueada no teste")

        socket.socket.connect = bloqueado
        try:
            self.test_svg()
        finally:
            socket.socket.connect = original
        self.assertEqual(tentativas, [])


class T03ManifestoECaminhos(Base):
    def test_manifesto(self) -> None:
        a = self.lote.gravar("assets/track/track_car_white_64.png", png(64, 64))
        b = self.lote.gravar("assets/track/track_flag_64.png", png(64, 64))
        c = self.lote.gravar("assets/track/track_sem_linha_64.png", png(64, 64))
        L = Lote.linha
        self.lote.manifesto([
            L("assets/track/track_car_white_64.png", a, "ART-A", sha256=sha(b"outro")),
            L("assets/track/track_flag_64.png", b, "ART-A", versao="0", status="pronto", origem="", licenca=""),
            L("assets/track/TRACK_FLAG_64.png", b, "ART-B", status="aprovado"),
            L("assets/track/track_inexistente_64.png", b, "ART-C", fonte_externa_sha256="xyz", substitui="ABC"),
            L("assets/README.md", b, "ART-D"),
            L("assets/track/track_car_white_64.png", a, "ART-E", sha256="nao-hex"),
        ])
        r = self.validar()
        cods = codigos(r, "erro")
        for esperado in ("hash_divergente", "manifesto_id_duplicado", "manifesto_versao", "manifesto_status",
                         "manifesto_origem", "manifesto_licenca", "manifesto_path_duplicado",
                         "manifesto_aprovacao", "arquivo_ausente", "manifesto_fonte_externa_sha256",
                         "manifesto_substitui", "manifesto_nao_arte", "manifesto_sha256"):
            self.assertIn(esperado, cods)
        self.assertIn("assets/track/track_sem_linha_64.png", [x["caminho"] for x in r["achados"] if x["codigo"] == "arte_nao_inventariada"])
        self.assertNotIn("assets/track/track_car_white_64.png", [x["caminho"] for x in r["achados"] if x["codigo"] == "arte_nao_inventariada"])
        self.assertIn("linha 4: path repetido da linha 3", [x["mensagem"] for x in r["achados"]])
        self.assertEqual(r["codigo_saida"], 1)
        del c

    def test_cabecalho_ausencia_e_limites(self) -> None:
        a = self.lote.gravar("assets/track/track_car_white_64.png", png(64, 64))
        r = self.validar()
        self.assertIn("manifesto_ausente", codigos(r))
        self.assertIn("arte_nao_inventariada", codigos(r))
        self.lote.manifesto([], cab="path,id,versao")
        self.assertIn("manifesto_cabecalho", codigos(self.validar()))
        self.lote.manifesto([Lote.linha("assets/track/track_car_white_64.png", a, "A")[:5]])
        self.assertIn("manifesto_colunas", codigos(self.validar()))
        self.lote.gravar("assets/MANIFEST.csv", b"x" * (va.LIMITES["manifesto_bytes"] + 1))
        self.assertIn("manifesto_limite", codigos(self.validar()))
        self.lote.gravar("assets/MANIFEST.csv", (CAB + "\n").encode() + b"\xff\xfe")
        self.assertIn("manifesto_codificacao", codigos(self.validar()))
        self.lote.gravar("assets/MANIFEST.csv", (CAB + "\n" + "x" * (va.LIMITES["manifesto_campo_chars"] + 10) + "\n").encode())
        self.assertIn("manifesto_invalido", codigos(self.validar()))
        lic = Lote.linha("assets/track/track_car_white_64.png", a, "A", licenca="CC-BY 4.0")
        self.lote.manifesto([lic])
        self.assertIn("licenca_sem_arquivo", codigos(self.validar(), "aviso"))

    def test_caminhos_reprovaveis_da_arvore_nao_sao_abertos(self) -> None:
        validos = ["assets/README.md", "assets/track/track_ok_64.png"]
        hostis = ["assets/track/track a_64.png", "assets/track/track:b_64.png", "assets/track/track\\c_64.png",
                  "assets/track/" + "t" * 250 + ".png", "assets/pasta com espaco/track_d_64.png",
                  "assets/LICENSES/licenca x.txt", "assets/track/track_e_64.png.import "]
        for rel in validos + hostis:
            self.lote.gravar(rel, png(64, 64))
        aberturas: list[str] = []
        original = va.abrir_regular

        def espiao(raiz, rel):
            aberturas.append(rel)
            return original(raiz, rel)

        va.abrir_regular = espiao
        try:
            r = self.validar()
        finally:
            va.abrir_regular = original
        self.assertEqual(aberturas, ["assets/track/track_ok_64.png"])
        recusados = sorted(a["caminho"] for a in r["achados"] if a["codigo"] == "caminho_inseguro")
        esperados = sorted(h for h in hostis if not h.startswith("assets/pasta com espaco/")) + ["assets/pasta com espaco"]
        self.assertEqual(recusados, sorted(esperados))
        with self.assertRaisesRegex(va.Inseguro, "fora de assets"):
            va.abrir_regular(self.lote.raiz, "track/x.png")

    def test_campos_com_quebra_de_linha_final(self) -> None:
        a = self.lote.gravar("assets/track/track_car_white_64.png", png(64, 64))
        linha = Lote.linha("assets/track/track_car_white_64.png", a, "ART-A")
        linha[va.COLUNAS.index("sha256")] = '"%s\n"' % sha(a)
        linha[va.COLUNAS.index("versao")] = '"1\n"'
        linha[va.COLUNAS.index("substitui")] = '"%s\n"' % sha(b"x")
        self.lote.manifesto([linha])
        cods = codigos(self.validar(), "erro")
        for cod in ("manifesto_sha256", "manifesto_versao", "manifesto_substitui"):
            self.assertIn(cod, cods)
        for regex in (va.NOME_RE, va.PASTA_RE, va.FONTE_RE, va.LICENCA_RE):
            self.assertIsNone(regex.fullmatch("abc\n"))
        self.assertEqual(va.tamanho_no_nome("x_64\n.png"), (None, None))

    def test_raiz_escapada_na_saida_humana(self) -> None:
        raiz = os.path.join(self._tmp.name, "r\x1b[31m\x07")
        os.makedirs(os.path.join(raiz, "assets"))
        p = subprocess.run([sys.executable, "-B", SCRIPT, "--raiz", raiz], capture_output=True, timeout=60)
        self.assertEqual(p.returncode, 0, p.stderr)
        self.assertNotIn(b"\x1b", p.stdout)
        self.assertNotIn(b"\x07", p.stdout)
        self.assertIn(b"r\\x1b[31m\\x07", p.stdout)

    def test_caminhos_inseguros_recusados_sem_acesso(self) -> None:
        fora = os.path.join(self._tmp.name, "fora.png")
        with open(fora, "wb") as f:
            f.write(png(64, 64))
        for p in ("/etc/passwd", "../fora.png", "assets/../fora.png", "assets/./x.png", "res://assets/x.png",
                  "assets\\x.png", "C:/x.png", "assets//x.png", "outros/x.png", "assets/a b.png", "assets/çã.png", ""):
            with self.subTest(p=p):
                self.assertIsNotNone(va.checar_caminho(p))
        self.assertIsNone(va.checar_caminho("assets/track/track_car_white_64.png"))
        self.assertIn("res://", va.checar_caminho("res://assets/x.png"))
        self.assertEqual(va.checar_caminho("assets/../fora.png"), "segmento vazio, '.' ou '..'")
        aberturas: list[str] = []
        original = va.abrir_regular

        def espiao(raiz, rel):
            aberturas.append(rel)
            return original(raiz, rel)

        self.lote.manifesto([Lote.linha("../fora.png", b"", "A"), Lote.linha("/etc/passwd", b"", "B")])
        va.abrir_regular = espiao
        try:
            r = self.validar()
        finally:
            va.abrir_regular = original
        self.assertEqual(aberturas, ["assets/MANIFEST.csv"])
        self.assertEqual(codigos(r, "erro").count("caminho_inseguro"), 2)

    def test_links_simbolicos_nao_seguidos(self) -> None:
        externo = os.path.join(self._tmp.name, "externo")
        os.makedirs(externo)
        with open(os.path.join(externo, "segredo.png"), "wb") as f:
            f.write(png(64, 64))
        os.makedirs(os.path.join(self.lote.raiz, "assets", "track"))
        os.symlink(os.path.join(externo, "segredo.png"), os.path.join(self.lote.raiz, "assets/track/track_link_64.png"))
        os.symlink(externo, os.path.join(self.lote.raiz, "assets/ui"))
        r = self.validar()
        links = sorted(a["caminho"] for a in r["achados"] if a["codigo"] == "link_simbolico")
        self.assertEqual(links, ["assets/track/track_link_64.png", "assets/ui"])
        self.assertEqual(r["inventario"]["artes"], [])
        for rel in ("assets/ui/segredo.png", "assets/track/track_link_64.png"):
            with self.assertRaisesRegex(va.Inseguro, "link simbólico"):
                va.abrir_regular(self.lote.raiz, rel)
        os.mkfifo(os.path.join(self.lote.raiz, "assets/track/track_fifo.png"))
        self.assertIn("arquivo_especial", codigos(self.validar()))

    def test_duplicidade_maiusculas_na_arvore(self) -> None:
        self.lote.gravar("assets/track/track_a_64.png", png(64, 64))
        self.lote.gravar("assets/track/Track_A_64.png", png(64, 64))
        if len(os.listdir(os.path.join(self.lote.raiz, "assets/track"))) < 2:
            self.skipTest("sistema de arquivos não diferencia maiúsculas")
        self.assertIn("duplicidade_maiusculas", codigos(self.validar()))

    def test_orcamento_opcional(self) -> None:
        a = self.lote.gravar("assets/ui/backgrounds/bg_menu_inicio_1920x1080.png", png(1920, 1080, cor=2))
        self.lote.manifesto([Lote.linha("assets/ui/backgrounds/bg_menu_inicio_1920x1080.png", a, "A")])
        r = self.validar()
        self.assertEqual(r["codigo_saida"], 0)
        self.assertIn("orcamento_nao_configurado", codigos(r, "info"))
        self.assertFalse(r["orcamento"]["configurado"])
        self.assertEqual(r["inventario"]["rgba_estimado_total_bytes"], 1920 * 1080 * 4)
        self.assertIn("estimativa bruta", r["inventario"]["nota"])
        r = self.validar(total_bytes=10, arquivo_bytes=10, maior_lado=1024, rgba_total_bytes=1000)
        for cod in ("orcamento_total", "orcamento_arquivo", "orcamento_lado", "orcamento_rgba"):
            self.assertIn(cod, codigos(r, "erro"))
        r = self.validar(total_bytes=10 ** 9, arquivo_bytes=10 ** 9, maior_lado=4096, rgba_total_bytes=10 ** 9)
        self.assertEqual(r["codigo_saida"], 0)
        p = self.cli("--orcamento-total-bytes", "0")
        self.assertEqual(p.returncode, 2)
        p = self.cli("--orcamento-maior-lado", "1024")
        self.assertEqual(p.returncode, 1)

    def test_limites_de_leitura(self) -> None:
        antigo = dict(va.LIMITES)
        try:
            va.LIMITES.update(svg_bytes=50, svg_elementos=3, arquivos=2)
            self.lote.gravar("assets/ui/icons/icon_grande.svg", SVG_OK)
            r = self.validar()
            self.assertIn("acima_limite_inspecao", codigos(r, "aviso"))
            va.LIMITES["svg_bytes"] = 1 << 20
            self.lote.gravar("assets/ui/icons/icon_grande.svg", b'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 8 8"><g/><g/><g/></svg>')
            self.assertIn("svg_limite", codigos(self.validar()))
            for n in range(3):
                self.lote.gravar("assets/ui/icons/icon_n%d.svg" % n, SVG_OK)
            r = self.validar()
            self.assertIn("limite_arquivos", codigos(r))
            self.assertEqual(r["codigo_saida"], 2)
        finally:
            va.LIMITES.clear()
            va.LIMITES.update(antigo)


class T04SomenteLeituraEOperacional(Base):
    def test_somente_leitura_por_hash(self) -> None:
        lote_valido(self.lote)
        self.lote.gravar("assets/track/track_ruim.png", b"\x89PNG quebrado")
        antes = hash_arvore(self.lote.raiz)
        mtimes = {p: os.stat(os.path.join(self.lote.raiz, p)).st_mtime_ns for p in antes}
        self.validar()
        self.cli("--json")
        self.cli()
        self.assertEqual(hash_arvore(self.lote.raiz), antes)
        self.assertEqual({p: os.stat(os.path.join(self.lote.raiz, p)).st_mtime_ns for p in antes}, mtimes)

    def test_erros_operacionais(self) -> None:
        p = subprocess.run([sys.executable, "-B", SCRIPT, "--raiz", os.path.join(self._tmp.name, "nao_existe")],
                           capture_output=True, text=True, timeout=60)
        self.assertEqual(p.returncode, 2)
        self.assertIn("raiz_invalida", p.stdout)
        self.assertEqual(self.cli("--perfil", "outro").returncode, 2)
        self.assertEqual(self.cli("--orcamento-arquivo-bytes", "abc").returncode, 2)
        if os.geteuid() == 0:
            self.skipTest("como root, a permissão negada não se reproduz")
        rel = "assets/track/track_trancado_64.png"
        self.lote.gravar(rel, png(64, 64))
        os.chmod(os.path.join(self.lote.raiz, rel), 0)
        r = self.validar()
        self.assertIn("leitura_falhou", codigos(r))
        self.assertEqual(r["codigo_saida"], 2)

    def test_erro_de_leitura_simulado(self) -> None:
        self.lote.gravar("assets/track/track_x_64.png", png(64, 64))
        original = va.abrir_regular

        def falha(raiz, rel):
            raise PermissionError(13, "Permission denied")

        va.abrir_regular = falha
        try:
            r = self.validar()
        finally:
            va.abrir_regular = original
        self.assertIn("leitura_falhou", codigos(r))
        self.assertEqual(r["codigo_saida"], 2)
        self.assertEqual(r["resultado"], "erro_operacional")

    def test_formatos_nao_inspecionados_e_pendencias(self) -> None:
        for rel in ("assets/models/car_base.glb", "assets/models/car_base.gltf", "assets/ui/illustrations/ilu_vazio.webp"):
            self.lote.gravar(rel, b"dados sinteticos")
        r = self.validar()
        estrutura = sorted(p["caminho"] for p in r["nao_verificado"] if p["verificacao"] == "estrutura")
        self.assertEqual(estrutura, ["assets/models/car_base.glb", "assets/models/car_base.gltf",
                                     "assets/ui/illustrations/ilu_vazio.webp"])
        self.assertTrue(all(i["sha256"] and i["inspecao"] == "nao_realizada" for i in r["inventario"]["artes"]))
        ids = [p["id"] for p in r["pendencias_manuais"]]
        self.assertEqual(ids, ["margem_zona_segura", "contraste", "proporcoes_16_9_20_9", "alfa_real",
                               "importacao_godot", "licenciamento"])
        self.assertTrue(any("não verifica juridicamente" in p["descricao"] for p in r["pendencias_manuais"]))

    def test_assets_atual_do_repositorio_sem_alteracoes(self) -> None:
        pasta = os.path.join(REPO, "assets")
        antes = hash_arvore(pasta) if os.path.isdir(pasta) else {}
        p = subprocess.run([sys.executable, "-B", SCRIPT, "--raiz", REPO, "--json"],
                           capture_output=True, text=True, timeout=60)
        self.assertIn(p.returncode, (0, 1), p.stderr)
        r = json.loads(p.stdout)
        self.assertNotEqual(r["resultado"], "erro_operacional")
        self.assertEqual(hash_arvore(pasta) if os.path.isdir(pasta) else {}, antes)


if __name__ == "__main__":
    unittest.main()
