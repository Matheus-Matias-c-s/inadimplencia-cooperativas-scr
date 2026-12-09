# Qualidade dos dados

Problemas encontrados nos arquivos do SCR.data e como o projeto trata cada um.
Os testes em `tests/test_qualidade_dados.py` rodam a cada carga e no CI.

## 1. Carteira ativa diferente de "a vencer + vencida" (dez/2024)

- **O que é:** pela metodologia do BCB, `carteira_ativa = carteira_a_vencer + carteira_vencida`.
  No arquivo `scrdata_202412.csv` uma linha não fecha: a soma dá R$ 341.505,08 e a carteira
  ativa publicada é R$ 338.416,55 (diferença de R$ 3.088,53).
- **Tamanho:** 1 linha em cerca de 7,5 milhões conferidas (2024 e 2025). Irrelevante para os indicadores.
- **Como descobri:** a primeira versão do modelo tinha essa regra como `CHECK` na tabela fato,
  e a carga de dez/2024 foi recusada.
- **Decisão:** carregar o valor como publicado pelo BCB, sem "corrigir" dado oficial, e trocar a
  `CHECK` por um teste com limite de tolerância (até 5 linhas e diferença abaixo de 0,0001% da
  carteira). Se o BCB publicar mais inconsistências, o teste falha e o caso é investigado.

## 2. `numero_de_operacoes = -1`

- **O que é:** cerca de 26% das linhas trazem -1 no número de operações. A metodologia não explica
  o valor.
- **Decisão:** gravar como `NULL` ("não divulgado") e não usar esse campo em nenhuma conclusão.
