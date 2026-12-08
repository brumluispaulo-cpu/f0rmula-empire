#!/usr/bin/env python3
"""TEC-003 — validação local e somente leitura dos recursos gráficos.

Ferramenta manual, fora do APK e do CI. Biblioteca padrão do Python 3, sem rede.
Perfil "art001-preliminar": regras da proposta ART-001 (PR nº 20, 576e907),
ainda não normativa. Uso e limites: tools/art/README.md.

Códigos de saída: 0 sem erro; 1 achados impeditivos; 2 erro operacional ou de
configuração.
"""

from __future__ import annotations

import argparse
import csv
import hashlib
import io
import json
import math
import os
import re
import stat
import struct
import sys
import zlib
import xml.etree.ElementTree as ET

FORMATO = 1
PERFIL = "art001-preliminar"
EXIT_OK, EXIT_ACHADOS, EXIT_OPERACIONAL = 0, 1, 2
SEVERIDADES = ("erro", "aviso", "info")

LIMITES = {
    "arquivos": 20000,             # arquivos percorridos em assets/
    "profundidade": 16,            # níveis de pasta
    "caminho_chars": 255,
    "manifesto_bytes": 1 << 20,
    "manifesto_linhas": 10000,
    "manifesto_campo_chars": 4096,
    "png_bytes": 64 << 20,         # acima disso só o hash é calculado
    "png_chunks": 10000,
    "png_chunk_meta_bytes": 1 << 20,
    "png_lado_max": 16384,
    "svg_bytes": 2 << 20,
    "svg_elementos": 50000,
}

COLUNAS = ["path", "id", "versao", "status", "origem", "licenca", "sha256",
           "fonte_externa_sha256", "substitui", "aprovacao", "observacao"]
STATUS = ("rascunho", "aprovado", "obsoleto")

EXT_INSPECIONADAS = ("png", "svg")
EXT_NAO_INSPECIONADAS = ("webp", "glb", "gltf", "bin", "woff2", "ttf", "otf")
EXT_FONTES = ("woff2", "ttf", "otf")
EXT_EDICAO = ("psd", "psb", "kra", "afdesign", "afphoto", "blend", "blend1",
              "fig", "xcf", "ai", "sketch", "clip", "procreate", "ora")

NOME_RE = re.compile(r"^[a-z0-9]+(?:_[a-z0-9]+)*\.[a-z0-9]+$")
FONTE_RE = re.compile(r"^[A-Za-z0-9]+(?:-[A-Za-z0-9]+)*\.(?:woff2|ttf|otf)$")
LICENCA_RE = re.compile(r"^[A-Za-z0-9][A-Za-z0-9._-]*$")
PASTA_RE = re.compile(r"^[a-z0-9]+(?:_[a-z0-9]+)*$")
VERSAO_NO_NOME_RE = re.compile(r"(?:^|_)(?:v[0-9]+|final|old|new|novo|copy|copia)(?:_|\.)")
SHA_RE = re.compile(r"^[0-9a-f]{64}$")
VERSAO_RE = re.compile(r"^[1-9][0-9]{0,8}$")

PNG_SIG = b"\x89PNG\r\n\x1a\n"
PNG_PROFUNDIDADES = {0: (1, 2, 4, 8, 16), 2: (8, 16), 3: (1, 2, 4, 8),
                     4: (8, 16), 6: (8, 16)}

SVG_NS = "http://www.w3.org/2000/svg"
SVG_PROIBIDOS = {
    "script": ("svg_script", "elemento <script> não é permitido"),
    "foreignObject": ("svg_foreign_object", "elemento <foreignObject> não é permitido"),
    "text": ("svg_texto", "texto vivo (<text>) não aparece no Godot; converter em curvas"),
    "tspan": ("svg_texto", "texto vivo (<tspan>) não aparece no Godot; converter em curvas"),
    "textPath": ("svg_texto", "texto vivo (<textPath>) não aparece no Godot; converter em curvas"),
    "image": ("svg_imagem", "imagem embutida ou externa (<image>) não é permitida"),
}
SVG_ADVERTIDOS = ("filter", "mask", "pattern", "animate", "animateTransform",
                  "animateMotion", "set", "font", "font-face")
REF_INTERNA_RE = re.compile(r"#[A-Za-z_][A-Za-z0-9_.:-]{0,127}")
URL_INICIO_RE = re.compile(r"url\s*\(", re.IGNORECASE)
URL_INTERNA_RE = re.compile(r"url\(\s*(['\"]?)#[A-Za-z_][A-Za-z0-9_.:-]{0,127}\1\s*\)", re.IGNORECASE)
CSS_CARREGA_RE = re.compile(r"(?:image-set|image|src|element|cross-fade|expression)\s*\(", re.IGNORECASE)
XML_NS = "http://www.w3.org/XML/1998/namespace"

PENDENCIAS_MANUAIS = [
    ("margem_zona_segura", "Margem de segurança (≥ 4 %) dos logotipos e zona segura de 264 px dos ícones adaptativos"),
    ("contraste", "Contraste dos fundos com painéis e textos do tema (SISTEMA-VISUAL.md §3)"),
    ("proporcoes_16_9_20_9", "Aparência em 16:9 e 20:9 (área central dos fundos e sangria)"),
    ("alfa_real", "Transparência efetiva, fundo opaco e ausência de halo (o leitor não decodifica pixels)"),
    ("importacao_godot", "Importação e renderização no Godot 4.7 (ThorVG, DPITexture, compressão, Compatibility)"),
    ("licenciamento", "Licença, originalidade e propriedade intelectual: a ferramenta não verifica juridicamente"),
]

LIMITACOES = [
    "PNG: confere assinatura, estrutura e CRC dos chunks e o IHDR; os dados de imagem (IDAT) não são descomprimidos.",
    "SVG: confere estrutura e elementos proibidos; não renderiza nem garante compatibilidade visual com o Godot.",
    "WebP, GLB/glTF, fontes e .bin: só nome, hash, tamanho e manifesto; inspeção estrutural não realizada.",
    "O perfil art001-preliminar reflete uma proposta não normativa (ART-001, D01–D06 pendentes).",
]


class Inseguro(Exception):
    """Caminho recusado antes de qualquer leitura."""


