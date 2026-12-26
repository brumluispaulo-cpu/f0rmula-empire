# DEV-021C — Rescisão com conta vencida

**Revisão 1.0 · 26/12/2026 · FEM-CCD (Claude Code) · Motorsport Empire · Fórmula Empire (en: Formula Empire)**

**Especificado, não implementado.** Resolve a PEND-021-02 pela opção A, aprovada pelo criador em 26/12/2026. A implementação depende de auditoria e de nova autorização.

## 1. Resumo

Hoje, quem tem conta vencida não consegue rescindir: a multa exige caixa livre, e com conta vencida ele é negativo. A equipe em dificuldade não pode cortar a folha.

**Regra nova:** com pelo menos uma conta vencida, a rescisão é aceita sem caixa livre. A folha pendente do contrato é cancelada na hora. A multa vira **obrigação não voluntária**, com vencimento à 0h do próximo dia 1. Se não for paga nesse dia, fica vencida e entra na fila da E8. Vale igual para o jogador e para as rivais (D11).

Sem conta vencida, nada muda: a multa sai na hora e exige caixa livre.

**Exemplo** (piloto de US$ 10.000 por mês, contrato até o fim da temporada 1, rescisão em 3/2 com o salário de fevereiro vencido):

| | Antes | Depois |
| --- | ---: | ---: |
| Salário vencido de fevereiro | 10.000,00 | 10.000,00, continua devido |
| Folha pendente, março a dezembro | 100.000,00 | 0 |
| Multa, com vencimento em 1/3 | — | 27.321,43 |
| Caixa livre da equipe | −418.000,00 | −345.321,43 |

## 2. Fontes

| Fonte | Uso |
| --- | --- |
| Decisão do criador, 26/12/2026 | Opção A da PEND-021-02 (§10) |
| [`DEV-021-022.md`](DEV-021-022.md) rev. 1.3, §4.4 e §4.5 | Rescisão, multa (GP-02, GP-03, Q05), fora do teto (K2) |
| [`DEV-021-022-RELATORIO.md`](DEV-021-022-RELATORIO.md) | Origem da PEND-021-02 |
| [`DEV-014.md`](DEV-014.md) §4.3 a §4.5 | Obrigações, ordem de pagamento, quitação das vencidas |
| [`DEV-016-017.md`](DEV-016-017.md) §4.1 e §4.6 | Dia 1 (E1) e atraso (E8) |
| [`LEV-025.md`](../analises/LEV-025.md) §6 e §10 | Folha agregada das rivais e D11 |
| [`DEV-026A.md`](DEV-026A.md) rev. 1.2, §4.9 (especificada, sem código) | Referências do razão e conferência entre seções |

Código lido na `main` em `235c8bf`.

## 3. Escopo

**Inclui:** a regra acima, a cotação, a validação do save e os testes.

**Exclui:** mudar o valor da multa; parcelar ou perdoar; mudar a ordem geral de pagamento; `transfer_fee` e contratação, que continuam à vista; telas (DEV-028 e DEV-029); ligação das rivais ao jogo (DEV-025).

**Substitui**, só com conta vencida, o trecho da §4.4 da DEV-021+022 que trata a multa como cobrança voluntária.

| Arquivo a alterar | Motivo |
| --- | --- |
| `core/domain/economy/ledger_kinds.gd` | Fase da multa adiada (§4.3) |
| `core/domain/economy/obligations.gd` | Regra única de vencimento e validação |
| `core/domain/economy/team_economy.gd` | `charge` e `preview` |
| `modules/economy/economy_module.gd` | Passar o requisitante a `charge` |
| `modules/people/people_queries.gd`, `people_module.gd` | Cotação e `validateRestored` |
| `core/domain/people/` | Regra pura da conferência entre seções (§4.6) |
| `tests/` | Testes novos e adaptações da §6 |
| `CONTRATOS-TECNICOS.md` §14 e §18, `ESTADO-DA-CARREIRA.md`, `SALVAMENTOS.md`, `REFERENCIAS-EXTERNAS.md` | Contratos e registro |

**Proibido:** `module_transaction.gd`, `application_session.gd`, `simulation/`, catálogos, `termination.gd` (o cálculo) e a base da carreira.

