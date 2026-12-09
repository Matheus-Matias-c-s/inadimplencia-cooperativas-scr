"""Fixtures compartilhadas: conexão com o data warehouse já carregado."""

import pytest

from src.banco import conectar


@pytest.fixture(scope="session")
def conexao():
    with conectar() as con:
        yield con


@pytest.fixture
def consulta(conexao):
    """Executa um SELECT e devolve todas as linhas."""

    def _consulta(sql: str, parametros=None):
        with conexao.cursor() as cursor:
            cursor.execute(sql, parametros)
            return cursor.fetchall()

    return _consulta
