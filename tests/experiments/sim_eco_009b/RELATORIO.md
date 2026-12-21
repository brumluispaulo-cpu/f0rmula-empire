# FEM-CDX · SIM-ECO-009B · diagnóstico do braço C

**Corrigir primeiro a integração de A2–A4 com a reposição preventiva. Preservar a verificação de caixa antes do despacho.** Entre os cinco testes isolados, só A2–A4 reproduziu ao mesmo tempo uma grande perda de presença, mais interrupções e mais insolvências nas oito sementes. Não há evidência nesta matriz para relaxar o teto de crédito ou reduzir A1 para 50%.

Base 77f8d6d do #120. Oito sementes idênticas por braço, 42 equipes e 100 temporadas. Os 16 mundos de A e C foram reexecutados com observação adicional e reproduziram byte a byte os arquivos da 009. Os outros 40 mundos são intervenções isoladas a partir de A. [Método e reprodução](README.md).

## Comparação

Cada braço tem 6.451.200 sessões de vaga previstas. As colunas de perdas contam sessões. Uma vaga barrada antes do TL1 perde quatro. Uma interrupção posterior perde de uma a três. A última coluna conta equipes-ano insolventes em 33.600.

| Braço | Presença por vaga | Caixa no corte | Só caixa na compra | Sessões perdidas após início | Por mil vagas iniciadas | Insolvências |
|---|---:|---:|---:|---:|---:|---:|
| A · controle | 90,58% | — | 125.508 | 274.647 | 179,6 | 913 |
| A1 50% | 90,78% | — | 130.384 | 250.899 | 164,3 | 998 |
| A1 100% | 90,80% | — | 130.624 | 249.105 | 163,2 | 1.004 |
| §6 isolada | 90,57% | 178.108 | 0 | 274.301 | 179,4 | 890 |
| A2–A4 | 81,10% | — | 303.124 | 607.602 | 416,2 | 2.117 |
| A7 | 90,78% | — | 124.892 | 275.041 | 179,4 | 923 |
| C completo | 79,77% | 476.848 | 0 | 566.639 | 396,7 | 2.468 |

O travessão indica que o braço tenta comprar pneus depois do transporte. Recusas simultâneas por caixa e teto ficam separadas em [resumo](tabelas/resumo.csv), inclusive 92 sessões em A. As medidas comparáveis entre regimes são a presença total e as perdas após início, com exposição declarada.

**Pareamento.** Em A2–A4, cada semente perdeu de 19.944 a 24.956 sessões adicionais por caixa na compra frente a A e de 38.365 a 43.661 por interrupção. Houve de 102 a 176 insolvências adicionais por semente. A §6 sozinha teve variação de −389 a +766 sessões por interrupção. A1 nas duas frações reduziu as interrupções em todas as sementes. A7 ficou entre −660 e +701. [Diferenças por semente](tabelas/diferencas_A.csv).

## As 476.848 sessões por caixa

São **119.212 vagas de GP**. A política verifica dívida, aptidão e margem de teto antes de contar o dinheiro disponível para pneus. Inspecionei a folga do principal antes da tentativa e o crédito efetivamente obtido. A dívida e os salários têm prioridade sobre a compra.

| Condição observada em C | Sessões | Vagas de GP |
|---|---:|---:|
| Principal no limite de 30% da garantia ou acima dele | 473.728 | 118.432 |
| Havia limite, mas nenhuma parcela de 12, 24 ou 36 meses coube | 2.096 | 524 |
| Entrou crédito e mesmo assim faltou caixa após as prioridades | 1.024 | 256 |
| Total | 476.848 | 119.212 |

Em 457.824 dessas sessões o saldo no corte era zero. Em 5.744 a equipe conseguiu enviar o outro carro. São recortes sobrepostos da mesma população. A falta de limite em 99,35% dos casos identifica a barreira imediata. Não demonstra que elevar a linha de crédito seja sustentável.

A §6 altera quando o impedimento aparece. Sozinha registrou 178.108 perdas por caixa, mas só 348 vagas iniciadas a menos que A e 1.046 sessões totais a menos. Eliminou a viagem inútil em parte dos casos. C teve 298.740 perdas por caixa a mais que a §6 isolada. **Essa diferença é do conjunto dos outros mecanismos e suas interações.** A matriz não permite repartir aditivamente o total entre eles.