## 4. Projeto

### 4.1 Como detectar a crise

**Crise, nesta entrega, é ter ao menos uma obrigação com estado `overdue`**, de qualquer valor, tipo ou módulo, inclusive o salário do próprio contrato.

- **Não é o estágio `crisis` da E8**, que só começa aos 90 dias de atraso. A regra vale desde o primeiro dia. Para não confundir, o código e os textos falam em "conta vencida", nunca em `crisis`.
- **Não basta o caixa livre negativo.** Sem nada vencido, vale a regra atual (ver P2).
- **Quem decide é o `economy`,** dono das obrigações, no momento da cobrança. O `people` não pergunta antes nem envia sinal: um só lugar decide.
- **Uma função pura só**, usada pela cobrança e pela cotação: recebe tipo, obrigações e data; devolve o vencimento da multa adiada, ou `null` se é à vista. A vencida é reconhecida pelo estado na lista (`Delinquency.oldest_due`).
- O cancelamento da folha não altera a resposta, porque só retira pendentes.

### 4.2 Vencimento

0h do dia 1 do mês **seguinte** ao da rescisão, sempre depois do instante dela.

| Rescisão | Vencimento |
| --- | --- |
| 3/2 | 1/3 |
| 1/3, a qualquer hora | 1/4, nunca o próprio dia |
| Dezembro | 1/1 da temporada seguinte |

`Recurring.first_days_after` não serve: para em dezembro e devolve lista vazia.

### 4.3 A obrigação

| Campo | Valor |
| --- | --- |
| `kind` | `contract_termination` |
| `voluntary` | `false` |
| `requester`, `key` | `people`, ID do contrato |
| `amountCents` | A multa da DEV-021, sem alteração |
| `dueAt` | §4.2 |
| `phase` | `payroll` |
| `installment` | Um a mais que a maior parcela ainda aberta do contrato, ou 0 |
| `stopsTurn`, `status` | `false`, `pending` |

- **Fase `payroll`:** a multa é custo de pessoal. No dia 1, fica depois dos salários já registrados, pelo número do ID, e antes de manutenção e empréstimo.
- **O tipo continua só imediato para pedidos de módulo.** Em `ledger_kinds.gd`, `phase` segue vazia e `canBeMandatory` segue `false`. Entra um campo próprio, `deferredPhase: "payroll"`, só em `contract_termination`. Assim, `obligation_requested` com esse tipo continua recusado, e `Recurring` e a folha agregada não passam a aceitá-lo.
- **Não usar o `commit` comum:** com salário vencido do mesmo contrato, ele recusaria a chave por `duplicate_commitment`.
- **Fora do teto (K2):** a classe não muda. Nem a multa pendente nem a paga consomem margem.

### 4.4 Ordem na transação

1. **`people`** confere o contrato e calcula a multa.
2. **`people`** retira o contrato, libera a pessoa e grava `terminated` no histórico.
3. **`people.obligation_cancelled`**: o `economy` retira a folha **pendente** do contrato. O salário vencido fica (C4).
4. **`people.charge_requested`**, com o mesmo formato de hoje.
5. **`economy`** confere o pedido e decide:
   - **sem vencida:** caminho atual, com trava de caixa livre, lançamento e `economy.charged`;
   - **com vencida:** sem trava de caixa, aloca o ID, registra a obrigação e publica `economy.obligation_registered`. **Nada vai ao razão agora.**
6. A validação das seções confirma ou desfaz **tudo**.

- **Recusas que continuam:** contrato inexistente ou expirado, carreira encerrada, pedido malformado e soma que não cabe em int64. Qualquer uma desfaz também o cancelamento da folha.
- **O histórico não muda de forma.** `penaltyCents` registra a multa devida, paga ou não.
- **Rescindir não quita nada na hora,** porque o caixa não muda, e não reinicia o prazo do atraso.
- **Várias rescisões no mesmo dia:** uma obrigação para cada, pagas em ordem de ID.

**No vencimento valem as regras atuais, sem caso especial:**
- Se o caixa cobre a multa, ela é paga no dia 1, **mesmo havendo conta mais antiga vencida que não cabe** (DEV-014, Rodada 88).
- Se não cobre, fica vencida, avisa e para o turno. É quitada da mais antiga para a mais nova.
- Vencida, conta para os 90 e os 120 dias da E8 a partir do próprio vencimento.
- O pagamento sai no razão com referência ao **ID da obrigação**. À vista, continua o ID do contrato.