class Relatorio:
    def __init__(self) -> None:
        self.achados: list[dict] = []
        self.nao_verificado: list[dict] = []
        self.operacional = False

    def add(self, sev: str, codigo: str, caminho: str, msg: str) -> None:
        assert sev in SEVERIDADES
        self.achados.append({"severidade": sev, "codigo": codigo,
                             "caminho": caminho, "mensagem": msg})

    def pendente(self, caminho: str, verificacao: str, motivo: str) -> None:
        self.nao_verificado.append({"caminho": caminho, "verificacao": verificacao,
                                    "motivo": motivo})

    def falha_operacional(self, codigo: str, caminho: str, msg: str) -> None:
        self.operacional = True
        self.add("erro", codigo, caminho, msg)


# ---------------------------------------------------------------- caminhos

def checar_caminho(p: object) -> str | None:
    """Devolve o motivo da recusa, ou None se o caminho é aceito.

    Convenção única: relativo à raiz do projeto, começando por "assets/",
    com "/" como separador. "res://" não é aceito.
    """
    if not isinstance(p, str) or p == "":
        return "caminho vazio"
    if len(p) > LIMITES["caminho_chars"]:
        return "caminho longo demais"
    if any(ord(c) < 0x21 or ord(c) > 0x7E for c in p):
        return "caminho com espaço, controle ou caractere não ASCII"
    if p.lower().startswith("res://"):
        return "prefixo res:// não aceito; usar assets/..."
    if "\\" in p or ":" in p:
        return "separador ou esquema não aceito"
    if p.startswith("/"):
        return "caminho absoluto"
    partes = p.split("/")
    if any(x in ("", ".", "..") for x in partes):
        return "segmento vazio, '.' ou '..'"
    if partes[0] != "assets" or len(partes) < 2:
        return "fora de assets/"
    return None


def abrir_regular(raiz: str, rel: str):
    """Abre rel sem seguir links, conferindo cada componente.

    Limite: lstat por componente + O_NOFOLLOW no último não é contenção
    atômica. Uma troca concorrente de pasta por link entre a checagem e a
    abertura não é impedida; a ferramenta supõe um lote que ninguém altera
    durante a validação.
    """
    motivo = checar_caminho(rel)
    if motivo:
        raise Inseguro(motivo)
    atual = raiz
    partes = rel.split("/")
    for i, parte in enumerate(partes):
        atual = os.path.join(atual, parte)
        st = os.lstat(atual)
        if stat.S_ISLNK(st.st_mode):
            raise Inseguro("link simbólico em " + "/".join(partes[: i + 1]))
        ultimo = i == len(partes) - 1
        if not ultimo and not stat.S_ISDIR(st.st_mode):
            raise Inseguro("componente não é pasta")
        if ultimo and not stat.S_ISREG(st.st_mode):
            raise Inseguro("não é arquivo regular")
    flags = os.O_RDONLY | getattr(os, "O_NOFOLLOW", 0) | getattr(os, "O_NONBLOCK", 0)
    fd = os.open(atual, flags)
    try:
        fst = os.fstat(fd)
        if not stat.S_ISREG(fst.st_mode) or (fst.st_dev, fst.st_ino) != (st.st_dev, st.st_ino):
            raise Inseguro("arquivo trocado durante a leitura")
        return os.fdopen(fd, "rb")
    except BaseException:
        os.close(fd)
        raise


def percorrer(raiz: str, rep: Relatorio) -> list[str] | None:
    """Lista os arquivos regulares de assets/ sem seguir links."""
    base = os.path.join(raiz, "assets")
    try:
        st = os.lstat(base)
    except FileNotFoundError:
        rep.add("info", "assets_ausente", "assets", "pasta assets/ não existe")
        return []
    except OSError as e:
        rep.falha_operacional("leitura_falhou", "assets", "não foi possível ler assets/: " + e.strerror)
        return None
    if stat.S_ISLNK(st.st_mode):
        rep.add("erro", "link_simbolico", "assets", "assets/ é link simbólico; não seguido")
        return []
    if not stat.S_ISDIR(st.st_mode):
        rep.add("erro", "assets_nao_pasta", "assets", "assets não é uma pasta")
        return []
    arquivos: list[str] = []
    pilha = [("assets", base, 0)]
    while pilha:
        rel_dir, abs_dir, nivel = pilha.pop()
        try:
            entradas = sorted(os.scandir(abs_dir), key=lambda e: e.name)
        except OSError as e:
            rep.falha_operacional("leitura_falhou", rel_dir, "pasta ilegível: " + (e.strerror or str(e)))
            continue
        for ent in entradas:
            if any(ord(c) < 0x20 or ord(c) > 0x7E for c in ent.name):
                rep.add("erro", "nome_invalido", rel_dir + "/" + _seguro(ent.name),
                        "nome com caractere de controle ou não ASCII; não lido")
                continue
            rel = rel_dir + "/" + ent.name
            motivo = checar_caminho(rel)
            if motivo:
                rep.add("erro", "caminho_inseguro", rel, motivo + "; não lido nem percorrido")
                continue
            try:
                if ent.is_symlink():
                    rep.add("erro", "link_simbolico", rel, "link simbólico não é seguido nem aceito")
                elif ent.is_dir(follow_symlinks=False):
                    if nivel + 1 >= LIMITES["profundidade"]:
                        rep.add("erro", "limite_profundidade", rel, "pastas aninhadas demais; não percorrida")
                    else:
                        pilha.append((rel, ent.path, nivel + 1))
                elif ent.is_file(follow_symlinks=False):
                    if len(arquivos) >= LIMITES["arquivos"]:
                        rep.falha_operacional("limite_arquivos", "assets", "arquivos demais; varredura interrompida")
                        return arquivos
                    arquivos.append(rel)
                else:
                    rep.add("erro", "arquivo_especial", rel, "não é arquivo regular nem pasta")
            except OSError as e:
                rep.falha_operacional("leitura_falhou", rel, "não foi possível examinar: " + (e.strerror or str(e)))
    return sorted(arquivos)


def auxiliar(rel: str) -> bool:
    """README, manifesto, licenças e .import não são artes finais."""
    nome = rel.rsplit("/", 1)[-1]
    return (rel == "assets/MANIFEST.csv" or nome == "README.md"
            or rel.startswith("assets/LICENSES/") or nome.endswith(".import"))


