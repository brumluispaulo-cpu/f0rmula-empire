# FEM-CDX — SIM-ECO-004 · Continuação 6

PR #100 · exp/sim-eco-004-cdx · revisão 1.5, §13 · modelo executado `45ccb7af5e2e306463f64e9470974c6e16c90b92`

**A0 passou de 14 para 21 GPs de mediana na Bronze em cada mundo frente a 302114e. A meta de 22 ainda falha.** As ausências por falta de caixa para logística caíram de 52.278 para 7.068. Agora 37.577 das 49.919 ausências são interrupções de treino ou classificação sem reposição a tempo. A revisão conjunta não identifica o efeito causal de cada decisão. Sem ajuste de preços, salários, vidas, risco, F ou outros parâmetros econômicos. A rodada integral permanece bloqueada.

## Comparação D26-B

A unidade é mundo × braço em 100 temporadas e 42 equipes. As sementes abreviadas 1 e 2 são 530001 e 530002. Pequenas conta as seis Bronze iniciais de idade até dois anos com crise até o ano 5. Anos conta temporadas acima de 10% de equipes em crise entre 5 e 100. Promoção é a fração da Bronze inicial que chegou à Gold. HHI, campeãs e perfil líder usam os títulos Gold dos anos 51–100. A3 é estresse. A revisão 302114e só teve A0. Nenhum valor ausente foi imputado.

| Base | Braço | Mundo | GPs | Pequenas | Anos | Promoção | HHI | Campeãs | Líder |
|---|---|---|---|---|---|---|---|---|---|
| 40d95be | A0 | 1 | 14.5 | 4/6 | 80 | 75.00% | 0.1512 | 11 | inovadora 60% |
| 40d95be | A0 | 2 | 14 | 2/6 | 81 | 75.00% | 0.1728 | 10 | inovadora 48% |
| 40d95be | A1 | 1 | 13 | 5/6 | 93 | 25.00% | 0.1816 | 9 | inovadora 64% |
| 40d95be | A1 | 2 | 13 | 3/6 | 93 | 43.75% | 0.1320 | 12 | agressiva 34% |
| 40d95be | A2 | 1 | 14 | 3/6 | 87 | 75.00% | 0.1456 | 11 | inovadora 64% |
| 40d95be | A2 | 2 | 14 | 2/6 | 80 | 81.25% | 0.1568 | 10 | agressiva 56% |
| 40d95be | A3 | 1 | 14 | 4/6 | 73 | 75.00% | 0.1552 | 12 | agressiva 34% |
| 40d95be | A3 | 2 | 14 | 3/6 | 84 | 87.50% | 0.1008 | 14 | agressiva 28% |
| 302114e | A0 | 1 | 14 | 3/6 | 84 | 75.00% | 0.1776 | 9 | formadora 40% |
| 302114e | A0 | 2 | 14 | 3/6 | 78 | 93.75% | 0.1640 | 9 | inovadora 52% |
| 45ccb7a | A0 | 1 | 21 | 0/6 | 16 | 75.00% | 0.1088 | 14 | equilibrada 50% |
| 45ccb7a | A0 | 2 | 21 | 0/6 | 11 | 81.25% | 0.0896 | 15 | comercial 28% |
| 45ccb7a | A1 | 1 | 20 | 1/6 | 21 | 6.25% | 0.0936 | 14 | equilibrada 34% |
| 45ccb7a | A1 | 2 | 20 | 0/6 | 26 | 18.75% | 0.1136 | 14 | conservadora 32% |
| 45ccb7a | A2 | 1 | 21 | 0/6 | 16 | 87.50% | 0.0712 | 17 | equilibrada 24% |
| 45ccb7a | A2 | 2 | 21 | 0/6 | 25 | 81.25% | 0.1256 | 16 | agressiva 40% |
| 45ccb7a | A3 | 1 | 20 | 0/6 | 18 | 81.25% | 0.0920 | 17 | conservadora 24% |
| 45ccb7a | A3 | 2 | 21 | 0/6 | 11 | 81.25% | 0.1104 | 15 | comercial 32% |


[Indicadores completos](fase6/saude.csv) · [Aprovação de cada meta, inclusive mercado e idade](fase6/metas.csv) · [Perfil de cada divisão, exposição e títulos](fase6/comparacao_perfis.csv). As tabelas de cada revisão trazem também todos os perfis vencedores por janela. A participação do perfil líder é calculada entre títulos, não entre equipes.