## As 566.639 sessões após início

Foram **252.168 interrupções**. Após TL1 perderam-se 339.465 sessões, após TL2 outras 176.322 e após a classificação mais 50.852. O observador registra o último treino ou classificação alcançado, a quebra sorteada e as peças ainda faltantes depois da troca e do socorro.

- A condição se esgotou sem quebra sorteada em 476.742 sessões. Houve quebra sorteada na última sessão disputada em 89.897. O desgaste explica 279.364 das 291.992 perdas adicionais frente a A, ou 95,68%.
- Por motivo registrado de socorro, houve 296.084 perdas só com compra vedada, 227.392 só por recursos, 40.738 com ambos, 1.209 por limite de emergência, 107 por limite e vedação e 1.109 com carro ainda incompleto após uma compra. Recursos incluem caixa, margem e proteções. Essa classificação é outra leitura do mesmo total.
- As faltas de peça única mais frequentes foram motor (60.057), chassi (54.527), freios (41.578) e asa dianteira (38.916). Uma peça vedada exige antecipação da reposição. [Detalhe por peça e motivo](tabelas/sessao.csv).

## Mecanismo e correção proposta

Em A, F (A2–A4) e C, respectivamente, as aquisições preventivas registradas foram 2.355.495, 1.494.721 e 1.430.063. As aquisições obrigatórias passaram de 423.114 para 662.215 em F e 620.686 em C. A cobertura com pelo menos duas unidades subiu de 26,87% em A para 30,82% em F e 31,55% em C. Há mais estoque médio e menos prevenção dirigida. A métrica de estoque não distingue a peça necessária, sua vida útil e a carga que foi ao circuito.

O código ajuda a localizar a discrepância. Em [policy.py](../sim_eco_009/policy.py), a curva de até 90 dias substitui a previsão de compromisso usada para crédito e orçamento. A curva traz frete em D+30 e deixa de fora o custo futuro de reposição por quilometragem presente na previsão legada. As faixas Risco e Crítica suspendem compras opcionais. Essas faixas ocorreram em 35,66% das avaliações de F e 36,93% de C. Já a compra preventiva e o socorro no motor do #111 usam o mínimo de execução com proteções até o fim do ano. O controle de caixa para gastar e o de caixa para repor estão em horizontes diferentes. Em C, o crédito para vencidos representa 1,49% das entradas contra 0,51% em A. O experimento identifica o efeito conjunto de A2–A4, sem identificar uma contribuição individual de A2, A3 ou A4.

1. **Manter §6, D32, a reserva integral líquida e o limite de crédito.** Para contenção, testar A com A1 integral e §6 mantendo a política de compromisso de A enquanto se revisa o financeiro. Essa combinação ainda não foi testada. A1 integral isolada melhorou presença, mas teve 91 insolvências a mais que A.
2. **Separar liquidez de curto prazo e orçamento da temporada.** Usar A2 para o risco diário. Manter no plano anual o custo de reposição por desgaste e os compromissos além dos 90 dias. Conciliar por obrigação para descontar pneus e frete só uma vez. Distinguir recursos próprios de crédito aprovado e reservar capacidade antes do corte.
3. **Proteger a reposição essencial antes do congelamento de adiáveis.** Na revisão mensal identificar por carro as peças que não chegarão ao próximo GP, com prioridade às de compra emergencial vedada. Conferir produção, prazo, montagem e manifesto antes de liberar projetos opcionais. Revalidar caixa e teto sem dispensar nenhuma trava.
4. **Validar a correção** repetindo as mesmas sementes com A2, A3 e A4 separados e a combinação corrigida. Comparar perdas por caixa no mesmo estágio, desgaste por mil inícios, disponibilidade da peça no circuito, capacidade de crédito antes da viagem e insolvência por mundo. Não promover a mudança com base apenas na queda das interrupções.

[Dados por mundo](tabelas/mundos.csv) · [Corte](tabelas/corte.csv) · [Compras](tabelas/compra.csv) · [Mecanismos](tabelas/mecanismos_resumo.csv) · [Manifesto](tabelas/SHA256SUMS). Foram conferidos os 1.024 hashes, a conciliação de caixa, frete e crédito, os máximos de presença por equipe e as duas contagens de C. Os arquivos brutos ficam fora do Git. Não houve alteração da lógica de produção.
