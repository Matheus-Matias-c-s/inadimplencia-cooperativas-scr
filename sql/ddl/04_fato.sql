-- =============================================================================
-- 04_fato.sql
-- Fato da carteira de crédito mensal.
-- Grão (o que 1 linha representa): saldo da carteira em uma data-base, para
-- uma UF x segmento de instituição x perfil de tomador x produto de crédito.
-- Valores em R$ (NUMERIC: dinheiro nunca em ponto flutuante).
--
-- Sem índices extras nem particionamento por enquanto, de propósito: a etapa
-- de otimização (sql/analises/otimizacao/) mede a consulta lenta antes e depois.
-- =============================================================================
CREATE TABLE IF NOT EXISTS dw.fato_carteira_mensal (
    sk_tempo INTEGER NOT NULL REFERENCES dw.dim_tempo (sk_tempo),
    sk_uf SMALLINT NOT NULL REFERENCES dw.dim_uf (sk_uf),
    sk_segmento SMALLINT NOT NULL REFERENCES dw.dim_segmento (sk_segmento),
    sk_perfil SMALLINT NOT NULL REFERENCES dw.dim_perfil_tomador (sk_perfil),
    sk_produto SMALLINT NOT NULL REFERENCES dw.dim_produto (sk_produto),

    -- No CSV, -1 aparece em ~26% das linhas e não é documentado na
    -- metodologia do BCB; tratamos como "não divulgado" (NULL).
    numero_operacoes INTEGER,

    a_vencer_ate_90_dias NUMERIC(18, 2) NOT NULL,
    a_vencer_91_360_dias NUMERIC(18, 2) NOT NULL,
    a_vencer_361_1080_dias NUMERIC(18, 2) NOT NULL,
    a_vencer_1081_1800_dias NUMERIC(18, 2) NOT NULL,
    a_vencer_1801_5400_dias NUMERIC(18, 2) NOT NULL,
    a_vencer_acima_5400_dias NUMERIC(18, 2) NOT NULL,
    carteira_a_vencer NUMERIC(18, 2) NOT NULL,
    vencido_15_90_dias NUMERIC(18, 2) NOT NULL,
    vencido_acima_90_dias NUMERIC(18, 2) NOT NULL,
    carteira_vencida NUMERIC(18, 2) NOT NULL,
    carteira_ativa NUMERIC(18, 2) NOT NULL,
    -- Operações (a vencer + vencidas) com alguma parcela atrasada > 90 dias.
    -- Inadimplência = carteira_inadimplencia / carteira_ativa.
    carteira_inadimplencia NUMERIC(18, 2) NOT NULL,
    ativo_problematico NUMERIC(18, 2) NOT NULL,

    CONSTRAINT pk_fato_carteira_mensal
    PRIMARY KEY (sk_tempo, sk_uf, sk_segmento, sk_perfil, sk_produto)
);

-- A regra "carteira_ativa = a vencer + vencida" era uma CHECK constraint, mas o
-- próprio BCB publicou 1 linha que a viola (dez/2024, diferença de R$ 3 mil).
-- Rejeitar a linha tiraria dado oficial da base; então o valor entra como
-- publicado e a regra passa a ser monitorada em teste
-- (tests/test_qualidade_dados.py e docs/qualidade-dos-dados.md).
ALTER TABLE dw.fato_carteira_mensal DROP CONSTRAINT IF EXISTS ck_carteira_ativa;