**Leitura do resultado.** Nos oito cenários passaram insolvência precoce, crise das pequenas até o ano 5, HHI, número de campeãs e mercado nos três cortes. Nos oito falharam frequência anual de crises, participação Bronze, faixa de promoção e redução da vantagem por idade na Silver. A1 ficou abaixo da faixa de promoção, os outros acima. Só A0/530001 ultrapassou 40% dos títulos por perfil. A2/530002 ficou exatamente no limite. A associação por idade em Bronze e Gold variou por mundo.

Em A0, os anos de crise acima da meta caíram de 80 e 81 em 40d95be e 84 e 78 em 302114e para 16 e 11. A inovadora passou de 30 e 24 títulos em 40d95be e 11 e 26 em 302114e para 5 e 3. A concentração mudou de perfil. O ganho na participação não significa aprovação da economia.

## Ausências Bronze

GP de equipe exige uma largada. A ausência conta carro × GP. Em cada linha, total = 48 × equipes-temporada menos largadas. A divisão é a da temporada corrente. Para 40d95be e 302114e só há classificação histórica detalhada de A0. Para os demais braços de 40d95be só o total é recuperável. O detalhamento está em [ausencias.csv](fase6/ausencias.csv). Outras inclui teto, falta de piloto e demais motivos residuais.

| Base | Braço | Mundo | Total | Caixa logística | Caixa peças | Caixa pneus | Sessão | Outras |
|---|---|---|---|---|---|---|---|---|
| 40d95be | A0 | 1 | 29330 | 25460 | 1813 | 446 | 1120 | 491 |
| 40d95be | A0 | 2 | 29036 | 25562 | 1440 | 494 | 1067 | 473 |
| 40d95be | A1 | 1 | 33206 | — | — | — | — | — |
| 40d95be | A1 | 2 | 33472 | — | — | — | — | — |
| 40d95be | A2 | 1 | 29893 | — | — | — | — | — |
| 40d95be | A2 | 2 | 29587 | — | — | — | — | — |
| 40d95be | A3 | 1 | 29465 | — | — | — | — | — |
| 40d95be | A3 | 2 | 29189 | — | — | — | — | — |
| 302114e | A0 | 1 | 29109 | 25797 | 1203 | 457 | 1089 | 563 |
| 302114e | A0 | 2 | 29566 | 26481 | 1048 | 428 | 1037 | 572 |
| 45ccb7a | A0 | 1 | 24746 | 3569 | 957 | 87 | 18803 | 1330 |
| 45ccb7a | A0 | 2 | 25173 | 3499 | 1266 | 83 | 18774 | 1551 |
| 45ccb7a | A1 | 1 | 26013 | 4091 | 1639 | 126 | 19724 | 433 |
| 45ccb7a | A1 | 2 | 26454 | 3936 | 1489 | 119 | 20460 | 450 |
| 45ccb7a | A2 | 1 | 24973 | 3603 | 1424 | 96 | 18210 | 1640 |
| 45ccb7a | A2 | 2 | 25374 | 4325 | 1278 | 91 | 17974 | 1706 |
| 45ccb7a | A3 | 1 | 26199 | 4078 | 1386 | 92 | 19180 | 1463 |
| 45ccb7a | A3 | 2 | 26122 | 4077 | 1202 | 111 | 19543 | 1189 |


Nas falhas de sessão do novo A0, freios aparecem 9.373 vezes, escape 6.469 e asa dianteira 5.972. Um evento pode ter várias peças zeradas. O simulador interrompe a sessão tanto por desgaste completo quanto por falha aleatória, sem trocar no mesmo fim de semana. A classificação não separa os dois gatilhos. Por 14 mil km na Bronze os reparos caíram de 38,83 em 302114e para 21,80 e 21,83. As trocas caíram de 72,21 para 68,19 e 68,15. A exposição a peças gastas é compatível com a nova proteção de caixa das preventivas. Seria preciso um experimento isolado para atribuir o aumento exclusivamente a esse mecanismo.

## Mudanças e decisões da auditoria

