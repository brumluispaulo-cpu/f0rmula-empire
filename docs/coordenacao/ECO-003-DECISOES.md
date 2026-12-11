# ECO-003 — Registro de decisões do criador para a próxima rodada econômica

**Status:** [E] decisões autorizadas para simulação experimental. **Sem efeito normativo de produção.** Não altera GDD, DECISOES-VIGENTES nem código. Sem merge sem autorização específica do criador.
**Coordenação:** Claude Chat (FEM-CCH), por decisão do criador de 11/12/2026 (ver `TRANSFERENCIA-COORDENACAO-CLAUDE.md`). ChatGPT passa a apoio/auditoria quando solicitado.
**Base consultada:** main `1cff3aa8c739a1915582a625268d15b18a5e3f9a`; PRs #78–#97 abertos, sem merge, SHAs iguais aos do dossiê de transferência.

## Decisões

| ID | Data | Decisão | Estado | Fonte |
|---|---|---|---|---|
| ECO-003-D01 | 11/12/2026 | Estreantes Bronze (2 rivais + jogador): +US$ 5 mi ao capital de giro, uma única vez; teto US$ 27 mi só no 1º ano, depois 25 mi. Mesma regra jogador/IA; não renova por promoção, descida, recuperação ou troca de dono. Contabilização separada de receita operacional. | [E] | Central, aba Decisões, linha 16 |
| ECO-003-D02 | 11/12/2026 | Distribuição de idade das equipes (Bronze 0:3, 1:1, 2:2, 3:1, 4:3, 5:2, 6:1, 7:2, 8:1; Silver 1–5:3, 6–10:4, 11–20:5, 21–30:2; Gold 1–5:1, 6–10:2, 11–20:4, 21–30:3, 31–50:2); cada ano = 1 incremento de instalação. Idade não dá profissionais, carro ou caixa melhores. | [E] | linha 17 |
| ECO-003-D03 | 11/12/2026 | Abertura com 60% dos componentes disponíveis (medianos), pessoal contratado, pequeno capital de giro, investidor e patrocinadores contratados no início. | [E] | linha 18 |
| ECO-003-D04 | 11/12/2026 | Fornecedor externo: normal 7 dias, expresso 4 dias; adicional expresso B/S/G US$ 5/10/25 mil. | [E] | linha 19 |
| **ECO-003-D05** | **11/12/2026** | **Capital de giro inicial = 8% do teto normal da categoria, igual para todos os portes: Bronze US$ 2,0 mi; Silver US$ 6,0 mi; Gold US$ 16,0 mi. Substitui (não se soma a) a dotação 20/25/30% por porte do braço S3/G1. O bônus D01 (+US$ 5 mi) permanece separado, só para estreantes Bronze (abertura total 7,0 mi). Lançado como patrimônio/caixa de abertura, não como receita operacional. Mesma regra jogador/IA.** | **[E]** | Resposta do criador nesta sessão: "Vamos seguir com suas orientações" (11/12/2026 18:58 BRT), aprovando a recomendação do coordenador |

### ECO-003-D05 — fundamentação e critérios de teste

Necessidade de caixa até a primeira corrida, calculada com as fórmulas do SIM-ECO-001 (#87, `1a751df`) e parâmetros S4 (logística e combustível no nível médio, marketing nível 1), salários na faixa inicial, instalações mínimas B1/S3/G5, 40% dos componentes de dois carros a adquirir (D03), 5 testes de pista com pneus, 2 meses de folha + manutenção e reserva de 2 GPs. Script: `eco003_d05_necessidade_abertura.py`.

| Categoria | Necessidade (fabricação–compra externa) | ≈ % do teto | D05 |
|---|---|---|---|
| Bronze | 1,78–2,10 mi | ~8% | 2,0 mi |
| Silver | 4,85–5,67 mi | ~7,5% | 6,0 mi |
| Gold | 11,98–13,93 mi | ~7% | 16,0 mi |

O porte (pequena/média/grande) altera a necessidade em ~5%; por isso não há diferenciação por porte. Diferenças entre equipes vêm de D02 (idade/infraestrutura).

Pendências derivadas, ainda **não decididas**: P02 (D01 e D05 entram no caixa livre do redutor do 1º investidor? estreante Bronze com 7,0 mi excede 25% do teto = 6,25 mi), P03 (base dos custos percentuais 25 ou 27 mi), P04 (natureza contábil dos ativos de abertura), indexação para equipes fundadas em anos futuros (P27).

Critérios de teste na rodada experimental:
1. Caixa inicial = 2,0/6,0/16,0 mi por categoria (+5,0 mi só estreantes Bronze), em centavos inteiros, sem variação por porte.
2. Capital de abertura não aparece em receita operacional; identidade contábil fecha.
3. Braço S3 com dotação 20/25/30% não é combinado com D05.
4. Reportar separadamente a insolvência até a 1ª corrida (abertura) e a insolvência anual (fluxo), para não atribuir ao capital inicial problemas de fluxo (ex.: desgaste de peças, P25).

## Pendências de registro

- A Central de Acompanhamento e o Caderno no Drive não puderam ser editados pelo conector desta sessão (`canEdit=false`). Texto de registro entregue ao criador; não declarar como salvo na planilha até confirmação.
- Auditoria SIM-ECO-003-A1 não localizada em PRs nem no Drive em 11/12/2026.
