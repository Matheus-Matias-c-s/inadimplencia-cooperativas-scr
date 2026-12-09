-- Pergunta: entre pessoas físicas, quais ocupações atrasam mais nas cooperativas?
-- Útil para política de crédito: aposentado com consignado tende a ser outro risco
-- que autônomo ou MEI. (mês mais recente)
WITH ultimo_mes AS (
    SELECT max(sk_tempo) AS sk_tempo FROM dw.fato_carteira_mensal
)

SELECT
    pt.cnae_ocupacao AS ocupacao,
    round(sum(f.carteira_ativa) / 1e9, 1) AS carteira_bi,
    round(sum(f.carteira_inadimplencia) / sum(f.carteira_ativa) * 100, 2) AS inadimplencia_pct,
    rank() OVER (ORDER BY sum(f.carteira_inadimplencia) / sum(f.carteira_ativa) DESC)
        AS posicao_risco
FROM dw.fato_carteira_mensal AS f
INNER JOIN ultimo_mes AS m ON f.sk_tempo = m.sk_tempo
INNER JOIN dw.dim_perfil_tomador AS pt ON f.sk_perfil = pt.sk_perfil
INNER JOIN dw.dim_segmento AS s ON f.sk_segmento = s.sk_segmento
WHERE
    pt.tipo_cliente = 'PF'
    AND s.grupo_comparacao = 'Cooperativa'
GROUP BY pt.cnae_ocupacao
ORDER BY posicao_risco;
