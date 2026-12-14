# Painel Power BI

Três páginas sobre o data warehouse: `painel_inadimplencia.pbix` e a versão em [PDF](painel_inadimplencia.pdf).

- **Visão geral:** inadimplência mensal de cooperativas e bancos, de jan/2023 a out/2026.
- **Estados:** diferença entre cooperativas e bancos por UF e piora em 12 meses.
- **Produtos:** inadimplência por produto e composição da carteira (efeito mix).

## Fonte dos dados

Modo Importar, a partir de quatro objetos do banco: `dw.vw_carteira_resumo` (cerca de 85 mil linhas), `dw.dim_tempo`, `dw.dim_uf` e `dw.dim_segmento`. A view só lê a `dw.mv_carteira_resumo` e existe porque o conector do Power BI não lista materialized views ([sql/ddl/07_view_powerbi.sql](../sql/ddl/07_view_powerbi.sql)). A fato com 14,3 milhões de linhas não é importada: a tabela agregada responde tudo o que o painel usa (ver [sql/analises/otimizacao](../sql/analises/otimizacao/)).

Para conectar: Servidor `127.0.0.1:PORTA` (a `POSTGRES_PORT` do `.env`), banco `scr_dw`. Com `localhost` o Power BI pode tentar IPv6 e falhar.

## Modelo

Estrela com três dimensões e uma tabela de fatos agregada (`carteira_resumo`, que é a `vw_carteira_resumo` renomeada no Power BI). Relações de 1 para muitos, filtro em direção única:

| De (lado 1)                 | Para (lado muitos)             |
| --------------------------- | ------------------------------ |
| `dim_tempo[sk_tempo]`       | `carteira_resumo[sk_tempo]`    |
| `dim_uf[sk_uf]`             | `carteira_resumo[sk_uf]`       |
| `dim_segmento[sk_segmento]` | `carteira_resumo[sk_segmento]` |

As chaves `sk_*` ficam ocultas no relatório, e `dim_tempo[ano_mes]` é ordenado por `sk_tempo`.

## Medidas (DAX)

```dax
Carteira Ativa = SUM ( carteira_resumo[carteira_ativa] )

Carteira Inadimplente = SUM ( carteira_resumo[carteira_inadimplencia] )

Inadimplência % = DIVIDE ( [Carteira Inadimplente], [Carteira Ativa] )

Inadimplência Cooperativas % =
CALCULATE ( [Inadimplência %], dim_segmento[grupo_comparacao] = "Cooperativa" )

Inadimplência Bancos % =
CALCULATE ( [Inadimplência %], dim_segmento[grupo_comparacao] = "Banco" )

Diferença Coop x Bancos (p.p.) =
( [Inadimplência Cooperativas %] - [Inadimplência Bancos %] ) * 100

Participação Cooperativas % =
DIVIDE (
    CALCULATE ( [Carteira Ativa], dim_segmento[grupo_comparacao] = "Cooperativa" ),
    CALCULATE ( [Carteira Ativa], REMOVEFILTERS ( dim_segmento ) )
)

-- sk_tempo é AAAAMM, então "menos 100" é o mesmo mês do ano anterior.
-- (Funções de inteligência de tempo como DATEADD exigem uma tabela de datas
-- diária; aqui só existe uma data por mês.)
Inadimplência 12 meses antes % =
VAR MesAtual = MAX ( dim_tempo[sk_tempo] )
RETURN
    CALCULATE (
        [Inadimplência %],
        REMOVEFILTERS ( dim_tempo ),
        dim_tempo[sk_tempo] = MesAtual - 100
    )

Variação 12 meses (p.p.) =
IF (
    NOT ISBLANK ( [Inadimplência 12 meses antes %] ),
    ( [Inadimplência %] - [Inadimplência 12 meses antes %] ) * 100
)

Variação 12 meses Cooperativas (p.p.) =
CALCULATE ( [Variação 12 meses (p.p.)], dim_segmento[grupo_comparacao] = "Cooperativa" )

-- Efeito mix: taxa das cooperativas em cada modalidade, ponderada pelo peso
-- que a modalidade tem na carteira dos bancos (mesma lógica da consulta 14).
Cooperativas com mix dos bancos % =
VAR Tabela =
    FILTER (
        ADDCOLUMNS (
            VALUES ( carteira_resumo[modalidade] ),
            "@TaxaCoop", [Inadimplência Cooperativas %],
            "@PesoBanco",
                CALCULATE ( [Carteira Ativa], dim_segmento[grupo_comparacao] = "Banco" )
        ),
        NOT ISBLANK ( [@TaxaCoop] ) && [@PesoBanco] > 0
    )
RETURN
    DIVIDE ( SUMX ( Tabela, [@TaxaCoop] * [@PesoBanco] ), SUMX ( Tabela, [@PesoBanco] ) )

-- Bancos só nas modalidades em que as cooperativas também emprestam: é a base
-- justa para comparar com a medida acima (consulta 14 faz o mesmo filtro).
Bancos nas mesmas modalidades % =
VAR Tabela =
    FILTER (
        ADDCOLUMNS (
            VALUES ( carteira_resumo[modalidade] ),
            "@InadBanco",
                CALCULATE ( [Carteira Inadimplente], dim_segmento[grupo_comparacao] = "Banco" ),
            "@AtivaBanco",
                CALCULATE ( [Carteira Ativa], dim_segmento[grupo_comparacao] = "Banco" ),
            "@AtivaCoop",
                CALCULATE ( [Carteira Ativa], dim_segmento[grupo_comparacao] = "Cooperativa" )
        ),
        [@AtivaBanco] > 0 && [@AtivaCoop] > 0
    )
RETURN
    DIVIDE ( SUMX ( Tabela, [@InadBanco] ), SUMX ( Tabela, [@AtivaBanco] ) )

-- Peso de cada modalidade na carteira do grupo (para o gráfico 100% empilhado
-- mostrar rótulos em %, já que com Carteira Ativa ele mostra valores em R$).
Peso na carteira % =
DIVIDE (
    [Carteira Ativa],
    CALCULATE ( [Carteira Ativa], ALLSELECTED ( carteira_resumo[modalidade] ) )
)
```
