-- Pergunta: quais modalidades explicam a maior parte do saldo inadimplente das
-- cooperativas? Curva de Pareto: participação e participação acumulada.
-- (mês mais recente)
WITH ultimo_mes AS (
    SELECT max(sk_tempo) AS sk_tempo FROM dw.fato_carteira_mensal
),

por_modalidade AS (
    SELECT
        p.modalidade,
        sum(f.carteira_inadimplencia) AS inadimplente
    FROM dw.fato_carteira_mensal AS f
    INNER JOIN ultimo_mes AS m ON f.sk_tempo = m.sk_tempo
    INNER JOIN dw.dim_produto AS p ON f.sk_produto = p.sk_produto
    INNER JOIN dw.dim_segmento AS s ON f.sk_segmento = s.sk_segmento
    WHERE s.grupo_comparacao = 'Cooperativa'
    GROUP BY p.modalidade
)

SELECT
    modalidade,
    round(inadimplente / 1e9, 2) AS inadimplente_bi,
    round(inadimplente / sum(inadimplente) OVER () * 100, 1) AS participacao_pct,
    round(
        sum(inadimplente) OVER (ORDER BY inadimplente DESC) / sum(inadimplente) OVER () * 100,
        1
    ) AS participacao_acumulada_pct
FROM por_modalidade
ORDER BY inadimplente DESC;
