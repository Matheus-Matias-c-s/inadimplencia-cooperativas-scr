# Painel Power BI

Painel em três páginas sobre o data warehouse. O arquivo `.pbix` e o PDF exportado ficam nesta pasta; os prints usados no README ficam em `docs/img/`.

## 1. Conectar ao banco

1. Suba o banco (`docker compose up -d`) e confira que a carga rodou.
2. Power BI Desktop → **Obter dados** → **Banco de dados PostgreSQL**.
   O conector já vem no Power BI Desktop (inclui o provedor Npgsql), não precisa instalar nada.
3. Servidor: `127.0.0.1:5432` (ou a porta de `POSTGRES_PORT` no seu `.env`; use `127.0.0.1` em vez de `localhost`, que pode resolver para IPv6 e dar "rede inacessível") · Banco de dados: `scr_dw` · Modo: **Importar**.
   Importar copia os dados para o arquivo e deixa o painel rápido; a tabela agregada é pequena o bastante para isso.
4. Credencial: aba **Banco de dados**, usuário e senha do seu `.env`.
5. Se aparecer o aviso de conexão não criptografada, clique em **OK**: o banco é local, no seu PC.
6. No Navegador, marque só estas tabelas e clique em **Carregar**:
   - `dw.vw_carteira_resumo` (a "fato" do painel: já agregada, ~85 mil linhas)
   - `dw.dim_tempo`, `dw.dim_uf`, `dw.dim_segmento`

   A `vw_carteira_resumo` é uma view comum que só lê a `dw.mv_carteira_resumo` (ver `sql/ddl/07_view_powerbi.sql`). Ela existe porque o Navegador não lista views materializadas.
7. No painel **Dados**, renomeie as tabelas para `carteira_resumo`, `dim_tempo`, `dim_uf` e `dim_segmento` (sem o prefixo `dw`). As medidas abaixo usam esses nomes.

Por que não importar `dw.fato_carteira_mensal`: são milhões de linhas no nível de submodalidade e ocupação, que o painel não usa. A tabela agregada responde tudo com uma fração do tamanho (ver `sql/analises/otimizacao/`).

## 2. Modelo

Na exibição de **Modelo**, confira (ou crie) as relações, todas de 1 para muitos, filtro em direção única:

| De (lado 1)                 | Para (lado muitos)             |
| --------------------------- | ------------------------------ |
| `dim_tempo[sk_tempo]`       | `carteira_resumo[sk_tempo]`    |
| `dim_uf[sk_uf]`             | `carteira_resumo[sk_uf]`       |
| `dim_segmento[sk_segmento]` | `carteira_resumo[sk_segmento]` |

Oculte as colunas `sk_*` da exibição de relatório (botão direito → Ocultar) para não aparecerem nos filtros.
Em `dim_tempo[ano_mes]`, use **Classificar por coluna** → `sk_tempo`.

## 3. Medidas (DAX)

Crie uma tabela vazia `Medidas` (Página Inicial → Inserir dados → OK) e coloque as medidas nela.

