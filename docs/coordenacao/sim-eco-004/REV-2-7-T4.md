# Rev. 2.7 — especificação experimental do braço T4 (D105–D112)

14/12/2026. Arquivo novo; não altera `ESPECIFICACAO.md`, `REV-2-5-T2.md`, `REV-2-6-PISO-QUALIDADE.md` nem hashes anteriores. Decisões e conferência: `docs/coordenacao/ECO-003-T4.md` (leituras R1–R9, provisórias). Em divergência, **este arquivo prevalece quanto à T4**; a D111 **substitui** a leitura provisória "projetos iniciais isentos" da rev. 2.6.

## 1. Braço
**T4 = T3 + D105–D112.** Base: PR #100, commit `78b952b932acaa14f158e7a85eade55ff7e76857` (T3, publicada em `fase27`; 8 mundos: M1 95,52%, M2 43,67%, D26-A 8/8). Nada mais muda: receitas, prêmios, patrocínios, teto, inflação, salários, preços, fórmulas de desenvolvimento, D92–D104 (exceto D111), D88–D91, D63, D26 e metas M1–M3 ficam como na T3.

**Interruptores.** Cada decisão entra por um interruptor próprio (`t4_d105` … `t4_d112`). **Todos desligados = T3 byte a byte** (incluindo a isenção D10 da T3, que só cai com `t4_d111` ligado).

## 2. Escala e execução
A0 V2, **128 mundos**, 100 temporadas, 42 equipes, sementes **530001–530128**. Os mundos 530001–530008 são os mesmos da T3 (comparação direta). Execução em lotes com retomada, telemetria por mundo, saída reduzida (sem dados brutos além do necessário).

**Portão (sementes 530001–530002), nesta ordem:**
1. **Regressão T3:** interruptores desligados reproduzem byte a byte as saídas publicadas da T3 (hashes de `fase27`).
2. **Determinismo T4:** interruptores ligados, duas execuções idênticas byte a byte.
3. **D26-A** da T4 nas duas sementes, verde.
Portão aprovado → **rodada integral automática** das 128 sementes (as duas do portão podem ser reaproveitadas). Portão reprovado em qualquer item → **parar e reportar**, sem iniciar a integral. **Falha em D26-B ou nas metas M1–M3 não interrompe a execução**: reportar. **Sem calibração, sem ajuste de parâmetro, sem recomendação de regra.**

## 3. Especificação por decisão

### D105 — validade dos projetos (R1–R3)
`project_valid(state, comp, day) -> bool`. Versão atual é **vencida** quando: dia ≥ 1/fev **e** concluída em temporada anterior **e** nenhum desenvolvimento do componente concluído na temporada corrente **e** não for adaptada D54 (R2). Vencida: **não inicia fabricação de unidade nova** (D53 suspensa nesta parte); fabricações já em andamento, estoque e encomendas seguem; peças físicas **não** são descartadas. Ano 1: abertura vale como temporada 1 (R3). `dev_obligation(state, comp, day)`: de 1/fev, se a versão está vencida (ou adaptada) e não há desenvolvimento em andamento, iniciar desenvolvimento **respeitando** centro habilitado, capacidade, prazo e caixa (D37 e D107); se não puder, registrar o motivo (`sem_centro`, `sem_capacidade`, `sem_caixa`, `sem_material`) e comprar.

### D106 — pagamento antecipado (R4–R6)
`prepay_season_services(state, day1)` no 1º dia da temporada: cobra **frete = E1 × 24 GPs**, **marketing = nível planejado × 24 GPs**, **pneus = 50%** do previsto (D32/D43), com I(t) do ano; cria `service_credit[freight|marketing|tires]`. Por GP: consumo debita o crédito; cobra só a diferença (empresa acima de E1, nível acima do planejado, pneus além do antecipado, compra emergencial, pedido extra). **Teto: conta no consumo**, não no pagamento (R5). Fim da temporada: crédito não consumido devolvido ao nominal (R6). Sem caixa: frete → marketing (nível 1, D27) → pneus; o resto vira obrigação pela D27. `committed_reserve` (D37) conta só o saldo **não pago**; combustível continua só travado. Auditoria: soma do pago + diferenças = custo real do serviço; **nenhuma cobrança duplicada**. Jogador/proxy: mesma regra.

### D107 — planejamento industrial (R7)
`industrial_budget(state, day)`: orçamento anual de desenvolvimento, materiais, fabricação, reposição e testes = soma das necessidades previstas (D105/D110 desenvolvimentos obrigatórios, D108 reposições e fabricações previstas, materiais, testes previstos), recalculado todo mês, limitado pelo dinheiro livre e pela margem do teto. **Sem percentual obrigatório.** Percentual de engenharia da D28 deixa de valer; instalações, pessoal, academia e marketing são **renormalizados** sobre o dinheiro livre restante. Reserva em meses do perfil (D28) inalterada.

### D108 — planejamento diário
`forecast_component_needs(state, day) -> dict[tipo → quantidade e prazo]`, diária, horizonte = **próximos 6 GPs** e prazo de reposição (fabricação, compra, trânsito). Usa **o modelo de desgaste e falha já existente** (km por GP, vida teórica × condição, confiabilidade, durabilidade), estoque, materiais, pedidos em trânsito, projetos válidos (D105) e capacidade livre. **Sem parâmetro novo**; a fórmula usada deve ser descrita no relatório. Alimenta D107, D109, D110 e D64.