### 4.5 `people:terminate_quote`

Os campos atuais ficam. Entra **`dueAt`**: `null` = à vista; instante = multa adiada.

| Campo | Sem conta vencida | Com conta vencida |
| --- | --- | --- |
| `penaltyCents`, `cancelledPayrollCents`, `overdueCents`, `freeCashCents` | Como hoje | Como hoje |
| `freeCashAfterCents` | Livre + folha − multa | O mesmo; se vence na temporada seguinte, **sem** descontar a multa |
| `blockedBy` | `insufficient_free_cash` ou `null` | `null` |
| `dueAt` | `null` | §4.2 |

- `freeCashAfterCents` deve ser **igual** ao `freeCashCents` de `economy:balance` depois da rescisão. O caixa livre só conta até 31/12, por isso a exceção de dezembro.
- `economy:can_charge` ganha `deferredUntil`, com o mesmo sentido. Para `contract_termination` com conta vencida, devolve `allowed: true` e `reason: null`. Para os outros tipos, `deferredUntil` é sempre `null` e nada mais muda.
- A cotação só lê a data, e basta: o vencimento não depende da hora.

### 4.6 Validação do save

**No `economy`** (`validateSection`, a cada transação e ao abrir). Uma obrigação `contract_termination` só é válida com:

| Conferência | Recusa |
| --- | --- |
| Fase `payroll` | `obligation_phase_invalid` |
| `voluntary` e `stopsTurn` falsos; requisitante `people`; chave de contrato (`staff_contract`) com número já alocado; no máximo uma por contrato | `obligation_deferred_invalid` |
| Valor maior que zero | `obligation_amount_invalid` |
| Vencimento à 0h de um dia 1 | `obligation_due_invalid` |
| Pendente: vence hoje, ou no dia 1 do mês seguinte a hoje. Vencida: hoje ou antes | `obligation_status_invalid` |

Não se exige outra conta vencida ao lado: ela pode ter sido paga antes do dia 1.

**No `people`** (`validateRestored`, só ao abrir, com `economy:obligations`):

| Conferência | Recusa |
| --- | --- |
| Cada multa em aberto tem no histórico a rescisão do mesmo contrato, com `penaltyCents` igual ao valor e vencimento conforme a §4.2 | `termination_debt_unfounded` |
| Contrato rescindido não tem folha **pendente** | `terminated_payroll_pending` |

A segunda não vale para salário vencido, que é um caso legítimo (C4).

**Limite conhecido:** apagar do arquivo uma multa em aberto não é detectado. Ela é indistinguível de uma já paga, porque o razão cita o ID da obrigação, não o contrato.

**Compatibilidade:** a forma das seções não muda. Saves da DEV-021+022 abrem sem migração, e `economy` e `people` seguem na versão 2. Uma compilação de desenvolvimento anterior recusaria um save com multa adiada como inválido; nenhum APK publicado tem o módulo `economy`.

**Ajuste na DEV-026A:** a §4.9 aceita para `contract_termination` só a referência a contrato. Precisa aceitar **contrato ou obrigação**; sem isso, um save legítimo com multa adiada e paga seria recusado. Quem for implementada por último faz o ajuste e acrescenta o caso ao T07 dela.

### 4.7 Jogador e rivais (D11)

A decisão fica em `TeamEconomy.charge`, pura e sobre os dados de **uma** equipe. A DEV-025 usa a mesma função, sem regra própria:
- **Folha agregada:** a rival não tem parcela por contrato. No passo 3, recalcula e troca o compromisso da **classe**, sem a pessoa, **antes** da cobrança.
- **Chave da multa:** o ID do contrato, nunca a classe. Duas rescisões geram duas obrigações.
- **Salário vencido da classe:** fica inteiro, sem recálculo.
- **Aos 120 dias,** a multa já **vencida** entra na dívida em 12 parcelas da D11. A pendente continua com o vencimento dela.
- A regra vale desde a primeira conta vencida. **Quando** a rival decide rescindir é assunto da D11 e da DEV-025.

