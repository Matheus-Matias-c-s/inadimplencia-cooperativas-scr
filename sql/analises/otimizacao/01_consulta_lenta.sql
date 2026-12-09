-- Consulta "lenta": série mensal da inadimplência por UF, cooperativas x bancos,
-- com a variação contra 12 meses antes. É o tipo de consulta que um painel roda
-- a cada clique de filtro. Lê a fato inteira, no nível mais detalhado.
WITH mensal AS (
    SELECT
        f.sk_tempo,
        f.sk_uf,
        s.grupo_comparacao,
        sum(f.carteira_ativa) AS carteira_ativa,
        sum(f.carteira_inadimplencia) AS carteira_inadimplencia
    FROM dw.fato_carteira_mensal AS f
    INNER JOIN dw.dim_segmento AS s ON f.sk_segmento = s.sk_segmento
    WHERE s.grupo_comparacao IN ('Cooperativa', 'Banco')
    GROUP BY f.sk_tempo, f.sk_uf, s.grupo_comparacao
)

SELECT
    t.data_base,
    u.uf,
    m.grupo_comparacao,
    round(m.carteira_inadimplencia / m.carteira_ativa * 100, 2) AS inadimplencia_pct,
    round(
        (
            m.carteira_inadimplencia / m.carteira_ativa
            - lag(m.carteira_inadimplencia / m.carteira_ativa, 12) OVER w
        ) * 100,
        2
    ) AS variacao_12m_pp
FROM mensal AS m
INNER JOIN dw.dim_tempo AS t ON m.sk_tempo = t.sk_tempo
INNER JOIN dw.dim_uf AS u ON m.sk_uf = u.sk_uf
WINDOW w AS (PARTITION BY m.sk_uf, m.grupo_comparacao ORDER BY m.sk_tempo)
ORDER BY t.data_base, u.uf, m.grupo_comparacao;
