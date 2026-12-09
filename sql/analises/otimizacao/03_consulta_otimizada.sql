-- Consulta otimizada: mesma pergunta e mesmo resultado da 01, mas lendo a
-- tabela agregada dw.mv_carteira_resumo (sql/ddl/06_agregado.sql), que já
-- guarda as somas por mês x UF x segmento x tipo de cliente x modalidade.
WITH mensal AS (
    SELECT
        r.sk_tempo,
        r.sk_uf,
        s.grupo_comparacao,
        sum(r.carteira_ativa) AS carteira_ativa,
        sum(r.carteira_inadimplencia) AS carteira_inadimplencia
    FROM dw.mv_carteira_resumo AS r
    INNER JOIN dw.dim_segmento AS s ON r.sk_segmento = s.sk_segmento
    WHERE s.grupo_comparacao IN ('Cooperativa', 'Banco')
    GROUP BY r.sk_tempo, r.sk_uf, s.grupo_comparacao
)

SELECT
    t.data_base,
    u.uf,
    m.grupo_comparacao,
    round(m.carteira_inadimplencia / m.carteira_ativa * 100, 2) AS inadimplencia_pct,
    round(
        (
            m.carteira_inadimplencia / m.carteira_ativa
            - lag(m.carteira_inadimplencia / m.carteira_ativa, 12) OVER w
        ) * 100,
        2
    ) AS variacao_12m_pp
FROM mensal AS m
INNER JOIN dw.dim_tempo AS t ON m.sk_tempo = t.sk_tempo
INNER JOIN dw.dim_uf AS u ON m.sk_uf = u.sk_uf
WINDOW w AS (PARTITION BY m.sk_uf, m.grupo_comparacao ORDER BY m.sk_tempo)
ORDER BY t.data_base, u.uf, m.grupo_comparacao;