def extensao(rel: str) -> str:
    nome = rel.rsplit("/", 1)[-1]
    return nome.rsplit(".", 1)[-1].lower() if "." in nome else ""


# ---------------------------------------------------------------- nomes

def checar_nomes(arquivos: list[str], rep: Relatorio) -> None:
    vistos: dict[str, str] = {}
    for rel in arquivos:
        chave = rel.lower()
        if chave in vistos:
            rep.add("erro", "duplicidade_maiusculas", rel,
                    "difere de %s só por maiúsculas/minúsculas" % vistos[chave])
        else:
            vistos[chave] = rel
        partes = rel.split("/")
        for pasta in partes[1:-1]:
            if pasta != "LICENSES" and not PASTA_RE.fullmatch(pasta):
                rep.add("erro", "nome_pasta", rel, "pasta '%s' fora da convenção (ASCII minúsculo, dígitos e _)" % _seguro(pasta))
                break
        nome = partes[-1]
        if rel.startswith("assets/LICENSES/"):
            if not LICENCA_RE.fullmatch(nome):
                rep.add("aviso", "nome_licenca", rel, "nome de arquivo de licença fora do padrão ASCII")
            continue
        if auxiliar(rel):
            continue
        ext = extensao(rel)
        if ext in EXT_EDICAO:
            rep.add("erro", "extensao_edicao_proibida", rel, "arquivo de edição (.%s) não pode ficar em assets/" % ext)
            continue
        if ext not in EXT_INSPECIONADAS + EXT_NAO_INSPECIONADAS:
            rep.add("erro", "extensao_nao_suportada", rel, "extensão não reconhecida pelo perfil")
            continue
        if ext in EXT_FONTES and rel.startswith("assets/fonts/"):
            if not FONTE_RE.fullmatch(nome):
                rep.add("erro", "nome_invalido", rel, "fonte fora do padrão <familia>-<peso>.<ext> em ASCII")
            continue
        if not NOME_RE.fullmatch(nome):
            rep.add("erro", "nome_invalido", rel, "nome fora da convenção (ASCII minúsculo, dígitos e _)")
        elif VERSAO_NO_NOME_RE.search(nome):
            rep.add("aviso", "nome_com_versao", rel, "a versão não entra no nome (Git e MANIFEST.csv controlam)")


def _seguro(texto: str, limite: int | None = 120) -> str:
    """Forma exibível: só ASCII imprimível; o resto vira escape (sem sequências de terminal)."""
    return "".join(c if 0x20 <= ord(c) <= 0x7E else c.encode("unicode_escape", "backslashreplace").decode("ascii")
                   if ord(c) < 0xD800 or ord(c) > 0xDFFF else "\\x%02x" % (ord(c) - 0xDC00)
                   for c in texto)[:limite]


# ---------------------------------------------------------------- PNG

def inspecionar_png(dados: bytes, rel: str, rep: Relatorio) -> dict | None:
    if len(dados) < 8 or dados[:8] != PNG_SIG:
        rep.add("erro", "png_assinatura", rel, "assinatura PNG ausente ou inválida")
        return None
    pos, n = 8, 0
    ihdr = None
    tem_plte = tem_trns = tem_idat = idat_fechado = False
    vistos: set[str] = set()
    paleta = 0
    while True:
        if pos + 8 > len(dados):
            rep.add("erro", "png_truncado", rel, "arquivo termina antes do IEND")
            return None
        tamanho, tipo = struct.unpack(">I4s", dados[pos:pos + 8])
        if not all(65 <= c <= 90 or 97 <= c <= 122 for c in tipo):
            rep.add("erro", "png_chunk_invalido", rel, "tipo de chunk inválido")
            return None
        nome = tipo.decode("ascii")
        if tamanho > 0x7FFFFFFF:
            rep.add("erro", "png_chunk_invalido", rel, "tamanho de chunk inválido em %s" % nome)
            return None
        if nome != "IDAT" and tamanho > LIMITES["png_chunk_meta_bytes"]:
            rep.add("erro", "png_limite", rel, "chunk %s acima do limite de leitura" % nome)
            return None
        fim = pos + 12 + tamanho
        if fim > len(dados):
            rep.add("erro", "png_truncado", rel, "chunk %s truncado" % nome)
            return None
        corpo = dados[pos + 8:pos + 8 + tamanho]
        crc = struct.unpack(">I", dados[pos + 8 + tamanho:fim])[0]
        if zlib.crc32(tipo + corpo) & 0xFFFFFFFF != crc:
            rep.add("erro", "png_crc", rel, "CRC inválido no chunk %s" % nome)
            return None
        n += 1
        if n > LIMITES["png_chunks"]:
            rep.add("erro", "png_limite", rel, "chunks demais")
            return None
        if n == 1 and nome != "IHDR":
            rep.add("erro", "png_estrutura", rel, "o primeiro chunk não é IHDR")
            return None
        problema = _problema_metadado(nome, tamanho, corpo, ihdr, vistos, tem_plte, tem_idat, paleta)
        if problema:
            rep.add("erro", "png_metadados", rel, problema)
            return None
        vistos.add(nome)
        if nome == "IHDR":
            if n != 1 or tamanho != 13:
                rep.add("erro", "png_estrutura", rel, "IHDR repetido ou com tamanho errado")
                return None
            w, h, prof, cor, comp, filt, entrel = struct.unpack(">IIBBBBB", corpo)
            if w == 0 or h == 0:
                rep.add("erro", "png_ihdr", rel, "dimensão zero")
                return None
            if w > LIMITES["png_lado_max"] or h > LIMITES["png_lado_max"]:
                rep.add("erro", "png_limite", rel, "dimensão %dx%d acima do limite seguro" % (w, h))
                return None
            if cor not in PNG_PROFUNDIDADES or prof not in PNG_PROFUNDIDADES[cor]:
                rep.add("erro", "png_ihdr", rel, "combinação inválida de profundidade %d e tipo de cor %d" % (prof, cor))
                return None
            if comp != 0 or filt != 0 or entrel not in (0, 1):
                rep.add("erro", "png_ihdr", rel, "método de compressão, filtro ou entrelaçamento inválido")
                return None
            ihdr = (w, h, prof, cor)
        elif nome == "PLTE":
            if tem_idat or tem_plte or tamanho == 0 or tamanho % 3 or tamanho > 768:
                rep.add("erro", "png_estrutura", rel, "PLTE inválido ou fora de ordem")
                return None
            tem_plte = True
            paleta = tamanho // 3
        elif nome == "tRNS":
            if tem_idat:
                rep.add("erro", "png_estrutura", rel, "tRNS depois do IDAT")
                return None
            tem_trns = True
        elif nome == "IDAT":
            if idat_fechado:
                rep.add("erro", "png_estrutura", rel, "chunks IDAT não consecutivos")
                return None
            tem_idat = True
        elif nome == "IEND":
            if tamanho != 0:
                rep.add("erro", "png_estrutura", rel, "IEND com conteúdo")
                return None
            break
        elif nome[0].isupper():
            rep.add("erro", "png_chunk_critico", rel, "chunk crítico desconhecido %s" % nome)
            return None
        if tem_idat and nome != "IDAT":
            idat_fechado = True
        pos = fim
    if not tem_idat:
        rep.add("erro", "png_estrutura", rel, "sem dados de imagem (IDAT)")
        return None
    w, h, prof, cor = ihdr
    if cor == 3 and not tem_plte:
        rep.add("erro", "png_estrutura", rel, "imagem indexada sem PLTE")
        return None
    if fim < len(dados):
        rep.add("aviso", "png_dados_extras", rel, "%d bytes depois do IEND" % (len(dados) - fim))
    if cor in (4, 6):
        alfa = "canal"
    elif tem_trns:
        alfa = "trns"
    else:
        alfa = "nenhum"
    return {"largura": w, "altura": h, "profundidade": prof, "tipo_cor": cor, "alfa": alfa}


