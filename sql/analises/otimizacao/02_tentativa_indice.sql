-- Tentativa 1: índice de cobertura (covering index).
-- Ideia: um índice com as colunas do filtro e do GROUP BY, e as medidas no
-- INCLUDE, permitiria ao PostgreSQL ler só o índice (index-only scan).
--
-- Resultado: não ajuda. Cooperativas + bancos são ~75% das linhas da fato;
-- quando a consulta precisa de quase a tabela inteira, ler tudo em sequência
-- (seq scan paralelo) é mais barato que percorrer o índice, e o otimizador
-- ignora o índice. Lição: índice resolve consulta seletiva, não agregação ampla.
-- O índice é apagado no fim para não pesar na carga.
CREATE INDEX IF NOT EXISTS ix_fato_segmento_tempo_uf
ON dw.fato_carteira_mensal (sk_segmento, sk_tempo, sk_uf)
INCLUDE (carteira_ativa, carteira_inadimplencia);

VACUUM ANALYZE dw.fato_carteira_mensal;

-- (aqui o medir_otimizacao.py roda a consulta lenta de novo)

-- DROP INDEX IF EXISTS dw.ix_fato_segmento_tempo_uf;
