# DEV-027B — Empresa: finanças, crédito, patrocínios e instalações

**Revisão 1.1 · 27/12/2026 · FEM-CCD** — aplica o parecer do PR nº 195 (B1, B2 e C1 a C8), adota o contrato do atalho da DEV-030A rev. 1.3 (§4.5) e registra O-01 a O-05 como aprovadas pelo criador em 26/12/2026.

**Revisão 1.0 · 26/12/2026 · FEM-CCD · Motorsport Empire · Fórmula Empire (en: Formula Empire)**

**Especificado, não implementado.** Terceira entrega da ordem do [`LEV-027-030.md`](../analises/LEV-027-030.md) §7, a "3a", que pode andar em paralelo com a DEV-028A. Parte da [`DEV-027A`](DEV-027A.md) rev. 1.1 e da [`DEV-030A`](DEV-030A.md) rev. 1.3 e não repete o que é delas.

| Condição para virar código | Situação em 27/12/2026 |
| --- | --- |
| Auditoria desta especificação | Parecer aplicado na rev. 1.1; falta a conferência |
| Código da DEV-026A, da DEV-027A (duas partes) e da DEV-030A na `main` | **Pendente.** A parte 1 da DEV-027A já está (PR nº 192). Faltam a DEV-026A (PR nº 193, aberto), a parte 2 da DEV-027A e a DEV-030A |
| Decisões O-01 a O-05 (§9) | **Aprovadas** em 26/12/2026, como recomendadas |
| Autorização do criador para implementar | Pendente |

Se a DEV-027A ou a DEV-030A mudarem um contrato usado aqui, esta especificação recebe revisão antes do código.

## 0. Fontes

| Fonte | Uso |
| --- | --- |
| [`LEV-027-030.md`](../analises/LEV-027-030.md) §§3 a 5, 7 e 9 | Escopo da tela; T-06, **T-08**, **T-11** e T-15; lacunas L-02, L-03, L-06, L-07 e L-09 |
| [`VISUAL-020.md`](../VISUAL-020.md) §§3.4, 4, 5, 6 e 8 | Abas, seletor de seção, confirmação, voltar, estados; **V-06**, aprovada em 26/12/2026 |
| [`DEV-027A.md`](DEV-027A.md) §§4.2 a 4.6 | Painel de área, `confirm_requested`, nomes, componentes, motivos |
| [`DEV-030A.md`](DEV-030A.md) §§4.4 a 4.9 | Pendências, **contrato do atalho** (`open_item`) e `contract_notice` (§4.5), resumo, aviso de 31/12 |
| [`DEV-014.md`](DEV-014.md), [`DEV-015.md`](DEV-015.md), [`DEV-016-017.md`](DEV-016-017.md), [`DEV-018.md`](DEV-018.md); [`CONTRATOS-TECNICOS.md`](../CONTRATOS-TECNICOS.md) §§14 a 17 | Consultas, comandos e recusas |
| [`GDD-CONSOLIDADO.md`](../GDD-CONSOLIDADO.md) §§2, 3 e 13C.1; registro 015.24 a 015.26, 026.21, 026.24, 028.25 | Conteúdo dos relatórios, crédito, alertas, infraestrutura e confirmação |
| Código da `main` `c296537` | Lido e, no ensaio da §4.8, executado |

## 1. Objetivo

Abrir a área **Empresa** com as três abas aprovadas, para o jogador entender o dinheiro da equipe e agir: tomar e quitar empréstimo, assinar ou recusar patrocínio, construir, melhorar, vender e cancelar obra. **Nenhuma regra de jogo muda.**

## 2. Escopo

**Inclui**
- aba **Finanças**, com três seções: Resumo, Movimentações e Empréstimos (§4.2);
- aba **Instalações**: as 14, com construir, melhorar, vender nível e cancelar obra (§4.3);
- aba **Contratos**: os sete espaços, ofertas, contratos, investidor e reputação (§4.4);
- confirmações (§4.5; V-06, T-08, 028.25);
- avisos de vencimento de patrocínio (§4.4; T-11);
- duas consultas novas e campos novos em cinco consultas existentes, só leitura (§4.1; L-02, L-03, L-07);
- textos nos dois idiomas, inclusive os três que hoje mandam "pagar" uma conta que o jogo paga sozinho (§4.6, O-03).

**Exclui**
- contratos de funcionários e pilotos (DEV-028A e 028B) e financiamento de jovens (DEV-028C);
- pagamento manual de conta, reserva de caixa, contraproposta, rescisão de patrocínio e troca de investidor: não existem no jogo;
- multa, bônus e acerto do investidor, parte final do patrocínio e temporadas 2 a 5: dormentes;
- liquidação de patrimônio e recuperação de Silver e Gold (PEND-016-01);
- resumos anuais, exportação e filtros além do mês;
- avanço do tempo, moldura, cabeçalho, rodapé e Início;
- regras de jogo, saves, catálogos e APK.

## 3. Arquivos