PNG_UNICOS = {"IHDR", "PLTE", "tRNS", "gAMA", "cHRM", "sRGB", "iCCP", "sBIT", "bKGD",
              "hIST", "pHYs", "tIME", "eXIf"}
PNG_ANTES_PLTE = {"gAMA", "cHRM", "sRGB", "iCCP", "sBIT"}
PNG_ANTES_IDAT = PNG_ANTES_PLTE | {"PLTE", "tRNS", "bKGD", "hIST", "pHYs", "sPLT"}
PNG_TAMANHOS = {"gAMA": 4, "cHRM": 32, "sRGB": 1, "pHYs": 9, "tIME": 7}


def _problema_metadado(nome: str, tamanho: int, corpo: bytes, ihdr: tuple | None,
                       vistos: set[str], tem_plte: bool, tem_idat: bool, paleta: int) -> str | None:
    """Ordem, unicidade e comprimento dos chunks básicos (PNG 3ª ed., §5.6 e §11)."""
    if nome in PNG_UNICOS and nome in vistos:
        return "chunk %s repetido" % nome
    if nome in PNG_ANTES_IDAT and tem_idat:
        return "%s depois do IDAT" % nome
    if nome in PNG_ANTES_PLTE and tem_plte:
        return "%s depois do PLTE" % nome
    if nome in PNG_TAMANHOS and tamanho != PNG_TAMANHOS[nome]:
        return "%s com comprimento inválido" % nome
    if nome == "sRGB" and corpo[0] > 3:
        return "sRGB com intenção inválida"
    if nome in ("sRGB", "iCCP") and ({"sRGB", "iCCP"} - {nome}) & vistos:
        return "sRGB e iCCP juntos"
    if ihdr is None:
        return None
    _, _, prof, cor = ihdr
    if nome == "PLTE":
        if cor in (0, 4):
            return "PLTE proibido em tons de cinza"
        if cor == 3 and tamanho // 3 > (1 << prof):
            return "PLTE com mais entradas que a profundidade permite"
    elif nome == "tRNS":
        if cor in (4, 6):
            return "tRNS proibido com canal alfa"
        if cor == 0 and tamanho != 2:
            return "tRNS com comprimento inválido para tons de cinza"
        if cor == 2 and tamanho != 6:
            return "tRNS com comprimento inválido para RGB"
        if cor == 3:
            if not tem_plte:
                return "tRNS antes do PLTE"
            if tamanho == 0 or tamanho > paleta:
                return "tRNS com mais entradas que a paleta"
    elif nome == "bKGD":
        if tamanho != {0: 2, 2: 6, 3: 1, 4: 2, 6: 6}[cor]:
            return "bKGD com comprimento inválido"
        if cor == 3 and not tem_plte:
            return "bKGD antes do PLTE"
    elif nome == "hIST":
        if not tem_plte or tamanho != 2 * paleta:
            return "hIST sem PLTE ou com comprimento inválido"
    return None


def tamanho_no_nome(nome: str) -> tuple[int | None, int | None]:
    """Sufixo _<largura> ou _<L>x<A> (sem zero à esquerda e ≥ 16)."""
    ultimo = nome.rsplit(".", 1)[0].rsplit("_", 1)[-1]
    m = re.fullmatch(r"^([1-9][0-9]*)x([1-9][0-9]*)$", ultimo)
    if m:
        return int(m.group(1)), int(m.group(2))
    if re.fullmatch(r"^[1-9][0-9]*$", ultimo) and int(ultimo) >= 16:
        return int(ultimo), None
    return None, None


ICONES = {  # prefixo em assets/brand/android/ → (lado, alfa exigido, opaco proposto)
    "android_icon_main": (192, False, True),
    "android_icon_adaptive_fg": (432, True, False),
    "android_icon_adaptive_bg": (432, False, True),
    "android_icon_monochrome": (432, True, False),
}
FUNDOS_PROPOSTOS = ((1920, 1080), (2400, 1080))


