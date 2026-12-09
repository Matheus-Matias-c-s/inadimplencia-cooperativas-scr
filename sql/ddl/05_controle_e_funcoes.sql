-- =============================================================================
-- 05_controle_e_funcoes.sql
-- Apoio à carga automatizada.
-- =============================================================================

-- Registro de cada mês carregado: permite carga incremental (pular o que já
-- foi carregado) e auditoria (quando, de qual arquivo, quantas linhas).
CREATE TABLE IF NOT EXISTS dw.controle_carga (
    sk_tempo      INTEGER PRIMARY KEY REFERENCES dw.dim_tempo (sk_tempo),
    arquivo       TEXT        NOT NULL,
    linhas        INTEGER     NOT NULL,
    carregado_em  TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Converte o texto do CSV ("159984,06") em número. IMMUTABLE porque o
-- resultado depende só da entrada, o que permite ao PostgreSQL otimizar.
CREATE OR REPLACE FUNCTION staging.para_numero(valor TEXT)
RETURNS NUMERIC
LANGUAGE sql
IMMUTABLE
STRICT
AS $$
    SELECT replace(valor, ',', '.')::NUMERIC
$$;