| Pode alterar ou criar | Motivo |
| --- | --- |
| `ui/screens/company/company_panel.gd`, `finance_view.gd`, `movements_view.gd`, `loans_view.gd`, `facilities_view.gd`, `contracts_view.gd` (novos) | Painel da área, pelo contrato da DEV-027A §4.2, e uma vista por assunto |
| `ui/composition/area_panels.gd` e o registro das áreas | **Só as linhas de Empresa**: painel e três abas abertas |
| `modules/economy/economy_module.gd`, `cashflow/cashflow_queries.gd`, `credit/credit_handlers.gd` | Consulta de movimentações; campos em `debt_limit`, `loans` e `delinquency` |
| `modules/facilities/facilities_module.gd`, `facilities_queries.gd` | Consulta `facilities:overview` |
| `modules/commercial/commercial_module.gd` | Campos em `offers` e `contracts` |
| `localization/modules/company/`, `economy/`, `facilities/`, `commercial/` | Textos. A linha de registro só se o fragmento ainda não existir |
| `ui/screens/manager_home/start_panel.gd` | **Só se** o agrupamento de vencimentos do Início precisar sair para arquivo comum (§4.2), sem mudar o resultado |
| `tests/…/test_dev027b_*`, fixtures de `tests/` e as adaptações da §4.9, inclusive o T07 da DEV-027A para três chaves | Testes |
| `docs/CONTRATOS-TECNICOS.md`, `docs/NAVEGACAO.md`, `docs/REFERENCIAS-EXTERNAS.md` | Contratos e registro de uso |

**Proibido:** `core/domain/`, `core/application/` (só leitura de `pending_items.gd` e `season_notice.gd`), `simulation/`, `persistence/`, `data/`, `modules/people/`, `modules/market/`, `modules/academy/`, `modules/calendar/`, `app_root.gd` e as outras partes do controlador, `manager_home_screen.gd`, `ui/components/`, `project.godot` e `export_presets.cfg`. Nenhuma versão de save, seção ou catálogo muda.

A DEV-028A mexe em `people` e `market` e na linha dela do registro. Em comum ficam só os arquivos de registro e a documentação.

## 4. Projeto

### 4.1 Consultas

A tela não calcula preço, prazo, limite nem motivo. O que falta para mostrar vem de consulta. Todas são de leitura, com o mesmo erro de parâmetro e de "antes da equipe" das existentes.

**Nova `facilities:overview`**, sem parâmetros (L-02). Uma linha para cada um dos 14 tipos, na ordem do catálogo:

```
{facilityId, instanceId|null, level, maxLevel, monthlyMaintenanceCents, capacity,
 work: {id, kind, targetLevel, costCents, completesAt, cancelRefundCents} | null,
 next: {targetLevel, costCents, buildDays, completesAt, monthlyMaintenanceCents, capacity} | null,
 nextReason|null, missingCents,
 sale: {levelAfter, valueCents, monthlyMaintenanceCents, capacity} | null, saleReason|null}
```

- `level` 0 = a equipe não tem. `capacity` = `{staff, engineers, fundedYouths}`, no nível da linha em que aparece.
- `next` e `nextReason` são os de `facilities:quote`; `missingCents` = `next.costCents` − `freeCashCents` da **mesma** resposta de `economy:can_charge` que deu o motivo, quando ele é `insufficient_free_cash`; nos outros casos, 0. `quote` recebe esse caixa livre e o descarta, por isso a função comum às duas passa a devolvê-lo. Não há segunda conta de caixa.
- Reaproveita as regras puras de `quote`, `works` e `capacity`. O teste compara campo a campo com elas.
- `facilities:list` **não muda**. O LEV-027-030 sugeria pôr nela os tipos não possuídos, mas "instalações da equipe" deixaria de ser verdade para quem já a usa, como a contagem do Início.

**Nova `economy:movements {season, month}`** (L-03), do mês da criação ao atual, com a recusa `month_not_available` de `monthly_report`:

```
[{day, kind, count, amountCents}]   dia mais novo primeiro; no mesmo dia, o grupo com o lançamento mais novo primeiro
```

Lançamentos do mesmo dia e tipo formam **uma** linha, com a quantidade (O-05). **Ordem no mesmo dia:** vale o lançamento **mais novo** de cada grupo. Com os tipos A, B, A no razão, nessa ordem, a linha de A (2 lançamentos) vem antes da de B. A soma das linhas é a variação do caixa do mês.

**Campos novos em consultas existentes**

| Consulta | Campos | Para quê |
| --- | --- | --- |
| `economy:debt_limit` | `debtLimitBp`, `minimumPrincipalCents`, `termsMonths`, `monthlyInterestBp`, `activeLoans`, `maxActiveLoans` | Limites do seletor (L-07) e a frase do limite |
| `economy:loans` | `repayReason` (motivo ou null) | Bloquear a quitação com o motivo antes do toque |
| `economy:delinquency` | `nextStage` (`crisis`, `insolvent` ou null), `daysToNextStage` (ou null) e `nextEndsCareer` | Dizer quantos dias faltam e o que acontece depois |
| `commercial:offers` | `nextOffersAt` (instante ou null), do módulo inteiro; por oferta: `endSeason` e `plan` `{dueNowCents, installments, installmentCents, lastInstallmentCents, finalShareCents}` | Dizer quanto entra agora e quanto por mês. Hoje a oferta só traz o valor total |
| `commercial:contracts` | por contrato: `endSeason`, `remainingCents` (parcelas que faltam nesta temporada) | Mostrar fim e saldo |

- `plan` é o que o aceite faria **hoje**: a mesma função pura do comando (`sponsor_terms.plan`). `installments` não conta a parcela que entra no ato.
- `nextStage` e `daysToNextStage` saem dos dias de atraso e dos limites do catálogo, os mesmos de `Delinquency.stage`: em alerta, até a crise; em crise, até a insolvência; sem vencida ou já insolvente, null. `nextEndsCareer` só é verdadeiro na crise da Empire Bronze.
- `nextOffersAt` é o que a seção já guarda; nada novo vai para o save.
- `repayReason` vem da regra pura do próprio comando (`team_credit.repay`), sem aplicar o efeito.
- Nada disso é guardado no save.

