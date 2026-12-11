-- =============================================================================
-- 07_view_powerbi.sql
-- View comum por cima da tabela agregada, só para o Power BI.
-- O Navegador do conector PostgreSQL do Power BI lista tabelas e views, mas
-- não lista materialized views. Esta view deixa a mv_carteira_resumo
-- visível lá sem precisar de SQL nativo. Não copia dados: cada leitura
-- vai direto na materialized view.
-- =============================================================================
CREATE OR REPLACE VIEW dw.vw_carteira_resumo AS
SELECT
    sk_tempo,
    sk_uf,
    sk_segmento,
    tipo_cliente,
    modalidade,
    carteira_ativa,
    carteira_inadimplencia,
    vencido_acima_90_dias,
    ativo_problematico
FROM dw.mv_carteira_resumo;
