-- =============================================================================
-- 06_agregado.sql
-- Tabela agregada (materialized view) para consultas de série histórica e
-- para o Power BI. Resume a fato do nível "perfil x produto detalhado" para
-- UF x segmento x tipo de cliente x modalidade: milhões de linhas viram
-- algumas centenas de milhares, e as consultas caem de segundos para milissegundos.
-- Por que existe: ver sql/analises/otimizacao/README.md.
-- Atualizada pelo src/ingestao.py ao fim de cada carga (REFRESH).
-- =============================================================================
CREATE MATERIALIZED VIEW IF NOT EXISTS dw.mv_carteira_resumo AS
SELECT
    f.sk_tempo,
    f.sk_uf,
    f.sk_segmento,
    pt.tipo_cliente,
    pr.modalidade,
    sum(f.carteira_ativa) AS carteira_ativa,
    sum(f.carteira_inadimplencia) AS carteira_inadimplencia,
    sum(f.vencido_acima_90_dias) AS vencido_acima_90_dias,
    sum(f.ativo_problematico) AS ativo_problematico
FROM dw.fato_carteira_mensal AS f
INNER JOIN dw.dim_perfil_tomador AS pt ON f.sk_perfil = pt.sk_perfil
INNER JOIN dw.dim_produto AS pr ON f.sk_produto = pr.sk_produto
GROUP BY f.sk_tempo, f.sk_uf, f.sk_segmento, pt.tipo_cliente, pr.modalidade
WITH DATA;

-- Índice único: exigido para REFRESH ... CONCURRENTLY no futuro e garante o grão.
CREATE UNIQUE INDEX IF NOT EXISTS ux_mv_carteira_resumo
ON dw.mv_carteira_resumo (sk_tempo, sk_uf, sk_segmento, tipo_cliente, modalidade);