### D109 — fabricar × comprar (revisa D60)
`source_choice(state, comp, need)`: para cada opção viável (fabricar com a versão atual, nova, usada), `custo_por_km_útil = (preço + frete + materiais) ÷ (km_vida_esperada × (1 − p_falha))`, com `km_vida_esperada = min(vida_teórica × condição/100, km até a mudança regulamentar)`, `p_falha` do modelo existente para esse km e a confiabilidade da peça. **Desempenho**: fator multiplicativo `desempenho_norm da opção ÷ média das opções comparadas no momento` (sem constante nova). **Viabilidade**: prazo (chega antes da necessidade da D108), materiais, capacidade. A fabricada usa os atributos esperados da versão atual **já com o piso** (D104). **Sem bônus nem desconto à fabricação**: empate (dentro de 1%) → chega antes; persistindo → ordem fixa dos identificadores. Substitui a D60 e o "≤" da D64; D59, D92–D95 e preços permanecem.

### D110 — prioridade de desenvolvimento
Ordem estrita, dentro de cada nível pela maior distância ao alvo: (1) componente de fabricação obrigatória (motor, câmbio, ERS, D90) sem projeto válido; (2) projeto adaptado (D54); (3) componente com necessidade nos próximos GPs (D108); (4) menor confiabilidade (distância à referência do catálogo); (5) menor desempenho normalizado; (6) melhoria de componente competitivo. Substitui a escolha por "ganho estimado/custo" da especificação. Respeita centro, capacidade, prazo, caixa (D107).

### D111 — D104 sem exceção D10
`apply_quality_floor(attrs, *, adapted: bool)`: **só `adapted` (D54) escapa do piso**. Projetos de abertura passam a levantar as **novas** unidades a 40; unidades iniciais existentes **não mudam**. Remover o argumento e o marcador `excecao=d10`; manter `excecao=d54`. Idempotência e sem retroatividade como na rev. 2.6. Complexidade livre.

### D112 — instalações (R9)
`facility_expansion_gate(state, tipo)`: antes de obra, medir utilização atual (ocupação dos postos de fábrica, centros, testes, almoxarifado), gargalos (fila ou ociosidade do tipo) e demanda futura (D107/D108, 12 meses). **Só amplia** se demanda prevista > capacidade, ou se há gargalo medido; investimento produtivo (fábrica, sete centros, túnel, supercomputador, almoxarifado) antes do não produtivo (sede, garagem, treinamento). **Sem limiar novo.** Registrar cada decisão (tipo, utilização, gargalo, demanda, resultado).

## 4. Testes (TT1–TT24)
TT1 interruptores desligados = T3 byte a byte; TT2 determinismo T4; TT3 D105: versão vencida em 1/fev não inicia fabricação nova e não descarta peças físicas; TT4 D105: desenvolvimento concluído na temporada substitui; TT5 adaptada não vence em 31/jan; TT6 obrigação de iniciar desenvolvimento em fevereiro, com motivo registrado quando impedida; TT7 ano 1; TT8 D106: cobrança do 1º dia (frete, marketing, 50% pneus); TT9 sem duplicidade (pago + diferenças = custo real); TT10 teto conta no consumo; TT11 devolução nominal do crédito residual; TT12 sem caixa: ordem frete → marketing → pneus; TT13 D37 sem dupla contagem; TT14 combustível só travado; TT15 D107 sem percentual obrigatório e renormalização; TT16 D108 usa o modelo existente, sem parâmetro novo; TT17 D109 sem bônus à fabricação (simetria: trocar rótulos fabricar/comprar não muda a escolha); TT18 D109 vida útil limitada pela mudança regulamentar; TT19 D110 ordem estrita; TT20 D111 só D54 abaixo de 40, unidades iniciais intactas, novas ≥ 40; TT21 complexidade livre; TT22 D112 não amplia sem demanda ou gargalo; TT23 jogador/IA, mesma regra; TT24 conservação de caixa e peças (T1), sem lucro por revenda (T2) e demais testes da rev. 2.4 inalterados. Suíte completa, incluindo TQ1–TQ12 (TQ13 substituído por TT20).

## 5. Medições (sem alterar regra)
**D105:** dias por componente sem projeto válido; fabricação bloqueada (quantidade, tipo, categoria); desenvolvimentos iniciados em fevereiro e motivos de impedimento; compras externas por projeto vencido. **D106:** valor antecipado por categoria e ano; caixa do 1º dia; equipes sem caixa para o pagamento antecipado; crédito devolvido; confirmação de ausência de cobrança duplicada. **D107:** orçamento previsto e gasto por item. **D108:** previsão contra reposição real. **D109:** M2 e participação da fabricação por categoria; escolhas por faixa de custo por km útil; empates. **D110:** log de ordem. **D111:** levantamento do piso em unidades de projetos iniciais; unidades abaixo de 40 só por D54. **D112:** obras (tipo, utilização, gargalo, demanda) e ocupação média de fábrica (T3: 94,38% de ociosidade na T2). **Metas:** M1–M3, D26-A e D26-B, D85, confiabilidade e desempenho da fabricada contra a nova externa por posição do ciclo; lado a lado com T3, T2 e C3 nos mundos 530001–530008.

## 6. Entrega
Relatório do coordenador, tabelas, `SHA256SUMS`, versão do código e dos interruptores; publicar o **pacote reduzido** na branch do PR #100. Sem merge, build, APK ou alteração de código de produção.
