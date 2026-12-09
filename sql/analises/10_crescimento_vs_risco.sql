-- Pergunta: os estados onde a carteira das cooperativas mais cresceu em 12 meses
-- são os mesmos onde a inadimplência mais piorou? Crescer rápido costuma trazer
-- risco com atraso; esta consulta põe as duas coisas lado a lado.
WITH mensal AS (
    SELECT
        f.sk_tempo,
        u.uf,
        sum(f.carteira_ativa) AS carteira,
        sum(f.carteira_inadimplencia) / sum(f.carteira_ativa) * 100 AS inadimplencia_pct
    FROM dw.fato_carteira_mensal AS f
    INNER JOIN dw.dim_uf AS u ON f.sk_uf = u.sk_uf
    INNER JOIN dw.dim_segmento AS s ON f.sk_segmento = s.sk_segmento
    WHERE s.grupo_comparacao = 'Cooperativa'
    GROUP BY f.sk_tempo, u.uf
),

comparado AS (
    SELECT
        sk_tempo,
        uf,
        carteira / lag(carteira, 12) OVER w * 100 - 100 AS crescimento_carteira_pct,
        inadimplencia_pct - lag(inadimplencia_pct, 12) OVER w AS variacao_inad_pp
    FROM mensal
    WINDOW w AS (PARTITION BY uf ORDER BY sk_tempo)
)

SELECT
    uf,
    round(crescimento_carteira_pct, 1) AS crescimento_carteira_pct,
    round(variacao_inad_pp, 2) AS variacao_inad_pp,
    ntile(3) OVER (ORDER BY crescimento_carteira_pct DESC) AS tercil_crescimento
FROM comparado
WHERE
    sk_tempo = (SELECT max(m.sk_tempo) FROM mensal AS m)
    AND crescimento_carteira_pct IS NOT NULL
ORDER BY crescimento_carteira_pct DESC;
