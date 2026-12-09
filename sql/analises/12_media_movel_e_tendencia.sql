-- Pergunta: descontando o sobe-e-desce mensal, a inadimplência das cooperativas
-- está em alta ou em queda? Média móvel de 3 meses e variação contra o mês anterior.
WITH mensal AS (
    SELECT
        t.data_base,
        sum(f.carteira_inadimplencia) / sum(f.carteira_ativa) * 100 AS inadimplencia_pct
    FROM dw.fato_carteira_mensal AS f
    INNER JOIN dw.dim_tempo AS t ON f.sk_tempo = t.sk_tempo
    INNER JOIN dw.dim_segmento AS s ON f.sk_segmento = s.sk_segmento
    WHERE s.grupo_comparacao = 'Cooperativa'
    GROUP BY t.data_base
)

SELECT
    data_base,
    round(inadimplencia_pct, 2) AS inadimplencia_pct,
    round(
        avg(inadimplencia_pct) OVER (ORDER BY data_base ROWS BETWEEN 2 PRECEDING AND CURRENT ROW),
        2
    ) AS media_movel_3m_pct,
    round(inadimplencia_pct - lag(inadimplencia_pct) OVER (ORDER BY data_base), 2)
        AS variacao_mes_pp
FROM mensal
ORDER BY data_base;
