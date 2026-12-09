# Inadimplência no crédito: cooperativas x bancos

> Em construção. O título definitivo será o principal achado, com número, quando a análise terminar.

<!-- ![Painel principal](docs/img/painel-principal.png) -->

## O problema
A diretoria de crédito de uma cooperativa precisa saber em quais estados, modalidades e perfis de tomador a inadimplência da carteira está subindo, e se as cooperativas estão melhor ou pior que os bancos. Essa resposta orienta onde apertar a concessão, onde reforçar a cobrança e onde a cooperativa tem espaço para crescer com segurança.

## Principais resultados
- _(a preencher com números reais)_

## Recomendação
_(a preencher)_

## Como foi feito
- **Fonte:** [SCR.data](https://dadosabertos.bcb.gov.br/dataset/scr_data), Banco Central do Brasil, dados públicos e agregados.
- **Indicador:** inadimplência = carteira com parcela vencida há mais de 90 dias ÷ carteira ativa (definição do BCB).
- **Modelo:** data warehouse em PostgreSQL, modelo estrela (detalhes em [docs/modelo-de-dados.md](docs/modelo-de-dados.md)).
- **Decisões técnicas:** _(a preencher)_

## Stack
PostgreSQL 18 · Python · SQL · Power BI · Docker · GitHub Actions

## Como reproduzir
_(a preencher: no máximo 5 comandos)_

## Estrutura do repositório
```
data/        raw/ (fora do Git) e sample/ (amostra pequena)
docs/        modelo de dados, dicionário e imagens
sql/         ddl/ (tabelas), transform/ (cargas), analises/ (perguntas de negócio)
src/         ingestão e carga em Python
tests/       testes de qualidade de dados
dashboard/   painel Power BI (.pbix + PDF)
```

## Limitações e próximos passos
- Os dados do SCR.data são agregados: não permitem análise por cooperado ou por cooperativa individual.

## Autor
Matheus Matias · [LinkedIn](link) · e-mail
