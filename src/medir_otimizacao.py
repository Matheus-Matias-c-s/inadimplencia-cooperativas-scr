"""Mede a consulta lenta antes e depois da otimização e salva as evidências.

Para cada cenário, roda EXPLAIN (ANALYZE, BUFFERS) 5 vezes e guarda a mediana
do tempo de execução; salva o plano de execução em texto e um resumo em
sql/analises/otimizacao/resultados.md. Também confere que a consulta
otimizada devolve exatamente o mesmo resultado que a original.

Uso (com o banco já carregado):
    python -m src.medir_otimizacao
"""

import re
import statistics
from datetime import date
from pathlib import Path

from src.banco import conectar

PASTA = Path(__file__).resolve().parent.parent / "sql" / "analises" / "otimizacao"
REPETICOES = 5
CRIAR_INDICE = """
    CREATE INDEX IF NOT EXISTS ix_fato_segmento_tempo_uf
    ON dw.fato_carteira_mensal (sk_segmento, sk_tempo, sk_uf)
    INCLUDE (carteira_ativa, carteira_inadimplencia)
"""
APAGAR_INDICE = "DROP INDEX IF EXISTS dw.ix_fato_segmento_tempo_uf"


def br(numero: float, casas: int = 0) -> str:
    """Formata no padrão brasileiro: 1.234.567,8"""
    texto = f"{numero:,.{casas}f}"
    return texto.replace(",", "_").replace(".", ",").replace("_", ".")


def ler_consulta(nome: str) -> str:
    return (PASTA / nome).read_text(encoding="utf-8").strip().rstrip(";")


def medir(cursor, consulta: str) -> tuple[float, str]:
    """Devolve a mediana do tempo (ms) e o plano da última execução."""
    tempos, plano = [], ""
    for _ in range(REPETICOES):
        cursor.execute(f"EXPLAIN (ANALYZE, BUFFERS) {consulta}")
        plano = "\n".join(linha[0] for linha in cursor.fetchall())
        tempo = re.search(r"Execution Time: ([\d.]+) ms", plano)
        tempos.append(float(tempo.group(1)))
    return statistics.median(tempos), plano


def main() -> None:
    lenta = ler_consulta("01_consulta_lenta.sql")
    otimizada = ler_consulta("03_consulta_otimizada.sql")

    with conectar() as conexao, conexao.cursor() as cursor:
        cursor.execute("SELECT count(*) FROM dw.fato_carteira_mensal")
        linhas_fato = cursor.fetchone()[0]
        cursor.execute("SELECT count(*) FROM dw.mv_carteira_resumo")
        linhas_resumo = cursor.fetchone()[0]

        cursor.execute(lenta)
        resultado_lento = cursor.fetchall()
        cursor.execute(otimizada)
        if cursor.fetchall() != resultado_lento:
            raise RuntimeError("A consulta otimizada devolveu resultado diferente!")

        antes, plano_antes = medir(cursor, lenta)

        cursor.execute(CRIAR_INDICE)
        cursor.execute("VACUUM ANALYZE dw.fato_carteira_mensal")
        com_indice, plano_indice = medir(cursor, lenta)
        cursor.execute(APAGAR_INDICE)

        depois, plano_depois = medir(cursor, otimizada)

    (PASTA / "plano_antes.txt").write_text(plano_antes, encoding="utf-8")
    (PASTA / "plano_com_indice.txt").write_text(plano_indice, encoding="utf-8")
    (PASTA / "plano_depois.txt").write_text(plano_depois, encoding="utf-8")

    resumo = f"""# Resultados da otimização

Medido em {date.today():%d/%m/%Y}, mediana de {REPETICOES} execuções, PostgreSQL local (Docker).
Fato com {br(linhas_fato)} linhas; tabela agregada com {br(linhas_resumo)} linhas.

| Cenário | Tempo (ms) | Plano |
| --- | ---: | --- |
| Antes: consulta direto na fato | {br(antes, 1)} | [plano_antes.txt](plano_antes.txt) |
| Tentativa: índice de cobertura | {br(com_indice, 1)} | [plano_com_indice.txt](plano_com_indice.txt) |
| Depois: tabela agregada | {br(depois, 1)} | [plano_depois.txt](plano_depois.txt) |

Ganho: **{antes / depois:.0f} vezes mais rápida**, com resultado idêntico (conferido linha a linha).
"""
    (PASTA / "resultados.md").write_text(resumo, encoding="utf-8")
    print(resumo)


if __name__ == "__main__":
    main()
