"""Cobertura por decisão: cada ECO-003-D01..D33 tem testes que exercitam o modelo.

Até a rev. 1.3, D08, D14, D18 e D19 não tinham função no §7 e apareciam como
XFAIL (P-CCD-01). O §12 da rev. 1.4 acrescentou as funções; os XFAIL saíram e
este teste passou a exigir teste contra o modelo para todas as 33 decisões."""

from __future__ import annotations

import pytest

from conftest import contagem
from convencoes import DECISOES, DECISOES_SEM_FUNCAO_NO_CONTRATO


@pytest.mark.decisao("D26")
def test_toda_decisao_tem_teste_contra_o_modelo(request):
    """Exige suíte completa (pytest no diretório, sem -k/-m que filtrem)."""
    if len(request.session.items) < 100:
        pytest.skip("contagem só vale na coleta completa da suíte")
    assert DECISOES_SEM_FUNCAO_NO_CONTRATO == (), "rev. 1.4: todas as decisões têm função no §7"
    total, com_modelo = contagem(request.session)
    sem_teste = [d for d in DECISOES if total[d] == 0]
    assert not sem_teste, f"decisões sem nenhum teste: {sem_teste}"
    sem_modelo = sorted(d for d in DECISOES if com_modelo[d] == 0)
    assert not sem_modelo, f"decisões sem teste contra o modelo: {sem_modelo}"
