# ECO-003 — D144–D151: planejamento de matéria-prima e estoque
15/12/2026. Aprovação expressa do criador “Aprovado, próximo tópico” em resposta às oito propostas D144–D151. Base IND30 e auditoria fase31 @ a79a413661826c70e867c0d29ecdfb89e2ce1ba9; complementa D126–D143. Registro experimental [E], sem autorização de execução, merge, build ou promoção ao GDD.

## D144 — Planejamento anual
Na abertura da temporada, estimar matéria-prima necessária para projetos (primeira unidade D137–D143), peças instaladas, condição e durabilidade, quilometragem, reposições, estoque, regulamento e capacidade financeira. Planejar aquisição por datas, não comprar necessariamente tudo de uma vez. Reavaliar com calendário e necessidades.

## D145 — Meta mínima de matéria-prima por perfil
Equivalentes de um carro: agressiva 0,5; inovadora 1; equilibrada 1; comercial 1; formadora 1,5; conservadora 2. Quantidade inteira arredondada para cima, usando consumo regulamentar de um carro: Bronze 39, Silver 62, Gold 79.
| Perfil | B | S | G |
|---|---:|---:|---:|
| Agressiva | 20 | 31 | 40 |
| Inovadora | 39 | 62 | 79 |
| Equilibrada | 39 | 62 | 79 |
| Comercial | 39 | 62 | 79 |
| Formadora | 59 | 93 | 119 |
| Conservadora | 78 | 124 | 158 |
Meta de planejamento, não obrigação de compra que provoque insolvência. Mistura de classes conforme estratégia e recursos, sem quota de qualidade. Não modificar quantidades dos componentes.

## D146 — Aquisição preventiva
Permitir aquisição antecipada de materiais destinados a fabricação preventiva, observando D126–D131, caixa, teto, contratos, prazos e capacidade de armazenagem. Não depender exclusivamente de compra emergencial. Conciliar fornecedor contratado e compra avulsa, sem criar descontos, entregas instantâneas ou novas regras de preço. Preservar regras de fornecimento vigentes; explicitar lacunas do simulador.

## D147 — Meta de sobressalentes
Manter duas unidades por tipo regulamentar (B 26, S/G 30). Considerar estoque utilizável e pedidos com entrega tempestiva para cobertura, não confundir estoque físico com pedido. Preservar restrições regulamentares existentes, inclusive suspensão no fim de ciclo conforme base, até decisão específica sobre transição. Não fabricar sem demanda apenas para atingir métrica, nem ignorar prioridades de D134. Meta subordinada a viabilidade financeira e física.

## D148 — Prioridade pela vida restante
Faixas auxiliares de condição: 81–100 baixa; 61–80 normal; 41–60 moderada; 21–40 alta; 1–20 urgente; zero substituição obrigatória. Para atributos contínuos, interpretação operacional: intervalos (80,100], (60,80], (40,60], (20,40], (0,20], zero. A previsão de quilômetros úteis restantes prevalece sobre percentual de condição; componente que não suporta próximo GP tem prioridade D134 correspondente. Não alterar desgaste, durabilidade ou risco.

## D149 — Horizontes simultâneos
Temporada completa: orçamento, projetos, compras e contratos. Seis próximos GPs: previsão de consumo, compra, projeto e produção. Dois próximos GPs: garantir disponibilidade dos dois carros e reposição. Reavaliar diariamente e após eventos relevantes, em consonância com D131. Não reintroduzir demais regras T4.

## D150 — Prazos encadeados
Planejar conjuntamente fornecimento, desenvolvimento incluindo primeira unidade, fabricação adicional, montagem e logística. Programar início para cumprir data de necessidade, descontando pedidos que chegam a tempo; registrar impossibilidade sem fabricar retroativamente. Não alterar prazos ou custos vigentes.

## D151 — Cobertura líquida
Descontar recursos utilizáveis e compatíveis disponíveis, reservados, em produção e em trânsito na data de necessidade, sem dupla contagem entre estados ou demandas. Material empenhado não atende outra ordem; estoque e pedido para mesmo carro/posição contam uma vez; primeira unidade D137 entra na cobertura apenas quando entregue ou prevista a tempo. Conciliar D130.

## Testes e métricas
Testar metas dos seis perfis, arredondamento, compras preventivas respeitando caixa e teto, falta de material, datas de fornecimento e montagem, reserva única, pedidos atrasados, primeira unidade, condição versus km restante, estoque por tipo e fim de ciclo. Medir dias sem matéria-prima, compras avulsas, atendimento da meta por tipo, faltas, uso fabril, estoque obsoleto, custo e presença. Conservação, determinismo e regressão. Sem novas regras de preços, capacidade industrial ou desgaste.
