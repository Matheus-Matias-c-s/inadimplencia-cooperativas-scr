# Modelo de dados

Data warehouse em PostgreSQL com **modelo estrela**: uma tabela fato com os valores da carteira de crédito e quatro dimensões que respondem "quando, onde, quem empresta e para quem/qual produto".

## Camadas

| Schema | Papel |
| --- | --- |
| `staging` | Cópia fiel dos CSVs do SCR.data, tudo como texto. Recebe a carga bruta. |
| `dw` | Modelo estrela tipado e com chaves. É o que o Power BI e as análises consultam. |

## Diagrama

```mermaid
erDiagram
    dim_tempo ||--o{ fato_carteira_mensal : sk_tempo
    dim_uf ||--o{ fato_carteira_mensal : sk_uf
    dim_segmento ||--o{ fato_carteira_mensal : sk_segmento
    dim_perfil_tomador ||--o{ fato_carteira_mensal : sk_perfil
    dim_produto ||--o{ fato_carteira_mensal : sk_produto

    fato_carteira_mensal {
        int sk_tempo PK
        smallint sk_uf PK
        smallint sk_segmento PK
        smallint sk_perfil PK
        smallint sk_produto PK
        int numero_operacoes
        numeric carteira_ativa
        numeric carteira_inadimplencia
        numeric vencido_acima_90_dias
        numeric ativo_problematico
    }
    dim_tempo {
        int sk_tempo PK "AAAAMM"
        date data_base
        smallint ano
        smallint mes
        smallint trimestre
    }
    dim_uf {
        smallint sk_uf PK
        char uf
        varchar nome_uf
        varchar regiao
    }
    dim_segmento {
        smallint sk_segmento PK
        varchar segmento
        varchar grupo_comparacao "Cooperativa / Banco / Demais"
    }
    dim_perfil_tomador {
        smallint sk_perfil PK
        char tipo_cliente "PF / PJ"
        varchar cnae_ocupacao
        varchar porte
    }
    dim_produto {
        smallint sk_produto PK
        varchar modalidade
        varchar submodalidade
        varchar origem
        varchar indexador
    }
```

## Grão da fato

Uma linha = saldo da carteira em uma **data-base** (fim de mês), para uma **UF** × **segmento de instituição** × **perfil de tomador** × **produto de crédito**. Em dez/2025 são cerca de 310 mil linhas por mês, sem duplicidade nessa combinação (verificado no CSV).

## Decisões

- **Chaves substitutas inteiras** (`sk_*`): a fato guarda números pequenos em vez de repetir textos longos (a submodalidade chega a 111 caracteres) em milhões de linhas.
- **Perfil do tomador numa dimensão só**: tipo de cliente, ocupação/CNAE e porte andam juntos (o porte de PF é faixa de renda; o de PJ é Micro a Grande). São cerca de 180 combinações.
- **`grupo_comparacao`** na dimensão segmento resume a pergunta do projeto: Cooperativa × Banco × Demais (financeiras, fintechs, fomento etc.).
- **`NUMERIC(18,2)`** para dinheiro, nunca ponto flutuante.
- **`numero_de_operacoes = -1`**: aparece em cerca de 26% das linhas e não é explicado na metodologia do BCB. Entra como `NULL` ("não divulgado") e não é usado em nenhuma conclusão.
- **Sem índices extras nem particionamento ainda**: a etapa de otimização mede uma consulta lenta antes e depois de criá-los.

## Indicador principal

**Inadimplência** = `carteira_inadimplencia / carteira_ativa`, em que `carteira_inadimplencia` soma as operações (a vencer e vencidas) com alguma parcela atrasada há mais de 90 dias. Definição da [metodologia do SCR.data](https://www.bcb.gov.br/pda/desig/metodologia_versao2.pdf), item 2.c.
