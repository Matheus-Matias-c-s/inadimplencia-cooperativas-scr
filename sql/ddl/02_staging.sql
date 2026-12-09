-- =============================================================================
-- 02_staging.sql
-- Tabela de pouso dos CSVs mensais do SCR.data (versão 2).
-- Colunas na mesma ordem do arquivo, todas TEXT: o CSV usa vírgula decimal
-- ("159984,06") e -1 em numero_de_operacoes, então a conversão de tipos
-- acontece na transformação, onde dá para tratar e testar.
-- =============================================================================
DROP TABLE IF EXISTS staging.scrdata;

CREATE TABLE staging.scrdata (
    data_base                      TEXT,
    uf                             TEXT,
    segmento                       TEXT,
    cliente                        TEXT,
    cnae_ocupacao                  TEXT,
    porte                          TEXT,
    modalidade                     TEXT,
    submodalidade                  TEXT,
    origem                         TEXT,
    indexador                      TEXT,
    numero_de_operacoes            TEXT,
    a_vencer_ate_90_dias           TEXT,
    a_vencer_de_91_ate_360_dias    TEXT,
    a_vencer_de_361_ate_1080_dias  TEXT,
    a_vencer_de_1081_ate_1800_dias TEXT,
    a_vencer_de_1801_ate_5400_dias TEXT,
    a_vencer_acima_de_5400_dias    TEXT,
    carteira_a_vencer              TEXT,
    vencido_de_15_ate_90_dias      TEXT,
    vencido_acima_de_90_dias       TEXT,
    carteira_vencida               TEXT,
    carteira_ativa                 TEXT,
    carteira_inadimplencia         TEXT,
    ativo_problematico             TEXT
);
