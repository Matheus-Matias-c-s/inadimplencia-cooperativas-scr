# Cooperativas de crédito perderam a vantagem de inadimplência sobre os bancos, mas ainda atrasam menos nos principais produtos

![CI](https://github.com/Matheus-Matias-c-s/inadimplencia-cooperativas-scr/actions/workflows/ci.yml/badge.svg)

![Painel principal](docs/img/painel-principal.png)

## O problema
A diretoria de crédito de uma cooperativa precisa saber se a carteira está se deteriorando mais rápido que a do mercado, em quais estados e produtos, e se a diferença para os bancos é de qualidade de crédito ou só de composição da carteira. A resposta orienta onde apertar a concessão, onde reforçar a cobrança e como explicar o número ao conselho.

## Principais resultados
Dados do Banco Central (SCR.data), de jan/2023 a out/2026, 14,3 milhões de registros.

- **A vantagem virou desvantagem.** Em jan/2023 a inadimplência das cooperativas era de 2,11%, 1 ponto percentual abaixo dos bancos (3,11%). As curvas se cruzaram em jun/2024 e, em out/2026, as cooperativas estão em **5,55%** contra **4,87%** dos bancos.
- **Mas, nos principais produtos, as cooperativas ainda atrasam menos.** Em out/2026: empréstimos 7,59% contra 8,30% dos bancos; crédito rural 1,66% contra 8,51%; financiamentos 4,10% contra 4,67%. A diferença total vem do **mix**: empréstimos são 55% da carteira das cooperativas, e os bancos têm muito financiamento imobiliário, de baixo atraso. Aplicando as taxas das cooperativas ao mix de produtos dos bancos, a inadimplência delas seria **4,60%**, abaixo dos 4,98% dos bancos nas mesmas modalidades.
- **A vantagem está encolhendo rápido.** Mesmo ajustada pelo mix, a inadimplência das cooperativas dobrou (2,24% → 4,60%), enquanto a dos bancos, nas mesmas modalidades, subiu de 3,39% para 4,98%. No empréstimo, o principal produto, foi de 3,02% para 7,59%. Na pessoa jurídica as cooperativas já estão pior que os bancos: 5,64% contra 3,27%.

## Recomendação
Para uma cooperativa, o número que vai ao conselho não deve ser só "estamos acima dos bancos": a comparação justa é produto a produto, e nos principais (empréstimos, financiamentos e crédito rural) a cooperativa ainda é melhor. O alerta real é a velocidade da piora em **empréstimos** e no **crédito a empresas**, onde a vantagem já acabou. Eu priorizaria revisar a política de concessão de empréstimo PJ e acompanhar mensalmente a inadimplência ajustada por mix, por estado. No último ano, a inadimplência das cooperativas mais subiu no Maranhão (+4,6 p.p.), no Acre (+3,0 p.p.) e em Alagoas (+2,1 p.p.).

## Como foi feito
- **Fonte:** [SCR.data](https://dadosabertos.bcb.gov.br/dataset/scr_data), Banco Central do Brasil, versão 2, dados públicos e agregados (sem cliente individual).
- **Indicador:** inadimplência = carteira com parcela atrasada há mais de 90 dias ÷ carteira ativa (definição do BCB). Cooperativas e bancos são separados pelo campo `segmento`.
- **Modelo:** data warehouse em PostgreSQL, modelo estrela com fato mensal da carteira e dimensões de tempo, UF, segmento, perfil do tomador e produto ([docs/modelo-de-dados.md](docs/modelo-de-dados.md)).
- **Carga automatizada e incremental** em Python: baixa os arquivos do BCB, carrega com `COPY`, transforma em SQL, confere que nenhuma linha se perdeu e registra cada mês. Rodar de novo só carrega o que é novo.
- **Otimização:** a consulta de série histórica do painel caiu de **2,3 s para 34 ms (69×)** com uma tabela agregada. Um índice de cobertura não ajudou, porque a consulta lê 75% da tabela, e isso está documentado com os planos de execução ([sql/analises/otimizacao](sql/analises/otimizacao/)).
- **Qualidade de dados:** 12 testes automáticos rodam no CI a cada push. Eles encontraram uma linha inconsistente publicada pelo próprio BCB, em dez/2024; a decisão tomada está em [docs/qualidade-dos-dados.md](docs/qualidade-dos-dados.md).
- **Painel Power BI** com 3 páginas (visão geral, estados e produtos com o efeito mix), ligado à tabela agregada. Há um [PDF](dashboard/painel_inadimplencia.pdf) para ver sem instalar nada e um [guia de construção](dashboard/README.md).
- **14 consultas de negócio** comentadas, uma pergunta por arquivo ([sql/analises](sql/analises/)), com CTEs e funções de janela (`LAG`, médias móveis, `NTILE`, Pareto).

## Stack
PostgreSQL 18 · SQL · Python (psycopg, pytest) · Power BI · Docker · GitHub Actions · sqlfluff

## Como reproduzir
Requisitos: Docker e Python 3.10+.
```bash
git clone https://github.com/Matheus-Matias-c-s/inadimplencia-cooperativas-scr.git && cd inadimplencia-cooperativas-scr
cp .env.example .env            # Windows: copy .env.example .env  (troque a senha)
docker compose up -d
python -m venv .venv && .venv/bin/pip install -r requirements.txt   # Windows: .venv\Scripts\...
.venv/bin/python -m src.criar_banco && .venv/bin/python -m src.ingestao --inicio 2023 --fim 2026
```
A carga completa baixa cerca de 700 MB e leva de 10 a 20 minutos. Para um teste rápido, use `--amostra`, que carrega 2 meses de um estado (`data/sample/`). Depois rode `python -m pytest tests`.

## Estrutura do repositório
```
data/        raw/ (fora do Git) e sample/ (amostra para teste e CI)
docs/        modelo de dados, qualidade dos dados e imagens
sql/ddl/     criação de schemas, tabelas e tabela agregada
sql/transform/  staging → dimensões e fato
sql/analises/   14 consultas de negócio e otimizacao/
src/         ingestão, criação do banco e medição da otimização
tests/       testes de qualidade de dados
dashboard/   painel Power BI (.pbix, PDF e guia de construção)
```

## Limitações e próximos passos
- Os dados são agregados: não permitem análise por cooperado nem por cooperativa individual, e "cooperativas" reúne Sicredi, Sicoob, Unicred, Cresol e as independentes num grupo só.
- Em jan/2025 entrou em vigor a Resolução CMN 4.966, que mudou regras contábeis de crédito, e a inadimplência das cooperativas dá um salto justamente nesse início de 2025. Parte da piora pode ser efeito da mudança de regra, e não de risco; não consegui separar uma coisa da outra com estes dados.
- Próximos passos: decompor a variação mês a mês em efeito taxa e efeito mix; trazer a taxa Selic e o desemprego (APIs do BCB e do IBGE) para relacionar a piora com o ciclo econômico.

## Autor
Matheus Matias · [LinkedIn](https://www.linkedin.com/in/matheus-matias-40935a274/) · [matheus.matias8424@gmail.com](mailto:matheus.matias8424@gmail.com)
