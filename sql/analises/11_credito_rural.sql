-- Pergunta: como está a inadimplência do crédito rural, por região,
-- nas cooperativas e nos bancos? O crédito rural é central para muitas
-- cooperativas do Sul e do Centro-Oeste. (mês mais recente)
WITH ultimo_mes AS (
    SELECT max(sk_tempo) AS sk_tempo FROM dw.fato_carteira_mensal
)

SELECT
    u.regiao,
    s.grupo_comparacao,
    round(sum(f.carteira_ativa) / 1e9, 1) AS carteira_rural_bi,
    round(sum(f.carteira_inadimplencia) / sum(f.carteira_ativa) * 100, 2) AS inadimplencia_pct
FROM dw.fato_carteira_mensal AS f
INNER JOIN ultimo_mes AS m ON f.sk_tempo = m.sk_tempo
INNER JOIN dw.dim_uf AS u ON f.sk_uf = u.sk_uf
INNER JOIN dw.dim_segmento AS s ON f.sk_segmento = s.sk_segmento
INNER JOIN dw.dim_produto AS p ON f.sk_produto = p.sk_produto
WHERE
    p.modalidade LIKE 'Financiamentos rurais%'
    AND s.grupo_comparacao IN ('Cooperativa', 'Banco')
GROUP BY u.regiao, s.grupo_comparacao
ORDER BY u.regiao, s.grupo_comparacao;
