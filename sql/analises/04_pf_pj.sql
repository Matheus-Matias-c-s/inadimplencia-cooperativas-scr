-- Pergunta: o risco das cooperativas está na pessoa física ou na jurídica?
-- Série mensal por tipo de cliente, cooperativas x bancos.
SELECT
    t.data_base,
    pt.tipo_cliente,
    s.grupo_comparacao,
    round(sum(f.carteira_inadimplencia) / sum(f.carteira_ativa) * 100, 2) AS inadimplencia_pct,
    round(sum(f.carteira_ativa) / 1e9, 1) AS carteira_bi
FROM dw.fato_carteira_mensal AS f
INNER JOIN dw.dim_tempo AS t ON f.sk_tempo = t.sk_tempo
INNER JOIN dw.dim_perfil_tomador AS pt ON f.sk_perfil = pt.sk_perfil
INNER JOIN dw.dim_segmento AS s ON f.sk_segmento = s.sk_segmento
WHERE s.grupo_comparacao IN ('Cooperativa', 'Banco')
GROUP BY t.data_base, pt.tipo_cliente, s.grupo_comparacao
ORDER BY t.data_base, pt.tipo_cliente, s.grupo_comparacao;
