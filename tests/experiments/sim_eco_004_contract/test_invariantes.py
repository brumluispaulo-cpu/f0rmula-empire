"""D26-A — verificadores de conservação, jogador/IA e determinismo.

Os verificadores são testados com registros sintéticos (sempre) e aplicados
aos dados do piloto quando --data-path é informado (senão SKIPPED com motivo).
"""

from __future__ import annotations

import csv

import pytest

import invariantes as inv


def _linha(ano, equipe, ini, rec, apo, desp, fim, *, jogador=None, mundo="530001", braco="A0"):
    return {"mundo": mundo, "braco": braco, "ano": str(ano), "equipe": str(equipe),
            "jogador": str(jogador if jogador is not None else int(equipe == 0)),
            "perfil": "equilibrada", "caixa_inicial": str(ini), "receitas_operacionais": str(rec),
            "aportes_capital": str(apo), "despesas": str(desp), "caixa_final": str(fim)}


BOM = [
    _linha(1, 0, 0, 1_000, 700_000_000, 200_000_000, 500_001_000),
    _linha(2, 0, 500_001_000, 50, 0, 1_050, 500_000_000),
    _linha(1, 1, 0, 0, 200_000_000, 0, 200_000_000),
]


@pytest.mark.decisao("D26", "D05")
def test_conservacao_aceita_registros_corretos():
    assert inv.violacoes_conservacao(BOM) == []


@pytest.mark.decisao("D26", "D05")
@pytest.mark.parametrize("campo,delta", [("caixa_final", 1), ("despesas", -1), ("aportes_capital", 1),
                                         ("receitas_operacionais", 7)])
def test_conservacao_detecta_um_centavo(campo, delta):
    ruins = [dict(r) for r in BOM]
    ruins[0][campo] = str(int(ruins[0][campo]) + delta)
    assert inv.violacoes_conservacao(ruins), f"alteração de {delta} centavo(s) em {campo} não detectada"


@pytest.mark.decisao("D26")
def test_conservacao_detecta_quebra_de_continuidade():
    ruins = [dict(r) for r in BOM]
    ruins[1]["caixa_inicial"] = str(int(ruins[1]["caixa_inicial"]) + 1)
    ruins[1]["caixa_final"] = str(int(ruins[1]["caixa_final"]) + 1)  # linha fecha, série não
    erros = inv.violacoes_conservacao(ruins)
    assert any("caixa_inicial do ano 2" in e for e in erros), erros


@pytest.mark.decisao("D26")
@pytest.mark.parametrize("valor", ["12.5", "1e3", "", "abc"])
def test_conservacao_recusa_dinheiro_nao_inteiro(valor):
    ruins = [dict(r) for r in BOM]
    ruins[0]["despesas"] = valor
    assert any("não é inteiro" in e for e in inv.violacoes_conservacao(ruins))


@pytest.mark.decisao("D26", "D28")
def test_jogador_unico_equipe_zero():
    assert inv.violacoes_jogador(BOM) == []
    dois = BOM + [_linha(1, 5, 0, 0, 0, 0, 0, jogador=1)]
    assert inv.violacoes_jogador(dois)
    nenhum = [dict(r, jogador="0") for r in BOM]
    assert inv.violacoes_jogador(nenhum)


@pytest.mark.decisao("D26")
def test_determinismo_detecta_um_byte(tmp_path):
    a, b = tmp_path / "a", tmp_path / "b"
    for p in (a, b):
        p.mkdir()
        (p / "x.csv").write_bytes(b"1,2,3\n")
    assert inv.diferencas_determinismo(a, b) == []
    (b / "x.csv").write_bytes(b"1,2,4\n")
    assert inv.diferencas_determinismo(a, b) == ["bytes diferentes: x.csv"]
    (b / "y.csv").write_bytes(b"")
    assert "só na 2ª execução: y.csv" in inv.diferencas_determinismo(a, b)


# ------------------------------------------------------------- dados reais

def _registros(pasta):
    caminho = pasta / "registros_financeiros.csv"
    if not caminho.is_file():
        pytest.fail(f"{caminho} não existe (esquema no README, seção Dados)", pytrace=False)
    return inv.ler_registros(caminho)


@pytest.mark.decisao("D26", "D05", "D01")
def test_dados_conservacao_financeira(pasta_dados):
    erros = inv.violacoes_conservacao(_registros(pasta_dados))
    assert not erros, f"{len(erros)} violação(ões):\n" + "\n".join(erros[:30])


@pytest.mark.decisao("D26", "D28")
def test_dados_jogador_unico(pasta_dados):
    erros = inv.violacoes_jogador(_registros(pasta_dados))
    assert not erros, "\n".join(erros[:30])


@pytest.mark.decisao("D26")
def test_dados_determinismo_byte_a_byte(pasta_dados, pasta_dados_rerun):
    erros = inv.diferencas_determinismo(pasta_dados, pasta_dados_rerun, ignorar=(".log",))
    assert not erros, "\n".join(erros[:30])


@pytest.mark.decisao("D26")
def test_dados_esquema_csv_legivel(pasta_dados):
    with open(pasta_dados / "registros_financeiros.csv", newline="", encoding="utf-8") as fh:
        assert set(inv.COLUNAS) <= set(csv.DictReader(fh).fieldnames or [])
