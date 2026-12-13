# SIM-ECO-004 — Especificação congelada

**Revisão 2.2 · 12/12/2026 (2.2: §21 qualidade das peças por origem D57–D61, piloto C4; 2.1: §19 simplificação de projetos D53–D56 e §20 rodada integral A0 com 128 mundos e relatórios, autorização do criador de 16:58; 2.0: §18 almoxarifado nível 1 = 200 vagas, mercado de peças usadas e medição da origem das peças, D50–D52; 1.9: §17 D43; 1.8: §16 D41/D42; 1.7: §15 D40; 1.6: §14 D39; 1.5: §13 decisões D34–D38 após diagnóstico e auditoria AUD-SIM-ECO-004; 1.4: §12 funções adicionais de contrato e tabela salarial, apontadas pelo FEM-CCD P-CCD-01/05/06/07/08 — acréscimo, sem alterar regras; 1.3: §11 esclarecimentos DIV-01..04, SAT-01..11, L01..L15 da revisão completa do FEM-CDX; 1.2: limites regulamentares no sorteio inicial, saturação de probabilidades e atributos, limites na mudança de regulamento — apontados pelo FEM-CDX; 1.1: harmonização apontada pelo FEM-CDX — gatilho de crise da D28; limite do túnel conforme D25; parcela de GP por carro conforme D22) · Coordenação FEM-CCH · Criador: Luis Paulo**
**Status:** [E] experimento autorizado, sem efeito normativo de produção. Sem merge, main, APK ou alteração de permissões.
**Arquivos de parâmetros:** [`catalogo-atributos.json`](catalogo-atributos.json) (77 atributos específicos + peso, faixas B/S/G, pesos das 5 capacidades) e [`catalogo-pistas.json`](catalogo-pistas.json) (49 pistas sintéticas).
**Fontes:** decisões `ECO-003-D01..D33` e resoluções por fonte em [`../ECO-003-DECISOES.md`](../ECO-003-DECISOES.md); GDD-CONSOLIDADO (main `1cff3aa`); DECISOES-VIGENTES (PR #78); catálogo [`catalogo-atributos.json`](catalogo-atributos.json).
**Modelo de execução (decisão do criador, 11/12/2026 20:46, "Opção 2"):** FEM-CDX implementa e executa; FEM-CCD escreve, sem ver o código do FEM-CDX, a suíte de testes de contrato e depois audita código e dados.

Em qualquer divergência entre esta especificação e o registro `ECO-003-DECISOES.md`, prevalece o registro; o executor **para e reporta**, não escolhe.

---

## 0. Convenções

- Dinheiro: inteiro em centavos de USD (`int64`). Arredondamento bancário (meio para o par) **uma única vez** por valor calculado, sempre a partir do valor-base × fator (D21).
- Inflação: `I(t) = 1,03^(t−1)`, t = temporada (1-indexada).
- Atributos 0–100: `float` com 1 casa decimal ao persistir; cálculo interno em `float64`.
- Categorias: `B`, `S`, `G`. Grid 16/14/12. 24 GPs por categoria/ano. Pré-temporada 1/jan–28/fev; GPs março–dezembro (calendário do LAB-005 / `EVENT_MONTH` do #87).
- RNG: `numpy.random.SeedSequence(semente_mundo)`; fluxos independentes derivados por `(ano, tipo_evento, id_entidade)` via `spawn_key`. Nenhum fluxo é compartilhado entre entidades. Mudar a ordem de iteração não pode mudar resultados.
- Python 3.12, NumPy e pandas com versões fixadas em `requirements.txt`; registrar versões no relatório.
- Igualdade jogador/IA: a equipe "jogador" (ID 0, estreante Bronze) usa exatamente as mesmas funções de decisão da IA, com perfil `equilibrada`.

- **Saturação geral:** depois de qualquer cálculo ou alteração, todo atributo de peça fica em [min, max] do catálogo da categoria vigente; atributos de pessoas, conhecimento, condição, fadiga e reputação ficam em [0, 100]; atributos de pessoas nunca passam do potencial; toda probabilidade fica em [0, 1]. Saturar não substitui a regra específica: se uma regra puder gerar valor fora da faixa com entradas válidas, reportar.

## 1. Universo inicial

| Item | Regra | Decisão |
|---|---|---|
| Idades | B: 0:3, 1:1, 2:2, 3:1, 4:3, 5:2, 6:1, 7:2, 8:1. S: 1–5:3, 6–10:4, 11–15:7. G: 6–10:3, 11–15:4, 16–20:5. Inteiro uniforme na faixa | D02, D11 |
| Perfis | 7 por perfil (inovadora, conservadora, agressiva, formadora, comercial, equilibrada), sorteio sem reposição; jogador = equilibrada (conta entre os 7) | D28 |
| Instalações | Mínimos B1/S3/G5 nas 4 básicas. Cada ano de idade = 1 incremento: grupo pelos pesos do perfil (D28/D11), dentro do grupo 50% nova/50% +1 nível; teto na abertura B3/S5/G7 (almoxarifado ≤5); sem centro híbrido na Bronze; sem opção válida → sortear outro grupo | D11 |
| Ativos | Idade ≥1: instalações, componentes e pessoal pré-existentes sem desembolso; patrimônio das instalações = custo de construção acumulado. Idade 0: paga instalações mínimas no dia 1 (Bronze 1,4 mi × I(t)). Ninguém tem dívida, estoque ou fornecedor de materiais | D08 |
| Caixa | 8% do teto normal (B 2,0 / S 6,0 / G 16,0 mi × I(t)); estreante Bronze +5,0 mi × I(t); teto da estreante no 1º ano +2,0 mi × I(t) (só margem) | D05, D01, D07 |
| Componentes | Por carro: B 8 de 13, S/G 9 de 15. Faltam asa dianteira, asa traseira, assoalho, sidepods, cobertura (+ freios em S/G). Atributos conforme §4.1. Condição 100 | D03, D09, D10 |
| Pessoal | §3 | D14, D18 |
| Contratos | Investidor e 7 patrocinadores ofertados no dia 1 (§2.3–2.4) | D03 |

## 2. Economia

### 2.1 Teto e custos
- Teto normal B/S/G = 25/75/200 mi × I(t). Custos percentuais sempre sobre o teto normal (D07).
- Dentro do teto: desenvolvimento, fabricação, materiais, salários de engenharia/fabricação/operação, logística, combustível, pneus, adicional expresso (D12).
- Fora do teto: instalações (construção, melhoria, manutenção), pilotos, demais setores, marketing.
- Logística por GP: **ver §14 (D39, transportadoras E1–E5)**; a regra fixa da D29 foi substituída.
- Combustível por GP = litros consumidos × preço/L, com preço/L calibrado para que um GP com modo 100% e distância de referência custe teto × {2; 2,625; 3}% ÷ 24 (D29).
- Pneus: preço por jogo B macio 2.950, médio/intermediário 2.800, duro 2.385, chuva 2.950; ×3 S, ×8 G, × I(t). Compra por piloto/evento: 7–10 secos (≥1 de cada composto) e 8–10 de chuva (≥3 intermediários, ≥3 chuva); não usados passam ao evento seguinte; usados descartados; emergência 2× (D32).
- Marketing: níveis 1–5 = {5; 7,5; 10; 12,5; 15}% B, {7,5; 11,25; 15; 18,75; 22,5}% S, {10; 15; 20; 25; 30}% G do teto ÷ 24 por GP; fora do teto; efeito em reputação conforme #87 (`POS_REP`/`NEG_REP`). Na fase de Restrição, nível 1 (D27).
- Custo legado por GP: **eliminado** (D29).

### 2.2 Inflação (D21)
Corrigidos por I(t): teto, TV, prêmios, preços (instalações, materiais, peças, testes, pneus, adicional expresso), salários de referência, novas ofertas, reserva de promoção, valores de abertura. Fixos: contratos em vigor, parcelas de empréstimo, multas sobre contrato vigente, históricos.

### 2.3 Investidores (D06, D24)
- Referência por braço (§8). Perfis de oferta e metas da tabela do GDD; elegibilidade por reputação (ambicioso ≥30, elite ≥50).
- Redutor por caixa livre / teto normal: ≤25% → 100%; >25–50 → 90%; >50–100 → 75%; >100–150 → 50%; >150–200 → 25%; >200 → 10%. Caixa livre = caixa − obrigações vencidas − folha do mês − 2 × custo do próximo GP.
- **1º contrato de cada equipe:** caixa livre para o redutor desconsidera `min(caixa livre, capital D05 + bônus D01)`.
- Aporte pago integralmente no início de cada temporada do contrato. Multa por posições abaixo da meta: 5/10/20/30/40/50/60/65% (1…8+); bônus 5% por posição acima, máximo 25%; base = aporte anual; liquidação no encerramento após prêmios.

### 2.4 Patrocínios (D22)
- 7 espaços; valor = referência GDD × (0,75 + 0,005·R) × I(t); duração 1–3 sorteada (#87).
- Divisão assinatura/GPs/fim: B 45/40/15, S 35/50/15, G 25/60/15.
- Parcela de GP = (parcela GPs)/24 por GP, dividida igualmente entre os dois carros; cada carro que não larga faz a equipe perder a metade correspondente daquele GP, em todos os espaços.
- Parcela final: meta cumprida 100%; −20% por posição abaixo até 0; +5% por posição acima até +25%.
- Meta = posição de construtores anterior + {−1, 0, +1} conforme espaço (`arange(7)%3−1`); estreante sem histórico: 12º (B).

### 2.5 Receitas públicas
TV B/S/G = 3,5/8,1/16 mi × I(t) no início da temporada (S2–S4). Prêmios de construtores lineares (GDD) e individuais (GDD), × I(t), pagos após classificação oficial.

### 2.6 Crédito e insolvência (D27)
- Crédito GDD: 1%/mês, 12/24/36 meses, parcela `P = L·0,01/[1−1,01^(−n)]`, dívida agregada ≤30% das receitas contratuais garantidas anuais.
- Ordem de pagamento: salários → manutenção/fornecedores → parcelas → multas.
- Fases pela obrigação vencida mais antiga: Alerta 0–29 dias; Restrição 30–119; Insolvência no dia 120.
- Alerta: bloqueia novos projetos, novas instalações e contratações (salvo reposição obrigatória). Restrição: + marketing nível 1, compras não essenciais bloqueadas, funcionário com salário atrasado pode rescindir sem multa (probabilidade mensal 20% por funcionário afetado, hipótese de calibração registrada).
- Insolvência (dia 120): jogador → registrar evento de fim de carreira (Bronze) ou rebaixamento/fim (S/G) e **continuar a simular a equipe como IA** para manter o universo, com marcador. IA → vende instalações acima do mínimo (60% do investimento corrigido), materiais (70%), peças excedentes; refinancia saldo restante em 36 meses (fora do limite de 30%); reputação −10.

### 2.7 Encerramento da temporada
Ordem GDD: classificação → prêmios → multas/bônus → envelhecimento → transições → novos contratos → nova temporada. Promoção conforme GDD + DESIGN-001; IA elegível aceita.

## 3. Pessoas

### 3.1 Atributos (D13)
| Função | Atributos |
|---|---|
| Engenheiro de projeto | aerodinamica, carroceria, potencia, hibrido, transmissao, chassi_suspensao, auxiliares, inovacao, precisao, produtividade |
| Engenheiro de corrida | acerto, estrategia, analise_dados, comunicacao |
| Técnico de fabricação | precisao, velocidade, montagem, reparo |
| Mecânico | velocidade, precisao, trabalho_equipe, manutencao |
| Comercial | negociacao, relacionamento, imagem |
| Administrativo | planejamento, contratos |
| Desenvolvimento de pilotos | treinamento, observacao, mentoria |
| Piloto | 16 do GDD |

Cada atributo tem valor atual e potencial (≥ atual, ≤100). O "jogador" vê estimativa com erro uniforme ±(5 × (1 − observacao_media/100)), mínimo ±1.

**Efeitos (intensidades congeladas):**
- Engenharia → D30. Precisão → D25. Produtividade: prazo de desenvolvimento × (1 − 0,15 × (produtividade_média − 50)/50), além da redução por número de engenheiros do GDD (máx. 30%).
- Técnico: variação por unidade ±3% × (1 − precisao/100); prazo de fabricação × (1 ± 0,20 × (50 − velocidade)/50); recuperação de reparo 15% + 5% × reparo/100.
- Mecânico: tempo de pit = 2,5 + 2,5 × (1 − média(velocidade, trabalho_equipe)/100) s; probabilidade de erro por parada = 4% × (1 − precisao/100) + 1%, erro = +U(1,8) s; montagem ±20% por manutencao.
- Engenheiro de corrida: fatores de acerto e estratégia de §5.2 = (acerto ou estrategia)/100.
- Comercial: valor ofertado por patrocinadores × (0,95 + 0,10 × negociacao/100); chance de renovação + 0,10 × (relacionamento − 50)/50; ganho de reputação por evento × (0,9 + 0,2 × imagem/100).
- Administrativo: erro da projeção de caixa usada pela IA ±15% × (1 − planejamento/100); aceitação de propostas a funcionários + 0,05 × (contratos − 50)/50 na nota D16.
- Desenvolvimento: ganho dos jovens × (0,5 + treinamento/100); erro de estimativa por observacao; ganho de pilotos ≤23 titulares × (0,9 + 0,2 × mentoria/100).
- Pilotos: ritmo §5.2; fadiga D20; erros conforme GDD.

### 3.2 Quadro inicial (D18)
Capacidade 100%: sede 4/NV (½ comercial, ½ administrativo, arredondar comercial para cima), fábrica 3/NV técnicos, garagem 6/NV mecânicos, treinamento 2/NV desenvolvimento (máx. 8). Engenheiros de projeto = max(2, arred(0,6 × 5 × Σ níveis dos centros)). 2 engenheiros de corrida, 2 titulares, 1 reserva. Contratos restantes U{1,3} (estreantes U{2,3}). Salário = 100% da referência.

Distribuição de atributos iniciais: média alvo B 40 / S 52 / G 62, desvio 8 por pessoa e ±6 entre atributos da mesma pessoa, truncado em [5, 95]; potencial = atual + U(0, 25) limitado a 100 (ajustado por idade: >35 anos, + U(0, 5)). Engenheiros: 30% especialistas (uma área +15, demais −5).

### 3.3 Mercado (D14, D16, D15)
- Pool único. No início de cada ano: para cada função, gerar novos até `livres ≥ 0,20 × empregados`. Novos: 80% jovens (20–28; pilotos 18–21) com atual U(20,55) e potencial = atual + U(10,45) (≤100); 20% experientes (30–45) com atual U(35,70) e potencial = atual + U(0,10); garantir ~5% com potencial >85 (sorteio por novo: 5% recebem potencial U(86,100)).
- Valor de mercado (nunca exibido): média ponderada dos atributos da função (engenheiro: 0,4 melhor área + 0,2 segunda + 0,4 média(inovacao, precisao, produtividade); piloto: velocidade 0,20, classificacao 0,12, consistencia 0,12, demais 13 atributos 0,56 igualmente). ≤23 anos: + 0,25 × (potencial estimado − atual).
- Referência salarial: funcionários interpolação linear 0→70% inicial, 30→inicial, 60→intermediário, 90+→especialista. Pilotos: 0→6 mil, 45→10 mil, 60→25 mil, 70→60 mil, 80→150 mil, 90+→350 mil; reserva 40%.
- Oferta 80–150% da referência, efetivamente paga. IA oferta `salary_pct` do perfil (#16) limitado a [80, 150].
- Aceitação: nota = 0,60·S + 0,25·Rf + 0,15·D (+ ajuste administrativo §3.1), S = oferta/referência, Rf = 0,75 + 0,005·R, D = 1 − 0,15·|anos − preferido| (≤27: 2; 28–33: 3; ≥34: 5), × 0,8 se vaga de reserva, × U(0,97;1,03). Neutra = 0,60·1 + 0,25·0,80 + 0,15·1 = 0,95. Livre aceita se melhor nota ≥ 0,85 × 0,95. Empregado muda se nota ≥ 1,10 × nota do contrato atual. Propostas do mesmo turno de 3 dias avaliadas juntas no turno seguinte. Desempate: salário, reputação, ordem da semente.
- Sem taxa para livres. Rival paga multa = 25% dos salários restantes (GP-02/03) à equipe de origem.
- Decisão de contratação da IA: substitui o pior titular de uma função se o valor de mercado estimado do candidato ≥ titular + 3 e o caixa livre após 12 meses de salário ≥ reserva do perfil.

### 3.4 Envelhecimento (D17), academia (D19), fadiga (D20)
- Pilotos: tabela de ganho etário do GDD; ganho efetivo = ganho máximo × fração de largadas × U(0,5;1), limitado ao potencial. Declínio ≥33: reflexos e resistência física −U{1,2,3} independentes. Aposentadoria no encerramento: p = min(1; min(0,85; 0,10·(idade−34)) × (1,3 se reserva/sem contrato) × (0,8 se top 5)) — o teto de 85% vale para a base e a probabilidade final satura em 100%; com contrato vigente só se idade ≥40.
- Funcionários: ganho máximo/atributo/ano ≤25:4, 26–35:3, 36–45:2, 46–55:1, ≥56:0, × fração do ano trabalhada × U(0,5;1). Declínio ≥60: −1 em produtividade (engenheiros) ou velocidade (técnicos/mecânicos). Aposentadoria ≥60: p = min(0,9; 0,15·(idade−59)); obrigatória aos 72.
- Academia: jovens 16–17 gerados anualmente (≈ 1 por equipe); até min(NV treinamento, 4) por equipe; US$ 15 mil/mês × I(t); 30 dias de exclusividade aos 24 (ou antes); outra equipe paga 150% das mensalidades efetivamente pagas.
- Fadiga por minuto de pista = 0,5 × (1,25 − resistencia_fisica/200) × clima (1,2 calor/chuva) × agressividade {0,8; 0,9; 1,0; 1,15; 1,3}; recuperação 50% entre dias do evento; zera entre GPs; penalidade pela tabela GDD (máx. 5%). Em modo estatístico: tempo de pista por sessão = TL1 35 + TL2 35 + quali (minutos efetivos 15) + corrida (90).

## 4. Engenharia

### 4.1 Componentes iniciais (D10)
Para cada equipe, componente e atributo do catálogo:
- Para cada atributo com faixa do catálogo [min, max] e referência ref:
  - sentido "+": limite inferior `L = max(min, 0,92·ref)`, limite superior `U = min(ref + (max − ref)/2, 1,04·ref)`; valor ~ U(L, U).
  - sentido "−": melhor limite `B = max(min, ref − (ref − min)/2, 0,96·ref)`, pior limite `W = min(max, 1,08·ref)`; valor ~ U(B, W).
  - Por construção L ≤ ref ≤ U e B ≤ ref ≤ W, e todos os valores ficam dentro de [min, max] (critério A da D26).
- Confiabilidade e durabilidade U(55,75); complexidade U(40,60).
- Equilíbrio: desvio relativo médio da equipe (em sentido de desempenho, (valor − ref)/ref com sinal invertido para "−") ∈ [−1,5%, +1,5%]; se fora, multiplicar **todos** os desvios da equipe por k = 1,5%/|média| (aproxima de ref, preserva os limites).
- Dois carros com a mesma versão; cada unidade × (1 + U(−3%, +3%) × (1 − precisao_tecnico/100)) nos atributos físicos. Condição 100.

### 4.2 Projetos (D30, D25, D23, D29)
- Custos/prazos de desenvolvimento: tabela GDD × custo {1; 3,3; 9,2} e prazo {1,0; 1,15; 1,30} (B/S/G). Fabricação: custo {1; 3; 8}, prazo {1,0; 1,10; 1,20}. Modalidade GDD (custo 80/100/150%, prazo 60/100/160%).
- `Q = 0,40·E + 0,25·M + 0,15·K + 0,10·Mod + 0,10·V`; E = média dos engenheiros alocados de (0,7·área + 0,3·inovacao)/100; M = qualidade média da mistura/100; K = conhecimento/100 do atributo; Mod ∈ {0,6; 0,8; 1,0}; V ~ U(0,1).
- Ganho no atributo priorizado a: `Δa = Q × (pa/100) × F × (limite − atual)`, F = 0,25 (calibrar no piloto; registrar). "−": distância até o mínimo. Não priorizados: U(−2, +1) em unidades de índice; atributos físicos: U(−2%, +1%) × (max − min).
- Resultado real sorteado ao concluir o desenvolvimento, oculto. Estimativa: real × (1 + U(−m, +m)), m inicial 0,40. Teste: m ← max(0,05; m × (1 − r)), r = 0,25 + 0,25·precisao_média/100 + 0,01·nível_instalação, limitado a 0,60; túnel r×1,5 (sem limite adicional; o piso de ±5% continua valendo) só atributos aerodinâmicos; pista r×1,2 e revela confiabilidade com mesma margem. Revisão: custo 20% dev, prazo 25%, re-sorteia V; a equipe escolhe a versão com maior estimativa ponderada pelas prioridades; ≤2 revisões.
- Conhecimento: início 40 (20 para componente nunca trabalhado). XP do GDD (dev 8/12/18, teste 3/5, estudo 8) distribuído pelos pontos de prioridade; +1 quando XP acumulado ≥ tabela GDD da faixa (0–39:20, 40–59:40, 60–79:60, 80–89:100, 90–99:150). Regulamento (anos 6, 11, …): K ← 30 + 0,85·(K − 30) se K > 30; XP necessário ×0,5 até recuperar o K anterior.
- Mudança de regulamento: nos atributos de potência e aerodinâmica, só o limite de desempenho se move: `max` +3% (sentido "+") ou `min` −3% ("−"); o outro limite fica igual, para reabrir espaço sem tornar inválidos os valores existentes; peças antigas incompatíveis (GDD).
- Ganho esportivo só após fabricação, montagem e instalação da unidade. Teste nunca altera atributo.
- Capacidade: tabela do GDD (engenheiros por centro, projetos simultâneos, unidades na fábrica). Sem fila.

### 4.3 Desgaste e reposição (D29)
- Vida teórica = vida base GDD × (0,5 + durabilidade/100) × fator categoria {1,074; 0,835; 0,612}.
- Desgaste = 100 × km / vida teórica, modulado por agressividade (tabela GDD) e temperatura.
- Reparos conforme GDD (custos base de fabricação × multiplicador de categoria).
- Compra externa D04/D12: preço 1,5 × fabricação + materiais médios; normal 7 dias, expressa 4 dias + adicional (5/10/25 mil × I(t)) por peça, dentro do teto; cancelamento devolve 50% do preço, adicional perdido.

## 5. Competição (modo estatístico por corrida)

### 5.1 Capacidades (D31)
Para cada capacidade k, nota `Ck = 100 × Σ w · posição(atributo)`, posição = (valor − min)/(max − min) no sentido de desempenho (sentido "−": (max − valor)/(max − min)), com min/max da categoria e pesos de `catalogo-atributos.json` ("*" = média entre componentes; renormalizar se ausente). Massa do carro entra via atributos `peso`.

### 5.2 Ritmo
Para cada pista, setores (5, ou 3 nas pistas 005, 007, 008, 009, 010, 013, 014, 018, 023, 049) com exigências que somam 100, do catálogo sintético [`catalogo-pistas.json`](catalogo-pistas.json) (não existe catálogo oficial de exigências; modelo de cálculo validado no LAB-018 #42). Calendário: a cada ciclo de 5 temporadas cada categoria sorteia 24 pistas distintas (GDD: revisão a cada 5 anos). Por setor: `Cs = Σ demanda_k × Ck /100`.
Delta de tempo da volta (fração do tempo base, negativo = mais rápido):
`δ = 0,015·(50 − C̄)/100 + 0,0075·(50 − P̄)/100 + 0,003·(50 − A)/100 + 0,003·(50 − Est)/100 + 0,0015·(50 − X)/100 + fadiga`
onde C̄ = média de Cs ponderada pela duração do setor; P̄ = nota interna do piloto no setor (pesos do valor de mercado de pilotos); A = acerto (engenheiro de corrida × conhecimento do acerto da pista); Est = estratégia; X = experiência/adaptação da pista. Amplitude total ≈3%.
Tempo de corrida = voltas × tempo base × (1 + δ) + paradas + penalidades + ruído N(0; σ), σ = 0,4% × (1 − consistencia/200) do tempo de corrida. Classificação: mesmo δ, ruído 0,2%.

### 5.3 Quebras e acidentes (D31, D33)
- Risco de falha por km por carro: `h = h0 × (1,5 − conf/100) × Fcond × Ftemp × Fagr`, `h0 = −ln(0,97)/305`; `conf` = média ponderada pela complexidade dos componentes; Fcond = 1 + 4·((30 − cond_min)/30)² se cond_min < 30; Ftemp = 1,5 se >110 °C; Fagr = {0,6; 0,8; 1,0; 1,4; 1,9}. Componente que falha sorteado com peso complexidade × (1 − condição/100 + 0,1). Vale para treinos, quali e corrida (km de cada sessão).
- Incidente em corrida: p = 4% × Fagr × (1,3 − concentração/200 − consistência/200) × clima (1,3 chuva) × (1 + fadiga_penalidade·10). Gravidade 50/30/15/5% → componentes 1–2/2–3/3–5/5–8, perda U(5,15)/U(15,35)/U(35,70)/U(70,100)%; total = abandono; grave abandona se algum componente chegar a 0. Sem acidentes em treinos, quali e testes.
- Carro incompleto não larga.

### 5.4 Pontuação e campeonatos
GDD (25…1, +1 volta rápida se classificado; ≥90% da distância). Pontos de acesso e promoção conforme GDD + DESIGN-001.

## 6. IA (D28)
Mensalmente, cada equipe: (1) paga obrigações; (2) reserva = meses do perfil × (folha + manutenção) + 2 GPs; (3) dinheiro livre = caixa − reserva, limitado pela margem do teto nas rubricas dentro do teto; (4) divide pelos percentuais do perfil (engenharia, instalações, pessoal, academia, marketing); verba não usada no mês fica em caixa. Engenharia escolhe projetos pela maior razão ganho estimado/custo entre componentes com centro habilitado, com prioridades nos 2 atributos de maior peso nas capacidades mais fracas da equipe; troca preventiva de peças com condição <30%. Erros de decisão por §3.1 (administrativo, precisão). Mudança de perfil no encerramento: 2 temporadas consecutivas em crise (crise = ao menos um episódio de atraso ≥90 dias na temporada, definição da D27) → 30% conservadora; 2 temporadas com caixa > 50% do teto → 30% inovadora ou agressiva (50/50). Sem multiplicadores de ritmo.

## 7. Contrato de interface (para os testes do FEM-CCD)

Pacote `tests/experiments/sim_eco_004/model/` com funções puras (sem estado global), centavos inteiros, que o FEM-CDX implementa e o FEM-CCD testa:

| Função | Assinatura | Decisão |
|---|---|---|
| `inflation(t)` | `int -> float` | D21 |
| `opening_cash(category, age, season)` | `str,int,int -> int` | D05/D01/D07 |
| `first_year_cap(category, age, season)` | `-> int` | D01/D07 |
| `reducer_pct(free_cash, cap, first_contract, opening_capital)` | `-> int` | D06 |
| `investor_settlement(annual, target, position)` | `-> int` (negativo = multa) | D24 |
| `sponsor_schedule(category, value)` | `-> (sign, gp_slots, final)` | D22 |
| `sponsor_final(final_base, target, position)` | `-> int` | D22 |
| `missing_components(category)` | `-> list[str]` | D09 |
| `opening_attributes(category, rng)` | `-> dict` | D10 |
| `age_distribution(category, rng)` | `-> list[int]` | D02/D11 |
| `facility_increments(profile, category, age, rng)` | `-> dict[str,int]` | D11 |
| `salary_reference(role, market_value, season)` | `-> int` | D15 |
| `market_value(role, attrs, age, potential_est)` | `-> float` | D15 |
| `offer_score(offer, reference, reputation, years, age, reserve, admin_bonus=0.0, noise=1.0)` | `-> float` | D16 |
| `accepts(best_score, current_score_or_None)` | `-> bool` | D16 |
| `retirement_prob(kind, age, reserve_or_free, top5)` | `-> float` | D17 |
| `fatigue_per_minute(resistance, weather, aggression)` | `-> float` | D20 |
| `project_quality(E, M, K, modality, V)` | `-> float` | D30 |
| `project_gain(Q, points, limit, current, direction, F=0.25)` | `-> float` | D30 |
| `test_margin(m, precision, level, kind)` | `-> float` | D25 |
| `knowledge_after_regulation(K)` | `-> float` | D23 |
| `xp_needed(K)` | `-> int` | D23 |
| `theoretical_life(base_km, durability, category)` | `-> float` | D29 |
| `express_order(category, n_parts, season)` / `cancel_refund(price)` | `-> int` | D04/D12 |
| `tyre_purchase_valid(dry, wet)` | `dict,dict -> bool` | D32 |
| `failure_hazard(conf, cond_min, temp, aggression)` | `-> float` | D31 |
| `incident_severity(u)` | `-> str` | D33 |
| `insolvency_phase(days)` | `-> str` | D27 |
| `payment_order(obligations)` | `-> list` | D27 |
| `capability_scores(car, catalog, category)` | `-> dict` | D31 |
| `lap_delta(C, P, A, Est, X, fatigue_pen)` | `-> float` | D31 |

Mudança nesta tabela exige nova revisão desta especificação.

## 8. Cenários

| Braço | Configuração | Observação |
|---|---|---|
| C0 | Controle histórico indexado (#93/#95), SHA-256 `63cac89d…e1b0f` | **Reaproveitar, não reexecutar** |
| A0 | Modelo completo; investidor referência S4 (B 8/12/16/20/24; S 21/31,5/42/52,5/63; G 48/72/96/120/144 mi) com redutor | Braço principal |
| A1 | A0 com investidor referência F (−40% uniforme: B 6/9/12/15/18; S 18/27/36/45/54; G 48/72/96/120/144) | Sensibilidade de receitas |
| A2 | A0 sem redutor | Efeito do redutor |
| A3 | A0 com 7 equipes "ineficiente" (decisões aleatórias dentro das regras, sem multiplicador de ritmo) no lugar de 7 equilibradas | Estresse; fora da avaliação de aceite |

Amostra: 128 mundos (sementes 530001–530128) × 100 temporadas × 42 equipes = 537.600 registros por braço; 4 braços novos = 2.150.400.

## 9. Medição e aceite (D26)
Anos 1, 2, 3, 4, 5, 10, 20, 30, 50, 100; média, mediana, P05, P95, extremos; IC95% pareado por mundo entre braços. Separar episódio anual × acumulado × status final; coorte inicial × categoria atual; nominal × real; atraso ≥90 dias (crise) × insolvência (120 dias). Janelas de títulos 1–25/26–50/51–75/76–100/51–100/1–100; HHI por equipe; concentração por perfil; campeãs distintas. Vantagem por idade: correlação idade × pontos por categoria nos anos 1–5.
Critérios A (obrigatórios) e B (metas) conforme D26. Falha em B → relatório de diagnóstico; nenhum ajuste de parâmetro sem autorização do criador. Calibrações previstas nesta especificação (F = 0,25; h0; geração de mercado) só podem ser alteradas **no piloto**, com registro do valor anterior, novo, motivo e evidência, e aprovação do coordenador antes da rodada integral.

## 10. Sequência e entregáveis
1. **Fase 1 (paralela, independente):** FEM-CDX implementa o modelo e o contrato §7 em `exp/sim-eco-004-cdx`; FEM-CCD escreve a suíte de contrato em `exp/sim-eco-004-ccd-testes`, usando só esta especificação.
2. **Fase 2:** FEM-CDX executa a suíte do FEM-CCD contra sua implementação + seus próprios testes + os 14 testes originais do #87 aplicáveis; falhas → corrigir na mesma sessão. Piloto de 2 sementes (530001–530002) × 100 anos × 4 braços; verificadores de conservação, limites, igualdade, determinismo (2 execuções idênticas byte a byte).
3. **Fase 3:** coordenador revisa o piloto; se aprovado, FEM-CDX executa a amostra integral por lotes (salvar e verificar cada lote; não repetir lotes válidos).
4. **Fase 4:** FEM-CCD audita código, dados brutos e relatório (nova sessão, sem ter escrito o modelo).
5. Entrega do FEM-CDX: PR experimental em rascunho, SHA, código, `requirements.txt`, relatório, metodologia, CSVs, gráficos, logs, `SHA256SUMS`, instruções de reprodução, CI/regressão Godot com falhas herdadas identificadas; brutos no Drive (pasta de análise econômica) em partes compatíveis com o limite do conector, com tamanho e hash conferidos. Upload falho = registrar, nunca alegar concluído.

Proibido em todas as fases: merge, alteração da main, produção, APK, mudança de permissões, alteração de parâmetros fora do §9.

## 11. Esclarecimentos da revisão 1.3 (prevalecem sobre trechos anteriores desta especificação)

Origem: revisão completa do FEM-CDX no commit 4c3ef05. Interpretações do coordenador, consistentes com o registro; nenhuma altera decisão do criador.

### Divergências
- **DIV-01 (D14):** unidade = pessoa; "potencial de mercado" = valor de mercado (§3.3) calculado com os potenciais. Ordinários: potencial por atributo = min(85; atual + U(10,45)) (jovens) ou min(85; atual + U(0,10)) (experientes). Especiais: 5% das pessoas novas; potencial por atributo = min(100; atual + U(10,45)) e, nos atributos principais da função (os de maior peso no valor de mercado), U(86,100). Indicador: fração de novos com potencial de mercado >85, esperada ≈5%.
- **DIV-02 (D25):** `estimativa = atual + ganho_real × (1 + U(−m, +m))`, no sentido do atributo; a margem incide só sobre o ganho.
- **DIV-03 (D22, centavos):** `sign = round(V×s)`, `final = round(V×f)`, `gp_total = V − sign − final`; 48 cotas (24 GPs × 2 carros) em ordem de calendário (GP1 carro 1, GP1 carro 2, …): cota = floor(gp_total/48) e as primeiras `gp_total − 48×floor` cotas recebem +1 centavo. Cota de carro que não larga não é paga. Parcela final ajustada (meta) arredondada uma vez. `sponsor_schedule` devolve `(sign, lista_de_48_cotas, final)`, soma = V.
- **DIV-04 (A3):** o jogador está entre as 7 equipes do perfil substituído e também passa a "ineficiente" no A3, com o mesmo mecanismo de decisão. O A3 é diagnóstico e fica fora do aceite.

### Saturações
SAT-01 probabilidades em [0,1]. SAT-02 variação por unidade saturada em [min,max]. SAT-03 equilíbrio da D10 medido na versão do projeto, antes da variação por unidade. SAT-04 especialista: atual = min(95; valor+15), potencial = max(potencial, atual). SAT-05 estimativas exibidas saturadas em [0,100]. SAT-06 ganho limitado ao potencial; declínio com piso 0. SAT-07 fadiga em [0,100]. SAT-08 conhecimento máximo 100; XP excedente descartado. SAT-09 não priorizados saturados em [min,max]. SAT-10 reputação em [0,100]. SAT-11 condição com piso 0 (peça inutilizável); confiabilidade com piso 0.

### Lacunas
- **L01:** meta de patrocínio saturada em [1, grid].
- **L02:** temporada 1: posição anterior das equipes estabelecidas = permutação sorteada (fluxo `ano 0, posicao_inicial`) das posições 1..(grid − estreantes); estreantes usam 12º (Bronze). Após mudança de categoria: posição anterior = round(grid_novo/2).
- **L03:** prazo de fabricação × (1 − 0,20 × (velocidade − 50)/50); maior velocidade reduz o prazo.
- **L04:** entradas de `lap_delta` em escala 0–100: A = 0,5·acerto do engenheiro de corrida + 0,5·conhecimento do acerto da pista; Est = 0,7·estrategia + 0,3·analise_dados; X = 0,5·experiência da pista + 0,5·adaptação; P = nota do piloto (§3.3) 0–100; C̄ 0–100.
- **L05:** analise_dados conforme L04; comunicacao: ganho de conhecimento do acerto × (0,8 + 0,4·comunicacao/100); montagem: prazo de montagem × (1 − 0,20 × (montagem − 50)/50); renovação de patrocínio base = 0,62 + 0,0025·R (#87), + 0,10·(relacionamento − 50)/50, saturada em [0,1].
- **L06:** `admin_bonus = 0,05·(contratos − 50)/50` da equipe ofertante, somado à nota antes do ruído: `(base + admin_bonus) × noise`.
- **L07:** `reserve_or_free: bool` (reserva ou sem contrato → ×1,3); a regra "com contrato vigente só se ≥40" é aplicada fora da função, pelo chamador.
- **L08:** jovens da academia: ganho = ganho máximo etário × (0,5 + treinamento/100) × U(0,5;1), sem fração de largadas; limitado ao potencial.
- **L09:** conhecimento 40 em todos os componentes do catálogo da categoria inicial da equipe (inclusive os faltantes na abertura); 20 só para tipos de componente que a equipe nunca teve na categoria (ERS e turbo ao subir da Bronze).
- **L10:** atributos afetados pelo regulamento: motor.potencia, motor.torque, ers.potencia, turbo.pressao, *.pressao_baixa_vel, *.pressao_media_vel, *.pressao_alta_vel, assoalho.efeito_solo, *.eficiencia_aero, *.arrasto (min −3%). Índices: max = min(100; max × 1,03) e min ≥ 0.
- **L11:** coorte "Bronze pequenas" = equipes com idade inicial ≤2 na Bronze (6 por mundo: 3 estreantes + 1 de 1 ano + 2 de 2 anos).
- **L12:** volta de referência 5,0 km (61 voltas ≈ 305 km). Tempo em pista por sessão: TL1 e TL2 = 60% de 35 min; quali = 15 min; km = minutos × 60 / (tempo base × (1 + δ)) × 5,0. Clima por GP (fluxo `ano, gp, clima`): chuva 15%, calor 25%, normal 60%. Temperatura do motor = 98 + 4·(agressividade − 3) + 6·calor + (50 − refrigeração média dos sidepods e radiador)/10 °C.
- **L13:** se Σ complexidade = 0, média simples da confiabilidade.
- **L14:** `dry = {"macio": n, "medio": n, "duro": n}`, `wet = {"intermediario": n, "chuva": n}`; válido se 7 ≤ Σdry ≤ 10, cada seco ≥1, 8 ≤ Σwet ≤ 10, intermediário ≥3, chuva ≥3.
- **L15:** enumerações fixas: categorias `B,S,G`; funções `engenheiro_projeto, engenheiro_corrida, tecnico, mecanico, comercial, administrativo, desenvolvimento, piloto`; `kind` em `retirement_prob`: `piloto, funcionario`; instalações `sede, fabrica, garagem, almoxarifado, tunel, supercomputador, treinamento, centro_aero, centro_carroceria, centro_potencia, centro_hibrido, centro_transmissao, centro_chassi, centro_auxiliares`; fases `normal, alerta, restricao, insolvencia`; gravidades `leve, moderado, grave, total`; agressividade inteiro 1–5; clima `normal, calor, chuva`; modalidade `rapido, normal, prolongado`; tipo de teste `sc, tunel, pista`; obrigação `{"tipo": salario|manutencao|fornecedor|parcela|multa, "valor": int centavos, "vencimento": int dia}`; componentes e atributos com os nomes do `catalogo-atributos.json`; carro = `{componente: {atributo: valor, "confiabilidade", "durabilidade", "complexidade", "condicao"}}`.

## 12. Acréscimos da revisão 1.4 (contrato e dados; nenhuma regra alterada)

Origem: relatório FEM-CCD (PR #99), pendências P-CCD-01, 05, 06, 07 e 08. Sem estas funções, D08, D14, D18, D19, D22, D28 e o regulamento não seriam testáveis, o que comprometeria o critério A da D26.

### 12.1 Salários de referência do GDD (USD/mês, temporada 1)
| Função | Inicial (valor 30) | Intermediário (60) | Especialista (90) |
|---|---|---|---|
| engenheiro_projeto | 4.000 | 10.000 | 25.000 |
| tecnico | 2.500 | 6.000 | 12.000 |
| mecanico | 2.500 | 6.000 | 12.000 |
| engenheiro_corrida | 5.000 | 12.000 | 30.000 |
| administrativo | 2.000 | 4.000 | 8.000 |
| comercial | 3.000 | 7.000 | 15.000 |
| desenvolvimento | 3.000 | 8.000 | 18.000 |

### 12.2 Funções adicionais do contrato §7
| Função | Assinatura | Regra |
|---|---|---|
| `opening_balance(category, age, facility_levels, season)` | `-> dict{cash, day1_payment, facility_book_value, debt, stock_units}` | D05/D01/D07/D08: idade 0 paga as instalações mínimas no dia 1 (`day1_payment`, já descontado de `cash`); idade ≥1 não paga; `facility_book_value` = custo de construção acumulado × I(t); `debt = 0`, `stock_units = 0` |
| `initial_staff_counts(category, facility_levels)` | `-> dict{funcao: int}` | D18 e §3.2 (comercial = ceil(metade da sede), administrativo = o resto; treinamento máx. 8; engenheiros max(2, round(0,6·5·Σ níveis dos centros)); +2 eng. corrida; pilotos 2 titulares + 1 reserva) |
| `market_top_up(employed, free)` | `dict,dict -> dict{funcao: int}` | D14: novos = max(0, ceil(0,20·empregados) − livres) por função |
| `academy_transfer_fee(paid_fees_cents)` | `int -> int` | D19: round(1,5 × mensalidades efetivamente pagas) |
| `sponsor_gp_payment(slots, gp_index, started_car1, started_car2)` | `-> int` | D22: soma das cotas do GP para os carros que largaram (DIV-03) |
| `profile_change(profile, crisis_streak, rich_streak, u)` | `str,int,int,float -> str` | D28: se crisis_streak ≥2 e u < 0,30 → "conservadora"; senão se rich_streak ≥2 e u < 0,30 → "inovadora" se u < 0,15, senão "agressiva"; senão mantém. Crise tem precedência |
| `regulated_limits(entry, category, n_changes, affected)` | `-> (min, max)` | D23/L10: se `affected`, sentido "+": max × 1,03^n (índices: min(100, …)); sentido "−": min × 0,97^n (índices: ≥0); o outro limite inalterado |
| `fatigue_after_event(minutes_by_day, resistance, weather, aggression)` | `-> float` | D20: acumula por dia, recupera 50% entre dias, satura em 100 (SAT-07). Distribuição padrão dos dias: dia 1 TL1+TL2, dia 2 quali, dia 3 corrida |

P-CCD-08 resolvido: fadiga satura em 100 (SAT-07); índices limitados a 100 por L10, que prevalece sobre o [min, max] vigente quando este passar de 100.

## 13. Revisão 1.5 — decisões D34–D38 (prevalecem sobre §2.3, §2.6 e §6 onde conflitarem)

- **D34:** multa do investidor (D24) dividida em 6 parcelas mensais iguais a partir do encerramento (resíduo de centavos na última); parcela não paga vira obrigação vencida.
- **D35:** conservadora por crise volta ao perfil original com 30% de chance no encerramento após 2 temporadas consecutivas sem crise. Função nova: `conservative_exit(original_profile, calm_streak, u) -> str` (retorna o original se calm_streak ≥2 e u < 0,30; senão "conservadora"). `profile_change` inalterada.
- **D36:** (a) projetos simultâneos até a capacidade da tabela do GDD por centro/nível e engenheiros disponíveis; (b) qualidade do material escolhida pela verba livre do projeto (a mais alta cuja compra caiba após a reserva D37); (c) crédito preventivo: quando a projeção mensal indicar caixa abaixo do comprometido (D37) antes da próxima receita, a IA contrata empréstimo de 12/24/36 meses dentro do limite de 30%, pelo menor prazo cuja parcela caiba na projeção.
- **D37:** reserva da temporada. `comprometido(t)` = soma, até o fim da temporada, de logística, combustível previsto (modo 100%), pneus mínimos (D32), salários, manutenção, parcelas e reposição prevista de peças (km restantes ÷ vida teórica × custo da unidade). IA: gastos essenciais (completar carro, logística) usam o caixa total; opcionais (obras, marketing > nível 1, desenvolvimento, testes, expresso não essencial, troca preventiva) só com `caixa − comprometido − meses_do_perfil × (folha + manutenção) > custo`. Jogador: sem bloqueio; registrar no simulador quando o proxy do jogador gastaria dentro do comprometido (para a UX futura). Função nova: `committed_reserve(state, day) -> int`.
- **D38:** insolvência do jogador em S/G decidida no encerramento: viável = após vendas e refinanciamento em 36 meses, caixa ≥ reserva D37 da temporada seguinte na categoria inferior; com substituta elegível (regras de promoção) → desce; sem substituta → permanece sob restrições de crise; inviável → fim de jogo; equipe segue como IA com marcador.

## 14. Revisão 1.6 — D39 transportadoras (prevalece sobre §2.1, §2.6 e D37 onde conflitar)

- **D39:** logística por transportadora. Cada GP, a equipe contrata uma de cinco empresas E1–E5. Custo = `normal_cap × pct[categoria][empresa] ÷ 24 × I(t)`, centavos inteiros, arredondamento bancário uma vez.

| Empresa | Bronze | Silver | Gold | Peças extras | Engenheiros | Mecânicos B | Mecânicos S | Mecânicos G |
|---|---|---|---|---|---|---|---|---|
| E1 | 3,0% | 4,0% | 4,5% | 10 | 6 | 12 | 16 | 20 |
| E2 | 4,0% | 5,0% | 5,5% | 15 | 8 | 14 | 18 | 22 |
| E3 | 5,0% | 6,0% | 6,5% | 20 | 10 | 16 | 20 | 24 |
| E4 | 6,0% | 7,0% | 7,5% | 25 | 12 | 18 | 22 | 26 |
| E5 | 7,0% | 8,0% | 8,5% | 30 | 14 | 20 | 24 | 28 |

- Valores aproximados por GP com I(t)=1 (teto normal 25/75/200 mi): Bronze 31.250 / 41.667 / 52.083 / 62.500 / 72.917; Silver 125.000 / 156.250 / 187.500 / 218.750 / 250.000; Gold 375.000 / 458.333 / 541.667 / 625.000 / 708.333.
- Componentes dos dois carros sempre transportados. A equipe de pit é fixa em 12/16/20 (B/S/G) e cabe em qualquer empresa.
- **Reserva (D37):** `comprometido(t)` usa a **E1** em todos os GPs restantes (piso para correr todas as corridas). Escolher empresa acima da E1 é gasto opcional da IA: só se `caixa − comprometido − meses_do_perfil × (folha + manutenção) > diferença para a E1`. Jogador: sem bloqueio, só alerta.
- **Escolha da IA:** a menor empresa cuja capacidade de peças extras cobre as unidades de reposição que a IA quer levar (limitadas a 30); se não houver caixa livre para a diferença, usa a E1 e leva só o que cabe. Sem efeito de desempenho nesta fase: o simulador registra, por GP, empresa, custo e peças extras que ficaram em terra (indicador novo). Engenheiros e mecânicos transportados não alteram o resultado nesta fase.
- Funções novas: `logistics_cost(category, company, normal_cap_cents, year) -> int`, `logistics_capacity(company, category) -> dict` (extras, engenheiros, mecânicos), `choose_logistics(state, day) -> company`.
- Parâmetros de teste: com I(t)=1 e teto normal da categoria, cada custo por GP acima é o valor esperado ±1 centavo; E1 < E2 < E3 < E4 < E5 em todas as categorias.
- **Pendências para o criador (não implementar):** P-LOG-01 equipe de pit 12/16/20 × garagem 6 mecânicos por nível (GDD); P-LOG-02 prazos de transporte, momento limite da seleção, troca de transportadora, envio emergencial e condições contratuais (não localizados).

## 15. Revisão 1.7 — D40 troca obrigatória de componentes (prevalece sobre §4 e D37 onde conflitar)

- **D40:** antes de cada sessão (treino 1, treino 2, classificação, corrida), todo componente do carro com condição 0 ou quebrado é trocado se houver unidade disponível. Disponível = (a) estoque da equipe, quando a troca ocorre na base antes da viagem; (b) unidades entre as peças extras **transportadas** (limitadas à capacidade da empresa, D39), quando a troca ocorre no circuito. Unidades não levadas ficam indisponíveis no GP.
- Sem custo adicional: usa unidade já pertencente à equipe. Sem unidade disponível, vale a regra de compra existente. É reposição essencial (D37): não depende da reserva.
- O estado do componente trocado: condição 100% da unidade usada (se a unidade de estoque for usada, aplica-se a condição dela). A unidade removida segue a regra de estoque existente (§4).
- Registrar por GP e sessão: trocas feitas, origem (estoque/transportada), componente e ausências evitadas. Função nova: `mandatory_swaps(state, session) -> list` (determinística, mesma ordem de componentes do catálogo).
- Peças extras: a IA continua escolhendo a empresa pela regra de §14; a lista de extras prioriza, nesta ordem, componentes com menor condição restante e depois os de maior custo, até a capacidade (hipótese do coordenador, registrar no relatório).
- **Pendência de interface (não implementar):** confirmação da troca pelo jogador.

## 16. Revisão 1.8 — D41 prevenção e D42 compra emergencial (prevalecem sobre §4, D36, D37 e D40 onde conflitarem)

- **D41 prevenção.** Antes de cada GP, para cada componente instalado e do estoque, calcular a condição prevista no início de cada GP seguinte (km por GP × taxa de desgaste do componente). Encomendar ou fabricar a unidade substituta quando `dias_até_o_GP_em_que_a_condição_prevista ≤ 0, menos 1 GP de folga` for menor ou igual ao prazo: 7 dias (compra), 4 dias (compra com adicional expresso D12) ou o prazo de fabricação da especificação. Se o prazo normal não cabe e a ausência custa mais que o expresso, usar o expresso.
- **Valor da ausência** `absence_value(state, car) = cota de patrocínio por GP do carro + prêmio esperado (média da equipe nas últimas 3 temporadas ou, sem histórico, prêmio do último colocado)`. A IA aceita gasto de prevenção, expresso e compra emergencial se `custo < absence_value`. Gasto essencial (D37): usa o caixa total, sem violar obrigações vencidas.
- **Extras:** a lista de peças levadas (D39/D40) prioriza as unidades de prevenção, depois a regra do §15, sempre dentro da capacidade da transportadora.
- **D42 compra emergencial no GP.** 1 peça por equipe por GP, nunca motor, câmbio ou ERS; preço externo normal × 2; instalação entre sessões (4 h). Compra apenas se a peça faltante não está no estoque nem entre as extras transportadas e `custo < absence_value`. Sem inspeção, sem peças usadas, sem piloto 1/2 (pendentes).
- **Registrar** por GP: prevenções feitas (componente, antecedência), expressos, compras emergenciais, ausências evitadas e peças levadas que não foram usadas.
- Funções novas: `wear_forecast(state, component, gps_ahead) -> float`, `prevention_orders(state, day) -> list`, `absence_value(state, car) -> int`, `emergency_purchase(state, session) -> optional`.
- Parâmetros hipotéticos do coordenador (rotular e medir, não ajustar sem aprovação): folga de 1 GP; preço ×2; valor da ausência.
- Pendências para o criador (não implementar): confirmação das compras pelo jogador na interface; inspeção; peças usadas; piloto 1/2.

## 17. Revisão 1.9 — D43 mínimo para correr e travas de início de temporada (prevalece sobre D37 e D41 onde conflitarem)

- **Travas no início da temporada** (recalculadas por GP à medida que as corridas passam): logística = E1 × GPs restantes; combustível = previsão em modo 100% × GPs restantes; marketing = custo do nível planejado × GPs restantes; **pneus = 50% do valor previsto** (preço × jogos mínimos da D32 × GPs restantes). Variante V1 (controle) usa 100% para pneus. Salários, manutenção, parcelas e reposição prevista continuam como na D37.
- `minimum_to_run(state, day) -> int` = travas dos GPs restantes + obrigações vencendo antes do próximo GP (ordem D27). `committed_reserve` passa a incluir as travas.
- **Gastos de prevenção, expresso e compra emergencial (D41/D42)** só ocorrem com `caixa − minimum_to_run > custo` e `custo < absence_value`. Sem isso, não são feitos e a ausência é aceita. "Completar o carro" (D37) continua essencial.
- Restrição (D27): marketing nível 1 e trava recalculada. Jogador: sem bloqueio, só alerta.
- **Execução:** A0 × 530001–530002 em duas variantes, V2 (pneus 50%, principal) e V1 (pneus 100%, controle); informar a diferença entre elas em ausências por caixa de pneus, crises e participação.

## 18. Revisão 2.0 — D50 almoxarifado, D51 frete das usadas e D52 mercado de peças usadas (prevalece sobre §4.3, §7 e D41/D42 onde conflitar)

**Execução:** só o piloto A0 × 530001–530002, variante V2 da §17 (pneus 50%). Sem rodada integral.

- **D50 almoxarifado.** Capacidade por nível: 1 = **200**, 2 = 290, 3 = 435, 4 = 580, 5 = 725 (o nível 1 era 145). Vale para toda equipe. Se o simulador ainda não aplica o limite de vagas (peças e materiais em estoque ocupam; peças montadas não; vaga reservada no pedido, D12), informar isso no relatório e aplicar o limite nos três braços abaixo.
- **D51 frete das usadas.** 5.000 por peça × I(t) (confirmado pelo criador, 15:31), igual nas três categorias e em qualquer componente; entrega em 2 dias; sem expresso; sem cancelamento.
- **D52 oferta.** Todo dia 1 do mês, cada equipe recebe 8 ofertas: componente sorteado entre os elegíveis (todos exceto motor, câmbio e ERS); `condição ~ U(50, 75)`; `preço = preço_externo_normal_novo × (0,60 + 0,15 × (condição − 50) / 25)`; atributos de desempenho sorteados como numa peça nova (D10); `confiabilidade = max(0, confiabilidade_nova_sorteada(D10) − U(5, 15))`. Ofertas não compradas expiram no fim do mês. A peça usada comprada entra no estoque (ocupa vaga desde o pedido) e segue as regras de §4.3, D40 e D41; venda pela regra existente de 60%, **sem permitir ciclo de lucro** compra-usada → venda (incluir verificador; se houver ciclo lucrativo, parar e reportar).
- **Escolha da origem (regra da IA, igual para o proxy do jogador).** Para cada necessidade (reposição obrigatória D40, prevenção D41), enumerar as opções que cumprem o prazo até o GP em que a peça é necessária: (a) fabricar (custo de fabricação + materiais; prazo de fabricação), (b) comprar nova normal (7 dias), (c) comprar nova expressa (4 dias + adicional D12), (d) comprar usada disponível (2 dias + frete D51). Custo efetivo = `(preço + frete) / utilidade`, com `utilidade = (condição/100) × (confiabilidade / confiabilidade_ref)`, `confiabilidade_ref` = 65 (média de U(55,75)); para novas, condição = 100 e confiabilidade da própria unidade. Escolher o menor custo efetivo; empate ou diferença < 1% → a de menor desembolso. Sem preferência forçada por usada ou por nova. A compra emergencial no GP (D42) continua só com peças novas (D46). Os gastos seguem as travas da §17 (`caixa − minimum_to_run`).
- **Medição obrigatória (objetivo da D52).** Por divisão (B/S/G), por ano e por janela (anos 1–5, 6–20, 21–100), para os componentes elegíveis: unidades e gasto por origem (fabricada, nova normal, nova expressa, usada, emergencial); participação % de cada origem; condição e confiabilidade médias ao instalar; prazo efetivo; falhas e trocas por origem; ausências evitadas; ofertas geradas × compradas × expiradas; ocupação média do almoxarifado. Marcar como **dominância** quando a usada superar 80% das reposições elegíveis de uma divisão e reportar sem ajustar parâmetro.
- **Braços de comparação (mesmas sementes, V2):** **C0** = resultado já publicado da D43/V2 (`f4132b6`, almoxarifado 145, sem usadas), sem repetir; **C1** = almoxarifado 200, sem usadas; **C2** = almoxarifado 200, com usadas. A diferença C1 − C0 mede o almoxarifado; C2 − C1 mede o mercado de usadas.
- **Funções novas (contrato):** `warehouse_capacity(level) -> int`, `used_offer(state, month, rng) -> list`, `used_price(new_price, condition) -> int`, `used_freight(season) -> int`, `sourcing_choice(state, need, day) -> option`.
- Parâmetros hipotéticos do coordenador (rotular e medir, não ajustar sem aprovação): oferta de 8 por mês; confiabilidade_ref = 65; critério de empate de 1%.

## 19. Revisão 2.1 — D53–D56 simplificação de projetos (prevalece sobre §4.2, §4.3 e §18 onde conflitar)

**Fonte das regras:** `../ECO-003-REGRAS-DE-JOGO.md` (D53–D56, texto exato do criador). Conferência com o GDD feita em `RASCUNHO-REV-2-1.md` (histórico): sem divergência com o GDD após os esclarecimentos de 16:52 e 16:55.

- **D53 — versão atual sempre fabricável.** Cada componente que a equipe possui tem uma **versão atual** (a de abertura, a resultante do último desenvolvimento ou a adaptada da D54). Fabricar, comprar com projeto próprio e a prevenção D41 usam a versão atual; o conjunto `valid` deixa de existir. A biblioteca guarda **um projeto por tipo de peça** (criador, 16:55): a versão atual substitui a anterior, sem projetos do mesmo tipo em paralelo. Componentes ausentes na abertura (D09, por exemplo o turbo na Bronze) continuam exigindo o desenvolvimento da primeira versão ou a compra externa. **Desenvolver** produz uma nova versão que **substitui** a atual quando concluído (a anterior fica só para venda ou estudo, como no GDD). Custos, prazos de fabricação e centro habilitado para desenvolver continuam como na §4.2.
- **D54 — peça adaptada.** Na mudança de regulamento (anos 6, 11, …), as unidades antigas seguem incompatíveis (GDD). O **projeto existente da temporada anterior surge na biblioteca com o nome de "adaptado"** (a peça adaptada pertence ao novo projeto) e é fabricável desde o primeiro dia do novo regulamento, com: (a) para cada atributo de desempenho com faixa `[min, max]` e valor `v`, desempenho normalizado `p = (v − min)/(max − min)` para sentido "+" e `p = (max − v)/(max − min)` para "−"; **p' = 0,5 × p** e o valor volta à escala do atributo, de modo que a adaptada fica sempre dentro da faixa e nunca melhor (leitura do coordenador do "status pela metade, 100 → 50"); (b) `confiabilidade' = 0,6 × confiabilidade` (perda de 40%); (c) durabilidade e complexidade inalteradas (hipótese do coordenador). A adaptada vale até a equipe **concluir um desenvolvimento** do componente no novo regulamento; a seguir vale a D53. A adaptada pode ser fabricada com o custo normal. O conhecimento segue a D23. A estimativa que a equipe tem da adaptada é o valor calculado (sem margem de erro).
- **D55 — testes (revisada às 16:52, complementada às 16:55).** O teste de **túnel de vento é para o carro inteiro** (GDD): um teste atua na margem `m` dos projetos **aerodinâmicos** do carro testado e é cobrado **uma vez por carro testado** (próprio ou externo, tabelas do GDD). O **supercomputador (PC)** testa **um projeto** (cobrado uma vez por projeto) **ou o carro inteiro** (modo integrado do GDD: atua em todos os projetos do carro, em todos os atributos, cobrado uma vez por carro); nunca por unidade ou peça fabricada. O **teste de pista continua como hoje** (r × 1,2, revela confiabilidade). O código deve informar como hoje o custo e o alcance de cada teste e aplicar a D55 (leitura do coordenador, a confirmar).
- **D56 — revisões.** Mantidas como na §4.2: custo 20% do desenvolvimento, prazo 25%, até 2, re-sorteio de `V`. A revisão atua sobre **o mesmo projeto** e não cria entrada nova na biblioteca; o projeto passa a ter o melhor resultado entre o atual e o novo sorteio, pela estimativa ponderada pelas prioridades (**só melhora ou fica igual**, nunca piora).
- **Registrar** por GP e ano: unidades fabricadas × compradas por origem (como na §18), motivos das compras novas (MED-01, sem a categoria "sem projeto válido", que deixa de existir), unidades adaptadas fabricadas, anos de uso da adaptada, desempenho médio da adaptada × última versão do regulamento anterior, testes por projeto e custo por teste.
- **Funções novas (contrato):** `current_version(state, component) -> dict`, `adapted_version(version, catalog_old, catalog_new) -> dict`, `test_cost(kind, scope, owner, category, season) -> int` (`scope` = carro ou projeto).
- **Parâmetros hipotéticos do coordenador** (rotular e medir, não ajustar sem aprovação): normalização do "metade"; durabilidade e complexidade inalteradas; confiabilidade × 0,6; adaptada sem margem de erro; alcance do túnel sobre os projetos aerodinâmicos do carro.

## 20. Rodada integral com todas as regras (rev. 2.1) e relatórios

**Autorização do criador, 12/12/2026 16:58:** "Aprovado / Vamos rodar teste integral, todas as regras completas para ver como vai ser o relatório. Pedir relatório completos em arquivo PDF para minha verificação, passar para ele todos os parâmetros que queremos saber" e, na mesma hora, "Além do relatório para você" (relatório técnico ao coordenador **e** PDF ao criador). **Leitura do coordenador:** braço **A0**, **128 mundos** (sementes 530001–530128) × 100 temporadas × 42 equipes = 537.600 registros, variante V2 (pneus 50%), com **todas as regras D01–D56** (rev. 2.1). Os braços A1–A3 ficam fora até nova autorização. A autorização dispensa a exigência do §9/§10 de o piloto passar a D26-B; **mantém** o portão abaixo.

**Sequência (mesma sessão do Codex):**
1. Conferir os hashes do comando; divergência = parar e reportar.
2. Implementar o §19 (D53–D56), os contratos novos e testes próprios. Piloto **C3** = A0 × 530001–530002, V2, comparado ao C2 já publicado (`4c12eb1`).
3. **Portão (parar e reportar ao coordenador se falhar):** verificadores (conservação, limites, igualdade jogador/IA, cadeia produtiva, determinismo byte a byte); critério A da D26; testes próprios; suíte #99 (falhas esperadas por mudança de contrato separadas das novas); reprodutibilidade por semente. **Falha em critério B não interrompe** a rodada (o criador quer ver o relatório); registrar no diagnóstico.
4. **Rodada integral:** A0 × 128 mundos em lotes (sugestão: 16 lotes de 8 mundos; o Codex pode ajustar e registra o motivo). Cada lote é salvo, verificado (contagem de registros, SHA-256, conservação) e retomável; **não repetir lotes válidos**. Violação do critério A em qualquer lote = parar e reportar. Nenhuma calibração nem ajuste de parâmetro. Se o limite de uso interromper, registrar o progresso em `fase13/PROGRESSO.md` e retomar do último lote válido.
5. Proibido: merge, main, produção, APK, permissões, parâmetros fora desta especificação, outros braços.

**Parâmetros que o relatório precisa responder (todos por divisão B/S/G; por ano nos anos 1, 2, 3, 4, 5, 10, 20, 30, 50, 100 e curva anual 1–100; média, mediana, P05, P95, extremos; distribuição por mundo, não só média; nominal e US$ do ano 1):**
- **A. Aceite D26:** cada critério A (passou/falhou, nº de violações) e cada meta B (valor por mundo, mediana, P05, P95, nº e % de mundos que atendem) com diagnóstico das falhas por causa e divisão.
- **B. Finanças:** caixa; receita por fonte (patrocínio, TV, prêmios, vendas); despesa por rubrica (salários, manutenção, desenvolvimento, fabricação, compras novas normais, expressas, usadas e emergenciais, logística, pneus, combustível, marketing, treinamento, juros, multas); dívida e serviço da dívida; resultado operacional e após dívida; uso do teto; redutor; investidor.
- **C. Crises:** episódio anual × acumulado × status final; atraso ≥90 dias × insolvência (120 dias); fases por categoria; equipes em crise por ano; Bronze pequenas até o ano 5; insolvência até a 1ª corrida; causas (vencimentos, parcelas, multas, juros, reposição obrigatória).
- **D. Esportivo:** participação da Bronze (GPs de 24); ausências por motivo (sessão, caixa, desgaste, quebra); pontos; títulos por janela (1–25, 26–50, 51–75, 76–100, 51–100, 1–100); HHI por equipe; campeãs distintas; concentração por perfil; promoções e descidas; Bronze→Gold (coorte inicial × categoria atual); correlação idade × pontos nos anos 1–5 por categoria.
- **E. Peças e mercado:** origem de cada reposição (fabricada, nova normal, nova expressa, usada, emergencial) em unidades, gasto e participação; motivos das compras novas (MED-01); dominância da usada; peças adaptadas (D54: unidades, anos de uso, desempenho × versão anterior); onda de compras no início do regulamento; ocupação do almoxarifado por nível; ofertas geradas × compradas × expiradas; condição e confiabilidade médias; falhas por origem; custo real de fabricar × comprar.
- **F. Engenharia:** projetos concluídos por componente; ganho médio por desenvolvimento; modalidades usadas; testes (supercomputador por projeto e por carro, túnel por carro, pista) e custo; revisões (uso, ganho); conhecimento médio; tempo para recuperar o desempenho após a mudança de regulamento.
- **G. Pessoas e mercado:** contratações, aposentadorias, salários, rotatividade; mercado ativo nos anos 5, 30 e 100 (≥1 funcionário e ≥0,3 piloto por equipe/ano); potencial.
- **H. Instalações e perfis de IA:** nível médio por tipo e divisão; distribuição e mudanças de perfil; desempenho por perfil.
- **I. Qualidade:** IC95% pareado por mundo (contra o C2 do piloto, quando aplicável); limitações; hashes; tempo e consumo da execução; divergências em relação ao GDD (peça adaptada, versão sempre fabricável, testes).

**Entregas:**
1. **Relatório do coordenador** (`fase13/RELATORIO-COORDENADOR.md`): no topo, resumo de 10 linhas (ID, branch, SHA, PR, testes executados × resultados, CI, veredito por critério A/B, três maiores problemas, limitações, próxima ação); abaixo, CSVs, logs, SHA256SUMS e instruções de reprodução.
2. **PDF para o criador** (`fase13/RELATORIO-INTEGRAL-CRIADOR.pdf`), em português, legível no celular (fonte ≥ 11 pt, tabelas com no máximo 6 colunas, gráficos legíveis): capa com semáforo da D26 (passou/falhou por critério); resumo executivo de 1 página; seções A–I com no máximo 6 gráficos por seção; "o que mudou desde o piloto"; lista curta das decisões aplicadas (D01–D56); glossário; limitações; apêndice com tabelas completas. Valores em US$ (nominal e do ano 1). Se faltar biblioteca de PDF, instalar com versão fixa em `requirements.txt`; se impossível, entregar HTML e avisar. Enviar também ao Drive (pasta de análise econômica) se o conector permitir, com tamanho e hash conferidos; falha de upload = registrar, nunca alegar concluído.
3. PR #100 em rascunho, com CI.

## 21. Revisão 2.2 — D57–D61 qualidade das peças por origem e piloto C4 (prevalece sobre §4.2, §7, §18 e §19 onde conflitar)

**Fonte das regras:** `../ECO-003-REGRAS-DE-JOGO.md` (D57–D61, texto do criador, 12/12/2026 18:37–18:39). Contexto: dossiê AUD-FAB-001 (ChatGPT, Drive) e conferência do coordenador. Intenção do criador: **fabricada melhor e mais barata, mas exige tempo e estrutura; nova externa cara e abaixo da fabricada; usada com especificação semelhante à nova, porém com confiabilidade e durabilidade menores e perda parcial de desempenho.** Ordem de qualidade esperada: fabricada > nova externa > usada.

- **D57 — fabricada.** Nos projetos, confiabilidade e durabilidade (sentido "+", limite 100) e complexidade (sentido "−", limite 0; menor = menos tempo e custo) entram no conjunto de atributos elegíveis a prioridade (total 100 pontos, §4.2, `Δa = Q × (pa/100) × F × (limite − atual)`). **Regra da IA (hipótese do coordenador):** reservar 20 dos 100 pontos ao pior dos três índices do componente e distribuir os 80 restantes como hoje. Não priorizados: os três índices variam **U(−1, +1)** (antes U(−2, +1)); os demais atributos mantêm U(−2, +1) e a variação física U(−2%, +1%) × (max − min).
- **D58 — nova externa.** Confiabilidade 50, durabilidade 50, complexidade 50 e desempenho de referência do catálogo (como hoje); preço = 1,5 × fabricação + materiais médios (GDD), sem alteração; expressa e emergencial como nas D12/D42.
- **D59 — usada.** Parte da nova externa: `confiabilidade = max(0, 50 − U(5, 15))`, `durabilidade = max(0, 50 − U(5, 15))`, complexidade 50; cada atributo de desempenho com desempenho normalizado `p' = 0,95 × p` (normalização da D54, §19), sempre dentro da faixa; condição U(50, 75); preço e frete como na §18. **Substitui** a geração D10 das usadas da §18.
- **D60 — escolha.** `utilidade = (condição/100) × (confiabilidade/65) × ((0,5 + durabilidade/100)/1,15)`; `custo_efetivo = (preço + frete)/utilidade`; demais critérios da §18 (prazo, empate de 1%, travas D43) inalterados. Para a fabricada, valem os atributos da versão atual; para a nova, 50/50.
- **D61 — MED-02.** Para cada unidade: origem, projeto e versão, atributos na geração/fabricação, aquisição, instalação e falha (condição, confiabilidade, durabilidade, complexidade, desempenho normalizado por atributo), custo, prazo, reparos, reinstalações e quilometragem. Relatar médias por unidade única, por instalação e ponderadas por km, por categoria, origem, ano e janela (1–5, 6–20, 21–100), e a trajetória por projeto (antes e depois de desenvolvimento e revisão).
- **Funções novas (contrato):** `unit_utility(condition, reliability, durability) -> float`, `used_attributes_from_new(rng, new_attrs) -> dict`. A função `used_offer` e `sourcing_choice` mudam conforme D59/D60.
- **Parâmetros hipotéticos do coordenador** (rotular e medir, não ajustar sem aprovação): 20 pontos reservados aos índices; U(−1,+1); perda de 5% de desempenho; −10 (U(5,15)); ref. 65 e divisor 1,15; sentido e limite da complexidade.
- **Piloto C4 (especificado; execução só com ordem do criador):** A0 × 530001–530002, V2, 100 anos, base rev. 2.1 + D57–D61. Compara-se ao **C3 do Codex** (`fase13/piloto`, rev. 2.1). Perguntas: a fabricada passa a ter qualidade maior que a nova e a usada? A fatia de fabricação sobe? Os projetos e as crises melhoram? A usada deixa de ser mais confiável que a nova? Sem rodada integral e sem outros braços.

## 22. Revisão 2.3 — D62–D64 regras de fabricação e piloto de 32 mundos por braço (prevalece sobre §4.3, §19 e §21 onde conflitar)

**Fonte das regras:** `../ECO-003-REGRAS-DE-JOGO.md` (D62–D64, texto do criador, 13/12/2026 09:15). **Ordem de execução:** criador, 13/12/2026 09:27 ("Vamos solicitar ao Codex simulação de 32 mundos apenas"), com D57–D61 mantidas (09:19, "Vamos manter elas") e sem P07, P09, P10, metas de fatia e FAB-05 a FAB-10 (09:25). Leituras do coordenador estão rotuladas; divergência vai ao criador, sem ajuste de parâmetro pelo executor.

**Base: C4 = rev. 2.1 (D50–D56) + D57–D61 (§21).** Os braços abaixo se somam a ela. O C3 de referência já existe (lotes A0 530001–530032 da rodada integral, rev. 2.1); não repetir.

- **D62 — capacidade.** `capacidade_fabrica(nível) = 2 × nível + 2` (níveis 1–10: 4, 6, …, 22), substituindo `1 if level<=3 else 3 if level<=6 else 4 if level<=9 else 5`. Cada componente em fabricação ocupa uma posição até a conclusão. Custo, prazo individual e materiais inalterados. Mesma regra para jogador e IA.
- **D63 — estoque estratégico.** Meta de **reserva** de **2 unidades por tipo de componente**: Bronze 13 tipos = 26; Silver e Gold 15 tipos = 30 (leitura do coordenador: reserva além das instaladas nos dois carros; inclui motor, câmbio e ERS/turbo conforme a categoria). Contam para a meta as unidades em estoque utilizáveis e as encomendas em andamento (compra ou fabricação), para não duplicar pedidos. **Meta de gestão, nunca obrigação:** não repor se a reposição exigir endividamento, violar o teto orçamentário, a vaga do almoxarifado ou as despesas essenciais já reservadas (D41/D43). Ordem de reposição (hipótese): maior número esperado de substituições nos próximos 6 GPs (desgaste previsto e condição), depois ordem fixa dos tipos. A origem de cada reposição segue a escolha por custo efetivo da D60.
- **D64 — planejamento contínuo.** A IA avalia todos os dias da temporada, inclusive pré-temporada e intervalos entre GPs, as posições de fábrica ociosas. Para cada posição livre escolhe, nesta ordem (hipótese): (1) déficit da reserva da D63, quando ativa; (2) componente com substituição esperada nos próximos 3 GPs (condição e vida útil); (3) nada. Só inicia a fabricação se: projeto e versão válidos (D53); materiais disponíveis; **custo efetivo da fabricação ≤ custo efetivo da melhor compra externa** (D60); caixa após o desembolso ≥ reserva essencial e dentro do teto; e **a conclusão ocorre antes da mudança de regulamento** (peça antiga só vende ou estuda, D54). Compra normal, expressa, usada e emergencial continuam disponíveis; emergencial só quando faltar a peça para correr (D42).
- **Braços (aplicados sobre o C4):** **R4** = C4 sem D62–D64 (referência nova); **F1** = D62; **F2** = D63 **sem** o planejamento diário (a IA verifica o déficit só na pré-temporada e após cada GP, como hoje, e fabrica só nessas datas); **F3** = D64 **sem** meta de reserva (usa só os critérios 2 e 3, substituição esperada em 3 GPs); **F123** = D62 + D63 + D64.
- **Escala (criador, 09:27 e 09:30: "32 total"):** **32 mundos no total** para os braços de teste: **F1, F2, F3 e F123 × 8 mundos** (sementes **530001–530008**, 4 pares), V2, 100 anos, 42 equipes. A referência de cada semente é o **C3 já existente** (lotes A0 530001–530008, rev. 2.1), como pediu o criador; não repetir. O **R4** (C4 sem D62–D64) roda **só nas sementes do portão 530001–530002**, para separar o efeito de D57–D61 do efeito de D62–D64 (leitura do coordenador; não conta nos 32). Tempo estimado (≈303 s de CPU por mundo): ≈ 10.000 s de CPU, cerca de 1,5 h com 2 processos; informar a estimativa real após o portão.
- **Portão:** antes dos demais mundos, rodar R4, F1, F2, F3 e F123 nas sementes 530001–530002 e repetir o par de cada braço byte a byte; verificadores (conservação, limites, igualdade jogador/IA, cadeia produtiva, determinismo); critério A da D26 nos 5 braços. Falha: parar e reportar. Telemetria fora dos diretórios comparados.
- **MED-03 (medição, sem mudar regra):** ocupação média e de pico das fábricas e % de posições ociosas (por categoria, nível e ano); estoque por tipo × meta (fração do tempo com a meta atendida); fabricadas × compradas por origem e motivo (MED-01) e atributos por origem (MED-02); **perda de reserva por mudança de regulamento** (unidades e valor das peças que viram obsoletas); despesas por origem, endividamento e anos-equipe em crise; participação da Bronze (GPs/24); meta D26-B completa por braço; diferença pareada de cada braço contra R4 e contra o C3 por semente.
- **Restrições de código:** o modelo de `324dcb5` fica **intacto** (a conferência do GPT-INT-A0 e a consolidação dos 128 mundos dependem dele): o código novo entra em módulo/commit próprio, e `relatorio14.py`/`receber16.py` seguem funcionando. Sem calibração: divergência de meta é resultado, não erro. Nenhum merge.
- **Entregas:** `RELATORIO-COORDENADOR.md` do piloto (resumo de 10 linhas no topo), tabelas por braço em CSV, `SHA256SUMS`. **Sem PDF** (criador, 13/12/2026 09:29: "Não precisa gerar o PDF mais"); o semáforo da D26 por braço e os parâmetros acima vão em tabela no relatório do coordenador.

## 23. Revisão 2.4 — D65–D84 comercialização de componentes e materiais; rodada "todas as regras" (prevalece sobre §4.3, §18 e §21 onde conflitar)

**Fonte:** `../ECO-003-COMERCIALIZACAO.md` (texto exato do criador, 13/12/2026 15:03, esclarecimentos 15:14, 15:17 e 16:11) e `RASCUNHO-REV-2-4.md` (conferência com o GDD, conflitos C1–C11, pendências O1–O12 todas resolvidas). **Ordem de execução:** criador, 13/12/2026 16:21: "Vamos rodar com Codex com todas as regras alteradas". Sem calibração, sem merge, sem PDF.

**Base e braço único T:** **T = R4 (D50–D61) + D62 + D63 + D64 (como F123, §22) + D65–D84.** Referências já existentes nas mesmas sementes: C3 (rev. 2.1), F123 (rev. 2.3) e, nas duas primeiras sementes, R4. Escala: **8 mundos, sementes 530001–530008**, V2, 100 anos, 42 equipes; portão em 530001–530002 com repetição byte a byte. Estimativa do coordenador pelo piloto rev. 2.3 (24 mundos adicionais em ≈ 60 min com dois processos): ≈ 30 min para 8 mundos mais as repetições do portão, podendo subir com a carga das regras de venda; informar a estimativa real após o portão.

### 23.1 Regras (o que implementar; D = decisão do registro)
- **Valor de venda (D65, D66, D68, D69, D80).** `F` = custo médio de fabricação **com materiais** da categoria de origem, o mesmo usado na referência da compra externa, × `I(t)` do dia da venda (O1). `valor_venda = round(F × (0,10 + 0,005 × condicao_comercial))`, `condicao_comercial` em 0..100, contínuo, sem degraus, sem piso adicional, sem desvalorização por antiguidade. Substitui `resale_value` (`0,60 × cond/100`) e `liquidate_used`. O preço de compra e os atributos técnicos **não** entram (D78).
- **Duas condições por peça (D76).** `condicao_fisica` (sobe com reparo) e `condicao_comercial = min(anterior, fisica_atual)`, que nunca aumenta. Inicial: 100 para peça fabricada ou externa nova; igual à física para peça de abertura ou gerada pelo mercado (O2). O histórico acompanha a peça pelas vendas e compras entre equipes. O reparo não aumenta a revenda.
- **Estados e permissões (D71).** Venda permitida: novo, usado, danificado, condição zero e obsoleto em estoque; transportado só depois de voltar à sede; instalado só depois de retirado. Proibida: em fabricação, aguardando entrega, em reparo, em estudo. A receita é imediata e integral, sem taxa, individual ou em lote (arredondar por peça em centavos e somar, O11), libera a vaga na hora e **não recompõe o teto orçamentário** (D70). Mesmas regras para jogador e IA.
- **Destino (D67, D73).** Compatível com condição física 50–75: oferta no mercado de usados. Compatível com condição **> 75: não é oferecida** (condição física inalterada); a venda pela D69 continua permitida e a peça sai de circulação. 0 < condição < 50: reciclagem. Condição 0: sucata (recebe a fórmula, 10%, O5). Incompatível com o regulamento: reciclagem. Reciclagem e sucata retiram a peça de circulação sem devolver materiais (O4). A vendedora recebe o valor **antes** da transferência.
- **Mercado de usadas (D74, D75).** Preço, frete (US$ 5.000 × `I(t)`), prazo de 2 dias, 8 ofertas por equipe e mês, validade até o fim do mês, sem motor, câmbio e ERS: como na D50–D52. **Origem das ofertas:** primeiro peças vendidas pelas equipes (atributos reais e histórico preservados); complemento com peças geradas como na D52/D59. Cada peça física pode ser comprada uma vez; disputa pela mesma peça: ordem do dia e, em empate, ID da equipe (O6).
- **Mudança de categoria e de regulamento (D77, D79).** Peças incompatíveis podem ser vendidas ou estudadas, sem desvalorização extra; a referência de preço é a categoria de origem. Na última temporada do ciclo regulamentar: últimos 6 GPs, reduzir a fabricação de reservas desnecessárias (**D79 prevalece sobre a meta da D63**); últimos 3 GPs, avaliar a venda de excedentes; depois do último GP, avaliar venda ou estudo dos incompatíveis; no novo regulamento, formar o novo estoque; sempre preservar peças para as corridas restantes.
- **Retiradas e almoxarifado (D81).** Nenhuma peça retirada do carro desaparece. Destinos: estoque, reutilização, reparo, venda, estudo, sucata. Almoxarifado cheio: a **IA vende a de menor utilidade futura no dia em que a vaga faltar, antes de nova entrega** (O7); o jogador escolhe. Toda movimentação é registrada (ver 23.3).
- **Materiais (D82).** Venda a 70% do valor de mercado atualizado (mercado mensal de preço fixo por classe do GDD, × `I(t)`, O12), qualquer qualidade; imediata; em lote ou individual; sem validade nem antiguidade; libera vagas; sem recompor o teto. A IA preserva materiais de projetos e da fabricação planejada. (Já é a regra do simulador, `× 10.500` por unidade.)
- **IA de venda e de recuperação (D72, D83).** Avaliação **diária**. Não vender peça necessária para readquirir equivalente. Fabricar apenas para revender é medido, não criado como regra extra. **Gatilho de recuperação:** projeção de caixa em 30 dias < obrigações + reserva essencial (O8); antes de qualquer novo empréstimo, vender nesta ordem: (1) condição zero; (2) incompatíveis com o regulamento; (3) incompatíveis com a categoria; (4) excedentes de menor utilidade; (5) materiais excedentes; (6) reservas não essenciais; só o necessário; preservar peças das corridas e materiais comprometidos.
- **Projetos e conhecimento (D84).** Nada de projeto, licença, conhecimento, teste ou dado de desenvolvimento é comercializado. Peça usada comprada não traz o projeto original, mas pode ser estudada pelas regras vigentes (O10); **a redução de 30/40/50% do XP de estudo de peça de ano encerrado permanece** (O9).

### 23.2 Funções novas (contrato)
`sale_value(F_cents, commercial_condition) -> int`; `commercial_condition_after(previous, physical) -> int`; `sale_destination(physical, compatible) -> str`; `sale_allowed(state) -> bool`; `used_market_offer(state, month, rng) -> list` (mudam as ofertas da D52); `sell_candidates(state, day) -> list` (determinística, sem RNG); `recovery_sales(state, day) -> list`. `resale_value`, `liquidate_used` e a geração D52 ficam apenas como referência histórica (C3).

### 23.3 Registro e tamanho (conflito C8)
Por peça, só campos compactos: ID, condição física, condição comercial, categoria de origem, temporada de criação, nº de transferências. Movimentações em registro agregado por equipe e ano; log detalhado só no modo diagnóstico.

### 23.4 Testes obrigatórios
T1 conservação de caixa e de peças (nenhuma duplicada ou perdida; nenhuma peça "desaparece"); T2 **sem lucro por revenda**, prova por limites em centavos para todo tipo, categoria e ano, estendendo `check_resale.py` (venda máxima 60% de `F`; compra de usada ≥ 60% do preço da nova + frete > venda; para usada comprada a venda é ≤ 47,5% de `F`; fabricar e vender perde; material a 100% vendido a 70% perde); T3 condição comercial monótona e valor não decrescente; T4 tabela de permissões (12 estados); T5 tabela de destinos; T6 mesma função para jogador e IA; T7 determinismo e arredondamento; T8 inflação do dia da venda; T9 promoção e rebaixamento sem lucro em ciclo; T10 salvar/carregar preserva o histórico da peça; T11 firewall de informação. Os testes do contrato #99 que cobrem as funções substituídas (venda, usadas) serão listados como inaplicáveis, com motivo; **a suíte #99 não é alterada**.

### 23.5 Medições (MED-04 e longevidade)
Vendas por destino e receita; vendas antes de empréstimos; recompra do mesmo tipo em até 60 dias após venda; fabricadas vendidas sem instalar; composição do almoxarifado (nova, usada, danificada, sucata); fração de usadas vindas de equipes × geradas; vendas nos 60 dias antes de renovação de investidor; valor de estoque a preço de revenda; ganho na mudança de categoria. **D85:** participação da Bronze por janela (1–5, 6–20, 21–50, 51–100), mediana entre mundos, com o limiar provisório de 22 GPs. **MED-02 estendido:** confiabilidade e durabilidade médias da peça fabricada e da nova **por posição no ciclo regulamentar** (ano do ciclo 1 a 5) — o coordenador observou no R4 530001 que a fabricada começa o ciclo em ≈ 38 de confiabilidade e chega a ≈ 46,5 no quinto ano, sempre abaixo dos ≈ 49–50 da nova (hipótese, não conclusão; medir nos oito mundos).

### 23.6 Entregas e limites
`RELATORIO-COORDENADOR.md` (resumo de 10 linhas no topo; semáforo D26 e D85 lado a lado com C3, R4, F123 e T), CSVs por mundo e braço, `SHA256SUMS`. Sem PDF. Sem calibração: metas que falharem são resultado. Não alterar os arquivos de `324dcb5` nem de fases anteriores. Se algum item deste §23 for ambíguo, parar e reportar.