### 4.2 Finanças

O **seletor de seção** (Resumo, Movimentações, Empréstimos) é a primeira linha do conteúdo e rola com ele. A seção escolhida fica na memória enquanto a área existir.

**Resumo**, nesta ordem:

| Bloco | Conteúdo | Origem |
| --- | --- | --- |
| Aviso de atraso, se houver | Estágio, dias, próximo marco, total vencido e **o que resolve** (§4.6) | `economy:delinquency` |
| **Caixa** | Total; livre até 31/12; já comprometido; vencido, se houver | `economy:balance` |
| **Teto da temporada** | Gasto, comprometido, margem e limite. Cartão próprio, nunca somado ao caixa | `economy:cap` |
| Contas vencidas, se houver | Uma linha por conta: tipo, valor, vencimento original | `economy:delinquency` |
| Próximos vencimentos | As três próximas datas, com o total por tipo, como no Início; "Ver todos" abre a lista por mês até 31/12 | `economy:obligations` |
| **Projeção até 31/12** | Menor saldo e a data; saldo em 31/12; gráfico de uma série | `economy:projection` |

- O cartão do teto usa o estado da DEV-030A: margem negativa diz "Gasto e compromissos acima do teto", e até 10%, "Perto do teto".
- **Caixa livre negativo** aparece com sinal e com a frase "Os compromissos até 31/12 passam do caixa em US$ X".
- **A projeção diz o que não conta:** "Só entram valores já garantidos: transmissão e patrocínios assinados. Ofertas, multas e obras futuras não entram." Saldo abaixo de zero mostra o primeiro dia e "Falta dinheiro a partir de {data}".
- O gráfico tem a mesma informação em texto (menor saldo e saldo final). Em 960 × 540 ele fica depois do texto.

**Movimentações**
- **Seletor de mês**, do primeiro mês da carreira ao atual; abre no atual. Mostra o mês e a temporada.
- **Relatório do mês** (`economy:monthly_report`): caixa no começo, receitas, despesas, empréstimos, patrimônio e caixa no fim, nessa ordem, para a conta fechar na leitura. Tocar em receitas ou despesas abre as linhas por tipo. Juros aparecem à parte. Venda de instalação e devolução de obra ficam em patrimônio, **não** em receitas.
- **Movimentações do mês** (`economy:movements`): data, tipo, quantidade e valor, do mais novo para o mais antigo.
- Mês atual: "Até hoje", com dívida, pendente e margem. Nos anteriores esses dados não existem e **não aparecem**, em vez de "—" ou zero.

**Empréstimos**
- **Quanto a equipe pode dever:** limite, dívida atual e disponível, com a regra em uma frase: "O limite é {debtLimitBp, em %} da receita garantida desta temporada. Assinar patrocínios aumenta o limite." Hoje, 30%.
- **Simular:** seletor de valor, do mínimo da consulta (hoje US$ 10.000) até o disponível, em passos iguais ao mínimo, sem centavos e com digitação opcional; prazo entre os de `termsMonths` (hoje 12, 24 ou 36 meses). Ao mudar, mostra parcela, juros totais, total a pagar e **quantas parcelas vencem até 31/12** (`economy:loan_quote`). O botão repete a ação: "Contratar US$ 100.000".
- Abre no **mínimo** e no menor prazo, sem sugerir valor. O máximo é o disponível, arredondado para baixo no dólar.
- **Empréstimos ativos:** lista tocável com saldo, parcela e parcelas pagas. O detalhe traz juros pagos e futuros, próximas parcelas e **Quitar**: "Quitar por US$ {saldo}", com "Você deixa de pagar US$ {juros futuros} de juros".
- **Quitados** ficam recolhidos em "Quitados ({n})".

| Situação | O que a tela mostra |
| --- | --- |
| Disponível menor que o mínimo | Seletor bloqueado: "O disponível é menor que o empréstimo mínimo, de {mínimo}." |
| `activeLoans` igual a `maxActiveLoans` (hoje 20) | Seletor bloqueado, com `loan_limit_reached` |
| Quitação com parcela vencida, ou sem caixa livre | Botão bloqueado, com `repayReason` |
| Nenhum empréstimo | "A equipe não tem empréstimos." |

### 4.3 Instalações

**Lista** com as 14, em dois grupos: **Da equipe** e **Para construir**, na ordem do catálogo. Linha: nome, nível ("Nível 2 de 10"), manutenção mensal e um estado: em obra ("até 16 jan"), nível máximo, ou nada. Em "Para construir", o custo e o prazo.

**Detalhe**

| Bloco | Conteúdo |
| --- | --- |
| Situação | Nível, manutenção mensal, vagas que oferece e **uso** |
| Obra em andamento | Nível de destino, data de término, e **Cancelar obra**, com o valor que volta |
| Próximo nível ou construção | Custo, prazo, data de término, manutenção nova e o que aumenta. Botão com o valor: "Melhorar por US$ 281.250" |
| Vender nível | Valor, nível que fica, manutenção nova e o que diminui. No nível 1: "Vender a instalação" |

