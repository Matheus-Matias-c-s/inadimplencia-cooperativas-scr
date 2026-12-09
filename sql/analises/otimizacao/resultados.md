# Resultados da otimização

Medido em 09/12/2026, mediana de 5 execuções, PostgreSQL local (Docker).
Fato com 14.338.095 linhas; tabela agregada com 85.202 linhas.

| Cenário | Tempo (ms) | Plano |
| --- | ---: | --- |
| Antes: consulta direto na fato | 2.319,0 | [plano_antes.txt](plano_antes.txt) |
| Tentativa: índice de cobertura | 2.315,0 | [plano_com_indice.txt](plano_com_indice.txt) |
| Depois: tabela agregada | 33,7 | [plano_depois.txt](plano_depois.txt) |

Ganho: **69 vezes mais rápida**, com resultado idêntico (conferido linha a linha).