Fonte `docs/coord-eco-003-decisoes@640754492050a65fd0c78b4ab8c79cee0333ca10`. [Quatro hashes conferidos](fase6/fontes.sha256). Parecer [7649652085](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/100#issuecomment-7649652085). Todos os valores monetários internos são centavos.

- **D34.** A primeira parcela da multa vence no fechamento. A seguinte vence um mês depois, no início de fevereiro pela convenção de dias do modelo, e a última no início de junho com o resíduo. O saldo vencido segue a ordem D27. As parcelas por vencer permanecem nominais e entram na reserva.
- **D35.** A entrada por crise guarda o perfil imediatamente anterior. Duas temporadas calmas habilitam tentativa de retorno a cada encerramento com sorteio abaixo de 0,30. Nova crise zera a sequência. Uma conservadora de origem não ganha retorno fictício. A função anterior permanece intacta.
- **D36 e D30.** Por centro, níveis 1–3, 4–6, 7–9 e 10 admitem 1, 3, 4 e 5 projetos, respectivamente, até cinco engenheiros por projeto sem duplicar pessoas. A política inicia projetos por ganho estimado/custo, no máximo um por componente ativo, sem fila. O prazo usa a tabela até cinco engenheiros. O lote de desenvolvimento usa a quantidade de material de uma unidade, hipótese porque o §13 não especifica quantidade separada. Compra avulsa usa a classe conhecida mais alta viável com estoque médio, sem raro de oferta especial. A média ponderada do lote alimenta Q. A fabricação posterior consome seu próprio lote médio. O custo adicional de um projeto inclui desenvolvimento, material avulso, teste e eventual revisão. Não houve ajuste para compensar esse custo.
- **D36 e D27.** Na projeção mensal, após quitar o vencido, a falta até o comprometido aciona crédito pela diferença, limitada à margem de 30% de investidor e assinaturas garantidas. Para capacidade mensal de pagamento, a aproximação usa investidor, assinaturas, TV e cotas previstas anualizadas divididas por 12, menos folha, manutenção, prestações e a maior multa mensal. Tenta 12, 24 e 36 meses nessa ordem. As cotas projetadas podem não se realizar. Não é previsão diária de fluxo. Mantida a política sem venda voluntária em Alerta, permitida mas não exigida. Refinanciamento compulsório da insolvência continua separado do crédito ordinário.
- **D37 e D28.** `committed_reserve(state, day)` recebe pares de dia e centavos. O simulador projeta até o dia 364, inclui vencidos e necessidades físicas imediatas sem pedido, e calcula desgaste futuro por 990 km por GP para os dois carros, custo próprio com material médio e vida teórica. O orçamento desconta também meses do perfil de folha e manutenção. Ruído positivo não amplia o livre efetivo. Opcionais exigem sobra estritamente positiva. Viagem e montagem obrigatória podem consumir a reserva, respeitado o teto. O jogador simulado usa a IA, como exige a igualdade do experimento. O alerta é observacional. Os arquivos proxy por braço e semente registram contagem e valor nominal de avaliações com caixa suficiente que invadiriam o comprometido. Incluem tentativas repetidas e alternativas recusadas, não são despesas nem cliques humanos. Não há interface ou bloqueio de usuário humano neste experimento.
- **D38.** Venda e refinanciamento no evento de insolvência, avaliação de caixa ao fechar S/G contra a previsão anual inferior do próximo ano com folha vigente e manutenção corrigida. Se viável, força a descida com substituta elegível ou mantém recuperação com restrições e reavalia no fechamento seguinte. Se inviável, marca fim e a IA segue. Bronze mantém fim imediato. Os três resultados foram testados por fronteira. Os marcadores observados estão nos CSVs do proxy.
- **D27 e D23.** Salários e bônus identificam o credor. Somente quem tem saldo salarial em aberto entra no sorteio de saída durante a Restrição, incluindo pilotos. O teste deixa um centavo de um piloto sem pagar. Marketing pago é registrado separadamente. O índice zero representa ausência ou nível 1, ambos neutros no multiplicador de reputação. Não há bônus gratuito.
- **D29 e D32.** Viagem exige ao menos uma combinação de carro apto e piloto. Compra mínima por evento antes da primeira sessão, com sobras mantidas. Uma quebra após o treino não estorna pneus. A política de seis jogos usados nunca exige emergência diante do mínimo comprado. Não se simulou compra extra hipotética.
- **D25 e D23.** A IA pré-contrata o pacote de desenvolvimento, supercomputador e no máximo uma revisão quando há verba, reservando prazo e capacidade. Ao concluir, sorteia o real, estima com margem inicial, refina com teste, reavalia a versão alternativa com novo V e guarda a estimativa observada da escolhida. O teste não melhora o atributo. Mantida a política sem túnel, pista e estudo, portanto sem seu XP. A escolha de testar e revisar não reage ao primeiro resultado observado. O calendário agrega as etapas no fechamento do trabalho.
- **D14 e D16.** Mantida uma janela mensal de propostas com resolução conjunta no turno seguinte e amostra de até quatro livres com reposição e um rival em janeiro. Exclusividade operacional de janeiro para a academia. Teste de concorrência, exclusividade e oferta vencedora. Em [políticas](fase6/politicas.csv), observados soma candidatos distintos por consulta, incluindo rivais, e universo soma tamanhos dos pools livres consultados. São exposições repetidas, não cobertura única de pessoas.
- **D26.** Fluxo físico por ano, componente e carro, iteração canônica de ordens, equipes ordenadas na licitação. Teste de permutação de carros e componentes e comparação de decisões mensais jogador/IA. O pareamento não prova invariância a qualquer reordenação arbitrária do motor. A trajetória muda com as decisões e sorteios posteriores.

### Uso das novas políticas

Pico é o máximo simultâneo por equipe. Paralelo conta equipes-temporada com mais de um projeto simultâneo. As colunas de crédito contam equipes-temporada com ao menos uma contratação preventiva naquele prazo, podendo se sobrepor. Alertas são avaliações do proxy.

| Braço | Mundo | Pico | Paralelo | Concluídos | 12 meses | 24 meses | 36 meses | Alertas |
|---|---|---|---|---|---|---|---|---|
| A0 | 1 | 15 | 1671 | 32740 | 1905 | 153 | 92 | 7818 |
| A0 | 2 | 15 | 1606 | 30967 | 1865 | 148 | 79 | 8677 |
| A1 | 1 | 15 | 1320 | 22428 | 2133 | 151 | 77 | 12912 |
| A1 | 2 | 15 | 1288 | 22891 | 2195 | 164 | 80 | 14396 |
| A2 | 1 | 15 | 1692 | 36135 | 1803 | 160 | 65 | 12351 |
| A2 | 2 | 15 | 1734 | 35060 | 1801 | 135 | 71 | 10088 |
| A3 | 1 | 15 | 1724 | 32662 | 1869 | 157 | 66 | 12493 |
| A3 | 2 | 15 | 1655 | 31727 | 1875 | 159 | 63 | 10131 |


O proxy de A0 teve fim de carreira no ano 58 na Silver e no 42 na Gold, na ordem das sementes. Em A2 ocorreu no ano 41 e no 59 na Gold. A1 e A3 terminaram na Bronze. A equipe continuou como IA, de modo que a coluna de fim persiste e os alertas posteriores são simulações da política, sem jogador ativo. Não ocorreram recuperações viáveis nessas trajetórias. A decisão de descida e permanência foi exercitada em teste de fronteira, sem evidência de uma permuta forçada real nestes mundos.

## Verificação e reprodução

Python 3.12.14. [64 testes locais](fase6/local.log). [Suíte #99 prévia](fase6/pre99.log) com dados arquivados e [aceite com dados novos](fase6/final99.log), 957 casos por chamada sem alteração do oráculo `a2f28f5c93f590a43fd393ce56646eb265617407`. Os testes locais da revisão anterior receberam a mistura e a nova composição de reserva. Um ensaio de desenvolvimento foi interrompido em A0 e descartado antes das execuções finais.

[25 hashes dos CSVs descompactados](fase6/replay.log) comparados byte a byte contra a repetição. [Dados gzip](fase6/dados) e [manifesto da entrega](SHA256SUMS). Os registros financeiros cobrem 33.600 linhas por execução. Os verificadores de caixa, continuidade, categorias, cotas e limites operaram com asserções ligadas. Em [run.log](fase6/run.log), a indicação de diferença é em relação ao histórico 40d95be. O determinismo compara as duas execuções novas. Dados anteriores em piloto/ e diag/ permanecem históricos.

Comandos a partir da pasta do experimento, com NumPy 2.3.5 e pandas 2.2.3. Para o pytest, usar ambiente separado com NumPy 2.5.5 e pytest 9.2.0 e a pasta do PR #99 extraída em SUITE. Os dois diretórios de saída devem estar vazios na reprodução.

```bash
python -B -m unittest -v
python -B pilot6.py fase6/dados
python -B financial.py fase6/dados
PYTHONHASHSEED=567 python -B pilot6.py /tmp/replay6
python -B financial.py /tmp/replay6
python -B compare6.py
python -B -m pytest "$SUITE/tests/experiments/sim_eco_004_contract" --model-path "$PWD" --rootdir="$SUITE" --data-path "$PWD/fase6/dados" --data-path-rerun /tmp/replay6
python -B compare6.py /tmp/replay6
```

Rodar pytest antes de compactar ou comparar pastas contendo apenas os CSVs brutos. O commit de entrega e o SHA-256 do relatório estão na descrição do PR.