## 5. Aceite

| ID | Critério |
| --- | --- |
| A01 | Com conta vencida, funcionário e piloto são rescindidos sem caixa livre, desde o primeiro dia de atraso |
| A02 | Sem conta vencida, resultado, eventos e razão idênticos aos atuais |
| A03 | Folha pendente cancelada na hora; salário vencido mantido |
| A04 | Uma obrigação não voluntária por rescisão, com os campos da §4.3 e sem lançamento no ato |
| A05 | Vencimento da §4.2, inclusive em dia 1 e em dezembro |
| A06 | Paga no dia 1 se couber; senão, vencida, avisada e quitada na ordem da E8 |
| A07 | Cotação igual ao resultado, em centavos |
| A08 | Qualquer falha desfaz a transação inteira |
| A09 | Save com multa pendente, vencida e paga abre com o mesmo futuro; adulterações da §4.6 recusadas |
| A10 | Mesmo efeito para o jogador e para uma equipe sintética |
| A11 | Multa pendente ou paga fora do teto |
| A12 | Pedido de compromisso com `contract_termination` continua recusado |

## 6. Testes

| ID | Tipo | Conteúdo |
| --- | --- | --- |
| T01 | Unidade | Detecção: sem obrigação, só pendente, caixa livre negativo sem vencida, vencida de 1 centavo, 1, 89, 90 e 119 dias, vencida do próprio contrato e de outro módulo |
| T02 | Unidade | Vencimento: primeiro e último dia do mês, dia 1 à 0h e às 23h, novembro, 1/12 e 31/12 |
| T03 | Integração | Exemplo da §1, com funcionário e piloto: valores, ordem dos eventos, parcela 1 ao lado do salário vencido 0, razão intacto, pessoa livre |
| T04 | Integração | Mesmo cenário sem vencida: `economy.charged`; falta de um centavo ainda recusa |
| T05 | Integração | Dia 1: multa que cabe é paga antes de vencida maior e mais antiga; multa que não cabe vence e para o turno; quitação após receita; marco dos 90 e 120 dias |
| T06 | Integração | Cotação contra `economy:balance` em T03, T04, com 5 temporadas e em dezembro |
| T07 | Integração | Duas rescisões no mesmo instante: duas obrigações, em ordem de ID |
| T08 | Integração | Save e replay com multa pendente, vencida e paga; save da DEV-021+022 sem mudança |
| T09 | Unidade e integração | Cada linha das duas tabelas da §4.6, uma adulteração por vez, e os casos legítimos: multa sem outra vencida, salário vencido, multa que vence hoje e ainda não foi processada |
| T10 | Unidade | Jogador × equipe sintética; folha por classe trocada antes da cobrança |
| T11 | Integração | Atomicidade: soma que estoura int64 e carreira encerrada não mudam nada |
| T12 | Integração | Teto igual com multa pendente e paga; `obligation_requested` recusado; `transfer_fee` ainda à vista |

**Adaptações previstas** (constatadas em protótipo; nenhuma trava é removida):

| Teste atual | Mudança |
| --- | --- |
| `test_dev021_t06::test_crisis_is_not_the_reason` | Passa a provar a aceitação |
| `test_dev021_t06::test_overdue_salary_stays` | Rescisão real no lugar do save montado à mão |
| `test_dev021_t06::test_frees_the_payroll_before_charging` | Cotação com `dueAt: null` |
| `test_perf019_t02` | O sorteio de tipos deixa de incluir `contract_termination`: a referência congelada não conhece a regra nova. O T09 cobre o tipo |
| `test_dev014_t08`, `test_dev017_t10`, `test_dev021_t07` | Só o parâmetro novo de `charge` |

**Mutações.** Todas devem ser detectadas:

