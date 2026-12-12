"""SIM-ECO-004 — infraestrutura da suíte de contrato (FEM-CCD).

Execução: pytest tests/experiments/sim_eco_004_contract --model-path <pasta>
<pasta> é a pasta que contém o pacote `model/` (ex.: tests/experiments/sim_eco_004)
ou a própria pasta do pacote.
"""

from __future__ import annotations

import hashlib
import importlib
import json
import sys
from pathlib import Path

import numpy as np
import pytest

AQUI = Path(__file__).resolve().parent
sys.path.insert(0, str(AQUI))

from convencoes import DECISOES  # noqa: E402

# Hashes congelados dos catálogos (COMANDOS.md rev. 1.1, conferidos em cef5b2c; iguais aos da rev. 1.0).
SHA256_CATALOGOS = {
    "catalogo-atributos.json": "d10ae9352de1dcc25470c93b9fc3681debfd426c1787de618d1ca54e0642e014",
    "catalogo-pistas.json": "55b4200fe7c95cfaf4fd9e1cdba8934828397afe5fccdac9098c229a6baa1a06",
}
ROTULOS_VALIDOS = set(DECISOES) | {"INFRA"}


def pytest_addoption(parser):
    grupo = parser.getgroup("sim-eco-004", "suíte de contrato SIM-ECO-004")
    grupo.addoption("--model-path", default=None,
                    help="pasta com o pacote model/ do §7 (ou a própria pasta do pacote)")
    grupo.addoption("--data-path", default=None,
                    help="opcional: pasta com registros_financeiros.csv do piloto")
    grupo.addoption("--data-path-rerun", default=None,
                    help="opcional: pasta da segunda execução, para determinismo byte a byte")


def pytest_configure(config):
    config.addinivalue_line("markers", "decisao(*ids): decisões ECO-003 cobertas (D01..D33 ou INFRA)")


def pytest_collection_modifyitems(config, items):
    """Todo teste precisa declarar as decisões que cobre."""
    sem_rotulo, invalidos = [], []
    for item in items:
        marcas = list(item.iter_markers("decisao"))
        ids = [i for m in marcas for i in m.args]
        if not ids:
            sem_rotulo.append(item.nodeid)
        invalidos += [f"{item.nodeid}: {i}" for i in ids if i not in ROTULOS_VALIDOS]
    if sem_rotulo or invalidos:
        raise pytest.UsageError("testes sem decisão ou com rótulo inválido:\n"
                                + "\n".join(sem_rotulo + invalidos))


def decisoes_do_item(item) -> list[str]:
    return [i for m in item.iter_markers("decisao") for i in m.args]


FIXTURES_DO_MODELO = {"contrato", "modelo", "amostras"}


def contagem(session):
    """(testes por decisão, testes por decisão que chamam o modelo)."""
    from collections import Counter
    total, com_modelo = Counter(), Counter()
    for item in session.items:
        usa_modelo = bool(FIXTURES_DO_MODELO & set(getattr(item, "fixturenames", ())))
        for d in set(decisoes_do_item(item)):
            total[d] += 1
            if usa_modelo:
                com_modelo[d] += 1
    return total, com_modelo


_SESSAO = []


def pytest_sessionstart(session):
    _SESSAO.append(session)


def pytest_terminal_summary(terminalreporter, exitstatus, config):
    sessao = _SESSAO[-1] if _SESSAO else None
    if sessao is None or not getattr(sessao, "items", None):
        return
    total, com_modelo = contagem(sessao)
    terminalreporter.section("SIM-ECO-004: testes por decisão (total / contra o modelo)")
    for d in sorted(total):
        terminalreporter.write_line(f"{d}: {total[d]} / {com_modelo[d]}")


# ------------------------------------------------------------- modelo sob teste

def _carregar_modelo(caminho: str):
    pasta = Path(caminho).resolve()
    if (pasta / "model" / "__init__.py").is_file():
        pacote = pasta / "model"
    elif (pasta / "__init__.py").is_file():
        pacote = pasta
    else:
        raise FileNotFoundError(f"nenhum pacote Python em {pasta} nem em {pasta / 'model'}")
    sys.path.insert(0, str(pacote.parent))
    return importlib.import_module(pacote.name)


@pytest.fixture(scope="session")
def modelo(pytestconfig):
    """Módulo do modelo, ou a mensagem de erro (str) se não houver modelo.

    O erro só é levantado quando o teste chama contrato(...), para que cada teste
    apareça como FAILED (não ERROR de preparação) com a mensagem."""
    caminho = pytestconfig.getoption("--model-path")
    if not caminho:
        return ("--model-path não informado: a suíte de contrato precisa do pacote model/ do §7 "
                "(ex.: --model-path tests/experiments/sim_eco_004)")
    try:
        return _carregar_modelo(caminho)
    except Exception as exc:  # falha de importação vira falha legível
        return f"não foi possível importar o modelo em {caminho}: {exc!r}"


@pytest.fixture(scope="session")
def contrato(modelo):
    """contrato("nome") devolve a função do §7 ou FALHA com mensagem clara."""

    def obter(nome: str):
        if isinstance(modelo, str):
            pytest.fail(modelo, pytrace=False)
        fn = getattr(modelo, nome, None)
        if fn is None:
            pytest.fail(f"função do contrato §7 ausente no modelo: {nome}", pytrace=False)
        if not callable(fn):
            pytest.fail(f"{nome} existe no modelo mas não é chamável", pytrace=False)
        return fn

    return obter


# ------------------------------------------------------------------- catálogos

def _ler_catalogo(nome: str) -> dict:
    caminho = AQUI / "dados" / nome
    dados = caminho.read_bytes()
    obtido = hashlib.sha256(dados).hexdigest()
    if obtido != SHA256_CATALOGOS[nome]:
        pytest.fail(f"{nome}: SHA-256 {obtido} difere do congelado {SHA256_CATALOGOS[nome]}",
                    pytrace=False)
    return json.loads(dados)


@pytest.fixture(scope="session")
def catalogo():
    return _ler_catalogo("catalogo-atributos.json")


@pytest.fixture(scope="session")
def pistas():
    return _ler_catalogo("catalogo-pistas.json")


# ------------------------------------------------------------------------ RNG

def gerador(semente: int) -> np.random.Generator:
    """Gerador novo e independente para cada chamada (§0: SeedSequence)."""
    return np.random.Generator(np.random.PCG64(np.random.SeedSequence(semente)))


# ------------------------------------------------------------------- dados

@pytest.fixture(scope="session")
def pasta_dados(pytestconfig):
    caminho = pytestconfig.getoption("--data-path")
    if not caminho:
        pytest.skip("testes sobre dados do piloto não executados: --data-path ausente "
                    "(ver README, seção Dados)")
    return Path(caminho)


@pytest.fixture(scope="session")
def pasta_dados_rerun(pytestconfig, pasta_dados):
    caminho = pytestconfig.getoption("--data-path-rerun")
    if not caminho:
        pytest.skip("determinismo byte a byte não executado: --data-path-rerun ausente")
    return Path(caminho)


def pytest_report_header(config):
    linhas = [f"SIM-ECO-004 contrato: --model-path={config.getoption('--model-path')!s}"]
    if not config.getoption("--data-path"):
        linhas.append("SIM-ECO-004 contrato: --data-path ausente; testes de dados serão SKIPPED com motivo")
    return linhas