def regras_png(rel: str, info: dict, rep: Relatorio) -> None:
    nome = rel.rsplit("/", 1)[-1]
    w, h = info["largura"], info["altura"]
    lw, lh = tamanho_no_nome(nome)
    if lw is not None and lw != w:
        rep.add("erro", "dimensao_nome", rel, "largura %d difere da indicada no nome (%d)" % (w, lw))
    if lh is not None and lh != h:
        rep.add("erro", "dimensao_nome", rel, "altura %d difere da indicada no nome (%d)" % (h, lh))
    alfa_exigido = False
    opaco = False
    margem = False
    if rel.startswith("assets/brand/android/"):
        for prefixo, (lado, alfa, op) in ICONES.items():
            if nome.startswith(prefixo):
                if (w, h) != (lado, lado):
                    rep.add("erro", "dimensao_icone", rel, "ícone deve ter %dx%d (tem %dx%d)" % (lado, lado, w, h))
                alfa_exigido, opaco, margem = alfa, op, True
                break
        else:
            rep.add("aviso", "categoria_desconhecida", rel, "ícone Android sem categoria reconhecida")
    elif rel.startswith("assets/brand/logo/") or rel.startswith("assets/brand/splash/"):
        alfa_exigido = margem = True
    elif rel.startswith("assets/track/") or nome.startswith("sprite_"):
        alfa_exigido = True
    elif rel.startswith("assets/ui/backgrounds/"):
        if (w, h) not in FUNDOS_PROPOSTOS:
            rep.add("aviso", "dimensao_fundo", rel, "fundo %dx%d difere dos propostos 1920x1080 e 2400x1080" % (w, h))
        if w % 4 or h % 4:
            rep.add("erro", "dimensao_multiplo_4", rel, "dimensões devem ser múltiplas de 4 (ETC2/ASTC)")
        rep.pendente(rel, "contraste_area_central", "contraste e área central 16:9 exigem conferência visual")
    if alfa_exigido:
        if info["alfa"] == "nenhum":
            rep.add("erro", "alfa_ausente", rel, "formato sem canal alfa nem tRNS; transparência exigida")
        elif info["alfa"] == "trns":
            rep.add("aviso", "alfa_trns", rel, "transparência por tRNS, não por canal alfa (proposta: RGBA 8 bits)")
        if not (info["tipo_cor"] == 6 and info["profundidade"] == 8):
            rep.add("aviso", "png_nao_rgba8", rel, "proposta ART-001 §5: RGBA de 8 bits")
        rep.pendente(rel, "alfa_real", "o canal alfa existe no formato; transparência efetiva e halo não verificados (pixels não decodificados)")
    if opaco:
        rep.pendente(rel, "fundo_opaco", "opacidade real não verificada (pixels não decodificados)")
    if margem:
        rep.pendente(rel, "margem_zona_segura", "margem e zona segura exigem conferência visual")


# ---------------------------------------------------------------- SVG

def _local(nome: str) -> tuple[str, str]:
    if nome.startswith("{"):
        ns, local = nome[1:].split("}", 1)
        return ns, local
    return "", nome


def _css_problema(texto: str, estilo: bool) -> str | None:
    """Política conservadora: aceita só um subconjunto simples de CSS.

    Não é um sanitizador de CSS: o que não se consegue validar com segurança
    (escapes, comentários, regras @, funções que carregam recursos, url()
    que não seja #id simples) é recusado.
    """
    if estilo:
        if "\\" in texto:
            return "escape de CSS"
        if "/*" in texto or "*/" in texto or "<!--" in texto or "-->" in texto:
            return "comentário em CSS"
        if "@" in texto:
            return "regra @ de CSS"
    if CSS_CARREGA_RE.search(texto):
        return "função de CSS que carrega recurso"
    for m in URL_INICIO_RE.finditer(texto):
        if not URL_INTERNA_RE.match(texto, m.start()):
            return "url() que não é referência interna simples (#id)"
    return None


def inspecionar_svg(dados: bytes, rel: str, rep: Relatorio) -> bool:
    if dados.startswith((b"\xff\xfe", b"\xfe\xff")) or b"\x00" in dados:
        rep.add("erro", "svg_codificacao", rel, "somente UTF-8 é aceito")
        return False
    baixo = dados.lower()
    if b"<!doctype" in baixo or b"<!entity" in baixo:
        rep.add("erro", "svg_dtd", rel, "DTD ou entidades não são aceitos; arquivo não interpretado")
        return False
    m = re.match(rb"^(?:\xef\xbb\xbf)?\s*<\?xml[^>]*encoding\s*=\s*['\"]([A-Za-z0-9._-]+)['\"]", dados)
    if m and m.group(1).lower() not in (b"utf-8", b"us-ascii", b"ascii"):
        rep.add("erro", "svg_codificacao", rel, "somente UTF-8 é aceito")
        return False
    raiz = None
    n = 0
    encontrados: set[tuple[str, str, str]] = set()

    def achado(sev: str, cod: str, msg: str) -> None:
        if (sev, cod, msg) not in encontrados:
            encontrados.add((sev, cod, msg))
            rep.add(sev, cod, rel, msg)

    try:
        for evento, el in ET.iterparse(io.BytesIO(dados), events=("start", "end", "pi")):
            if evento == "end":
                if _local(el.tag) in ((SVG_NS, "style"), ("", "style")):
                    problema = "elemento filho em <style>" if len(el) else _css_problema(el.text or "", True)
                    if problema:
                        achado("erro", "svg_css_nao_validavel", "<style> recusado: " + problema)
                continue
            n += 1
            if n > LIMITES["svg_elementos"]:
                rep.add("erro", "svg_limite", rel, "elementos demais; leitura interrompida")
                return False
            if evento == "pi":
                achado("erro", "svg_instrucao", "instrução de processamento não permitida (ex.: xml-stylesheet)")
                continue
            ns, local = _local(el.tag)
            if raiz is None:
                raiz = el
                if local != "svg" or ns not in (SVG_NS, ""):
                    rep.add("erro", "svg_raiz", rel, "elemento raiz não é <svg>")
                    return False
            if ns not in (SVG_NS, ""):
                achado("aviso", "svg_metadados_editor", "elementos de outro espaço de nomes (metadados de editor)")
            elif local in SVG_PROIBIDOS:
                achado("erro", *SVG_PROIBIDOS[local])
            elif local in SVG_ADVERTIDOS or local.startswith("fe"):
                achado("aviso", "svg_recurso_nao_suportado", "<%s> tem suporte limitado no rasterizador do Godot" % local)
            elif local == "metadata":
                achado("aviso", "svg_metadados_editor", "<metadata> deve ser removido do arquivo final")
            for nome_attr, valor in el.attrib.items():
                ns_attr, attr = _local(nome_attr)
                if ns_attr == XML_NS and attr == "base":
                    achado("erro", "svg_referencia_externa", "xml:base não é aceito")
                    continue
                if attr.lower().startswith("on"):
                    achado("erro", "svg_script", "atributo de evento (%s) não é permitido" % _seguro(attr))
                elif attr == "href":
                    v = valor.strip()
                    if v.lower().startswith("data:"):
                        achado("erro", "svg_imagem", "conteúdo embutido (data:) não é permitido")
                    elif not REF_INTERNA_RE.fullmatch(v):
                        achado("erro", "svg_referencia_externa", "href que não é referência interna simples (#id)")
                if attr in ("filter", "mask"):
                    achado("aviso", "svg_recurso_nao_suportado", "atributo %s tem suporte limitado no Godot" % attr)
                problema = _css_problema(valor, attr == "style")
                if problema:
                    cod = "svg_css_nao_validavel" if attr == "style" else "svg_referencia_externa"
                    achado("erro", cod, "atributo %s recusado: %s" % (_seguro(attr, 40), problema))
    except ET.ParseError as e:
        rep.add("erro", "svg_mal_formado", rel, "XML mal formado (linha %d)" % e.position[0])
        return False
    if raiz is None:
        rep.add("erro", "svg_mal_formado", rel, "documento vazio")
        return False
    vb = raiz.get("viewBox")
    if vb is None:
        rep.add("erro", "svg_viewbox", rel, "viewBox ausente")
    else:
        partes = [p for p in re.split(r"[\s,]+", vb.strip()) if p]
        try:
            numeros = [float(p) for p in partes]
        except ValueError:
            numeros = []
        if len(numeros) != 4 or not all(math.isfinite(x) for x in numeros) or numeros[2] <= 0 or numeros[3] <= 0:
            rep.add("erro", "svg_viewbox", rel, "viewBox deve ter 4 números finitos e largura/altura positivas")
        else:
            if numeros[0] != 0 or numeros[1] != 0:
                rep.add("aviso", "svg_viewbox_origem", rel, "proposta ART-001 §5: origem em 0,0")
            w, h = _numero(raiz.get("width")), _numero(raiz.get("height"))
            if w and h and abs(w / h - numeros[2] / numeros[3]) > 0.01 * (numeros[2] / numeros[3]):
                rep.add("aviso", "svg_dimensoes_conflitantes", rel, "width/height com proporção diferente do viewBox")
    rep.pendente(rel, "renderizacao_godot", "renderização e aparência no Godot não verificadas")
    return True