- **Uso** vem de `people:capacity` e `academy:capacity`. Sede, fábrica, garagem e centro de treinamento têm uso próprio. Os sete centros de pesquisa **dividem** as mesmas vagas de engenheiro; cada um mostra as vagas que oferece, e o uso aparece como "nos centros de pesquisa: 3 de 5".
- **Durante a obra**, o nível atual segue valendo, em vagas e em manutenção, e a tela diz isso.
- A manutenção nova vale "a partir do dia 1 do mês seguinte ao término"; na venda, "a partir do próximo dia 1".
- **Instalação sem efeito nesta versão** (almoxarifado, túnel de vento e supercomputador): "Nesta versão, serve só de preparação: o uso chega na 0.3.0", na lista e acima do botão. Nos centros de pesquisa: "Os engenheiros ocupam vagas; os projetos chegam na 0.3.0" (O-04).
- **Bloqueio previsto** (sem caixa, crise, obra em andamento, nível máximo, mínimo da categoria): botão desabilitado e motivo logo abaixo. Sem caixa, também "faltam US$ X" (`missingCents`).
- **Venda com vagas ocupadas (L-09):** só o comando sabe. A recusa `capacity_occupied` aparece no lugar do botão, com "Nada mudou" e o que fazer. Funcionários e academia recusam com o **mesmo motivo**; o campo do erro diz qual foi:

| `field` | Texto | Leva a |
| --- | --- | --- |
| `people` | "Libere vagas em Pessoas / Funcionários." | Pessoas / Funcionários, `""` |
| `academy` | "Há jovens financiados nestas vagas. Encerre um financiamento em Pessoas / Academia." | Pessoas / Academia, `""` |

  O centro de treinamento pode ter os dois: liberado um, a nova tentativa mostra o outro. Se a área ou a aba ainda estiver bloqueada, vale a regra da DEV-030A §4.5: a linha não é tocável e diz a versão prevista. Campo diferente desses dois mostra só o motivo.

### 4.4 Contratos

**Espaços:** os sete, na ordem do catálogo, sempre visíveis. Estado: contratado (marca, valor da temporada, até quando), com ofertas ("2 ofertas até 31 jan") ou vago.

- **Espaço vago** usa `nextOffersAt`, nunca o mês: com data, "Sem ofertas. Novas ofertas em {data}"; null, "Sem ofertas até o fim desta versão". Numa carreira anterior ao módulo comercial, a primeira geração é no **dia seguinte** ao da abertura: aberta em 1/1, a tela diz 2/1.
- `catalogMissing` é erro de catálogo, não espaço vazio: mostra o estado de erro.

**Oferta, no detalhe do espaço.** Todas as ofertas juntas, uma embaixo da outra:

| Dado | Exemplo do ensaio, espaço principal em 1/1 |
| --- | --- |
| Marca | Drovanta Wear |
| Duração | 2 temporadas, até 31/12 da temporada 2 |
| Valor anual | US$ 2.400.000 |
| Entra ao assinar | US$ 1.160.000 |
| Por mês, no dia 1 | US$ 80.000, 11 vezes |
| Parte final | US$ 360.000, ainda não paga nesta versão |
| Vale até | 31 jan |

- Assinada no meio do ano, a oferta mostra o valor **desta temporada** com destaque e o anual ao lado.
- **Parte final:** "{finalShareCents} dependem do resultado da temporada, que chega na versão 0.4.0. Não conte com este valor." Nunca entra em soma, caixa ou projeção.
- **Duração maior que uma temporada:** "Os pagamentos das próximas temporadas chegam com a virada, em versão futura."
- Botões: **Assinar** e **Recusar**. Não há contraproposta (015.26), e a tela diz: "O patrocinador não negocia valores."

**Contrato assinado:** marca, espaço, assinatura, fim, valor da temporada, próxima parcela, quanto falta receber no ano e a parte final dormente. Não há botão de rescindir.

**Aviso de vencimento (T-11):** dias e nível vêm de **`contract_notice(today, endSeason)`**, em `pending_items.gd` (DEV-030A rev. 1.3 §4.5), com a data de `calendar:now`. Contrato que acaba nesta temporada mostra "Vence em 31/12" a partir de **2 de outubro** (90 dias, `info`) e, com destaque, a partir de **1 de dezembro** (30 dias, `important`), com "A renovação chega com a virada de temporada, em versão futura". A tela não faz a conta nem copia os limites. O espaço continua ocupado.

**Investidor:** nome, perfil, capital recebido e meta de construtores; "Bônus e multa da meta chegam na 0.4.0". Sem ação.

**Reputação:** pontos com uma casa, faixa e efeito nas ofertas ("As ofertas pagam 80% do valor de referência"), com "Nesta versão, a reputação só muda se a equipe ficar insolvente. Resultados de corrida contam a partir da 0.4.0."

### 4.5 Confirmações

Todas pelo sinal `confirm_requested` da DEV-027A: foco inicial em Cancelar, botão que repete a ação, confirmação vencida não executa.

| Ação | Confirma? | O diálogo diz |
| --- | --- | --- |
| **Contratar empréstimo** | Sim (**V-06**) | Quanto entra; parcela e prazo; juros totais; quantas parcelas vencem até 31/12 e que "as demais ficam para as próximas temporadas"; "As parcelas são obrigatórias. Depois de contratar, só dá para sair quitando o saldo." Botão: "Contratar US$ 100.000" |
| **Assinar patrocínio** | Sim (**V-06**) | Marca, espaço e duração; quanto entra agora e por mês; a parte final que ainda não é paga; "As outras ofertas deste espaço saem"; "Não dá para rescindir". Botão: "Assinar com Drovanta Wear" |
| **Vender nível** | Sim (028.25) | Quanto entra, nível que fica, vagas que se perdem; "Não dá para desfazer. Refazer o nível custa o preço cheio." No nível 1, que a instalação deixa de existir. Botão: "Vender por US$ 210.000" |
| **Cancelar obra** | Sim (028.25) | Quanto volta e quanto se perde; "O nível atual continua". Botão: "Cancelar e receber US$ 100.000" |
| **Construir ou melhorar** | Só se terminar depois de 31/12 (**T-08**) | Texto comum de `season_notice.gd`: "Termina em 15/1; esta versão para em 31/12. Continuar?" |
| Recusar oferta | Sim (O-01) | "A oferta sai de vez." Com `nextOffersAt`, também "Outra pode chegar em {data}" |
| Quitar empréstimo | Não (O-02) | — |

