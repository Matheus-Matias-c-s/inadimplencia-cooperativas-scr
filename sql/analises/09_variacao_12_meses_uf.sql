-- Pergunta: em quais estados a inadimplência das cooperativas mais subiu nos
-- últimos 12 meses? LAG(..., 12) pega o valor do mesmo mês do ano anterior.
WITH mensal AS (
    SELECT
        f.sk_tempo,
        u.uf,
        sum(f.carteira_inadimplencia) / sum(f.carteira_ativa) * 100 AS inadimplencia_pct
    FROM dw.fato_carteira_mensal AS f
    INNER JOIN dw.dim_uf AS u ON f.sk_uf = u.sk_uf
    INNER JOIN dw.dim_segmento AS s ON f.sk_segmento = s.sk_segmento
    WHERE s.grupo_comparacao = 'Cooperativa'
    GROUP BY f.sk_tempo, u.uf
),

com_lag AS (
    SELECT
        sk_tempo,
        uf,
        inadimplencia_pct,
        lag(inadimplencia_pct, 12) OVER (PARTITION BY uf ORDER BY sk_tempo) AS ha_12_meses_pct
    FROM mensal
)

SELECT
    uf,
    round(ha_12_meses_pct, 2) AS ha_12_meses_pct,
    round(inadimplencia_pct, 2) AS atual_pct,
    round(inadimplencia_pct - ha_12_meses_pct, 2) AS variacao_pp
FROM com_lag
WHERE
    sk_tempo = (SELECT max(m.sk_tempo) FROM mensal AS m)
    AND ha_12_meses_pct IS NOT NULL
ORDER BY variacao_pp DESC;
