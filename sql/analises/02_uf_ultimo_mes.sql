-- Pergunta: no mês mais recente, em quais estados as cooperativas estão com
-- inadimplência acima (ou abaixo) da dos bancos no mesmo estado?
-- Comparar dentro da UF evita confundir "cooperativa pior" com "estado pior".
WITH ultimo_mes AS (
    SELECT max(sk_tempo) AS sk_tempo FROM dw.fato_carteira_mensal
),

por_uf AS (
    SELECT
        u.uf,
        u.regiao,
        sum(f.carteira_ativa) FILTER (WHERE s.grupo_comparacao = 'Cooperativa')
            AS carteira_coop,
        sum(f.carteira_inadimplencia) FILTER (WHERE s.grupo_comparacao = 'Cooperativa')
            AS inad_coop,
        sum(f.carteira_ativa) FILTER (WHERE s.grupo_comparacao = 'Banco') AS carteira_banco,
        sum(f.carteira_inadimplencia) FILTER (WHERE s.grupo_comparacao = 'Banco') AS inad_banco
    FROM dw.fato_carteira_mensal AS f
    INNER JOIN ultimo_mes AS m ON f.sk_tempo = m.sk_tempo
    INNER JOIN dw.dim_uf AS u ON f.sk_uf = u.sk_uf
    INNER JOIN dw.dim_segmento AS s ON f.sk_segmento = s.sk_segmento
    GROUP BY u.uf, u.regiao
)

SELECT
    uf,
    regiao,
    round(carteira_coop / 1e9, 1) AS carteira_coop_bi,
    round(inad_coop / carteira_coop * 100, 2) AS cooperativas_pct,
    round(inad_banco / carteira_banco * 100, 2) AS bancos_pct,
    round(inad_coop / carteira_coop * 100 - inad_banco / carteira_banco * 100, 2)
        AS diferenca_pp
FROM por_uf
ORDER BY diferenca_pp DESC;