- **Nunca dois diálogos seguidos** para a mesma ação.
- **T-08 não proíbe**, nem em 31/12 às 23h. Empréstimo e patrocínio longo não usam o texto da T-08: todo empréstimo, até o de 12 meses, tem parcela depois de 31/12, e o diálogo da V-06 já diz isso.
- **Com conta vencida**, os diálogos que trazem dinheiro (empréstimo, patrocínio, venda e cancelamento) avisam: "A equipe tem US$ X em contas vencidas. O dinheiro que entra paga primeiro essas contas."
- **Valores são os do momento de abrir.** Confirmado, a tela envia o comando, que confere tudo de novo. Recusa mostra o motivo no mesmo lugar, com "Nada mudou", e relê o painel.
- Toque duplo no botão do diálogo envia um comando só.

### 4.6 Atraso, crise e fim

**O jogo não tem comando de pagar conta.** A vencida é quitada sozinha, **inteira**, da mais antiga para a mais nova, a cada entrada de dinheiro e a cada vencimento, pulando a que não cabe (DEV-014, DEV-017). Três textos atuais dizem o contrário e mudam (O-03, aprovada):

| Chave (nome depois da DEV-027A) | Hoje | Novo pt-BR | Novo en |
| --- | --- | --- | --- |
| `economy.stage.alert` | "… Pague a mais antiga para não entrar em crise." | Em atraso: há contas vencidas. Elas são pagas sozinhas, da mais antiga para a mais nova, quando houver caixa. | Overdue: there are unpaid bills. They are paid automatically, oldest first, as soon as there is cash. |
| `economy.reason.financial_crisis` | "… Pague as contas vencidas antes deste gasto." | A equipe está em crise financeira. Este gasto volta quando as contas vencidas forem pagas. | The team is in financial crisis. This spending returns once the overdue bills are paid. |
| `economy.reason.overdue_installments` | "Pague as parcelas vencidas antes de quitar o empréstimo." | Este empréstimo tem parcela vencida. Dá para quitar depois que ela for paga. | This loan has an overdue installment. You can repay it once that is paid. |

O aviso de atraso mostra `days`, `daysToNextStage` e `nextStage` ("Dia 94: faltam 26 para a insolvência") e, embaixo, **o que traz dinheiro**, só com o que existe agora: ofertas de patrocínio abertas, empréstimo disponível, nível que pode ser vendido, obra que pode ser cancelada. Cada linha leva ao lugar e não executa nada (§4.7). Com `nextEndsCareer`, o aviso diz também: "Se as contas continuarem vencidas, a carreira termina em {daysToNextStage} dias." Nenhum desses números é escrito na tela.

| Situação | Comandos | Consulta |
| --- | --- | --- |
| Alerta | Livres | Livre |
| Crise | Obra nova bloqueada (`financial_crisis`); empréstimo, patrocínio, venda e cancelamento livres | Livre |
| 31/12, 23h | Livres, com T-08 na obra | Livre |
| Carreira encerrada | **Todos** bloqueados, com `career_ended` | Livre |

O bloqueio da carreira encerrada vem de `endedAt`, em **`economy:delinquency`**, que a tela já consulta, porque as cotações não olham a fase. `career:get_state` não é usada: copia o estado inteiro, e o parecer mediu 47 ms contra 1 ms num save pesado.

### 4.7 Navegação e estados

- **Voltar:** diálogo → detalhe → lista, na mesma posição → Início. Trocar de aba ou de seção não cria passo.
- **Atalhos:** com esta entrega, os atalhos da DEV-030A para Empresa e a linha de obra concluída do resumo passam a funcionar.
- **Abrir no item:** o painel segue o contrato único da **DEV-030A rev. 1.3 §4.5**, sem repeti-lo: `open_tab(id)` pelo menu e pela aba; no atalho, `open_tab` e **sempre** `open_item(item_id) -> bool`. O que cada código abre em Empresa:

| Assunto | Aba | `item_id` | O painel abre |
| --- | --- | --- | --- |
| Atraso, crise, teto, caixa projetado | Finanças | `""` | **Resumo**, mesmo que a última seção seja outra |
| Obra em andamento ou concluída, instalação | Instalações | `facilityId` (`facility:garage`) | Detalhe da instalação, tenha ela obra ou não. Nunca o código da obra (`facility_work:N`), que some ao concluir |
| Oferta de patrocínio | Contratos | `slotId` (`sponsor_slot:main`) | Detalhe do espaço. Se a oferta já venceu, o espaço aparece vago: o item ainda existe |
| Patrocínio | Contratos | `contractId` (`sponsor_contract:N`) | Contrato assinado, no detalhe do espaço dele |
| Vários itens, ou nenhum | Instalações ou Contratos | `""` | A lista, no começo, sem detalhe |