def _numero(v: str | None) -> float | None:
    if v is None:
        return None
    m = re.fullmatch(r"^\s*([0-9]*\.?[0-9]+)\s*(px)?\s*$", v)
    if not m:
        return None
    x = float(m.group(1))
    return x if x > 0 and math.isfinite(x) else None


# ---------------------------------------------------------------- arquivos

def ler_arte(raiz: str, rel: str, rep: Relatorio) -> dict:
    item = {"caminho": rel, "bytes": None, "sha256": None, "formato": extensao(rel),
            "inspecao": "nao_realizada"}
    ext = item["formato"]
    limite = {"png": LIMITES["png_bytes"], "svg": LIMITES["svg_bytes"]}.get(ext, 0)
    try:
        with abrir_regular(raiz, rel) as f:
            tamanho = os.fstat(f.fileno()).st_size
            item["bytes"] = tamanho
            h = hashlib.sha256()
            dados = None
            if ext in EXT_INSPECIONADAS and tamanho <= limite:
                dados = f.read(limite + 1)
                h.update(dados)
            else:
                while True:
                    bloco = f.read(1 << 20)
                    if not bloco:
                        break
                    h.update(bloco)
            item["sha256"] = h.hexdigest()
    except Inseguro as e:
        rep.add("erro", "caminho_inseguro", rel, str(e))
        item["inspecao"] = "recusada"
        return item
    except OSError as e:
        rep.falha_operacional("leitura_falhou", rel, "arquivo ilegível: " + (e.strerror or str(e)))
        item["inspecao"] = "falhou"
        return item
    if ext not in EXT_INSPECIONADAS:
        rep.pendente(rel, "estrutura", "formato .%s sem inspeção estrutural nesta versão" % ext)
        return item
    if dados is None or len(dados) > limite:
        rep.add("aviso", "acima_limite_inspecao", rel, "acima do limite de leitura (%d bytes); estrutura não inspecionada" % limite)
        rep.pendente(rel, "estrutura", "acima do limite de leitura")
        return item
    if ext == "png":
        info = inspecionar_png(dados, rel, rep)
        if info is None:
            item["inspecao"] = "falhou"
            return item
        item.update(info)
        item["rgba_estimado_bytes"] = info["largura"] * info["altura"] * 4
        item["inspecao"] = "realizada"
        regras_png(rel, info, rep)
    else:
        item["inspecao"] = "realizada" if inspecionar_svg(dados, rel, rep) else "falhou"
    return item


# ---------------------------------------------------------------- manifesto

def ler_manifesto(raiz: str, presentes: set[str], rep: Relatorio) -> list[dict] | None:
    rel = "assets/MANIFEST.csv"
    if rel not in presentes:
        return None
    try:
        with abrir_regular(raiz, rel) as f:
            bruto = f.read(LIMITES["manifesto_bytes"] + 1)
    except Inseguro as e:
        rep.add("erro", "caminho_inseguro", rel, str(e))
        return []
    except OSError as e:
        rep.falha_operacional("leitura_falhou", rel, "manifesto ilegível: " + (e.strerror or str(e)))
        return []
    if len(bruto) > LIMITES["manifesto_bytes"]:
        rep.add("erro", "manifesto_limite", rel, "manifesto acima de %d bytes" % LIMITES["manifesto_bytes"])
        return []
    try:
        texto = bruto.decode("utf-8-sig")
    except UnicodeDecodeError:
        rep.add("erro", "manifesto_codificacao", rel, "manifesto deve estar em UTF-8")
        return []
    antigo = csv.field_size_limit()
    csv.field_size_limit(LIMITES["manifesto_campo_chars"])
    linhas: list[dict] = []
    try:
        leitor = csv.reader(io.StringIO(texto, newline=""), strict=True)
        cabecalho = next(leitor, None)
        if cabecalho != COLUNAS:
            rep.add("erro", "manifesto_cabecalho", rel, "cabeçalho deve ser exatamente: " + ",".join(COLUNAS))
            return []
        for valores in leitor:
            num = leitor.line_num
            if not valores:
                continue
            if len(linhas) >= LIMITES["manifesto_linhas"]:
                rep.add("erro", "manifesto_limite", rel, "linhas demais")
                break
            if len(valores) != len(COLUNAS):
                rep.add("erro", "manifesto_colunas", rel, "linha %d com %d colunas (esperadas %d)" % (num, len(valores), len(COLUNAS)))
                continue
            linha = dict(zip(COLUNAS, valores))
            linha["_linha"] = num
            linhas.append(linha)
    except csv.Error as e:
        rep.add("erro", "manifesto_invalido", rel, "CSV inválido: %s" % _seguro(str(e)))
        return []
    finally:
        csv.field_size_limit(antigo)
    return linhas


