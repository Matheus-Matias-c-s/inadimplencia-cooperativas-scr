-- Pergunta: em quais modalidades de crédito as cooperativas atrasam mais (ou
-- menos) que os bancos no mês mais recente? Mostra também o peso de cada
-- modalidade na carteira das cooperativas, para separar o relevante do anedótico.
WITH ultimo_mes AS (
    SELECT max(sk_tempo) AS sk_tempo FROM dw.fato_carteira_mensal
),

por_modalidade AS (
    SELECT
        p.modalidade,
        sum(f.carteira_ativa) FILTER (WHERE s.grupo_comparacao = 'Cooperativa')
            AS carteira_coop,
        sum(f.carteira_inadimplencia) FILTER (WHERE s.grupo_comparacao = 'Cooperativa')
            AS inad_coop,
        sum(f.carteira_ativa) FILTER (WHERE s.grupo_comparacao = 'Banco') AS carteira_banco,
        sum(f.carteira_inadimplencia) FILTER (WHERE s.grupo_comparacao = 'Banco') AS inad_banco
    FROM dw.fato_carteira_mensal AS f
    INNER JOIN ultimo_mes AS m ON f.sk_tempo = m.sk_tempo
    INNER JOIN dw.dim_produto AS p ON f.sk_produto = p.sk_produto
    INNER JOIN dw.dim_segmento AS s ON f.sk_segmento = s.sk_segmento
    GROUP BY p.modalidade
)

SELECT
    modalidade,
    round(carteira_coop / sum(carteira_coop) OVER () * 100, 1) AS peso_na_carteira_coop_pct,
    round(inad_coop / nullif(carteira_coop, 0) * 100, 2) AS cooperativas_pct,
    round(inad_banco / nullif(carteira_banco, 0) * 100, 2) AS bancos_pct,
    round(
        inad_coop / nullif(carteira_coop, 0) * 100
        - inad_banco / nullif(carteira_banco, 0) * 100,
        2
    ) AS diferenca_pp
FROM por_modalidade
WHERE carteira_coop > 0
ORDER BY peso_na_carteira_coop_pct DESC;