- Empresa **não tem destino reservado**. Código que não existe mais: a lista com "Este item não está mais disponível" e `false`. Falha de leitura: o erro e `true`; "Tentar novamente" abre o item pedido.
- **Atalhos de dentro de Empresa** (§4.6): para outra aba, `open_area_requested("company", aba, item_id)`, sempre com os três; para Empréstimos, a partir do Resumo, o painel só troca a seção.
- **Depois de comando aceito:** `state_changed`, painel relido e confirmação curta no lugar ("Obra iniciada: termina em 16 jan"). O foco vai para essa frase, para o leitor de tela.
- **Dado antigo:** falha de leitura limpa o painel e mostra "Não foi possível ler {assunto}", com "Tentar novamente". Uma vista com erro não derruba as outras abas.
- **Vazio:** sem empréstimos, sem movimentações no mês, sem ofertas, sem vencimentos até 31/12. "US$ 0" é dado, não vazio.
- **Nomes** só pela fachada da DEV-027A. Código sem nome vira "—" e reprova o teste.
- **Primeira dobra** em 960 × 540: Finanças mostra o aviso, se houver, ou caixa e teto; Instalações, a primeira linha da lista; Contratos, o primeiro espaço.

### 4.8 Ensaio

Cópia descartável de `c296537`, Godot 4.7.2-stable, módulos de produção, investidor moderado, um centro de pesquisa, sem rivais, em contêiner.

| Medida | Resultado |
| --- | --- |
| Crédito em 1/1, sem patrocínio | Limite de US$ 600.000 (30% de 2.000.000) |
| Crédito com os sete patrocínios assinados em 1/1 | Limite de US$ 1.946.400 |
| US$ 600.000 em 12, 24 e 36 meses | Parcelas de US$ 53.309,27, 28.244,08 e 19.928,59; juros de US$ 39.711,27, 77.858,02 e 117.429,09. **Só 11 parcelas até 31/12 nos três** |
| Obra e empréstimo pedidos em 31/12, 23h | Aceitos. A obra termina em 15/1 da temporada 2, e o empréstimo não cria nenhuma obrigação nesta temporada |
| Ofertas sem espaço ocupado | 2 por espaço em janeiro, 1 por espaço em cada mês seguinte |
| Lançamentos de um ano, com sete patrocínios e sem pessoal | 163: 20 em janeiro e 13 por mês. Agrupados por dia e tipo, 5 e 2 linhas |
| 14 cotações de instalação, depois de um ano | Cerca de 7 ms |

Um empréstimo tomado em 31/12 não paga nenhuma parcela **nesta versão**, porque a temporada 2 ainda não existe. Não é defeito da tela e nada muda aqui; fica anotado para o balanceamento da virada (PEND-016-02).

### 4.9 Convivência e testes existentes

- **Ordem:** a branch `dev/027b` nasce da `main` com o código da DEV-030A. Em paralelo com a DEV-028A; quem entrar depois refaz só as linhas de registro.
- **DEV-021C** (código na `main`): a multa adiada é obrigação comum e aparece em vencimentos e vencidas. **DEV-025B** pode criar tipos de lançamento, obrigação ou motivo. Tipo sem texto reprova o T03.
- **Testes que mudam**, só porque a resposta ganhou campos: os que comparam por igualdade a resposta inteira de `economy:debt_limit`, `economy:loans`, `economy:delinquency`, `commercial:offers` ou `commercial:contracts` (DEV-015, 016 e 017). A implementação lista um a um; nenhuma verificação é retirada.
- **T07 da DEV-027A** (texto igual à cópia congelada das 62 chaves migradas): muda **só** para `economy.stage.alert`, `economy.reason.financial_crisis` e `economy.reason.overdue_installments`, nos dois idiomas. O teste passa a exigir nelas o texto novo da §4.6, letra por letra. As outras **59** continuam comparadas com a cópia, que não é regravada.
- A tabela de motivos da DEV-027A recebe só o que for novo. Esta especificação **não cria motivo**: `month_not_available` passa a ter tela, mas o seletor nunca oferece um mês inválido, e ele continua técnico.
- O teste das áreas da DEV-030A que espera Empresa bloqueada passa a esperar aberta.

## 5. Aceite

| ID | Critério |
| --- | --- |
| A01 | Empresa abre com três abas; as outras áreas não mudam; só as linhas de registro são tocadas fora da lista da §3 |
| A02 | Finanças: cada número é o da consulta; caixa e teto em cartões separados; a projeção mostra o primeiro dia negativo e diz o que não conta |
| A03 | Movimentações: em todo mês de um ano, a soma das linhas é a variação do caixa, e o relatório fecha; mês anterior não mostra dado que só existe hoje |
| A04 | Empréstimo: limites do seletor vindos da consulta; o contratado é igual ao simulado; quitação bloqueada com motivo antes do toque |
| A05 | Instalações: as 14 aparecem; `facilities:overview` é igual a `quote`, `works` e `capacity`; construir, melhorar, vender e cancelar funcionam pela tela; a recusa por vaga ocupada aparece e nada muda |
| A06 | Contratos: o que a oferta promete ao assinar e por mês é o que o razão recebe; a parte final aparece como não paga; não há contraproposta nem rescisão |
| A07 | Confirmações conforme a §4.5: V-06, 028.25 e T-08; Cancelar com foco; um diálogo por ação; toque duplo envia um comando |
| A08 | T-11: nada em 1/10, aviso em 2/10, reforço em 1/12, com o texto da renovação; contrato que não acaba na temporada não avisa |
| A09 | Atraso, crise, 31/12 e carreira encerrada conforme a §4.6, na sessão e depois de carregar; nenhum texto manda o jogador pagar uma conta; as outras 59 chaves migradas não mudam; nenhum percentual, prazo ou marco escrito na tela ou nos textos **novos ou alterados por esta entrega** (as chaves migradas `economy.stage.crisis` e `economy.stage.insolvent` mantêm os 90 e 120 dias) (N1); carreira encerrada mostra só "Sem ofertas", sem a data de `nextOffersAt` (N2) |
| A10 | Voltar, atalhos pelo contrato da DEV-030A §4.5 e pela tabela da §4.7, item inexistente, vazio, erro e bloqueado conforme a §4.7 |
| A11 | Tamanhos, idiomas, margens e dados extremos da VISUAL-020 §8, sem corte nem rolagem horizontal; nenhum código na tela |
| A12 | Telas não importam `core/domain`, `modules/` nem `persistence/`; arquivos proibidos sem diferença; save, sequência e RNG iguais aos dos mesmos comandos sem a tela; consultas não mudam o estado |
| A13 | Suíte completa local registrada (OPS-CI-02) |

