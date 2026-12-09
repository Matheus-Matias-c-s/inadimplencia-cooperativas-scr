-- Pergunta: em quais estados as cooperativas têm mais peso no crédito?
-- Participação = carteira das cooperativas ÷ carteira total do estado. (mês mais recente)
WITH ultimo_mes AS (
    SELECT max(sk_tempo) AS sk_tempo FROM dw.fato_carteira_mensal
)

SELECT
    u.uf,
    u.regiao,
    round(sum(f.carteira_ativa) FILTER (WHERE s.grupo_comparacao = 'Cooperativa') / 1e9, 1)
        AS carteira_coop_bi,
    round(
        sum(f.carteira_ativa) FILTER (WHERE s.grupo_comparacao = 'Cooperativa')
        / sum(f.carteira_ativa) * 100,
        1
    ) AS participacao_coop_pct
FROM dw.fato_carteira_mensal AS f
INNER JOIN ultimo_mes AS m ON f.sk_tempo = m.sk_tempo
INNER JOIN dw.dim_uf AS u ON f.sk_uf = u.sk_uf
INNER JOIN dw.dim_segmento AS s ON f.sk_segmento = s.sk_segmento
GROUP BY u.uf, u.regiao
ORDER BY participacao_coop_pct DESC;
