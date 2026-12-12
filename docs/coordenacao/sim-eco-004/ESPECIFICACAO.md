# SIM-ECO-004 — Especificação congelada

**Revisão 1.2 · 11/12/2026 (1.2: limites regulamentares no sorteio inicial, saturação de probabilidades e atributos, limites na mudança de regulamento — apontados pelo FEM-CDX; 1.1: harmonização apontada pelo FEM-CDX — gatilho de crise da D28; limite do túnel conforme D25; parcela de GP por carro conforme D22) · Coordenação FEM-CCH · Criador: Luis Paulo**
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
- Logística por GP = teto normal × {4,5; 5,75; 6,5}% ÷ 24 (D29).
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
| `sponsor_schedule(category, value)` | `-> (sign, per_gp, final)` | D22 |
| `sponsor_final(final_base, target, position)` | `-> int` | D22 |
| `missing_components(category)` | `-> list[str]` | D09 |
| `opening_attributes(category, rng)` | `-> dict` | D10 |
| `age_distribution(category, rng)` | `-> list[int]` | D02/D11 |
| `facility_increments(profile, category, age, rng)` | `-> dict[str,int]` | D11 |
| `salary_reference(role, market_value, season)` | `-> int` | D15 |
| `market_value(role, attrs, age, potential_est)` | `-> float` | D15 |
| `offer_score(offer, reference, reputation, years, age, reserve, noise=1.0)` | `-> float` | D16 |
| `accepts(best_score, current_score_or_None)` | `-> bool` | D16 |
| `retirement_prob(kind, age, status, top5)` | `-> float` | D17 |
| `fatigue_per_minute(resistance, weather, aggression)` | `-> float` | D20 |
| `project_quality(E, M, K, modality, V)` | `-> float` | D30 |
| `project_gain(Q, points, limit, current, direction, F=0.25)` | `-> float` | D30 |
| `test_margin(m, precision, level, kind)` | `-> float` | D25 |
| `knowledge_after_regulation(K)` | `-> float` | D23 |
| `xp_needed(K)` | `-> int` | D23 |
| `theoretical_life(base_km, durability, category)` | `-> float` | D29 |
| `express_order(category, n_parts, season)` / `cancel_refund(price)` | `-> int` | D04/D12 |
| `tyre_purchase_valid(dry_sets, wet_sets)` | `-> bool` | D32 |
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
