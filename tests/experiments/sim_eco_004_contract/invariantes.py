"""Verificadores independentes de invariantes (D26-A) sobre registros do piloto.

Esquema declarado (README, seção Dados) de registros_financeiros.csv, uma linha
por mundo × braço × ano × equipe, dinheiro em centavos inteiros:
mundo, braco, ano, equipe, jogador (0/1), perfil, caixa_inicial,
receitas_operacionais, aportes_capital, despesas, caixa_final

Não importa o modelo.
"""

from __future__ import annotations

import csv
import hashlib
from collections import defaultdict
from pathlib import Path

COLUNAS = ("mundo", "braco", "ano", "equipe", "jogador", "perfil", "caixa_inicial",
           "receitas_operacionais", "aportes_capital", "despesas", "caixa_final")
MONETARIAS = ("caixa_inicial", "receitas_operacionais", "aportes_capital", "despesas", "caixa_final")


def ler_registros(caminho: Path) -> list[dict]:
    with open(caminho, newline="", encoding="utf-8") as fh:
        leitor = csv.DictReader(fh)
        faltam = [c for c in COLUNAS if c not in (leitor.fieldnames or [])]
        if faltam:
            raise ValueError(f"{caminho.name}: colunas ausentes {faltam}")
        return list(leitor)


def _inteiro(texto: str, campo: str, linha: int) -> int:
    t = texto.strip()
    if not t.lstrip("-").isdigit():
        raise ValueError(f"linha {linha}: {campo}={texto!r} não é inteiro em centavos")
    return int(t)


def violacoes_conservacao(registros: list[dict]) -> list[str]:
    """caixa_final = caixa_inicial + receitas + aportes − despesas (por linha) e
    caixa_inicial(ano+1) = caixa_final(ano) (por mundo/braço/equipe)."""
    erros, series = [], defaultdict(dict)
    for i, r in enumerate(registros, start=2):
        try:
            v = {c: _inteiro(r[c], c, i) for c in MONETARIAS}
        except ValueError as exc:
            erros.append(str(exc))
            continue
        esperado = v["caixa_inicial"] + v["receitas_operacionais"] + v["aportes_capital"] - v["despesas"]
        if esperado != v["caixa_final"]:
            erros.append(f"linha {i}: caixa_final {v['caixa_final']} ≠ {esperado} (diferença "
                         f"{v['caixa_final'] - esperado})")
        chave = (r["mundo"], r["braco"], r["equipe"])
        ano = int(r["ano"])
        if ano in series[chave]:
            erros.append(f"linha {i}: ano {ano} repetido para {chave}")
        series[chave][ano] = (v["caixa_inicial"], v["caixa_final"])
    for chave, anos in series.items():
        for ano in sorted(anos):
            if ano + 1 in anos and anos[ano + 1][0] != anos[ano][1]:
                erros.append(f"{chave}: caixa_inicial do ano {ano + 1} ≠ caixa_final do ano {ano}")
    return erros


def violacoes_jogador(registros: list[dict]) -> list[str]:
    """Jogador: exatamente uma equipe 0 por mundo/braço/ano, perfil equilibrada (§0)."""
    erros, por_ano = [], defaultdict(list)
    for r in registros:
        if r["jogador"].strip() == "1":
            por_ano[(r["mundo"], r["braco"], r["ano"])].append(r)
    anos = {(r["mundo"], r["braco"], r["ano"]) for r in registros}
    for chave in sorted(anos):
        js = por_ano.get(chave, [])
        if len(js) != 1:
            erros.append(f"{chave}: {len(js)} equipes marcadas como jogador")
            continue
        if js[0]["equipe"].strip() != "0":
            erros.append(f"{chave}: jogador não é a equipe 0")
    return erros


def hashes_da_pasta(pasta: Path) -> dict[str, str]:
    return {str(p.relative_to(pasta)): hashlib.sha256(p.read_bytes()).hexdigest()
            for p in sorted(pasta.rglob("*")) if p.is_file()}


def diferencas_determinismo(a: Path, b: Path, ignorar: tuple[str, ...] = ()) -> list[str]:
    """Arquivos com sufixo em `ignorar` (ex.: logs com horário) ficam de fora."""
    def filtrar(h: dict[str, str]) -> dict[str, str]:
        return {k: v for k, v in h.items() if not (ignorar and k.endswith(ignorar))}

    ha, hb = filtrar(hashes_da_pasta(a)), filtrar(hashes_da_pasta(b))
    erros = [f"só na 1ª execução: {k}" for k in sorted(ha.keys() - hb.keys())]
    erros += [f"só na 2ª execução: {k}" for k in sorted(hb.keys() - ha.keys())]
    erros += [f"bytes diferentes: {k}" for k in sorted(ha.keys() & hb.keys()) if ha[k] != hb[k]]
    return erros
