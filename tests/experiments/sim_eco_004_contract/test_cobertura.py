"""Cobertura por decisão: cada ECO-003-D01..D33 tem testes que exercitam o modelo,
salvo as decisões sem função no §7, que ficam declaradas (pendência P-CCD-01)."""

from __future__ import annotations

import pytest

from conftest import contagem
from convencoes import DECISOES, DECISOES_SEM_FUNCAO_NO_CONTRATO

PENDENCIA = {
    "D08": "ativos de abertura (instalações sem desembolso; estreante paga 1,4 mi × I(t)) não têm função "
           "no §7; só o caixa de abertura do estreante é testado (opening_cash)",
    "D14": "geração do mercado (≥20% livres, 80/20 jovens/experientes, ~5% potencial >85, erro por "
           "Observação) não tem função no §7; a propriedade estatística pedida para D14 não é testável",
    "D18": "quadro inicial (4/3/6/2 por nível, engenheiros max(2, arred(0,6×5×Σ)), contratos U{1,3}) não "
           "tem função no §7",
    "D19": "academia (16–17 anos, min(NV,4), US$ 15 mil/mês, 30 dias, 150%) não tem função no §7",
}


@pytest.mark.decisao("D26")
def test_toda_decisao_tem_teste_ou_pendencia(request):
    """Exige suíte completa (pytest no diretório, sem -k/-m que filtrem)."""
    if len(request.session.items) < 100:
        pytest.skip("contagem só vale na coleta completa da suíte")
    total, com_modelo = contagem(request.session)
    sem_teste = [d for d in DECISOES if total[d] == 0]
    assert not sem_teste, f"decisões sem nenhum teste: {sem_teste}"
    sem_modelo = sorted(d for d in DECISOES if com_modelo[d] == 0)
    assert sem_modelo == sorted(set(sem_modelo) & set(DECISOES_SEM_FUNCAO_NO_CONTRATO)), \
        f"decisões com função no §7 mas sem teste contra o modelo: {sem_modelo}"



@pytest.mark.parametrize("d", [pytest.param(d, marks=pytest.mark.decisao(d)) for d in DECISOES_SEM_FUNCAO_NO_CONTRATO])
def test_decisao_sem_funcao_no_contrato(d):
    """Visível no resumo como XFAIL: a decisão não é testável contra o §7 (rev. 1.1)."""
    assert set(PENDENCIA) == set(DECISOES_SEM_FUNCAO_NO_CONTRATO)
    pytest.xfail(f"pendência P-CCD-01 ({d}): {PENDENCIA[d]}")