| ID | Mutação | Alvo |
| --- | --- | --- |
| M1 | Exigir estágio `crisis` (90 dias) | T01, T03 |
| M2 | Adiar por caixa livre negativo, sem vencida | T01, T04 |
| M3 | Adiar sempre | T04 |
| M4 | Manter a trava de caixa no caminho adiado | T03 |
| M5 | Não cancelar a folha, ou cancelar também a vencida | T03 |
| M6 | Rescisão em dia 1 vence no próprio dia | T02 |
| M7 | Dezembro vence em 1/1 da mesma temporada, ou não gera obrigação | T02, T06 |
| M8 | Obrigação voluntária | T03, T09 |
| M9 | Lançar no razão e também registrar | T03 |
| M10 | Usar o `commit` comum (chave repetida) | T03 |
| M11 | Mesma parcela do salário vencido | T03 |
| M12 | Cotação desconta em dezembro a multa da temporada seguinte | T06 |
| M13 | Cotação mantém `insufficient_free_cash` | T06 |
| M14 | Multa dentro do teto | T12 |
| M15 | Preencher `phase` do tipo e abrir a outros pedidos | T12 |
| M16 | Retirar uma conferência da §4.6, uma mutação para cada linha | T09 |
| M17 | Adiar também `transfer_fee` | T12 |
| M18 | Uma obrigação só para duas rescisões | T07 |
| M19 | Cobrar antes de trocar a folha da classe | T10 |

**M19** só é detectável pela ordem dos pedidos, porque o caminho adiado não confere caixa. O T10 deve conferir a ordem, e também o caso à vista, em que ela muda o resultado.

## 7. Riscos

| Risco | Tratamento |
| --- | --- |
| Manter uma conta vencida de propósito para adiar multas | A multa não diminui e vence em até um mês. O atraso reduz o caixa livre, bloqueia gastos aos 90 dias e encerra a carreira na Bronze aos 120 |
| Rescindir todos e ficar sem equipe | Permitido, como hoje. A tela deve mostrar a multa e o vencimento antes de confirmar |
| Cortar a folha e ainda assim falir | A rescisão não quita o atraso. É alívio dos meses seguintes, não do vencido |
| Multa de dezembro não aparece no caixa livre nem na projeção até 31/12 | Limite atual dessas consultas. A cotação mostra `dueAt`; a DEV-028 deve exibi-lo |
| Virada de temporada | A obrigação de 1/1 fica guardada. A 0.2.0 para antes dela; a Q02 deve preservá-la |

## 8. Pendências

- **PEND-021C-01:** texto da tela para "multa vence em 1/3" (DEV-028 e DEV-029, pt-BR e en).
- **PEND-021C-02:** ajuste da referência do razão na DEV-026A (§4.6).

## 9. Revisão

- **Protótipo descartável**, fora do repositório e já apagado, sobre `235c8bf`. Confirmou o exemplo da §1, o vencimento em 1/1, as duas multas em ordem de ID, o pagamento antes da vencida maior, a cotação igual ao saldo e a abertura do save com multa pendente, vencida e paga.
- Com ele, já com o parâmetro novo de `charge` nos testes, rodaram os testes das DEV-014, 016 a 018 e 020 a 022, da PERF-019 e da SEC-020: só falharam os quatro listados na §6, pelos motivos ali descritos.
- **Não prototipado:** as conferências de requisitante, chave e unicidade no `economy`, o `validateRestored` do `people` e a folha agregada.
- **Revisão complementar:** revisão documental própria. `code-review` não aplicado, porque o PR não altera código. Pacote CCGS 1.3.0 indisponível nesta sessão (limitação registrada).

## 10. Decisões do criador

**Aprovada em 26/12/2026 (opção A da PEND-021-02):** com conta vencida, a multa não exige caixa livre; vira obrigação não voluntária com vencimento no próximo dia 1 e entra na fila das vencidas (E8); a folha pendente é cancelada na hora; vale para jogador e rivais (D11).

**A confirmar:**

| ID | Pergunta | Recomendação, já escrita acima |
| --- | --- | --- |
| **P1** | No dia 1, a multa que cabe no caixa pode ser paga antes de uma conta maior, vencida há mais tempo? | **Sim.** É a regra que já vale para toda conta. Uma exceção só para a multa mudaria a E8 |
| **P2** | Quem não tem conta vencida, mas está com o caixa livre negativo, também pode adiar a multa? | **Não**, conforme a decisão. Consequência: quem quita o último atraso volta a precisar de caixa livre. No protótipo, uma equipe sem atraso e com caixa livre de −US$ 432.000 continuou sem poder rescindir |
