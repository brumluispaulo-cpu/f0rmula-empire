# AUD-IND30-001 · Onde se interrompe a cadeia industrial

**Unidade de análise.** Uma identidade é o par semente e ID. M1 conta as sessões em que pelo menos um carro participou entre 96 possíveis. GPs contam equipes com pelo menos uma largada. Uma posição de componente vazia, uma ausência de carro e uma sessão perdida pela equipe são medidas diferentes. Esta auditoria usa as saídas originais, sem executar temporadas. Valores monetários em US$ do primeiro ano, salvo indicação contrária.

## 1. Reserva, caixa, verba e teto

**Regra observada.** D28, D37 e D43 V2 implementadas em [simulate.py](../fase30/src/simulate.py#L448), [model.py](../fase30/src/model.py#L557) e [people.py](../fase30/src/people.py#L24). O dinheiro permanece no caixa. A reserva limita decisões, sem transferência para uma conta segregada.

1. No dia d, o compromisso C soma as travas dos GPs ainda devidos, a reposição projetada, folha, manutenção e parcelas dos meses a vencer, multas pendentes, obrigações vencidas e, na abertura e no planejamento mensal, a cotação do kit obrigatório. Por GP entram E1, combustível a 100%, pneus de um carro em vez de dois e marketing planejado ainda não pago. Restrição reduz o marketing ao primeiro nível. A trava de prevenção acrescenta obrigações anteriores ao próximo GP e trata separadamente o frete já despachado.
2. Reposição por GP = soma por tipo de 990 × (fabricação + unidades × 15.000) / vida teórica, com preços inflacionados e arredondamento do total. Usa versão ou estimativa, inclusive quando falta projeto. Não desconta estoque e não precifica a composição que a IA virá a escolher. A folha inclui a escola. O acréscimo do perfil H multiplica folha mensal mais manutenção pelo número de meses. Reserva R = C + H.
3. Caixa livre = máximo de zero e caixa menos R. O orçamento de engenharia usa o percentual do perfil sobre o menor entre o livre e o saldo após perturbar o caixa por 1 + ruído × 0,15 × (1 − planejamento/100), descontando R e truncando em zero. O limite de gasto interno é o menor entre caixa e teto menos gasto menos proteção. A proteção inicial cobre doze meses dos quatro primeiros setores e 24 custos de GP. Após os pagamentos mensais, considera folha interna futura e combustível a 120%. A contratação também atualiza a proteção. São restrições simultâneas. Não se somam proteção e R como desembolsos.
4. Projetar exige verba, teto e caixa após o gasto **estritamente maior** que R. A triagem inicial usa US$ 24 mil inflacionados para todas as divisões antes de precificar o tipo. D37 inclui desenvolvimento entre opcionais. D125 estabeleceu prioridade e preservou essa classificação. A ordem obrigatória de fabricação protege H na escolha de materiais, enquanto a opcional protege R e passa pelo mínimo para correr. Não há empréstimo automático para cobrir uma recusa de projeto.
5. Investidor, TV e assinatura entram quando recebidos. O cálculo de C não deduz pontos futuros, prêmios ou patrocínios condicionais. A previsão de crédito preventivo usa garantias, patrocínio e TV para avaliar a parcela. A cada plano, pagamento mensal e pós-GP, vencimentos saem da projeção. Logo após a corrida, a recomputação começa no dia seguinte, sem a cotação adicional. A reserva pode ficar desatualizada entre recomputações.
6. **Sobreposição possível.** O kit imediato e a reposição projetada podem cobrir a mesma necessidade. O segundo cálculo presume material médio, dois carros e calendário integral. A previsão inclui parcelas pelo pagamento contratado, enquanto o encerramento ajusta a última. A margem H repete meses de custos já previstos por desenho de D28. Não há evidência de débito duplicado no livro financeiro. O saldo conciliou em todas as linhas.

### Abertura reconstruída

A auditoria recompôs instalações e funcionários iniciais a partir de semente, idade e perfil, usando somente as rotinas cadastrais e o catálogo. Usou receitas de abertura efetivamente registradas e a versão inicial determinística. Nenhuma decisão foi executada. Antes do lote não há passivo inicial nem cotação positiva de kit, pois as lacunas não têm projeto. A previsão de quem poderia pagar o lote coincidiu com os 58 compradores e as 26 recusas. Isso valida o corte de abertura, sem validar uma reserva intra-anual desconhecida.

| Média por equipe, milhões | Caixa | C | H | R | Livre | Média de R/caixa |
|---|---:|---:|---:|---:|---:|---:|
| Bronze | 21,53 | 13,13 | 0,63 | 13,77 | 7,76 | 66,11% |
| Silver | 50,78 | 43,64 | 1,68 | 45,32 | 7,39 | 92,26% |
| Gold | 118,13 | 124,12 | 3,67 | 127,80 | 4,43 | 111,14% |

| Perfil | Meses | Engenharia do livre | Média de R/caixa |
|---|---:|---:|---:|
| Agressiva | 1 | 45% | 78,21% |
| Inovadora | 2 | 50% | 81,43% |
| Equilibrada | 3 | 35% | 88,07% |
| Formadora | 3 | 30% | 89,60% |
| Comercial | 4 | 30% | 90,14% |
| Conservadora | 5 | 35% | 98,70% |

Livre é truncado em cada equipe. Por isso pode ter média positiva na Gold. [Cruzamento por categoria e perfil](tabelas/reserva_perfil.csv) · [84 aberturas](tabelas/abertura.csv).

![Relação entre caixa e reserva](graficos/reserva.png)

### Evidência da recusa do assoalho

| Semente 530001 | Caixa inicial após contratos | R inicial | Projeto normal | Última avaliação pré-GP1 | GPs no ano |
|---|---:|---:|---:|---|---:|
| ID 0 · Bronze | 27,44 mi | 13,07 mi | 100 mil | Iniciou no dia 23, versão no 39 | 24 |
| ID 18 · Silver | 40,66 mi | 42,33 mi | 330 mil | Reserva mínima, nenhum carro pronto | 16 |
| ID 37 · Gold | 91,09 mi | 124,05 mi | 920 mil | Reserva mínima, nenhum carro pronto | 8 |

**Limite demonstrável.** Nas [26 equipes bloqueadas](tabelas/bloqueios_gp1.csv), 11 Silver e 15 Gold, nenhuma ordem de projeto começou antes do corte. Faltavam as seis versões, sem compras externas. As instaladas eram novas, sem avaria anterior ao GP1. A fila de reserva espera o kit. Logo, nesses casos, projetos, fabricação, reparos, pneus e fretes lançados no ano só puderam ocorrer depois da avaliação. Subtraímos do caixa após contratos todas as saídas anuais exceto essas rubricas e a abertura já debitada. Ignoramos entradas posteriores. O resultado é um limite inferior de caixa na avaliação. Até esse limite cobre o assoalho em todos os 26 casos. Para os IDs 18 e 37, ao menos US$ 25,21 e 29,89 milhões, respectivamente.

O teste de US$ 24 mil falhou sem recuperação financeira no ano 1. Assim, R era pelo menos caixa menos US$ 24 mil. Os limites inferiores das 26 avaliações somam **no mínimo US$ 966,94 milhões de reserva calculada**. Na abertura, R somava US$ 2,423 bilhões frente a US$ 2,030 bilhões em caixa. Não são saldos simultâneos na largada, perdas monetárias ou dinheiro que poderia ser gasto com segurança. O bloqueio da triagem é comprovado. Sem suprimir a regra não sabemos se haveria verba, teto, profissionais e prazo para correr. Nos cem anos faltam decisões individuais para estender a contagem.

## 2. Vida física e causas de ausência

[Todos os 43 pares de categoria e tipo](tabelas/vida_e_faltas.csv) incluem vida prevista, GPs de referência, desgaste de referência por sessão, km equivalentes, km por peça fabricada e faltas. [race.py, linhas 74–90 e 125–257](../fase30/src/race.py#L125) separa três mecanismos.

- Vida L = km-base × (0,5 + durabilidade/100) × 1,074, 0,835 ou 0,612. Perda normal = 100 × km × desgaste/L. O desgaste vale 0,75, 0,90, 1, 1,20 ou 1,45 e recebe fator 1,5 acima de 110 graus. Temperatura = 98 + 4 × (agressividade − 3) + 6 se calor + (50 − refrigeração)/10. Os seis perfis de A0 usam agressividade 3. Agressiva é política financeira.
- TL1, TL2 e classificação têm 21, 21 e 15 minutos. Distância = minutos × 300/tempo de volta. Com 90 segundos são 70, 70 e 50 km. Corrida nominal de 305 km. As quatro colunas de perda usam L média, sem danos e desgaste unitário. Uma nova começa em 100. O final é o máximo entre zero e a condição após danos menos a perda. A condição real inicial e final por sessão não sobreviveu à redução.
- Risco mecânico por km = −ln(0,97)/305 × (1,5 − confiabilidade do carro/100) × (1 + 4 × máximo(0,30 − condição mínima)/30) × fator térmico × risco de agressividade. A probabilidade é 1 − exp(−risco × km). A confiabilidade pondera complexidade. A escolha da peça usa complexidade × (1,1 − condição/100). A falha zera a peça e encurta o percurso. Acidente de corrida depende também de chuva, concentração, consistência e fadiga. Danos leves a totais atingem de uma a oito peças. Acidente e falha podem coexistir.

| Categoria | Quebras sorteadas | Incidentes | Carros sem largar por desgaste de sessão | Três maiores faltas pré-frete em posições |
|---|---:|---:|---:|---|
| Bronze | 18.045 | 3.228 | 28.040 | Assoalho 9.359, asa traseira 8.842, dianteira 8.734 |
| Silver | 16.726 | 2.828 | 27.298 | Assoalho 6.985, freios 6.700, asa traseira 6.580 |
| Gold | 14.627 | 2.491 | 26.142 | Assoalho 1.197, freios 1.047, asa traseira 1.008 |

O contador de sessão classifica a ausência pelo indicador de falha mecânica do carro e pelo primeiro motivo disponível. Não equivale a uma perícia de cada peça. Uma falta simultânea pode afetar vários tipos. [Carros](tabelas/faltas_carro.csv) e [sessões de equipe](tabelas/ausencias.csv) usam denominadores distintos.

**Teste contábil de desgaste.** O laço aplica perda uma vez à distância efetivamente registrada. A segunda expressão em race.py, linha 241, alimenta o contador vida, sem nova alteração de condição. Km totais divididos pelas vidas equivalentes consumidas ficaram a menos de 0,15% da média teórica de fabricação nos 43 pares. Exemplo Bronze, assoalho com 2.956,50 km previstos e 2.955,07 equivalentes. Isso testa a escala, não a vida até descarte. Há truncamento em zero, peças iniciais, reparos e vendas. O abandono por desgaste na corrida pode atribuir fração esportiva 0,89 depois de cobrar 305 km. A frequência dessa diferença é desconhecida. O registro de condição inicial opcional ocorre depois do dano de acidente.

Houve 252.162 instalações após reparos, 783.630 vendas à sucata, 49.724 à reciclagem e 4.259 a terceiros. Foram vendidas 5.022 peças fabricadas sem instalação. As [1.087.111 instalações](tabelas/instalacoes.csv) conciliam com 1.448 iniciais, 833.501 primeiras instalações de fabricadas e 252.162 retornos de reparo. O resíduo de outras reinstalações é zero. Uma unidade pode ser reparada mais de uma vez. Faltam séries individuais para contar quantas unidades distintas voltaram de reparo. [Fluxos físicos](tabelas/fluxos.csv).

## 3. Capacidade produtiva, previsão e transporte

| Divisão | Fábrica | Centros | Engenheiros | Sobressalentes médios | Meta ativa | Carga utilizada |
|---|---:|---:|---:|---:|---:|---:|
| Bronze | 7,24% | 8,63% | 14,51% | 2,04 | 26 | 7,29% |
| Silver | 7,19% | 5,15% | 11,02% | 3,54 | 30 | 12,07% |
| Gold | 7,10% | 5,40% | 9,85% | 4,90 | 30 | 18,10% |

Foram ocupados 2.778.013 de 38.792.586 postos-dia. Um posto ocupado é uma ordem com entrega fabril futura no corte diário. A montagem não conta como fabricação. A meta D63 considera também pedidos, enquanto o estoque médio observa só peças utilizáveis. Nos últimos seis GPs do ciclo, a meta é suspensa. Em 471 dos 600 recortes de semente, divisão e ano houve falta e ociosidade agregadas. Não se conclui que coincidam no mesmo posto ou instante.

| Possível causa | Evidência disponível | Limite |
|---|---|---|
| Demanda ausente | D63 busca duas unidades por tipo. O máximo diário observado de estoque somado foi 24. | Pedidos, troca iminente e suspensão da meta impedem medir dias sem demanda. |
| Projeto | 16.828 ausências de carro atribuídas a projeto. | A falta de um tipo pode impedir até o estoque de outro. |
| Insumo | Só 117.193 unidades-dia em 3.066.000 dias-equipe. Como o estoque é inteiro, pelo menos 2.948.807 cortes tiveram zero. | É saldo depois do plano. Não identifica recusas por material. |
| Caixa, reserva, teto | 3.392, 4.272 e 64 faltas de carro, respectivamente, excluindo pneus e frete. | O código de bloqueio é a última indicação por peça, não a duração do impedimento. |
| Prazo e capacidade | 2.805 e 1 faltas de carro. | Não incluem todas as oportunidades anteriores. |
| Almoxarifado e pessoal | Pico de 24 itens nas 201.600 amostras pré-frete, ante 200 vagas no menor nível. A fábrica usa nível e habilidade média, sem escala individual exigida por ordem. | Ausência de rótulo não demonstra disponibilidade. |
| Escolha ou outro motivo | A fila de reserva termina enquanto houver kit pendente sem cobertura. | Sem estado de cada oportunidade, a contagem de recusas com todos os requisitos satisfeitos é indeterminada. |

**Mecanismo.** [planning.py](../fase30/src/planning.py#L39) ordena risco de seis GPs e reposição de três. A fabricação opcional F123 exige insumo disponível. O serviço obrigatório e a prevenção admitem completar com compra avulsa. Das 3.347.829 unidades consumidas, 3.301.169 vieram de compras avulsas. Assim, material adquirível para a urgência pode faltar na via preventiva. A rotina D41 é chamada perto de sete dias antes da etapa. Considera o GP anterior ao esgotamento e desconta cobertura, com prazo limitado ao maior de sete dias e duração fabril. O kit exige fabricação mais montagem até o próximo GP. Um motor Gold leva 7,2 dias só de fabricação na velocidade 50, antes de montagem. A avaliação tardia pode perder essa janela. Não há registro unificado para medir quantas vezes a IA poderia ter antecipado.

**Logística.** 186.298 viagens E1, 633.206 extras, 3,40 por viagem. Pico de dez por carro, limite 14. Nenhuma viagem E2–E5. E1 admite 28 e as alternativas 38, 48, 58 e 68. O frete superior só entra em análise acima de 28 sobressalentes. A seleção prioriza preventivos, menor condição instalada, maior custo estimado, ordem do catálogo e melhor condição da reserva. TL1 usa a sede. TL2, classificação e corrida usam a carga. Foram 311.708, 87.515, 90.161 e 63.857 trocas nessas etapas. O limite nominal não saturou. Não se conhece o tipo por viagem, o que sobrou na sede na quebra, o que viajou sem uso ou a falta simultânea em toda a rede. O prazo entre corridas depende do calendário e da montagem. [Saldos e bloqueios](tabelas/capacidade.csv) · [Fábricas por nível](tabelas/fabricas_nivel.csv).

## 4. Materiais e qualidade

**Decisão implementada.** [materiais30.py](../fase30/src/materiais30.py#L37) enumera composições inteiras para o saldo após consumir material médio disponível. Os preços reais por unidade são US$ 8, 15, 25, 40 e 70 mil, com reajuste de 3% ao ano no livro nominal. O custo econômico inclui fabricação e todos os insumos. A saída imediata desconta US$ 15 mil por unidade já estocada. A compra deve caber no limite financeiro da via usada. Se só houver uma composição ou não restar GP, escolhe-se a mais barata admissível.

Para cada atributo, a média ponderada dos limites define [L,U]. A posição esperada m = 0,30 + 0,004 × precisão. O deslocamento esperado é L + m × (U − L), usando 1 − m na complexidade. A fabricação sorteia Beta(2m,2−2m) por atributo, invertida para complexidade. [Efeitos nos cinco níveis de precisão](tabelas/material_efeitos.csv).

A seleção calcula confiabilidade, durabilidade e cada desempenho estimado, aplica os limites à média e tira a média dos desempenhos em escala crescente de 0 a 100. O piso de 40 não cobre D10 nem D54. A complexidade não entra na razão. Vida V é o menor entre a vida teórica e 495 vezes os GPs até a mudança após fabricação. A conta usa a data fabril, sem acrescentar montagem. A sobrevivência S = exp(−V × risco) usa confiabilidade da peça, condição 100, temperatura 98 e agressividade 3. A IA minimiza custo total / (V × S × máximo entre desempenho e 10⁻¹²), em ordem estável de preço.

### Mesmo motor, mesma equipe

Semente 530001, ID 0 Bronze, projeto de motor da abertura D10, seis unidades, fabricação de US$ 80 mil, precisão inicial reconstruída 41,67. A tabela é uma **comparação algébrica condicionada** a saldo de estoque zero, verba suficiente para todas as opções e horizonte longo. O registro não permite afirmar que essa ordem foi emitida. Com seis unidades médias em mãos, apenas a composição média é admitida, custando US$ 170 mil no total e US$ 80 mil no momento da ordem. O [CSV](tabelas/escolha_motor.csv) mostra as 210 misturas sem estoque e a opção com estoque, para quatro precisões. O cálculo não consome RNG de fabricação.

| Composição | US$ mil | R | D | Desempenho | Complexidade | Km úteis do índice | US$/km útil | Excesso no índice |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Baixa | 128 | 51,87 | 64,43 | 41,11 | 41,63 | 2.274 | 56,30 | 0% |
| 5 baixas + 1 média | 135 | 52,39 | 65,30 | 41,46 | 42,44 | 2.289 | 58,97 | 3,88% |
| Média | 170 | 55,00 | 69,63 | 43,18 | 46,50 | 2.368 | 71,78 | 21,40% |
| Alta | 230 | 57,00 | 72,63 | 44,65 | 48,57 | 2.425 | 94,84 | 55,13% |
| Muito alta | 320 | 59,00 | 75,63 | 45,65 | 51,63 | 2.483 | 128,90 | 106,22% |
| Rara | 500 | 60,47 | 79,57 | 47,11 | 55,70 | 2.549 | 196,17 | 204,07% |

Nesta referência a baixa vence inclusive sem piso e com todas as opções acessíveis. O preço da rara sobe 290,63% e o produto km úteis × desempenho aumenta aproximadamente 28%. A melhor mistura perde porque o ganho técnico não cobre US$ 7 mil. A baixa permanece vencedora nas quatro precisões ensaiadas por álgebra. O perfil afeta orçamento e admissibilidade, sem peso direto na classificação.

**O que o índice omite.** V × S só credita o percurso de quem sobreviver até V. Mesmo num risco constante, a distância esperada até a falha limitada a V seria (1 − exp(−risco × V))/risco. A corrida real inclui risco do carro, deterioração, acidentes e peças disponíveis. A média limitada também difere da média do resultado limitado após o sorteio. A economia de aquisição é real para essa composição. A economia líquida até a troca, incluindo receita perdida por ausência, não foi demonstrada.

**Piso.** Em [piso.csv](tabelas/piso.csv), 585.898 de 838.523 unidades fabricadas tiveram algum atributo elevado. A escolha local sem piso muda 26.761 composições, todas na Gold. A quantidade de material baixo cai ali de 1.485.939 para 1.349.239. As quantidades na Bronze e Silver ficam em 571.516 e 1.051.659. A diferença geral é de 4,08 pontos percentuais. O exercício mantém projetos, orçamento e história. Não identifica o efeito de extinguir o piso no jogo. Não existe limite aprovado de uso excessivo.

| Divisão | Fabricação, lotes e reparo por equipe-ano | Por GP disputado | Por km de carro |
|---|---:|---:|---:|
| Bronze | US$ 4,28 mi | US$ 227.855 | US$ 262 |
| Silver | US$ 15,11 mi | US$ 800.383 | US$ 900 |
| Gold | US$ 47,57 mi | US$ 2.392.062 | US$ 2.692 |

São custos observados amplos, incluindo kit e estoque. A mesma peça não foi acompanhada da classe ao descarte. Não é possível estimar quebras, ausências ou reposição exclusivamente por classe ou perfil. Ver [classe por tipo](tabelas/materiais_tipo.csv) e [composição por janela](tabelas/materiais_janela.csv).

## 5. Projetos e evolução tecnológica

As 373.116 ordens iniciadas e concluídas conciliam por tipo e ano. Todas foram normais. O motivo de início é exclusivo. O resultado físico e a repetição são outras dimensões.

| Divisão | Sem versão | Adaptado | Risco | Confiabilidade | Durabilidade | Desempenho | Complexidade | Ganho médio¹ |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Bronze | 549 | 6.701 | 83.791 | 7.199 | 2.082 | 1.390 | 0 | 2,57 |
| Silver | 986 | 7.066 | 107.782 | 5.578 | 1.163 | 986 | 0 | 2,47 |
| Gold | 708 | 6.308 | 135.614 | 3.271 | 663 | 1.279 | 0 | 2,21 |

¹ Média dos ganhos em pontos normalizados nos atributos priorizados, com direção corrigida. Não representa o ganho de todos os atributos. A prioridade 1 inclui recomposição de biblioteca. O primeiro projeto histórico de uma identidade não é distinguível em todos os anos.

**Demonstração de não utilização.** Para cada equipe, ano e tipo com N conclusões, no mínimo N−1 versões foram substituídas até o fim do ano, pois só há uma versão atual. Somamos os excedentes positivos entre tipos e subtraímos todas as unidades fabricadas pela equipe naquele ano, inclusive as de outros projetos. O excedente positivo remanescente é um limite inferior de versões sem fabricação. O total de repetições foi 300.504. Pelo menos 5.532 versões Bronze, 4.263 Silver e 1.401 Gold ficaram sem fabricação. Isso não implica ausência de aprendizado. Semente 530002, ID 0, Silver, ano 57, 174 conclusões em 15 tipos, 159 versões intermediárias e 61 fabricações. **Ao menos 98 versões não foram fabricadas.** [Ver todas as linhas](tabelas/repeticoes.csv).

A nova versão substitui a anterior sem um teste de superioridade global. Uma revisão só vence se melhorar o escore observado da candidata. Atributos não priorizados podem regredir e o escore observado contém erro. Não há soma anual negativa de ganho priorizado, mas ela não exclui perdas individuais. Não se conservaram pares antes/depois por versão para contar regressões e ganhos por atributo, líder, engenheiros, centro ou destino. A diferença técnica de peças fabricadas também reflete a mistura, a adaptação e a seleção do tipo.

### Por que a Bronze termina perto de onde começou

O desempenho médio passou de 47,86 no ano 1 a 47,88 no ano 100, apesar dos 101.712 projetos. O ano 5 atingiu 54,19 e o 6 caiu a 33,83. Foram 80.583 repetições dentro de equipe, tipo e ano, 83.791 inícios com motivo risco e 58.490 fabricações adaptadas. O motivo risco usa consumo projetado em três GPs e desconta estoque e pedidos. Desenvolver uma versão não repõe a unidade física faltante. O mesmo motivo pode persistir após a conclusão. É um mecanismo plausível para repetição. Não é prova de que cada repetição era dispensável.

![Evolução e mudanças regulamentares](graficos/ciclos.png)

## 6. Engenheiros, centros e obras

Abertura reconstruída média de 4,22, 5,68 e 6,62 engenheiros em B, S e G. Nos fechamentos de cem anos as médias foram 19,06, 44,38 e 77,36. O alvo de contratação sobe para a soma das vagas dos centros. O perfil interfere na despesa autorizada. Abertura, contratação e alocação usam critérios diferentes. A IA não dimensiona o alvo pela fila de trabalho medida. A regra de cinco engenheiros por projeto e o máximo de um projeto simultâneo do mesmo tipo limitam o uso mesmo com quadro numeroso.

As alocações somam 15.568.246 engenheiro-dias em 140.816.192 de quadro. Dividir por 3.698.561 postos-dia de projeto dá 4,21 engenheiros por projeto ativo, média ponderada por duração. Projetos simultâneos no pico anual médio foram 3,28, 5,53 e 8,79. A ocupação por área segue a ordem dos centros do modelo, com uso de 11,22%, 6,93%, 5,45%, 1,13%, 2,38%, 8,95% e 4,65%. Inclui o híbrido quando mantido na Bronze. Não há nível por dia de cada centro. O quadro de fim de ano é posterior ao fechamento do mercado de pessoal.

Em 691.873 dias-componente sem projeto, 433.462 tinham indicação de reserva mínima, 75.198 de dívida, 61.707 de centro ausente, 32.411 de quadro ausente, 8.407 de lotação de projetos, 1.942 de ocupação e 144 de vaga de engenheiro. Outros 21.120 já estavam em andamento. É a última avaliação conhecida, repetida enquanto a situação não muda. O rótulo de ocupação também serve de valor inicial até a seleção. Não representa contagem individual de recusas com capacidade comprovada.

A folha de engenharia registrada soma US$ 60,75 bilhões reais nas duas sementes. Não multiplicamos a folha pela ociosidade média. Salários, pessoas transferidas em projetos em curso e dias ocupados não estão vinculados. [Quadro e obras](tabelas/quadro.csv) discrimina saldos, contratações gerais e gastos. O código escolhe obras elegíveis pelo nível mais ruído, sem retorno industrial projetado. Isso não permite qualificar cada ampliação como indevida. [Pessoal por equipe](tabelas/pessoal.csv).

## 7. Crise, insolvência e recuperação

Há 212 **anos-equipe** com insolvência entre 81 das 84 identidades. Uma flag anual não conta múltiplas liquidações no mesmo ano. Dez identidades tiveram um episódio, 31 tiveram dois, 22 tiveram três, 16 tiveram quatro e duas tiveram cinco. A mediana dos 131 intervalos entre registros foi 26 anos, mínimo um. [Histórico por identidade](tabelas/identidades.csv) · [Intervalos](tabelas/recorrencia.csv).

A crise é registrada quando a obrigação mais antiga atinge 90 dias antes da tentativa de quitação. A sequência inclui vendas, crédito limitado a 30% da garantia menos principal aberto e pagamentos ordenados. Se após pagar ainda houver atraso de 120 dias, ocorre liquidação. Preservam-se apenas as quatro instalações básicas limitadas pela divisão. A diferença patrimonial gera 60% do valor, há perda de reputação e o déficit residual é financiado em 36 meses. Juros mensais de 1%. O gatilho gravado aos 90 dias nas linhas insolventes foi parcela em 70, multa em 67, manutenção em 38, fornecedor em 22 e salário em 15. O comprovante que restou aos 120 dias pode ser outro.

**Antecedentes.** Dos 205 rebaixamentos, 97 coincidiram com insolvência. Dos 205 acessos, nenhum. O desempenho anterior já era diferente. Os 97 rebaixados insolventes disputaram em média 10,73 GPs antes e 1,51 naquele ano. Em 82 casos não houve receita de patrocínio por largada. A mediana de multas foi US$ 25,93 milhões e a dívida anterior mediana US$ 10,59 milhões. Nos outros 108 rebaixamentos, os valores foram US$ 10,74 e 9,31 milhões. Todos os 212 anos insolventes tiveram multas, 203 tiveram crédito e 209 tiveram receita de liquidação. Ausência de receita efetiva não mede a receita contrafactual perdida.

**Exemplo.** 530001, ID 0, ano 21, Gold para Silver. Dez GPs no ano anterior, nove no ano do evento e zero no seguinte. A obrigação inicial foi multa. O ano registrou US$ 43,35 milhões nominais em multas, US$ 73,23 milhões de liquidação e dívida final de US$ 13,61 milhões. No mesmo mundo, ID 1, ano 30, Gold para Silver, o antecedente foi parcela e os GPs passaram de 12 para zero. A receita de liquidação foi US$ 169,07 milhões nominais. O saldo positivo após vender patrimônio não demonstra liquidez antes da crise.

![Presença após insolvência](graficos/recuperacao.png)

Todas as 212 linhas terminaram com pelo menos um centro útil ausente. No ano seguinte, 101 com centros completos disputaram 18,17 GPs e 108 com falta disputaram 13,21. Três observações estão censuradas pelo ano 100. As cinco reincidências no ano seguinte pertencem ao segundo grupo. A própria recuperação de caixa permite reconstruir centros. Portanto a diferença de 4,96 GPs é associativa e pode refletir seleção. [Ocorrências e despesas](tabelas/insolvencias.csv) · [Ano civil anterior](tabelas/ano_anterior.csv) · [Pressão financeira](tabelas/pressao.csv). Os 12 meses móveis anteriores, reservas na data da liquidação e componentes exatos não foram retidos.

## 8. Mudanças regulamentares e de divisão

O novo ciclo começa em 6, 11 e assim por diante até 96. Nas 22.444 adaptações o desempenho normalizado caiu exatamente à metade no agregado de cada equipe-ano. A confiabilidade recebe fator 0,6, arredondado. D54 preserva a versão adaptada fabricável e dispensa o piso. Não há cobrança específica de adaptação. Os gastos seguintes misturam recuperação e trabalho ordinário.

A variável obsoletas soma zero porque observa sobressalentes antes de recolher os carros. Não é medida do total vendido. O fluxo de abertura recolhe e vende todo o inventário nas mudanças. O saldo físico anterior conciliou com o inicial seguinte. Foram 44.952 peças retiradas na fronteira de regulamento, já incluindo mudanças concomitantes, e 10.251 em trocas isoladas de divisão. [Reconciliação por evento](tabelas/fronteiras.csv).

| Mudança | Casos | GPs antes | GPs depois | Insolvências |
|---|---:|---:|---:|---:|
| Apenas regulamento | 1.522 | 19,15 | 19,64 | 20 |
| Promoção isolada | 168 | 23,39 | 19,57 | 0 |
| Promoção e regulamento | 37 | 23,14 | 22,24 | 0 |
| Rebaixamento isolado | 168 | 11,15 | 2,52 | 77 |
| Rebaixamento e regulamento | 37 | 10,95 | 10,43 | 20 |

Trocar de divisão reinicializa a biblioteca com lacunas. Se o regulamento também mudou, a adaptação pode preencher tipos comuns. As habilidades de área são multiplicadas por 0,8. Os grupos diferem antes da mudança e a diferença não estima benefício causal de sincronizar eventos.

Em 19 mudanças, a queda média do desempenho fabricado foi 16,65 pontos Bronze, 17,31 Silver e 18,47 Gold. As divisões voltaram ao patamar anterior dentro do ciclo em 9, 8 e 10 ocasiões, respectivamente. O contador de projetos registrou 10.004 recuperações, em média 880 dias entre as observadas, sem garantia de recuperação de posição esportiva. A janela dos seis GPs finais limita reservas. O código não mostra fabricação de futuras versões regulamentares antes da virada. [Retomada tecnológica](tabelas/retomada.csv) · [Posições, pontos e movimentos](tabelas/movimentos.csv).

## 9. Perfis administrativos e tempo

Padronização descritiva com peso de 1/2 por semente e 16/42, 14/42 e 12/42 por divisão. Os perfis mudam após crises e sequências de caixa alto. O perfil do fechamento pode ser consequência de anos anteriores. Não há distribuição aleatória permanente. O perfil adicional de estresse não compõe A0.

| Perfil | M1 | GPs | Insolvência anual | Ganho por projeto | US$/km industrial | Extras/viagem | Estoque final¹ |
|---|---:|---:|---:|---:|---:|---:|---:|
| Agressiva | 86,45% | 19,41 | 2,96% | 2,24 | 1.157 | 3,51 | 2,08 |
| Comercial | 83,42% | 18,07 | 2,01% | 2,98 | 1.188 | 2,97 | 1,95 |
| Conservadora | 86,04% | 19,06 | 1,59% | 2,66 | 1.169 | 3,34 | 2,06 |
| Equilibrada | 86,82% | 19,37 | 2,47% | 2,50 | 1.184 | 3,53 | 2,09 |
| Formadora | 86,59% | 19,24 | 2,51% | 2,42 | 1.173 | 3,37 | 1,99 |
| Inovadora | 86,53% | 19,14 | 2,97% | 2,39 | 1.166 | 3,30 | 2,01 |

¹ Sobressalentes registrados no encerramento, todas as condições disponíveis no arquivo. Volume não demonstra adequação do tipo. A equilibrada liderou presença em sessões e a agressiva em GPs e menor custo por km. A conservadora combinou menor insolvência com maior caixa médio padronizado, US$ 28,13 milhões. A comercial teve maior ganho médio priorizado e menor presença. A inovadora ficou muito perto da agressiva em insolvência. Não há amostra de decisões admissíveis recusadas para ordenar erros de IA por perfil, nem evidência de perfil inviável por construção. [Bruto](tabelas/perfis.csv) · [Padronizado](tabelas/perfis_padronizados.csv) · [Mudanças](tabelas/mudancas_perfil.csv).

| Janela | GPs Bronze | Silver | Gold | Insolvência Bronze | Silver | Gold |
|---|---:|---:|---:|---:|---:|---:|
| 1 | 23,56 | 20,11 | 17,00 | 0% | 0% | 0% |
| 2–5 | 22,35 | 22,83 | 21,43 | 0,8% | 0% | 0% |
| 6–10 | 19,24 | 20,91 | 20,68 | 3,1% | 0% | 0% |
| 11–20 | 18,05 | 17,84 | 20,15 | 3,4% | 2,5% | 0% |
| 21–50 | 18,47 | 18,59 | 19,71 | 5,0% | 1,9% | 0,6% |
| 51–100 | 18,66 | 18,73 | 19,80 | 5,1% | 2,6% | 0,2% |

A Gold tem dificuldade já na abertura, seguida de recuperação. A maior queda inicial da Bronze coincide com a janela da primeira mudança de regulamento. A Silver atinge o mínimo entre 11 e 20. A tabela de fronteiras mostra que a mudança isolada não basta para explicar a queda de longo prazo. [214 combinações observadas de janela, semente, categoria e perfil](tabelas/janelas.csv). As duas células sem observação não são zeros. [Capacidade por janela](tabelas/capacidade_janela.csv) e [materiais por janela](tabelas/materiais_semente.csv) não têm identificação de perfil.

## 10. O que permanece em aberto

A evidência identifica regras e limites matemáticos e descreve sequências. A atribuição de uma corrida ou insolvência evitável exige o estado simultâneo dos recursos. Dentre os fluxos originais, o processo de redução removeu eventos, unidades, MED-02, projetos e estoque após guardar hashes. O retrato de tamanho no ano 30 não é um estado recuperável. Os dados temporários do ensaio anterior a D124–D125 e os diagnósticos do EXP-A não substituem eventos IND30. Ver [inventário](tabelas/eventos_indisponiveis.csv). Os [testes propostos](PROBLEMAS-PRIORIZADOS.md) são sugestões, sem execução ou autorização presumida.
