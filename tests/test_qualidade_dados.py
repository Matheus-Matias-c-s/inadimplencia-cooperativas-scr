"""Testes de qualidade de dados do data warehouse.

Rodam depois da carga (completa ou da amostra) e verificam regras que, se
quebradas, deixariam os números do painel errados sem ninguém perceber.
"""


def test_ha_dados_carregados(consulta):
    [(linhas,)] = consulta("SELECT count(*) FROM dw.fato_carteira_mensal")
    assert linhas > 0


def test_controle_de_carga_bate_com_a_fato(consulta):
    """Cada mês registrado no controle tem exatamente as linhas que diz ter."""
    divergentes = consulta(
        """
        SELECT c.sk_tempo, c.linhas, count(f.sk_tempo) AS linhas_fato
        FROM dw.controle_carga AS c
        LEFT JOIN dw.fato_carteira_mensal AS f USING (sk_tempo)
        GROUP BY c.sk_tempo, c.linhas
        HAVING c.linhas <> count(f.sk_tempo)
        """
    )
    assert divergentes == []


def test_carteira_ativa_igual_a_vencer_mais_vencida(consulta):
    """carteira_ativa deveria ser a soma de a vencer + vencida. O BCB publicou
    exceções pontuais (ver docs/qualidade-dos-dados.md), aceitas até o limite
    abaixo. Se aparecerem mais, o teste falha e a nova exceção precisa ser
    investigada antes de entrar no painel."""
    [(linhas, diferenca, total)] = consulta(
        """
        SELECT
            count(*) FILTER (
                WHERE carteira_ativa <> carteira_a_vencer + carteira_vencida
            ),
            coalesce(sum(abs(carteira_ativa - carteira_a_vencer - carteira_vencida)), 0),
            sum(carteira_ativa)
        FROM dw.fato_carteira_mensal
        """
    )
    assert linhas <= 5, f"{linhas} linhas inconsistentes"
    assert diferenca / total < 0.000001, "diferença acima de 0,0001% da carteira"


def test_sem_valores_negativos(consulta):
    [(negativos,)] = consulta(
        """
        SELECT count(*) FROM dw.fato_carteira_mensal
        WHERE least(carteira_ativa, carteira_a_vencer, carteira_vencida,
                    carteira_inadimplencia, ativo_problematico) < 0
        """
    )
    assert negativos == 0


def test_inadimplencia_nunca_maior_que_a_carteira(consulta):
    """A carteira inadimplente é parte da carteira ativa."""
    [(linhas,)] = consulta(
        """
        SELECT count(*) FROM dw.fato_carteira_mensal
        WHERE carteira_inadimplencia > carteira_ativa
        """
    )
    assert linhas == 0


def test_vencido_acima_de_90_dias_esta_dentro_da_inadimplencia(consulta):
    """Toda parcela vencida há mais de 90 dias pertence a uma operação
    inadimplente, então o vencido > 90 dias não pode passar a inadimplência."""
    [(linhas,)] = consulta(
        """
        SELECT count(*) FROM dw.fato_carteira_mensal
        WHERE vencido_acima_90_dias > carteira_inadimplencia
        """
    )
    assert linhas == 0


def test_meses_sem_lacuna(consulta):
    """Entre o primeiro e o último mês carregado não pode faltar nenhum mês:
    uma lacuna distorceria séries e comparações com o mês anterior."""
    [(meses, esperado)] = consulta(
        """
        SELECT count(DISTINCT f.sk_tempo),
               (max(t.ano) - min(t.ano)) * 12
                 + (max(t.ano * 100 + t.mes) % 100)
                 - (min(t.ano * 100 + t.mes) % 100) + 1
        FROM dw.fato_carteira_mensal AS f
        JOIN dw.dim_tempo AS t USING (sk_tempo)
        """
    )
    assert meses == esperado


def test_cooperativas_e_bancos_presentes_em_todo_mes(consulta):
    """A comparação central do projeto precisa dos dois grupos em todo mês."""
    meses_incompletos = consulta(
        """
        SELECT f.sk_tempo
        FROM dw.fato_carteira_mensal AS f
        JOIN dw.dim_segmento AS s USING (sk_segmento)
        GROUP BY f.sk_tempo
        HAVING count(DISTINCT s.grupo_comparacao)
               FILTER (WHERE s.grupo_comparacao IN ('Cooperativa', 'Banco')) < 2
        """
    )
    assert meses_incompletos == []


def test_segmentos_conhecidos(consulta):
    """Um segmento novo no arquivo do BCB cairia em 'Demais' sem aviso;
    este teste obriga a decidir conscientemente onde ele entra."""
    segmentos = {linha[0] for linha in consulta("SELECT segmento FROM dw.dim_segmento")}
    conhecidos = {
        "Arrendamento", "Banco", "Cooperativa", "Desenvolvimento/Fomento",
        "Financeira", "Fintech", "Instituição de pagamento", "Outros",
    }
    assert segmentos <= conhecidos, segmentos - conhecidos


def test_tabela_agregada_bate_com_a_fato(consulta):
    """A tabela agregada só muda o nível de detalhe: os totais têm de ser iguais.
    Se falhar, faltou o REFRESH depois de uma carga."""
    [(fato_ativa, fato_inad, resumo_ativa, resumo_inad)] = consulta(
        """
        SELECT
            (SELECT sum(carteira_ativa) FROM dw.fato_carteira_mensal),
            (SELECT sum(carteira_inadimplencia) FROM dw.fato_carteira_mensal),
            (SELECT sum(carteira_ativa) FROM dw.mv_carteira_resumo),
            (SELECT sum(carteira_inadimplencia) FROM dw.mv_carteira_resumo)
        """
    )
    assert (fato_ativa, fato_inad) == (resumo_ativa, resumo_inad)
