-- Pergunta: como a inadimplência das cooperativas evolui mês a mês contra a
-- dos bancos? E qual a diferença, em pontos percentuais (p.p.)?
-- Uso: gráfico de linha principal do painel.
WITH por_grupo AS (
    SELECT
        t.data_base,
        s.grupo_comparacao,
        sum(f.carteira_inadimplencia) / sum(f.carteira_ativa) * 100 AS inadimplencia_pct
    FROM dw.fato_carteira_mensal AS f
    INNER JOIN dw.dim_tempo AS t ON f.sk_tempo = t.sk_tempo
    INNER JOIN dw.dim_segmento AS s ON f.sk_segmento = s.sk_segmento
    WHERE s.grupo_comparacao IN ('Cooperativa', 'Banco')
    GROUP BY t.data_base, s.grupo_comparacao
)

SELECT
    data_base,
    round(max(inadimplencia_pct) FILTER (WHERE grupo_comparacao = 'Cooperativa'), 2)
        AS cooperativas_pct,
    round(max(inadimplencia_pct) FILTER (WHERE grupo_comparacao = 'Banco'), 2) AS bancos_pct,
    round(
        max(inadimplencia_pct) FILTER (WHERE grupo_comparacao = 'Cooperativa')
        - max(inadimplencia_pct) FILTER (WHERE grupo_comparacao = 'Banco'),
        2
    ) AS diferenca_pp
FROM por_grupo
GROUP BY data_base
ORDER BY data_base;
