# Otimização de consulta

## O problema
O painel mostra a inadimplência mês a mês, por estado, de cooperativas e bancos,
com a variação contra 12 meses antes. Feita direto na tabela fato
([01_consulta_lenta.sql](01_consulta_lenta.sql)), essa consulta soma milhões de
linhas a cada clique de filtro.

## O que eu tentei

**1. Índice de cobertura** ([02_tentativa_indice.sql](02_tentativa_indice.sql)).
Não ajudou: cooperativas e bancos são cerca de 75% das linhas, e para ler quase
a tabela toda o PostgreSQL prefere a leitura sequencial em paralelo. O plano com
o índice ([plano_com_indice.txt](plano_com_indice.txt)) mostra que ele nem foi usado.
Índice ajuda consulta seletiva (poucas linhas), não agregação ampla.

**2. Tabela agregada** ([../../ddl/06_agregado.sql](../../ddl/06_agregado.sql)).
Uma *materialized view* guarda as somas por mês × UF × segmento × tipo de cliente
× modalidade. O nível de detalhe que o painel usa continua disponível, mas em
dezenas de milhares de linhas em vez de milhões. A consulta reescrita
([03_consulta_otimizada.sql](03_consulta_otimizada.sql)) devolve exatamente o mesmo
resultado. O custo: a tabela precisa ser recalculada depois de cada carga, o que o
`src/ingestao.py` já faz (cerca de 1 s por ano de dados), e um teste confere que os
totais batem com a fato.

## Resultado
Ver [resultados.md](resultados.md), gerado por `python -m src.medir_otimizacao`
com os planos de execução (`EXPLAIN ANALYZE`) antes e depois.
