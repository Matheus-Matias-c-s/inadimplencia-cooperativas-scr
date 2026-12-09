-- =============================================================================
-- 02_fato.sql
-- Carrega na fato o(s) mês(es) que está(ão) no staging.
-- Apaga antes o mesmo mês na fato: se o BCB republicar um arquivo corrigido,
-- recarregar substitui os dados em vez de duplicar (carga idempotente).
-- =============================================================================

DELETE FROM dw.fato_carteira_mensal
WHERE sk_tempo IN (
    SELECT DISTINCT to_char(data_base::DATE, 'YYYYMM')::INTEGER
    FROM staging.scrdata
);

INSERT INTO
    dw.fato_carteira_mensal (
        sk_tempo, sk_uf, sk_segmento, sk_perfil, sk_produto,
        numero_operacoes,
        a_vencer_ate_90_dias, a_vencer_91_360_dias, a_vencer_361_1080_dias,
        a_vencer_1081_1800_dias, a_vencer_1801_5400_dias, a_vencer_acima_5400_dias,
        carteira_a_vencer,
        vencido_15_90_dias, vencido_acima_90_dias, carteira_vencida,
        carteira_ativa, carteira_inadimplencia, ativo_problematico
    )
SELECT
    to_char(s.data_base::DATE, 'YYYYMM')::INTEGER,
    u.sk_uf,
    sg.sk_segmento,
    p.sk_perfil,
    pr.sk_produto,
    nullif(s.numero_de_operacoes, '-1')::INTEGER,   -- -1 = não divulgado
    staging.para_numero(s.a_vencer_ate_90_dias),
    staging.para_numero(s.a_vencer_de_91_ate_360_dias),
    staging.para_numero(s.a_vencer_de_361_ate_1080_dias),
    staging.para_numero(s.a_vencer_de_1081_ate_1800_dias),
    staging.para_numero(s.a_vencer_de_1801_ate_5400_dias),
    staging.para_numero(s.a_vencer_acima_de_5400_dias),
    staging.para_numero(s.carteira_a_vencer),
    staging.para_numero(s.vencido_de_15_ate_90_dias),
    staging.para_numero(s.vencido_acima_de_90_dias),
    staging.para_numero(s.carteira_vencida),
    staging.para_numero(s.carteira_ativa),
    staging.para_numero(s.carteira_inadimplencia),
    staging.para_numero(s.ativo_problematico)
FROM staging.scrdata AS s
INNER JOIN dw.dim_uf AS u
    ON s.uf = u.uf
INNER JOIN dw.dim_segmento AS sg
    ON s.segmento = sg.segmento
INNER JOIN dw.dim_perfil_tomador AS p
    ON
        s.cliente = p.tipo_cliente
        AND s.cnae_ocupacao = p.cnae_ocupacao
        AND s.porte = p.porte
INNER JOIN dw.dim_produto AS pr
    ON
        s.modalidade = pr.modalidade
        AND s.submodalidade = pr.submodalidade
        AND s.origem = pr.origem
        AND s.indexador = pr.indexador;
