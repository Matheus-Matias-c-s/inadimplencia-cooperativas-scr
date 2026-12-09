-- Pergunta: a inadimplência maior das cooperativas vem de emprestarem pior, ou
-- de emprestarem em produtos mais arriscados (mix de carteira)?
-- Método (padronização direta): aplica a taxa de inadimplência das cooperativas
-- em cada modalidade sobre o peso que essa modalidade tem na carteira dos bancos.
-- Se a taxa "com o mix dos bancos" ficar perto da dos bancos, a diferença é de
-- mix, não de qualidade de crédito. (mês mais recente)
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
),

-- Só modalidades em que os dois grupos emprestam, para a taxa existir dos dois lados
comparaveis AS (
    SELECT * FROM por_modalidade
    WHERE carteira_coop > 0 AND carteira_banco > 0
)

SELECT
    round(sum(inad_coop) / sum(carteira_coop) * 100, 2) AS cooperativas_pct,
    round(sum(inad_banco) / sum(carteira_banco) * 100, 2) AS bancos_pct,
    round(
        sum(inad_coop / carteira_coop * carteira_banco) / sum(carteira_banco) * 100, 2
    ) AS cooperativas_com_mix_dos_bancos_pct
FROM comparaveis;
