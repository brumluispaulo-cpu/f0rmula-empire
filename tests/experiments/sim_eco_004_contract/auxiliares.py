"""Asserções compartilhadas da suíte de contrato (sem importar o modelo)."""

from __future__ import annotations

import math
import numbers

import numpy as np


def eh_inteiro(valor) -> bool:
    return isinstance(valor, (int, np.integer)) and not isinstance(valor, (bool, np.bool_))


def centavos(valor, aceitos, contexto: str) -> None:
    """Valor monetário: inteiro em centavos e dentro do conjunto aceito."""
    if isinstance(aceitos, int):
        aceitos = {aceitos}
    assert eh_inteiro(valor), f"{contexto}: esperado inteiro em centavos, veio {type(valor).__name__} {valor!r}"
    assert int(valor) in aceitos, f"{contexto}: veio {int(valor)}, esperado {sorted(aceitos)}"


def real(valor, esperado: float, contexto: str, *, rel: float = 1e-9, abs_: float = 1e-12) -> None:
    assert isinstance(valor, numbers.Real) and not isinstance(valor, bool), \
        f"{contexto}: esperado número real, veio {type(valor).__name__}"
    assert math.isclose(float(valor), esperado, rel_tol=rel, abs_tol=abs_), \
        f"{contexto}: veio {float(valor)!r}, esperado {esperado!r}"
