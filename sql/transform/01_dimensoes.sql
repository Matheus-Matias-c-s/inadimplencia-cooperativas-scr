-- =============================================================================
-- 01_dimensoes.sql
-- Acrescenta às dimensões os valores novos que chegaram no staging.
-- ON CONFLICT DO NOTHING deixa a carga idempotente: rodar de novo não duplica.
-- =============================================================================

INSERT INTO dw.dim_tempo (sk_tempo, data_base, ano, mes, trimestre, ano_mes)
SELECT DISTINCT
    to_char(d, 'YYYYMM')::INTEGER,
    d,
    extract(YEAR FROM d)::SMALLINT,
    extract(MONTH FROM d)::SMALLINT,
    extract(QUARTER FROM d)::SMALLINT,
    to_char(d, 'YYYY-MM')
FROM (SELECT DISTINCT data_base::DATE AS d FROM staging.scrdata) AS datas
ON CONFLICT (sk_tempo) DO NOTHING;

INSERT INTO dw.dim_segmento (segmento, grupo_comparacao)
SELECT DISTINCT
    segmento,
    CASE segmento
        WHEN 'Cooperativa' THEN 'Cooperativa'
        WHEN 'Banco' THEN 'Banco'
        ELSE 'Demais'
    END
FROM staging.scrdata
ON CONFLICT (segmento) DO NOTHING;

INSERT INTO dw.dim_perfil_tomador (tipo_cliente, cnae_ocupacao, porte)
SELECT DISTINCT
    cliente,
    cnae_ocupacao,
    porte
FROM staging.scrdata
ON CONFLICT (tipo_cliente, cnae_ocupacao, porte) DO NOTHING;

INSERT INTO dw.dim_produto (modalidade, submodalidade, origem, indexador)
SELECT DISTINCT
    modalidade,
    submodalidade,
    origem,
    indexador
FROM staging.scrdata
ON CONFLICT (modalidade, submodalidade, origem, indexador) DO NOTHING;
