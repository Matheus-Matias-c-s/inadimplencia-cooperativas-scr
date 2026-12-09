-- Pergunta: na pessoa física, quais faixas de renda concentram o atraso, nas
-- cooperativas e nos bancos? (mês mais recente)
-- A ordem das faixas é definida à mão: ordem alfabética misturaria "Até 1" e "Mais de 10".
WITH ultimo_mes AS (
    SELECT max(sk_tempo) AS sk_tempo FROM dw.fato_carteira_mensal
)

SELECT
    pt.porte AS faixa_renda,
    s.grupo_comparacao,
    round(sum(f.carteira_inadimplencia) / sum(f.carteira_ativa) * 100, 2) AS inadimplencia_pct,
    round(sum(f.carteira_ativa) / 1e9, 1) AS carteira_bi
FROM dw.fato_carteira_mensal AS f
INNER JOIN ultimo_mes AS m ON f.sk_tempo = m.sk_tempo
INNER JOIN dw.dim_perfil_tomador AS pt ON f.sk_perfil = pt.sk_perfil
INNER JOIN dw.dim_segmento AS s ON f.sk_segmento = s.sk_segmento
WHERE
    pt.tipo_cliente = 'PF'
    AND s.grupo_comparacao IN ('Cooperativa', 'Banco')
GROUP BY pt.porte, s.grupo_comparacao
ORDER BY
    array_position(
        ARRAY[
            'Sem rendimento', 'Até 1 salário mínimo', 'Mais de 1 a 2 salários mínimos',
            'Mais de 2 a 3 salários mínimos', 'Mais de 3 a 5 salários mínimos',
            'Mais de 5 a 10 salários mínimos', 'Mais de 10 a 20 salários mínimos',
            'Acima de 20 salários mínimos', 'Indisponível'
        ]::TEXT[],
        pt.porte::TEXT
    ),
    s.grupo_comparacao;
