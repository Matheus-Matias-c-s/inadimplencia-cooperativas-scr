"""Ingestão do SCR.data (Banco Central) no data warehouse.

Para cada ano pedido:
  1. baixa o zip do BCB para data/raw/ (se ainda não estiver lá);
  2. para cada CSV mensal dentro do zip, ainda não carregado:
     - copia o arquivo para staging.scrdata com COPY (rápido, sem pandas);
     - roda as transformações de sql/transform/ (dimensões e fato);
     - confere que nenhuma linha se perdeu no caminho;
     - registra o mês em dw.controle_carga.
Cada mês é uma transação: se algo falhar, aquele mês volta ao estado anterior.

Uso:
    python -m src.ingestao --inicio 2023 --fim 2025
    python -m src.ingestao --inicio 2025 --fim 2025 --forcar   # recarrega
    python -m src.ingestao --amostra   # só data/sample/ (teste rápido e CI)
"""

import argparse
import logging
import re
import time
import zipfile
from pathlib import Path

import psycopg
import requests

from src.banco import conectar

URL_ZIP = "https://www.bcb.gov.br/pda/desig/scrdata_{ano}.zip"
RAIZ = Path(__file__).resolve().parent.parent
PASTA_RAW = RAIZ / "data" / "raw"
PASTA_AMOSTRA = RAIZ / "data" / "sample"
PASTA_TRANSFORM = RAIZ / "sql" / "transform"
PADRAO_ARQUIVO = re.compile(r"scrdata_(\d{6})\.csv$")
TAMANHO_BLOCO = 1024 * 1024  # 1 MB

log = logging.getLogger("ingestao")


def baixar_zip(ano: int) -> Path:
    """Baixa o zip anual do BCB, a menos que já exista em data/raw/."""
    destino = PASTA_RAW / f"scrdata_{ano}.zip"
    if destino.exists():
        log.info("%s já existe, download pulado", destino.name)
        return destino

    url = URL_ZIP.format(ano=ano)
    log.info("Baixando %s", url)
    temporario = destino.with_suffix(".parcial")
    with requests.get(url, stream=True, timeout=60) as resposta:
        resposta.raise_for_status()
        with open(temporario, "wb") as arquivo:
            for bloco in resposta.iter_content(TAMANHO_BLOCO):
                arquivo.write(bloco)
    # Só renomeia no fim: um download interrompido nunca vira um zip "válido".
    temporario.rename(destino)
    return destino


def meses_carregados(conexao: psycopg.Connection) -> set[int]:
    with conexao.cursor() as cursor:
        cursor.execute("SELECT sk_tempo FROM dw.controle_carga")
        return {linha[0] for linha in cursor.fetchall()}


def copiar_para_staging(cursor: psycopg.Cursor, arquivo_csv) -> int:
    """Carrega um CSV para staging.scrdata via COPY e devolve o nº de linhas."""
    cursor.execute("TRUNCATE staging.scrdata")
    comando = (
        "COPY staging.scrdata FROM STDIN "
        "WITH (FORMAT csv, DELIMITER ';', HEADER true, ENCODING 'UTF8')"
    )
    with cursor.copy(comando) as copia:
        while bloco := arquivo_csv.read(TAMANHO_BLOCO):
            copia.write(bloco)
    cursor.execute("SELECT count(*) FROM staging.scrdata")
    return cursor.fetchone()[0]


def transformar(cursor: psycopg.Cursor) -> None:
    for script in sorted(PASTA_TRANSFORM.glob("*.sql")):
        cursor.execute(script.read_text(encoding="utf-8"))


def carregar_mes(conexao, abrir_csv, nome_csv: str, sk_tempo: int) -> None:
    """Carrega um mês. abrir_csv() devolve o arquivo aberto em modo binário,
    venha ele de dentro do zip ou da pasta de amostra."""
    inicio = time.perf_counter()
    with conexao.transaction(), conexao.cursor() as cursor:
        with abrir_csv() as arquivo_csv:
            linhas_staging = copiar_para_staging(cursor, arquivo_csv)
        transformar(cursor)

        cursor.execute(
            "SELECT count(*) FROM dw.fato_carteira_mensal WHERE sk_tempo = %s",
            (sk_tempo,),
        )
        linhas_fato = cursor.fetchone()[0]
        if linhas_fato != linhas_staging:
            # Algum valor não achou a dimensão correspondente: melhor parar
            # do que carregar um mês incompleto sem ninguém perceber.
            raise RuntimeError(
                f"{nome_csv}: {linhas_staging} linhas no staging, "
                f"{linhas_fato} na fato"
            )

        cursor.execute(
            """
            INSERT INTO dw.controle_carga (sk_tempo, arquivo, linhas)
            VALUES (%s, %s, %s)
            ON CONFLICT (sk_tempo) DO UPDATE
                SET arquivo = EXCLUDED.arquivo,
                    linhas = EXCLUDED.linhas,
                    carregado_em = now()
            """,
            (sk_tempo, nome_csv, linhas_fato),
        )
    log.info(
        "%s: %d linhas em %.1f s",
        nome_csv, linhas_fato, time.perf_counter() - inicio,
    )


def processar_ano(conexao, ano: int, forcar: bool) -> None:
    caminho_zip = baixar_zip(ano)
    ja_carregados = set() if forcar else meses_carregados(conexao)

    with zipfile.ZipFile(caminho_zip) as zip_aberto:
        for nome in sorted(zip_aberto.namelist()):
            encontrado = PADRAO_ARQUIVO.search(nome)
            if not encontrado:
                continue
            sk_tempo = int(encontrado.group(1))
            if sk_tempo in ja_carregados:
                log.info("%s já carregado, pulando", nome)
                continue
            carregar_mes(
                conexao, lambda n=nome: zip_aberto.open(n), nome, sk_tempo
            )


def processar_amostra(conexao) -> None:
    """Carrega os CSVs pequenos de data/sample/ (sempre recarrega)."""
    for caminho in sorted(PASTA_AMOSTRA.glob("scrdata_*.csv")):
        sk_tempo = int(PADRAO_ARQUIVO.search(caminho.name).group(1))
        carregar_mes(
            conexao, lambda c=caminho: open(c, "rb"), caminho.name, sk_tempo
        )


def atualizar_agregado(conexao) -> None:
    """Recalcula a tabela agregada (sql/ddl/06_agregado.sql) com os dados novos."""
    inicio = time.perf_counter()
    conexao.execute("REFRESH MATERIALIZED VIEW dw.mv_carteira_resumo")
    conexao.execute("ANALYZE dw.mv_carteira_resumo")
    log.info("Tabela agregada atualizada em %.1f s", time.perf_counter() - inicio)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--inicio", type=int, help="ano inicial")
    parser.add_argument("--fim", type=int, help="ano final")
    parser.add_argument(
        "--amostra", action="store_true", help="carrega só data/sample/"
    )
    parser.add_argument(
        "--forcar", action="store_true", help="recarrega meses já carregados"
    )
    args = parser.parse_args()
    if not args.amostra and (args.inicio is None or args.fim is None):
        parser.error("informe --inicio e --fim, ou use --amostra")

    logging.basicConfig(
        level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s"
    )
    PASTA_RAW.mkdir(parents=True, exist_ok=True)

    with conectar() as conexao:
        if args.amostra:
            processar_amostra(conexao)
        else:
            for ano in range(args.inicio, args.fim + 1):
                processar_ano(conexao, ano, args.forcar)
        atualizar_agregado(conexao)


if __name__ == "__main__":
    main()
