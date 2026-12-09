# Consultas de negócio

Uma pergunta da diretoria de crédito por arquivo. Todas usam a definição do BCB:
**inadimplência = carteira com parcela atrasada há mais de 90 dias ÷ carteira ativa**.

| Arquivo | Pergunta |
| --- | --- |
| `01_serie_cooperativas_vs_bancos.sql` | Como a inadimplência das cooperativas evolui mês a mês contra a dos bancos? |
| `02_uf_ultimo_mes.sql` | Em quais estados as cooperativas estão pior (ou melhor) que os bancos? |
| `03_modalidade.sql` | Em quais produtos de crédito está a diferença? |
| `04_pf_pj.sql` | O risco está na pessoa física ou na jurídica? |
| `05_faixa_renda_pf.sql` | Quais faixas de renda concentram o atraso na pessoa física? |
| `06_ocupacao_pf.sql` | Quais ocupações (aposentado, autônomo, MEI...) atrasam mais nas cooperativas? |
| `07_setor_pj.sql` | Quais setores econômicos atrasam mais nas cooperativas? |
| `08_participacao_mercado_uf.sql` | Onde as cooperativas têm mais peso no crédito? |
| `09_variacao_12_meses_uf.sql` | Onde a inadimplência das cooperativas mais subiu em 12 meses? |
| `10_crescimento_vs_risco.sql` | Os estados onde a carteira cooperativa mais cresce são os que mais pioram? |
| `11_credito_rural.sql` | Como está o crédito rural, carro-chefe de muitas cooperativas? |
| `12_media_movel_e_tendencia.sql` | A tendência recente é de alta ou de queda (média móvel de 3 meses)? |
| `13_contribuicao_para_inadimplencia.sql` | Quais modalidades explicam a maior parte do saldo inadimplente das cooperativas? |
| `14_efeito_mix_de_produtos.sql` | A diferença para os bancos é qualidade de crédito ou mix de produtos? |

A pasta `otimizacao/` tem a consulta lenta, a versão otimizada e os planos de execução.