## 6. Testes

| ID | Tipo | Conteúdo |
| --- | --- | --- |
| T01 | Unidade e integração | `facilities:overview`: 14 linhas em ordem; cada campo contra `quote`, `works`, `capacity` e contra o efeito do comando; nível máximo, almoxarifado no 5, obra em andamento, mínimo da categoria, sem caixa com `missingCents` exato (falta um centavo; caixa exato) e igual ao custo menos o `freeCashCents` de `can_charge`; crise e teto com `missingCents` 0; antes da equipe |
| T02 | Integração | `economy:movements`: um ano com todos os tipos do razão; soma igual à variação do caixa; agrupamento; dois tipos no mesmo dia; tipos intercalados (A, B, A), na ordem da §4.1; mês vazio; antes da criação; futuro; carreira criada no meio do ano |
| T03 | Integração | Todo tipo do razão, de obrigação, linha de relatório e motivo tem texto nos dois idiomas; toda chave dos fragmentos tem par; os três textos da §4.6, com o T07 da DEV-027A adaptado conforme a §4.9 |
| T04 | Integração | `delinquency`: campos novos sem vencida, com 1, 89, 90, 119 e 120 dias, na Bronze e fora dela, iguais ao estágio que o tempo produz; `debt_limit` e `loans`: campos novos contra o catálogo e o comando; `repayReason` nos quatro casos, igual à recusa de verdade; a consulta não muda o estado |
| T05 | Integração | `offers` e `contracts`: `plan` igual ao que o aceite lança, em janeiro, no meio do ano e em dezembro (tudo no ato, sem parcela mensal); soma de ato, parcelas e parte final igual ao valor da temporada; `endSeason`; `remainingCents` a cada mês; `nextOffersAt` na abertura, em cada mês, em dezembro (null) e em save anterior ao módulo aberto em 1/1 (2/1) e em 31/12 (null) |
| T06 | Fluxo na tela | Cada uma das oito ações: aceita, cancelada, recusada com lista desatualizada, toque duplo, confirmação vencida por troca de aba; texto do diálogo com os valores certos. **Depois de cada uma das oito aceitas, salvar e reabrir** com as conferências da DEV-026A, com o mesmo estado; inclui vender o nível 1 e cancelar obra. Venda recusada por funcionário, por jovem e pelos dois, com Pessoas e Academia abertas e bloqueadas |
| T07 | Fluxo na tela | T-08: obra que termina em 30/12, 31/12 e 1/1; pedido em 31/12, 23h; T-11 nos dois lados de cada data, igual a `contract_notice` |
| T08 | Fluxo na tela | Sem caixa: alerta, crise e encerrada, pela carreira da DEV-030A §4.3; entrada que paga vencidas, com o aviso no diálogo; sessão nova depois de carregar |
| T09 | Fluxo na tela | Voltar, posição da lista; cada linha da tabela da §4.7; última seção em Empréstimos: o menu volta a ela, e o atalho "Conta vencida" abre o Resumo; obra antes, durante e depois de concluir pelo mesmo `facilityId`; oferta vencida; `open_item("")` devolve `true`; item que sumiu; falha de leitura e nova tentativa; atalhos internos; troca de idioma e de tamanho com seção e mês preservados, falha de leitura em cada vista |
| T10 | Arquitetura | Importações; arquivos da §3; nenhuma conta de preço, prazo ou limite em `ui/screens/company/`, nem `career:get_state` |
| T11 | Layout | VISUAL-020 §8: nove dígitos, negativos, 20 empréstimos ativos, 7 contratos, 14 instalações, primeira dobra, alvos de 48 e 64 |
| T12 | Desempenho | Com um ano de razão, no contêiner, menor de até 5: abrir cada aba até 100 ms; `facilities:overview` até 50 ms; com 20 empréstimos de 36 meses, abrir Empréstimos até 150 ms. As mesmas medidas em **1/1 com elenco, funcionários e jovens completos**, quando há mais obrigações. No **save pesado da DEV-026A** (13.000 lançamentos e 5.000 obrigações), só registrar os tempos, **sem meta** |

