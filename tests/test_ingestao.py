"""Testes unitários do script de ingestão (não precisam de banco)."""

from src.ingestao import PADRAO_ARQUIVO


def test_reconhece_csv_mensal():
    encontrado = PADRAO_ARQUIVO.search("scrdata_202512.csv")
    assert encontrado and encontrado.group(1) == "202512"


def test_ignora_arquivos_que_nao_sao_csv_mensal():
    for nome in ("leiame.txt", "scrdata_2025.zip", "scrdata_2025.csv"):
        assert PADRAO_ARQUIVO.search(nome) is None
