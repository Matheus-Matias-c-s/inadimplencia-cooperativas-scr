"""Cria (ou atualiza) os schemas e tabelas do data warehouse.

Roda, em ordem, todos os scripts de sql/ddl/. Os scripts usam
IF NOT EXISTS / OR REPLACE, então dá para rodar de novo sem perder dados
(exceto a tabela de staging, que é recriada vazia).

Uso:
    python -m src.criar_banco
"""

from pathlib import Path

from src.banco import conectar

PASTA_DDL = Path(__file__).resolve().parent.parent / "sql" / "ddl"


def main() -> None:
    with conectar() as conexao:
        for script in sorted(PASTA_DDL.glob("*.sql")):
            print(f"Executando {script.name}")
            conexao.execute(script.read_text(encoding="utf-8"))
    print("Banco pronto.")


if __name__ == "__main__":
    main()