**Mutações:** M1 caixa e teto somados; M2 parte final somada ao que entra; M3 `plan` calculado com o mês da criação da oferta, e não com o de hoje; M4 empréstimo sem confirmação; M5 patrocínio sem confirmação; M6 obra que passa de 31/12 sem aviso; M7 obra que termina em 31/12 com aviso; M8 T-08 proíbe; M9 dois diálogos na mesma ação; M10 foco inicial em confirmar; M11 toque duplo contrata dois; M12 seletor passa do disponível; M13 mínimo escrito na tela; M14 venda de instalação como receita; M15 movimentação fora do mês; M16 grupo junta tipos diferentes; M17 mês anterior mostra dívida zero; M18 aviso de 90 ou 30 dias deslocado em um; M19 `capacity_occupied` engolida; M20 comando livre na carreira encerrada; M21 empréstimo bloqueado na crise; M22 nome vira código; M23 dado antigo depois de falha; M24 lista perde a posição; M25 item que sumiu abre detalhe vazio; M26 comando aceito sem `state_changed`; M27 `overview` com a capacidade do nível errado; M28 juros futuros no lugar dos pagos; M29 consulta de quitação altera o estado; M30 aviso de vencidas ausente no diálogo; M31 `open_item("")` mantém a última seção; M32 obra aberta pelo código da obra; M33 `open_item("")` devolve `false`; M34 percentual do limite ou dias do marco fixos na tela; M35 `missingCents` calculado pelo caixa total; M36 novas ofertas sempre no dia 1; M37 recusa da academia com o texto de funcionários; M38 grupo do dia ordenado pelo lançamento mais antigo; M39 fim de carreira anunciado fora da Bronze.

**Capturas** em `docs/entregas/evidencias/DEV-027B/`: as três seções de Finanças, lista e detalhe de Instalações, espaços e oferta em Contratos, cada diálogo, crise, 31/12 e encerrada, em 960 × 540 com texto normal e grande, nos dois idiomas.

## 7. Riscos

| Risco | Mitigação |
| --- | --- |
| Jogador conta com os 15% finais | Texto fixo em oferta, diálogo e contrato; fora de toda soma (M2) |
| Dívida alta sem noção do ano seguinte | O diálogo mostra juros totais e parcelas depois de 31/12 |
| Investir em instalação sem uso na versão | Aviso na lista e acima do botão (O-04) |
| Regra escondida na tela | T10; tudo que é valor, limite ou motivo vem de consulta |
| Cotação e comando divergirem | Mesmas funções puras; T01, T04 e T05 comparam com o efeito |
| Tela cheia em 960 × 540 | Seções, detalhe separado, primeira dobra testada |
| Consulta pesada com o razão grande | T12; `overview` pede a cotação uma vez por tipo. No save pesado, o parecer mediu 20 ms por cotação: as 14 dariam cerca de 280 ms. Um ano da 0.2.0 não chega a esse tamanho; o tempo fica registrado para a virada de temporada |
| Base mudar antes do código | Revisão desta especificação |

## 8. Pendências

- **PEND-027B-01:** código da DEV-026A, 027A e 030A. Bloqueia a implementação.
- **PEND-027B-02:** nome de quem pagou ou recebeu em cada movimentação. No pagamento de uma conta, o razão guarda só o código da obrigação, que é apagada ao ser paga; dar o nome exigiria mudar o save. Sem entrega definida.
- **PEND-027B-03:** resumo anual (026.21), só com a virada de temporada.
- **DIV-27B-01:** **resolvida** pelo contrato `open_item` da DEV-030A rev. 1.3 §4.5 (PR nº 200).
- **PEND-015-01, PEND-016-01 e PEND-016-02:** seguem abertas; a tela só as explica.
- **L-02, L-03, L-07 e L-09:** resolvidas por esta entrega, quando implementada.

## 9. Decisões do criador

**O-01 a O-05 aprovadas em 26/12/2026, como recomendadas** (comentário no PR nº 195).

| ID | Pergunta | Decisão |
| --- | --- | --- |
| **O-01** | Pedir confirmação para **recusar** oferta de patrocínio? A VISUAL-020 não lista este caso | **Sim.** A oferta sai de vez, e Recusar fica ao lado de Assinar. É exclusão irreversível (028.25) |
| **O-02** | Pedir confirmação para **quitar** empréstimo antes do prazo? | **Não.** O painel já mostra valor e economia, e o botão traz o valor, como na obra comum |
| **O-03** | Trocar os três textos que mandam "pagar" contas vencidas? | **Sim.** Não existe comando de pagar: o jogador procuraria um botão que não há |
| **O-04** | Avisar que almoxarifado, túnel e supercomputador ainda não têm uso? | **Sim, avisar sem proibir.** O túnel custa US$ 1.200.000 e só rende na 0.3.0 |
| **O-05** | Movimentações agrupadas por dia e tipo, com a quantidade, ou uma linha por lançamento? | **Agrupadas.** Com a folha, o dia 1 teria dezenas de linhas iguais e sem nome |

Nenhuma cria regra de jogo.

## 10. Revisão

- **Revisão documental** por FEM-CCD. `code-review` não aplicado, por não haver alteração de código. Suíte não executada, pelo mesmo motivo; CI não disparado (OPS-CI-02).
- **CCGS 1.3.0:** nenhum arquivo do pacote lido, porque o zip está indisponível nesta sessão (limitação registrada).
- **Conferido no código:** formas de consulta e comando, motivos de recusa, quitação automática das vencidas, divisão do patrocínio e capacidade por instalação. Os números da §4.8 são do ensaio; as datas da T-11 saem do calendário de 365 dias.
- **Não conferido:** larguras, primeira dobra e tempos das telas, que ainda não existem.
- **Rev. 1.1:** conferidos no código da `main` `37b6da6` o campo do erro de `capacity_occupied` em `people` e `academy`, o `freeCashCents` de `can_charge`, os limites de atraso e a primeira geração de ofertas. Os tempos do save pesado são do parecer e não foram repetidos aqui.
