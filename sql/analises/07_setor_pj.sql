-- Pergunta: entre empresas, quais setores (seção CNAE) atrasam mais nas
-- cooperativas, e como isso se compara com os bancos? Só setores com pelo menos
-- R$ 1 bi de carteira cooperativa, para não ranquear ruído. (mês mais recente)
WITH ultimo_mes AS (
    SELECT max(sk_tempo) AS sk_tempo FROM dw.fato_carteira_mensal
),

por_setor AS (
    SELECT
        pt.cnae_ocupacao AS setor,
        sum(f.carteira_ativa) FILTER (WHERE s.grupo_comparacao = 'Cooperativa')
            AS carteira_coop,
        sum(f.carteira_inadimplencia) FILTER (WHERE s.grupo_comparacao = 'Cooperativa')
            AS inad_coop,
        sum(f.carteira_ativa) FILTER (WHERE s.grupo_comparacao = 'Banco') AS carteira_banco,
        sum(f.carteira_inadimplencia) FILTER (WHERE s.grupo_comparacao = 'Banco') AS inad_banco
    FROM dw.fato_carteira_mensal AS f
    INNER JOIN ultimo_mes AS m ON f.sk_tempo = m.sk_tempo
    INNER JOIN dw.dim_perfil_tomador AS pt ON f.sk_perfil = pt.sk_perfil
    INNER JOIN dw.dim_segmento AS s ON f.sk_segmento = s.sk_segmento
    WHERE pt.tipo_cliente = 'PJ'
    GROUP BY pt.cnae_ocupacao
)

SELECT
    setor,
    round(carteira_coop / 1e9, 1) AS carteira_coop_bi,
    round(inad_coop / carteira_coop * 100, 2) AS cooperativas_pct,
    round(inad_banco / nullif(carteira_banco, 0) * 100, 2) AS bancos_pct
FROM por_setor
WHERE carteira_coop >= 1e9
ORDER BY cooperativas_pct DESC;
