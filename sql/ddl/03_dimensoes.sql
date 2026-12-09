-- =============================================================================
-- 03_dimensoes.sql
-- Dimensões do modelo estrela. Cada uma tem chave substituta (sk_*) inteira:
-- a fato guarda só números pequenos, o que deixa joins e índices mais rápidos
-- do que repetir textos longos como a submodalidade em milhões de linhas.
-- =============================================================================

-- Tempo: uma linha por data-base (último dia do mês). sk_tempo = AAAAMM.
CREATE TABLE IF NOT EXISTS dw.dim_tempo (
    sk_tempo     INTEGER PRIMARY KEY,          -- ex.: 202512
    data_base    DATE    NOT NULL UNIQUE,
    ano          SMALLINT NOT NULL,
    mes          SMALLINT NOT NULL CHECK (mes BETWEEN 1 AND 12),
    trimestre    SMALLINT NOT NULL CHECK (trimestre BETWEEN 1 AND 4),
    ano_mes      CHAR(7)  NOT NULL             -- ex.: '2025-12', rótulo para o painel
);

-- UF: carga fixa (27 linhas) com nome e região, que não vêm no CSV.
CREATE TABLE IF NOT EXISTS dw.dim_uf (
    sk_uf    SMALLINT PRIMARY KEY,
    uf       CHAR(2)     NOT NULL UNIQUE,
    nome_uf  VARCHAR(30) NOT NULL,
    regiao   VARCHAR(12) NOT NULL
);

-- Segmento da instituição. grupo_comparacao é a pergunta central do projeto:
-- Cooperativa x Banco x Demais.
CREATE TABLE IF NOT EXISTS dw.dim_segmento (
    sk_segmento       SMALLINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    segmento          VARCHAR(40) NOT NULL UNIQUE,
    grupo_comparacao  VARCHAR(12) NOT NULL
        CHECK (grupo_comparacao IN ('Cooperativa', 'Banco', 'Demais'))
);

-- Perfil do tomador: tipo de cliente + ocupação/CNAE + porte (renda ou tamanho).
-- Juntos numa dimensão só porque andam sempre juntos (porte de PF é faixa de
-- salário; de PJ é Micro/Pequeno/...), e são ~180 combinações.
CREATE TABLE IF NOT EXISTS dw.dim_perfil_tomador (
    sk_perfil      SMALLINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    tipo_cliente   CHAR(2)      NOT NULL CHECK (tipo_cliente IN ('PF', 'PJ')),
    cnae_ocupacao  VARCHAR(120) NOT NULL,
    porte          VARCHAR(60)  NOT NULL,
    UNIQUE (tipo_cliente, cnae_ocupacao, porte)
);

-- Produto de crédito: modalidade, submodalidade, origem dos recursos e indexador
-- (~375 combinações).
CREATE TABLE IF NOT EXISTS dw.dim_produto (
    sk_produto     SMALLINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    modalidade     VARCHAR(120) NOT NULL,
    submodalidade  VARCHAR(160) NOT NULL,
    origem         VARCHAR(40)  NOT NULL,
    indexador      VARCHAR(40)  NOT NULL,
    UNIQUE (modalidade, submodalidade, origem, indexador)
);

-- Carga fixa da dim_uf
INSERT INTO dw.dim_uf (sk_uf, uf, nome_uf, regiao) VALUES
    ( 1, 'AC', 'Acre',                'Norte'),
    ( 2, 'AL', 'Alagoas',             'Nordeste'),
    ( 3, 'AM', 'Amazonas',            'Norte'),
    ( 4, 'AP', 'Amapá',               'Norte'),
    ( 5, 'BA', 'Bahia',               'Nordeste'),
    ( 6, 'CE', 'Ceará',               'Nordeste'),
    ( 7, 'DF', 'Distrito Federal',    'Centro-Oeste'),
    ( 8, 'ES', 'Espírito Santo',      'Sudeste'),
    ( 9, 'GO', 'Goiás',               'Centro-Oeste'),
    (10, 'MA', 'Maranhão',            'Nordeste'),
    (11, 'MG', 'Minas Gerais',        'Sudeste'),
    (12, 'MS', 'Mato Grosso do Sul',  'Centro-Oeste'),
    (13, 'MT', 'Mato Grosso',         'Centro-Oeste'),
    (14, 'PA', 'Pará',                'Norte'),
    (15, 'PB', 'Paraíba',             'Nordeste'),
    (16, 'PE', 'Pernambuco',          'Nordeste'),
    (17, 'PI', 'Piauí',               'Nordeste'),
    (18, 'PR', 'Paraná',              'Sul'),
    (19, 'RJ', 'Rio de Janeiro',      'Sudeste'),
    (20, 'RN', 'Rio Grande do Norte', 'Nordeste'),
    (21, 'RO', 'Rondônia',            'Norte'),
    (22, 'RR', 'Roraima',             'Norte'),
    (23, 'RS', 'Rio Grande do Sul',   'Sul'),
    (24, 'SC', 'Santa Catarina',      'Sul'),
    (25, 'SE', 'Sergipe',             'Nordeste'),
    (26, 'SP', 'São Paulo',           'Sudeste'),
    (27, 'TO', 'Tocantins',           'Norte')
ON CONFLICT (sk_uf) DO NOTHING;
