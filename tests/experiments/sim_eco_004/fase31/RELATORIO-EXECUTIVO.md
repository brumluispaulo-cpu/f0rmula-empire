# Fórmula Empire · Auditoria causal da IND30

**AUD-IND30-001 · Continuação 31 · Decisão em aberto**

A hierarquia resolveu a ausência sistemática de assoalho na estreia da Bronze. Ao longo de 100 temporadas, porém, a divisão disputou **18,77 dos 24 GPs anuais**. A diferença tem três explicações observáveis em pontos distintos do processo. A reserva bloqueia projetos, a produção preventiva exige material já em estoque e o regulamento reduz o desempenho a cada cinco anos. As amostras não permitem somar esses efeitos ou atribuir a cada um um número de corridas recuperáveis.

## O que os dados permitem decidir

| Evidência | Consequência para a leitura da rodada |
|---|---|
| 26 equipes com caixa para pagar o assoalho não iniciaram nenhum projeto até o GP1. Todas registraram reserva mínima. | O bloqueio financeiro antecede a falta física. D37 ainda trata desenvolvimento como opcional. Não se demonstrou que pagar seria sustentável. |
| A fabricação ocupou 7,16% dos postos-dia. Em pelo menos 96,17% dos dias-equipe não havia material ao final do dia. | A reserva preventiva depende de insumo em mãos. As ordens obrigatórias podem comprar material avulso. A utilização média não mede a capacidade livre na data de uma recusa. |
| 300.504 conclusões repetiram tipo na mesma equipe e ano. Pelo menos 11.196 versões intermediárias não geraram fabricação. | Contar projetos superestima a tecnologia transferida aos carros. A prioridade de risco abriu 327.187 projetos e a de redução de complexidade não abriu nenhum. |
| A classe baixa respondeu por 92,87% dos insumos. Sem piso apenas na decisão local, seriam 88,79%. | As 26.761 trocas de composição ocorreram na Gold. Na Bronze e Silver, a preferência pelo baixo custo sobrevive à retirada local do piso. |
| 97 das 212 insolvências coincidiram com rebaixamento. Das 209 com ano seguinte, 108 ainda tinham centro necessário ausente ao fim desse ano. | A recuperação esportiva foi menor nesse grupo. Dívida, caixa, divisão e gestão também diferem. A comparação não identifica o efeito isolado da liquidação. |

## Referências nas mesmas duas sementes

| Cenário | Sessões | GPs por equipe-ano | Fabricadas | Projetos | Crises | Insolvências |
|---|---:|---:|---:|---:|---:|---:|
| T3 | 95,31% | 22,69 | 555.383 | 46.874 | 394 | 225 |
| T4 parcial | 78,60% | 18,42 | 254.074 | 75.377 | 167 | 80 |
| EXP-A | 44,90% | 10,68 | 573.709 | 136.008 | 223 | 135 |
| EXP-B | 95,47% | 22,76 | 569.249 | 50.150 | 390 | 207 |
| EXP-AB | 44,78% | 10,66 | 575.189 | 137.943 | 206 | 142 |
| IND30 | 86,19% | 19,13 | 838.523 | 373.116 | 285 | 212 |

Cada linha cobre 530001 e 530002, 8.400 anos-equipe, A0 V2. T4 é o recorte comum dos 40 mundos completos, com D105–D112. Ela não é ancestral da IND30. A elimina compras externas, B amplia transporte. Comparar AB com IND30 estima a diferença do pacote D113–D125 nessas duas trajetórias. O [contraste curto](tabelas/curto.csv) isola a hierarquia somente no primeiro ano. Os perfis e as divisões mudam. Nenhuma linha adicional veio de repetição nesta auditoria.

**Aceite original.** D26-A, M2 e M3 passaram nos dois mundos. M2 é mecânica da proibição. M1 falhou nos dois. D26-B tem falhas em participação Bronze, concentração por perfil e idade, entre outros critérios. D85 Bronze passa de 24 na primeira janela para 21 na última. Ver [semáforo original](../fase30/RELATORIO.md).

## Entrega e limites

- [Auditoria causal e exemplos por equipe](AUDITORIA-CAUSAL.md)
- [Conformidade de cada decisão e linhas de código](CONFORMIDADE-D113-D125.md)
- [Problemas classificados e diagnósticos propostos](PROBLEMAS-PRIORIZADOS.md)
- [Guia de reprodução e tabelas](README.md) · [Integridade](tabelas/integridade.csv) · [Manifesto](SHA256SUMS)

O pacote preservado traz totais anuais, cortes do primeiro GP e contadores por categoria. Eventos individuais da IND30 foram reduzidos antes da auditoria. Abertura reconstruída, limites matemáticos, fatos registrados e hipóteses estão identificados separadamente. Nenhuma regra foi alterada e nenhum mundo foi executado.