```dax
Carteira Ativa = SUM ( carteira_resumo[carteira_ativa] )

Carteira Inadimplente = SUM ( carteira_resumo[carteira_inadimplencia] )

Inadimplência % = DIVIDE ( [Carteira Inadimplente], [Carteira Ativa] )

Inadimplência Cooperativas % =
CALCULATE ( [Inadimplência %], dim_segmento[grupo_comparacao] = "Cooperativa" )

Inadimplência Bancos % =
CALCULATE ( [Inadimplência %], dim_segmento[grupo_comparacao] = "Banco" )

Diferença Coop x Bancos (p.p.) =
( [Inadimplência Cooperativas %] - [Inadimplência Bancos %] ) * 100

Participação Cooperativas % =
DIVIDE (
    CALCULATE ( [Carteira Ativa], dim_segmento[grupo_comparacao] = "Cooperativa" ),
    CALCULATE ( [Carteira Ativa], REMOVEFILTERS ( dim_segmento ) )
)

-- sk_tempo é AAAAMM, então "menos 100" é o mesmo mês do ano anterior.
-- (Funções de inteligência de tempo como DATEADD exigem uma tabela de datas
-- diária; aqui só existe uma data por mês.)
Inadimplência 12 meses antes % =
VAR MesAtual = MAX ( dim_tempo[sk_tempo] )
RETURN
    CALCULATE (
        [Inadimplência %],
        REMOVEFILTERS ( dim_tempo ),
        dim_tempo[sk_tempo] = MesAtual - 100
    )

Variação 12 meses (p.p.) =
IF (
    NOT ISBLANK ( [Inadimplência 12 meses antes %] ),
    ( [Inadimplência %] - [Inadimplência 12 meses antes %] ) * 100
)

Variação 12 meses Cooperativas (p.p.) =
CALCULATE ( [Variação 12 meses (p.p.)], dim_segmento[grupo_comparacao] = "Cooperativa" )

-- Efeito mix: taxa das cooperativas em cada modalidade, ponderada pelo peso
-- que a modalidade tem na carteira dos bancos (mesma lógica da consulta 14).
Cooperativas com mix dos bancos % =
VAR Tabela =
    FILTER (
        ADDCOLUMNS (
            VALUES ( carteira_resumo[modalidade] ),
            "@TaxaCoop", [Inadimplência Cooperativas %],
            "@PesoBanco",
                CALCULATE ( [Carteira Ativa], dim_segmento[grupo_comparacao] = "Banco" )
        ),
        NOT ISBLANK ( [@TaxaCoop] ) && [@PesoBanco] > 0
    )
RETURN
    DIVIDE ( SUMX ( Tabela, [@TaxaCoop] * [@PesoBanco] ), SUMX ( Tabela, [@PesoBanco] ) )

-- Bancos só nas modalidades em que as cooperativas também emprestam: é a base
-- justa para comparar com a medida acima (consulta 14 faz o mesmo filtro).
Bancos nas mesmas modalidades % =
VAR Tabela =
    FILTER (
        ADDCOLUMNS (
            VALUES ( carteira_resumo[modalidade] ),
            "@InadBanco",
                CALCULATE ( [Carteira Inadimplente], dim_segmento[grupo_comparacao] = "Banco" ),
            "@AtivaBanco",
                CALCULATE ( [Carteira Ativa], dim_segmento[grupo_comparacao] = "Banco" ),
            "@AtivaCoop",
                CALCULATE ( [Carteira Ativa], dim_segmento[grupo_comparacao] = "Cooperativa" )
        ),
        [@AtivaBanco] > 0 && [@AtivaCoop] > 0
    )
RETURN
    DIVIDE ( SUMX ( Tabela, [@InadBanco] ), SUMX ( Tabela, [@AtivaBanco] ) )

-- Peso de cada modalidade na carteira do grupo (para o gráfico 100% empilhado
-- mostrar rótulos em %, já que com Carteira Ativa ele mostra valores em R$).
Peso na carteira % =
DIVIDE (
    [Carteira Ativa],
    CALCULATE ( [Carteira Ativa], ALLSELECTED ( carteira_resumo[modalidade] ) )
)
```

Formate as medidas `%` como **Porcentagem, 2 casas decimais**, e as de p.p. como **Número decimal, 2 casas**.

## 4. Páginas

Sempre deixe filtros fixos no topo de cada página: **Mês** (`dim_tempo[ano_mes]`, seleção única, padrão no último mês), **Tipo de cliente** (`carteira_resumo[tipo_cliente]`) e **Modalidade**.

**Página 1 · Visão geral** (é o print principal do README)

- 4 cartões: Inadimplência Cooperativas %, Inadimplência Bancos %, Diferença (p.p.), Participação Cooperativas %.
- Gráfico de linhas: eixo `dim_tempo[ano_mes]`, valores Inadimplência Cooperativas % e Inadimplência Bancos %. Este visual ignora o filtro de mês (Formatar → Editar interações → Nenhum).
- Título da página: a frase do achado principal, não "Visão geral".

**Página 2 · Estados**

- Barras horizontais: `dim_uf[uf]` × Diferença Coop x Bancos (p.p.), ordenado do maior para o menor. Formatação condicional: vermelho acima de 0, azul abaixo.
- Tabela: UF, região, Participação Cooperativas %, Inadimplência Cooperativas %, Variação 12 meses Cooperativas (p.p.).
- Segmentação por `dim_uf[regiao]`.

**Página 3 · Produtos e efeito mix**

- Barras agrupadas: `carteira_resumo[modalidade]` × Inadimplência Cooperativas % e Inadimplência Bancos %.
- Barras 100% empilhadas: peso de cada modalidade na carteira de cooperativas e de bancos (eixo `dim_segmento[grupo_comparacao]`, filtrado em Cooperativa e Banco; legenda modalidade; valor Peso na carteira %, com rótulos de dados ligados).
- 3 cartões: Inadimplência Cooperativas %, Cooperativas com mix dos bancos % e Bancos nas mesmas modalidades % (em out/2026: 5,55%, 4,60% e 4,98%, os números da consulta 14).
- Uma caixa de texto de 2 linhas explicando o efeito mix.

## 5. Entregar

1. Confira os números do painel contra as consultas `01`, `02` e `14` de `sql/analises/` (último mês). Precisam bater.
2. Salve como `dashboard/painel_inadimplencia.pbix`.
3. Arquivo → Exportar → **PDF** → `dashboard/painel_inadimplencia.pdf`.
4. Prints de cada página (Win + Shift + S) em `docs/img/painel-principal.png`, `docs/img/painel-estados.png`, `docs/img/painel-produtos.png`.
5. Confira o tamanho do `.pbix` antes do commit: o GitHub avisa acima de 50 MB e bloqueia acima de 100 MB.
