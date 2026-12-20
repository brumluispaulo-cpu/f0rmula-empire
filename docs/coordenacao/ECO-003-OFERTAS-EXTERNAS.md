# ECO-003 — Ofertas semanais de peças novas externas (D99)

13/12/2026, 18:58. Resposta do criador à ambiguidade A12 do Codex (momento do sorteio dos atributos). Decisão **experimental [E]**. Arquivo novo; nenhum hash anterior muda. Complementa `ECO-003-EXTERNAS.md` (D92–D95).

## Texto exato do criador (13/12/2026 18:58)
"Renovação semanal das peças, com 10 ofertas por semana, se comprar 1 fica 9 a disposição até final da semana, pode escolher as peças antes comprar, mas a peça é informada com especificações médias, a real só vai aparecer após compra, ou após usar o super computador na peça antes da compra, usando assim 1 unidade do super computador, mostrar parametros com uma diferença de 20% para cima ou para baixo, respeitando as regras já em vigor"

## D99 — regra
Peças novas externas são compradas de uma lista de **10 ofertas por semana** (renovada toda semana); a compra de uma retira só ela (9 ficam até o fim da semana). A equipe pode **escolher antes de comprar**. A peça é **exibida com especificações médias**; os atributos reais só aparecem **após a compra** ou **após um teste no supercomputador antes da compra**, que consome **1 unidade do supercomputador** e mostra os parâmetros com **diferença de 20% para cima ou para baixo**. Vale "respeitando as regras já em vigor".

## O que muda nas decisões anteriores
- **A12 (Codex):** a opção 1 (oferta visível renovada por dia) e a minha opção 2 (sorteio na entrega) **não foram adotadas**; vale a D99.
- **D92:** distribuição, faixas e faixa de 70% mantidas; o **momento do sorteio** passa a ser a geração da oferta semanal (os atributos reais existem desde a oferta, ocultos).
- **D55:** "supercomputador nunca por unidade ou peça" tem **exceção expressa**: teste de uma peça ofertada antes da compra, 1 unidade.
- **D95:** oito ofertas mensais valem **só para usadas**; as novas externas passam a 10 por semana.
- **D42 (compra de emergência)** e **D58 (preço 150%)**: sem menção; ver leitura R6.

## Leituras R1–R8 — **confirmadas pelo criador em 13/12/2026 19:01 ("Sim")**, com a R4 conforme a D100
- **R1 — escopo.** 10 ofertas por **equipe** por semana do calendário do jogo, geradas no 1º dia da semana; as não compradas expiram no fim dela; as 9 restantes não são repostas.
- **R2 — composição.** Cada oferta = 1 unidade física de um tipo de componente comprável fora (todos menos motor, câmbio e ERS, D90), da categoria da equipe, **sorteado uniformemente, com repetição**. A lista pode não ter o tipo de que a equipe precisa naquela semana.
- **R3 — o que a equipe vê (revista pela D102).** Tipo, preço (150%, D58) e prazo; cada atributo exibido como **estimativa do valor real**: `exibido = real × (1 + U(−0,20; +0,20))`, sorteado uma vez por oferta e por atributo (fixo até o fim da semana). O erro é relativo à especificação da peça, logo seu tamanho em pontos depende dela. O exibido respeita os limites físicos e regulamentares e pode passar de 50. A IA usa os valores exibidos nas estimativas (D60).
- **R4 — teste no supercomputador (corrigida pela D100).** Consome 1 unidade de capacidade do supercomputador do dia, disputando com os testes de projeto (sem preempção). **Mostra a especificação real**, sem erro. Após a compra, o real também aparece.
- **R5 — IA.** Mesma regra do jogador. Hipótese: a IA testa as ofertas do tipo de que precisa enquanto houver unidade ociosa do supercomputador no dia e compra a de menor custo efetivo estimado (D60 com os valores exibidos); sem teste, usa a média.
- **R6 — emergência (D42).** Mantida como hoje (1 peça por GP, preço ×2, sem oferta); atributos sorteados na entrega pela D92.
- **R7 — usadas.** Inalteradas (8 ofertas por mês, atributos visíveis, D93/D95).
- **R8 — semente.** Atributos reais e erros de exibição vêm de fluxos próprios indexados por (equipe, semana, posição); ordem de compra e de teste não altera o sorteio.

## Testes a acrescentar (E11–E15)
E11 a lista tem 10 ofertas, compra reduz para 9, expira na semana; E12 o teste mostra o valor real (sem erro); a exibição sem teste tem erro relativo em [−20%, +20%], uniforme, fixa na semana; E13 atributos reais só aparecem após compra ou teste (firewall de informação); E14 os atributos reais seguem a D92 (E1–E4) por oferta; E15 reprodutibilidade independente da ordem de testes e compras.

## D100 — Esclarecimento (criador, 13/12/2026 19:00)
Texto exato: "Teste do super computador mostrar a especificação real"
Efeito: **corrige a leitura R4**; o teste revela os atributos reais, sem a diferença de ±20%. A margem de 20% fica como faixa informativa da exibição sem teste (R3), por leitura do coordenador, a confirmar.

## D102 — Esclarecimento (criador, 13/12/2026 19:02)
Texto exato: "Vai depender da especificação da peça"
Resposta à pergunta A (margem fixa) × B (estimativa do valor real). Leitura do coordenador: vale a **B com erro relativo**: a margem de ±20% é proporcional à especificação de cada peça e varia por oferta e atributo. Substitui a margem fixa da leitura anterior da R3. O Codex mede o viés de seleção (qualidade média das peças compradas contra 38,70).