def validar_manifesto(linhas: list[dict], artes: dict[str, dict], rep: Relatorio) -> set[str]:
    rel = "assets/MANIFEST.csv"
    caminhos: dict[str, int] = {}
    ids: dict[str, int] = {}
    inventariados: set[str] = set()
    for ln in linhas:
        num = ln["_linha"]
        onde = "linha %d" % num
        p = ln["path"]
        motivo = checar_caminho(p)
        if motivo:
            rep.add("erro", "caminho_inseguro", rel, "%s: %s; não acessado" % (onde, motivo))
        else:
            chave = p.lower()
            if chave in caminhos:
                rep.add("erro", "manifesto_path_duplicado", rel, "%s: path repetido da linha %d" % (onde, caminhos[chave]))
            else:
                caminhos[chave] = num
            if auxiliar(p):
                rep.add("erro", "manifesto_nao_arte", p, "%s: README, manifesto, licença ou .import não são artes finais" % onde)
            elif p not in artes:
                rep.add("erro", "arquivo_ausente", p, "%s: arquivo do manifesto não encontrado" % onde)
            else:
                inventariados.add(p)
                real = artes[p].get("sha256")
                if real and SHA_RE.fullmatch(ln["sha256"]) and real != ln["sha256"]:
                    rep.add("erro", "hash_divergente", p, "%s: sha256 do manifesto difere do arquivo" % onde)
        i = ln["id"]
        if not i or any(ord(c) < 0x21 or ord(c) > 0x7E for c in i):
            rep.add("erro", "manifesto_id", rel, "%s: id vazio ou com espaço/não ASCII" % onde)
        elif i in ids:
            rep.add("erro", "manifesto_id_duplicado", rel, "%s: id repetido da linha %d" % (onde, ids[i]))
        else:
            ids[i] = num
        if not VERSAO_RE.fullmatch(ln["versao"]):
            rep.add("erro", "manifesto_versao", rel, "%s: versao deve ser inteiro positivo" % onde)
        if ln["status"] not in STATUS:
            rep.add("erro", "manifesto_status", rel, "%s: status deve ser %s" % (onde, ", ".join(STATUS)))
        for campo in ("origem", "licenca"):
            if not ln[campo].strip():
                rep.add("erro", "manifesto_" + campo, rel, "%s: %s vazia" % (onde, campo))
        if not SHA_RE.fullmatch(ln["sha256"]):
            rep.add("erro", "manifesto_sha256", rel, "%s: sha256 deve ter 64 dígitos hexadecimais minúsculos" % onde)
        for campo in ("fonte_externa_sha256", "substitui"):
            if ln[campo] and not SHA_RE.fullmatch(ln[campo]):
                rep.add("erro", "manifesto_" + campo, rel, "%s: %s, se presente, deve ser SHA-256 em hexadecimal minúsculo" % (onde, campo))
        if ln["status"] == "aprovado" and not ln["aprovacao"].strip():
            rep.add("erro", "manifesto_aprovacao", rel, "%s: status aprovado exige referência em aprovacao" % onde)
    return inventariados


# ---------------------------------------------------------------- execução

def validar(raiz: str, orcamento: dict | None = None) -> dict:
    rep = Relatorio()
    orcamento = {k: v for k, v in (orcamento or {}).items() if v is not None}
    inventario: list[dict] = []
    if not os.path.isdir(raiz):
        rep.falha_operacional("raiz_invalida", "", "a raiz informada não é uma pasta")
        return _montar(rep, inventario, orcamento)
    raiz = os.path.realpath(raiz)
    arquivos = percorrer(raiz, rep)
    if arquivos is None:
        return _montar(rep, inventario, orcamento)
    checar_nomes(arquivos, rep)
    aux = {a for a in arquivos if auxiliar(a)}
    candidatos = [a for a in arquivos if a not in aux and extensao(a) not in EXT_EDICAO]
    artes: dict[str, dict] = {}
    for rel in candidatos:
        artes[rel] = ler_arte(raiz, rel, rep)
    inventario = [artes[k] for k in sorted(artes)]
    linhas = ler_manifesto(raiz, set(arquivos), rep)
    if linhas is None:
        if artes:
            rep.add("erro", "manifesto_ausente", "assets/MANIFEST.csv", "há artes finais e não há manifesto")
        inventariados: set[str] = set()
    else:
        inventariados = validar_manifesto(linhas, artes, rep)
    for rel in sorted(set(artes) - inventariados):
        rep.add("erro", "arte_nao_inventariada", rel, "arte final sem linha no MANIFEST.csv")
    terceiros = linhas and any(ln["licenca"].strip().lower() not in ("própria", "propria", "") for ln in linhas)
    if terceiros and not any(a.startswith("assets/LICENSES/") for a in aux):
        rep.add("aviso", "licenca_sem_arquivo", "assets/LICENSES", "licença de terceiros declarada e nenhum arquivo em assets/LICENSES/")
    if not artes:
        rep.add("info", "nenhuma_arte_final", "assets", "nenhuma arte final encontrada")
    _orcamento(inventario, orcamento, rep)
    return _montar(rep, inventario, orcamento)


