# SIM-ECO-007-DIAG · parecer para o criador

[Solicitação](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/107#issuecomment-7893004333) · fotografia 8c131c78f5a6a6c3aa9e2530521af93caba9bdbd · controle #105 2a7c4e0. Fontes locais relativas a tests/experiments. F = sim_eco_007, M = sim_eco_005/src. Valores em centavos nominais salvo indicação. IDs começam em 0, carros em 1.

**Conclusão.** O fim da temporada concentra insuficiência de liquidez e bloqueios acumulados. A reserva é uma referência de decisão sobre caixa comum. A cobrança de logística independe da capacidade de comprar pneus no destino. Na Gold predomina a interrupção por desgaste sem reposição utilizável. Há um desencontro comprovado de 12 horas entre prazo preventivo e corte operacional. Os dados não sustentam atribuir todas as faltas a esse erro, aos juros ou a gastos opcionais.

## 1 · Reconciliação dos mundos publicados

8 sementes 530001–530008 por braço, 100 anos, 42 equipes, 24 GPs, 806.400 oportunidades por braço. Uma chave braço/semente/ano/equipe/GP com sessão GP. TL1, TL2 e Q perdidos não somam de novo. Conferência com presença, anuais e tabelas de F/RELATORIO.md pelo verificador de F/results.py e F/consolidate.py. [Contagem por motivo](contagem.csv).

|Braço/divisão|1–8|9–16|17–24|Total|
|---|---:|---:|---:|---:|
|87.1 Bronze|1.482|6.264|21.660|29.406|
|87.1 Silver|1.651|5.015|16.399|23.065|
|87.1 Gold|1.691|5.173|13.676|20.540|
|87.1 total|4.824|16.452|51.735|73.011|
|88 Bronze|1.730|6.362|21.209|29.301|
|88 Silver|1.570|4.832|15.913|22.315|
|88 Gold|1.691|4.805|12.739|19.235|
|88 total|4.991|15.999|49.861|70.851|

|Primeiro impedimento observado na 88|1–8|9–16|17–24|Total|
|---|---:|---:|---:|---:|
|Caixa para pneus|1.110|4.288|18.738|24.136|
|Mesmo ponto, insolvente|3|532|1.977|2.512|
|Limite de viagem|511|2.135|12.383|15.029|
|Peça/carro|3.253|8.948|12.582|24.783|
|Piloto|114|60|237|411|
|Teto|0|36|3.944|3.980|

O último terço já concentrava 70,9% no controle e concentra 70,4% na 88. Dos 33.862 casos adicionais entre o bloco intermediário e o final, 15.895 vêm de pneus por caixa/insolvência e 10.248 do limite (77,2% juntos). Somam-se 3.908 de teto, 3.634 físicos e 177 de piloto. O teto total se divide em 3.586 de logística e 394 de pneus. A concentração antecede a 88. Uma diferença entre braços não identifica qual corrida individual foi recuperada.

## 2 · O que fica reservado e o que sai do caixa

Referências de decisão consultadas — especificação SIM-ECO-004 rev. 2.2 §17 D43, linhas 348–353 de docs/coordenacao/sim-eco-004/ESPECIFICACAO.md no ramo docs/coord-eco-003-decisoes, registro contínuo 75.1, 86.1, 87.1 e 88.1–88.8, GDD consolidado (efda585, linhas 386 e 475). O objeto medido é o simulador F123/V2/C3 descrito em F/README.md. O pacote simplificado do motor usa 2+2+3+4+4 unidades por carro. A trava de 50% é deliberada na D43. Não inferi conformidade de cada composto do jogo final nem transplantação de regras de fases posteriores.

* M/simulate.py:306–403,445–472,499–535 e M/model.py:555–579. Na abertura, nível de marketing 0, 24 E1, combustível previsto e 24 pacotes de pneus para demanda potencial de 48. A previsão soma reposição teórica a 990 km, folha, manutenção, parcelas, multas, vencidos e cotação de serviço. A reserva acrescenta meses de folha/manutenção conforme perfil. O mínimo para correr considera travas restantes e vencimentos antes do próximo GP. A previsão agrega despesas, sem fluxo futuro de patrocínios e prêmios. Logo, caixa menos compromisso negativo mede cobertura insuficiente naquele instante, não falência prevista.
* F/finance.py:67–131,138–185. Entram na projeção faturas já emitidas a vencer no ano, negativo e juros existentes. No mínimo entram as anteriores ao corte e o vencido. Juros futuros e diferença futura entre frete contratado e E1 não estão garantidos. Crédito preventivo sob capacidade mensal reduzida pelo saldo devedor, principal dos empréstimos limitado a 30% da garantia (M/simulate.py:473–497). A liquidação aos 120 dias tem tratamento próprio. O passivo atravessa dezembro mesmo quando o gasto já consumiu teto.
* M/simulate.py:122–151,357,579–607 e M/race.py:405–415. Entradas recompõem o caixa comum, imediatamente sujeito ao abatimento. Plano mensal e recálculo após GP liberam travas passadas. Marketing já pago sai da projeção até o fim do mês. A contratação depende de orçamento e recursos, pode cair ao piso ou nem acontecer. O gasto opcional usa a reserva, o débito genérico verifica caixa e, se aplicável, teto. O teto protegido começa com folha interna e 24 custos completos de GP, depois cobre folha interna restante e 120% do combustível previsto. Isso não separa dinheiro para pneus. Logística consome teto na emissão, juros e baixa em caixa ficam fora dele.
* M/planning.py:42–81 exige sobra para estoque estratégico. M/prevention.py:9–15,49–124,139–185 usa mínimo e valor da ausência, com exceção para jogador ativo. Serviço essencial pode usar a disponibilidade bruta (M/engineering.py:450–486,558–642, M/sourcing.py:84–132). Contratação em sim_eco_004/people.py:333–340 também passa por gasto. Cruzar ou permanecer abaixo da reserva não prova infração da D43.

Médias por equipe-ano em [cobertura](cobertura.csv), separadas retrospectivamente por presença em todos os 24 GPs. Frete faturado, herança e juros pagos em unidades de E1 do ano. Marketing conta GPs pagos, não nível. Margem final do teto antes de proteção, distinta do disponível no GP.

|Divisão / 24 GPs|N|Viagens|Frete / E1|Pacotes|Marketing|Herança|Juros|Margem|
|---|---:|---:|---:|---:|---:|---:|---:|---:|
|B sim|8.085|24|26,27|47,88|1,96|1,86|0,0002|27,2%|
|B não|4.715|21,22|21,95|36,81|0,66|1,49|0,1245|43,6%|
|S sim|7.426|24|27,93|47,98|1,79|2,06|0|26,8%|
|S não|3.774|22,08|23,63|39,21|0,97|1,63|0,0668|42,5%|
|G sim|5.350|24|28,71|48,00|1,48|2,23|0|26,7%|
|G não|4.250|23,10|26,10|43,50|1,12|1,84|0,0264|36,8%|

30.903 de 33.600 aberturas têm passivo logístico, inclusive faturas ainda em dia. Continuidade validada ano a ano. Faturado 89.114.989.083.336, principal pago 88.901.822.334.534, juros incorridos 58.250.795.588 e pagos 58.240.302.959. A sobra anual de teto inclui despesas evitadas por ausência. Os anos completos gastaram quase o dobro dos pacotes travados e acima de 24 E1, mas pagaram marketing em poucos GPs. Não se pode somar esses desvios como déficit líquido sem as demais entradas e saídas.

### Pneus e dívida

M/race.py:277–333,336–414, sim_eco_006/run.py:20–36 e F/pair.py:33–55. A equipe liquida obrigações, verifica carro e piloto, viaja a crédito e só então compra por assento. Patrocínio do GP depende da largada e entra depois. Todas as 26.648 ocorrências viajaram e falharam na compra por caixa, inclusive as 2.512 marcadas insolventes. Em 20.769 havia principal vencido (B 9.219 de 12.273, S 7.043 de 8.910, G 4.507 de 5.465). Outras 5.879 ficaram sem dinheiro sem negativo naquele instante. Dívida concomitante não mede o efeito isolado dos juros.

F/finance.py:6–63,90–116. Só viagens geram faturas. Vencimento D+30, diária de 0,1% arredondada sobre principal a partir do dia seguinte. Salários registrados têm prioridade, depois juros e principal. Aos 90 dias seguidos há crise. Bloqueia acima de 3 vezes o frete corrente e mantém bloqueio na igualdade até cair abaixo. Em 7.671 bloqueios o principal já excedia o limite. Nos outros 7.358, 7.311 tinham principal exatamente igual ao limite. A inclusão de juros explica a ultrapassagem aritmética nesses casos, sem estimar o resultado de outra regra.

|Divisão|Exposições|Com negativo|Bloqueios|Taxa|Idade média mínima–máxima em dias|Idades únicas|
|---|---:|---:|---:|---:|---:|---:|
|B|307.200|20.203|9.118|2,97%|49,94–52,12|8.415|
|S|268.800|12.105|4.051|1,51%|38,82–44,49|3.215|
|G|230.400|7.039|1.860|0,81%|28,76–36,30|1.345|

A Bronze tem mais exposição ao negativo mesmo proporcionalmente (6,58% contra 3,06% na Gold), maior persistência e 5.746 bloqueios com principal sozinho acima do limite contra 330 na Gold. Essas diferenças explicam a concentração observada melhor que o tamanho da divisão. A causa estrutural da menor liquidez não fica isolada pelo desenho.

[Bloqueios](bloqueios.csv) lista cada início possível do episódio contínuo como ano/GP emissor. Calendário M/race.py, ano de 365 dias. Desde o último zero, conserva-se a origem anterior ou um vencimento posterior à última leitura. Excluem-se idades acima do atraso registrado (máximo incluindo outras obrigações), 120 dias ou mais e origens cujas faturas maturadas somariam menos que o principal. 12.975 origens únicas e 2.054 intervalos conservadores, todos com início no mesmo ano. As 36 idades diretamente observadas no trecho conferem com os limites. Não há alocação de cada baixa a uma fatura específica. Exemplo 530001, B, equipe 2, ano 7, GP19. GP15 no dia 251, vencimento 281, bloqueio no dia 302, 21 dias, principal 11.194.239 igual ao limite mais 123.134 de juros. Nenhum bloqueio foi contado também como falta de pneus. No trecho, os 36 bloqueios tinham caixa zero.

## 3 · Decisões antes da primeira ausência

Reprodução dirigida de 530002, anos 1–8 da 88, desde a inicialização para preservar estado e sorteios. 336 equipes-ano, 8.064 despachos, 211 faltas de corrida. Abrange as seis classes, sem amostragem aleatória. [Pares](pares.csv) alterna primeira falta e controle sem falta de GP no ano, mesma divisão, ano e GP, caixa de abertura após begin mais próximo, com reposição. 63 pares, sendo 56 físicos, 5 por caixa, um de piloto e um de teto. Insolvência e limite apareceram depois de outra falta. Entre as 63 primeiras, 43 já tinham caixa abaixo do compromisso na abertura, inclusive as cinco de pneus e 37 das 56 físicas.

Médias nos cinco pares de pneus em unidades do pacote do respectivo ano/divisão, imediatamente antes do transporte. Obrigações são lançamentos de folha, manutenção e parcelas, mesmo quando ainda não pagos. Grupo discricionário aproxima obras, projetos, testes, contratações e marketing, estes dois de natureza mista. Indústria inclui materiais, fabricação, compras externas e reparos. Não somar lançamentos com desembolsos.

|Grupo|Caixa inicial menos compromisso|Entradas depois da abertura, com crédito|Revisão líquida de despesas|Caixa menos compromisso no GP|Caixa livre após margem|Caixa efetivo|Obrigações|Discricionário|Indústria|Pneus pagos|Frete pago|
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
|Primeira falta|−126,64|144,07|68,51|−51,08|−76,97|0,16|266,93|0,15|153,28|41,40|14,82|
|Controle|−101,69|170,31|76,85|−8,23|−48,72|36,70|235,45|0,12|146,99|41,60|15,61|

A revisão é saídas desde a abertura + compromisso remanescente − compromisso inicial. A identidade projeção inicial + entradas − revisão = caixa atual − compromisso foi testada nos 8.064 pontos. É uma ponte entre saldos, pois a IA não registra uma curva diária prevista. A revisão mistura erro de estimativa, novas decisões, obrigações e choques. Nos cinco pares, déficit inicial maior, mais obrigações e menores entradas distinguem os casos. A revisão média foi até maior nos controles. Não há evidência de que excesso discricionário ou juros pagos precipitaram essas cinco primeiras faltas. Os dois grupos pagaram zero juros logísticos até esse ponto. Em [decisões](decisoes.csv), os cinco já estavam abaixo da reserva nos débitos, inclusive 207 compras de pneus, 304 fabricações preventivas e 10 resgates externos. Não houve uma compra opcional que cruzasse a reserva nesses casos.

Nas 58 faltas de pneus do trecho, caixa abaixo de um pacote em todas, zero em 55, teto suficiente em todas, principal vencido em 49 e outras obrigações pendentes em 45. [Último débito](ultimo.csv) mostra liquidação de obrigações comuns em 46 e baixa de logística em 12. Uma mesma baixa pode preceder várias faltas. O último débito não é necessariamente a causa exclusiva.

* B, equipe 5, ano 5, GP23. Caixa após abertura 1.755.968.578, compromisso 2.378.238.641, passivo herdado 6.829.544. Entraram mais 798.224.212. Saíram 2.554.192.790. No dia 334, F/finance.py:160 consumiu os últimos 113.296. No dia 347, teto livre 1.152.938.626, vencidos comuns 11.481.719, principal logístico 3.517.215, juros 17.585. Viajou e não tinha 4.688.304 para o primeiro pacote. A equipe 13, mesmo GP, também havia pago 44 pacotes, mas tinha 145.755.731 em caixa e obrigações acumuladas de 1.026.981.647 contra 1.494.885.842.
* G, equipe 40, ano 2, GP24. O atraso agregado de 59 dias não é a idade do negativo. As leituras permitem GP18 ou GP20. A observação direta identifica 21 dias (GP20), principal 115.875.000 e juros 1.274.625. Houve bloqueio, sem tentativa de compra.

## 4 · Peças, carro e janela útil

|Divisão|Estoque|Custo|Quebra|Fila|Total|Taxa física|
|---|---:|---:|---:|---:|---:|---:|
|B|2.925|2.556|744|20|6.245|2,03%|
|S|5.328|1.662|735|0|7.725|2,87%|
|G|8.911|937|965|0|10.813|4,69%|
|Total|17.164|5.155|2.444|20|24.783|3,07%|

[Componentes](componentes.csv) discrimina todas as combinações observadas. [Vínculos](vinculos.csv) traz uma linha por falta física, com eventos de aquisição do mesmo tipo/equipe/ano/GP em dia/carro/etapa/origem, separados por barra vertical. Carro 0 é planejamento coletivo. O evento não prova destino, entrega ou instalação. As 5.164 faltas antes de qualquer sessão são 5.147 por caixa, 8 por teto e 9 de fila. As 19.619 interrupções são 17.164 de estoque, 2.444 de quebra e 11 de fila. Sem casos classificados como cota ou falta de projeto. F/pair.py:13–55 escolhe o primeiro componente inválido entre os carros que chegaram mais longe. A marca mecânica é do carro e o motivo de bloqueio pode vir de serviço anterior. Estoque é residual, inclusive quando há encomenda. Em 2.017 das 17.164 há aquisição vinculada no GP, 711 com prevenção. Nas 15.147 restantes não se pode descartar pedido anterior.

**Gold.** Mesmo com menos exposições, responde por 51,9% do estoque. Só motor e chassi somam 1.221 e 918 casos de estoque na Gold contra 375 e 116 na Bronze. M/engineering.py:104 e M/model.py:355–356 aplicam à vida teórica fatores 1,074 / 0,835 / 0,612. Com projeto e uso iguais, a vida Gold é 57% da Bronze. O tempo de fabricação recebe multiplicador 1,2 na Gold contra 1 na Bronze. Há também turbo e ERS, ausentes na Bronze, com 536 e 430 casos de estoque Gold. Motor e chassi são exclusivos (M/commerce.py:8–9). Maior desgaste, mais componentes e menor folga de reposição são mecanismos observáveis. A parcela causal de cada fator exigiria contrafactuais.

**Detecção.** M/planning.py:42–81 conta estoque, pendências e fila contra a cobertura de duas unidades e antecipa desgaste até seis GPs. M/model.py:662–690 desconta peças compartilhadas sem testar a data de entrega, ignora ordem já aberta e usa 495 km por GP. M/prevention.py:49–137 considera até o dia do GP e abandona a tentativa quando não há opção. M/race.py:336–359 limita preparo a partir de D−7 ou relógio posterior e entrega/instalação a D−0,5. M/race.py:91–114,185–249 e M/model.py:630–648 permitem troca na base antes de TL1, depois dependem da carga e de resgate elegível. A troca não cobre posição sem unidade antiga. O manifesto prioriza preventivas. Uma peça pronta na base não garante disponibilidade na pista.

**Observação direta.** [Assentos](assentos.csv) e pecas.csv.zst cobrem 113 faltas físicas. Nas 13 de custo a verba preventiva era inferior à fabricação estimada. Nas nove mecânicas houve quebra registrada, sete com vida nominal acima de um GP na preparação, como chassi do carro 2 da equipe 15 B, ano 1, GP7, com 8,35 GPs de vida. Esse é um choque distinto do esgotamento previsível.

Nas 91 de estoque (B 3/3, S 25/8, G 36/16 nos carros 1/2), todas interrompidas após iniciar, sem quebra mecânica registrada no assento escolhido, a vida estimada era de até um GP antes da preparação e não sobrou unidade na pista. Havia posto e espaço em todas na fotografia inicial. Em 67 o prazo fabril cabia até o corte, em 32 a verba preventiva cobria o custo próprio estimado e em 13 ambos. São condições individuais, sem reservar materiais ou postos simultaneamente nem testar valor da ausência e todas as ofertas.

|Caminho observado, sem sobreposição|N|Evidência|
|---|---:|---|
|Candidato sem estoque ou emissão preventiva|68|53 com prazo mas sem verba preventiva suficiente, 5 sem ambos, 10 com verba mas sem prazo|
|Preventiva emitida, tardia|8|Duas peças por evento após o corte, nenhuma transportada|
|Preventiva transportada e esgotada|1|Equipe 11 B, ano 1, GP21, asa traseira, carro 1, nenhuma restante|
|Já havia peça no preparo, sem nova preventiva|14|13 sem sobra pronta nem carga do tipo no manifesto, uma pronta que não embarcou|

* G, equipe 39, ano 1, GP10, carro 1, chassi. Dia 172, vida 0,053 GP, 12 postos livres, verba preventiva 5.831.984.880 para custo estimado 98.000.000. Duas preventivas emitidas. Prazo 6,772 dias contra 7 aceitos e 6,5 úteis. Ambas tardias, interrupção após TL1. O desencontro é comprovado. Não se sabe se a equipe largaria com nova programação.
* G, equipe 38, ano 2, GP3, carro 2, motor. Dia 93, vida 0,199 GP, 16 postos livres e verba 6.747.647.986. Fabricação de 5,755 dias para janela útil de 4,5. Sem pedido preventivo, peça exclusiva, interrupção após duas sessões.
* S, equipe 29, ano 3, GP2, carro 1, turbo. Uma unidade pronta ficou na base, nenhuma no manifesto, interrupção após duas sessões. A evidência distingue transporte de atraso, sem isolar a razão da seleção de carga.

O arquivo histórico de faltas não grava assento, serial, recusas ou destinação das peças. Por isso o detalhamento por carro fora do trecho se restringe aos pedidos vinculados. Não imputamos assento pelo pedido nem extrapolamos proporções. Também não se distingue tempo de montagem isolado da entrega ou uso por outro carro em todos os eventos.

## 5 · Verificação, CI e encaminhamento

A partir de F, com dependências do README e asserts ativos, comandos de conferência independentes da rodada completa

```sh
sha256sum --quiet -c SHA256SUMS
python3 -B tests.py
PYTHONPATH=. python3 -B diag/check.py
python3 -B diag/trace.py
python3 -B diag/analisar.py
(cd diag && sha256sum --quiet -c SHA256SUMS)
```

[Testes](testes.log) · hashes originais válidos, 7/7 testes financeiros e todas as tabelas regeneradas idênticas em diretório temporário. [Trecho](trace.log) · 336 linhas anuais compatíveis em todas as colunas (normalização de tipos e tolerância numérica no CSV), presença binária idêntica, 626 registros de ausência e 8.064 de logística iguais, prefixo de 2.634.320 bytes de eventos descomprimidos idêntico. Instrumentação somente em processo isolado. Arquivos zst contêm CSV de abertura, plano mensal, despacho, peças e operações. Em desembolsos, indice conta despachos anteriores, dia usa o relógio financeiro e transport é emissão sem saída, excluída das somas de caixa. Hashes cobrem os arquivos fornecidos, a compactação pode depender da versão instalada.

**CI separada.** [Execução 50668512520](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/actions/runs/50668512520/job/156346990702) · [API de jobs e anotação](ci.txt). Preparação, checkout e download/verificação do Godot passaram. Etapa 4 de importação, smoke DEV-001 e DEV-002 ficou sem conclusão. O runner reportou System.IO.IOException, No space left on device ao escrever o log do Worker. Logs integrais indisponíveis (403). Está comprovada a falta de espaço, não a origem do consumo nem o resultado do smoke. Nenhum build ou reexecução da CI solicitado.

### Recomendações para aprovação, nenhuma aplicada

1. **P0 · corrigir a divergência de prazo.** Usar o mesmo instante limite na escolha, cobertura por pedido pendente e instalação. Testar os dois lados do corte com o chassi da equipe 39. Registrar reserva por assento e motivo de exclusão do manifesto.
2. **P0 · tornar auditável o plano de caixa.** Conciliar, por vencimento, abertura, entradas garantidas, parcelas, frete real, juros, saldo protegido e pacotes necessários antes da viagem. Mostrar à IA e ao auditor a diferença entre trava D43 e custo dos carros aptos. Validar nos pares antes de aprovar qualquer mudança de decisão. Não mudar percentual, taxa ou limite.
3. **P1 · preservar o encadeamento causal.** Persistir início do negativo e baixa por fatura, lançamento que consumiu a margem, valor da ausência, alternativas recusadas, serial, assento, montagem e destino da carga. Distinguir desgaste previsto de choque e separar diagnóstico secundário do primeiro impedimento.
4. **P1 · CI.** Medir espaço livre antes e durante a importação e identificar diretórios responsáveis em ambiente isolado antes de autorizar nova execução.

Sem alteração do motor, parâmetros, GDD ou resultados históricos. Sem nova rodada, build ou merge.