def _orcamento(inventario: list[dict], orc: dict, rep: Relatorio) -> None:
    if not orc:
        rep.add("info", "orcamento_nao_configurado", "", "orçamento não configurado; nenhum limite de tamanho imposto")
        return
    total = sum(i["bytes"] or 0 for i in inventario)
    rgba = sum(i.get("rgba_estimado_bytes", 0) for i in inventario)
    if "total_bytes" in orc and total > orc["total_bytes"]:
        rep.add("erro", "orcamento_total", "", "total %d bytes excede o orçamento %d" % (total, orc["total_bytes"]))
    if "rgba_total_bytes" in orc and rgba > orc["rgba_total_bytes"]:
        rep.add("erro", "orcamento_rgba", "", "estimativa RGBA %d bytes excede o orçamento %d" % (rgba, orc["rgba_total_bytes"]))
    for i in inventario:
        if "arquivo_bytes" in orc and (i["bytes"] or 0) > orc["arquivo_bytes"]:
            rep.add("erro", "orcamento_arquivo", i["caminho"], "%d bytes excede o orçamento por arquivo %d" % (i["bytes"], orc["arquivo_bytes"]))
        if "maior_lado" in orc and "largura" in i and max(i["largura"], i["altura"]) > orc["maior_lado"]:
            rep.add("erro", "orcamento_lado", i["caminho"], "maior lado %d excede o orçamento %d" % (max(i["largura"], i["altura"]), orc["maior_lado"]))


def _montar(rep: Relatorio, inventario: list[dict], orc: dict) -> dict:
    ordem = {s: n for n, s in enumerate(SEVERIDADES)}
    achados = sorted(rep.achados, key=lambda a: (ordem[a["severidade"]], a["caminho"], a["codigo"], a["mensagem"]))
    pend = sorted(rep.nao_verificado, key=lambda a: (a["caminho"], a["verificacao"], a["motivo"]))
    contagem = {s: sum(1 for a in achados if a["severidade"] == s) for s in SEVERIDADES}
    contagem["nao_verificado"] = len(pend)
    if rep.operacional:
        codigo, resultado = EXIT_OPERACIONAL, "erro_operacional"
    elif contagem["erro"]:
        codigo, resultado = EXIT_ACHADOS, "com_impedimentos"
    else:
        codigo, resultado = EXIT_OK, "sem_impedimentos"
    artes = [{k: v for k, v in sorted(i.items())} for i in inventario]
    return {
        "formato": FORMATO,
        "perfil": PERFIL,
        "perfil_normativo": False,
        "resultado": resultado,
        "codigo_saida": codigo,
        "contagem": contagem,
        "achados": achados,
        "nao_verificado": pend,
        "pendencias_manuais": [{"id": i, "descricao": d} for i, d in PENDENCIAS_MANUAIS],
        "inventario": {
            "artes": artes,
            "total_bytes": sum(i["bytes"] or 0 for i in inventario),
            "rgba_estimado_total_bytes": sum(i.get("rgba_estimado_bytes", 0) for i in inventario),
            "nota": "rgba_estimado = largura x altura x 4 dos PNG: estimativa bruta, não é a VRAM real",
        },
        "orcamento": {"configurado": bool(orc), "limites": dict(sorted(orc.items()))},
        "limitacoes": LIMITACOES,
    }


def texto_humano(r: dict, raiz: str) -> str:
    inv = r["inventario"]
    out = ["TEC-003 — validação dos recursos gráficos",
           "Perfil: %s (preliminar, não normativo)" % r["perfil"],
           "Raiz: %s" % _seguro(raiz, None),
           "Artes finais: %d | %d bytes | RGBA estimado: %d bytes (estimativa bruta, não é VRAM real)"
           % (len(inv["artes"]), inv["total_bytes"], inv["rgba_estimado_total_bytes"]), ""]
    for a in r["achados"]:
        alvo = (a["caminho"] + ": ") if a["caminho"] else ""
        out.append("%-5s %-28s %s%s" % (a["severidade"].upper(), a["codigo"], alvo, a["mensagem"]))
    if r["nao_verificado"]:
        out += ["", "Não verificado automaticamente:"]
        out += ["  %s — %s: %s" % (p["caminho"], p["verificacao"], p["motivo"]) for p in r["nao_verificado"]]
    out += ["", "Verificações manuais pendentes:"]
    out += ["  - " + p["descricao"] for p in r["pendencias_manuais"]]
    orc = r["orcamento"]
    out += ["", "Orçamento: " + (", ".join("%s=%d" % kv for kv in orc["limites"].items()) if orc["configurado"] else "não configurado")]
    c = r["contagem"]
    out.append("Resultado: %s (saída %d) — %d erro(s), %d aviso(s), %d info, %d não verificado(s)"
               % (r["resultado"].upper(), r["codigo_saida"], c["erro"], c["aviso"], c["info"], c["nao_verificado"]))
    return "\n".join(out) + "\n"


def _positivo(v: str) -> int:
    if not re.fullmatch(r"^[1-9][0-9]{0,15}$", v):
        raise argparse.ArgumentTypeError("deve ser inteiro positivo")
    return int(v)


def main(argv: list[str] | None = None) -> int:
    padrao = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    ap = argparse.ArgumentParser(
        description="TEC-003: valida, sem alterar nada, os recursos gráficos em <raiz>/assets/.",
        epilog="Saída: 0 sem erro; 1 achados impeditivos; 2 erro operacional ou de configuração.")
    ap.add_argument("--raiz", default=padrao, help="raiz do projeto (padrão: raiz do repositório)")
    ap.add_argument("--perfil", default=PERFIL, choices=[PERFIL], help="perfil de validação (só art001-preliminar)")
    ap.add_argument("--json", action="store_true", help="relatório JSON estável em vez do texto")
    ap.add_argument("--orcamento-total-bytes", type=_positivo, metavar="N")
    ap.add_argument("--orcamento-arquivo-bytes", type=_positivo, metavar="N")
    ap.add_argument("--orcamento-maior-lado", type=_positivo, metavar="PX")
    ap.add_argument("--orcamento-rgba-total-bytes", type=_positivo, metavar="N")
    a = ap.parse_args(argv)
    orc = {"total_bytes": a.orcamento_total_bytes, "arquivo_bytes": a.orcamento_arquivo_bytes,
           "maior_lado": a.orcamento_maior_lado, "rgba_total_bytes": a.orcamento_rgba_total_bytes}
    r = validar(a.raiz, orc)
    if a.json:
        sys.stdout.write(json.dumps(r, ensure_ascii=False, indent=2, sort_keys=True) + "\n")
    else:
        sys.stdout.write(texto_humano(r, a.raiz))
    return r["codigo_saida"]


if __name__ == "__main__":
    sys.exit(main())
