# DEV-028A — Funcionários e contratação

**Revisão 1.1 · 27/12/2026 · FEM-CCD** — aplica o parecer do Code 4 no PR nº 194 (B1, B2, C1 a C8), registra a aprovação das D-01 a D-04 e passa a partir da DEV-030A rev. 1.3 (PR nº 200).

**Revisão 1.0 · 26/12/2026 · FEM-CCD · Motorsport Empire · Fórmula Empire (en: Formula Empire)**

**Especificado, não implementado.** Entrega 3b da ordem do [`LEV-027-030.md`](../analises/LEV-027-030.md) §7, em paralelo com a DEV-027B. Pela T-02, absorve a parte de funcionários da antiga DEV-029. Parte da [`DEV-027A`](DEV-027A.md) rev. 1.1 e da [`DEV-030A`](DEV-030A.md) rev. 1.3 (PR nº 200) e não repete o que é delas: áreas e abas, contrato do painel, componentes, nomes, motivos, pendências, avanço e moldura.

| Condição para virar código | Situação em 26/12/2026 |
| --- | --- |
| Auditoria desta especificação | Parecer do Code 4 aplicado na rev. 1.1; falta a conferência |
| Código da DEV-026A, da DEV-027A (partes 1 e 2) e da DEV-030A na `main` | **Pendente.** A parte 1 da DEV-027A já está (PR nº 192); a DEV-026A está em PR aberto (nº 193) |
| Decisões D-01 a D-04 (§9) | **Aprovadas** pelo criador em 26/12/2026 21:49, como recomendadas |
| DEV-030A rev. 1.3 (O-01, §9): `open_item` e `contract_notice` | Em PR (nº 200). Precisa estar integrada antes deste código |
| Código da DEV-021C | Não bloqueia (§4.6). Ainda não está na `main` |
| Código da DEV-025A | Só para a §4.7 (equipes rivais). Sem ele, essa parte passa para a DEV-028B |
| Autorização do criador para implementar | Pendente |

## 0. Fontes

| Fonte | Uso |
| --- | --- |
| [`LEV-027-030.md`](../analises/LEV-027-030.md) §§3 a 9 | T-02, T-08, T-09, T-11, T-12, T-13 e T-17; lacunas L-08 e L-10 |
| [`VISUAL-020.md`](../VISUAL-020.md) §§3.4, 4.4, 5, 6 e 8 | Abas, confirmação, voltar, atalhos, estados e tamanhos; V-06 |
| [`GDD-CONSOLIDADO.md`](../GDD-CONSOLIDADO.md) §13D.5; registro 028.25 | Desembolso, variação da folha e compromissos até o fim da temporada; rescisão com confirmação |
| [`DEV-019-020.md`](DEV-019-020.md) §§4.2, 4.3, 4.5 e 4.7 | Faixas, vagas, proposta, resposta e consultas |
| [`DEV-021-022.md`](DEV-021-022.md) §4.4; [`DEV-021C.md`](DEV-021C.md) §§4.2, 4.5, 7 e PEND-021C-01 | Rescisão, multa adiada e o texto do vencimento |
| [`DEV-025A.md`](DEV-025A.md) §§4.3 e 4.9 | O que as consultas mostram com rivais; `rivals:teams` e `rivals:team` |
| Código da `main` `c296537`: `modules/people/`, `modules/market/`, `core/domain/people/`, `core/domain/market/` | Lido e, nos ensaios da §4.4, executado em cópia descartável |

## 1. Objetivo

Deixar o jogador **montar a equipe de funcionários**: ver quem tem, quantas vagas há e quanto custa a folha; procurar profissionais livres, propor salário e duração, receber a resposta e rescindir. É a entrega que abre os menus **Pessoas** e **Mercado**.

## 2. Escopo

**Inclui**
- Pessoas / Funcionários: folha, vagas, quadro por departamento, detalhe da pessoa e histórico (§4.2; T-11, T-13);
- Mercado / Contratações, parte de funcionários: funções, livres, detalhe e proposta (§§4.3 e 4.4; T-09);
- propostas enviadas e respondidas, com o motivo (§4.5);
- rescisão com multa e vencimento antes de confirmar (§4.6; PEND-021C-01);
- perfil curto das equipes rivais da categoria, se a DEV-025A já estiver no código (§4.7; T-17);
- `market:quote` com salário, duração e propostas já enviadas; consulta `people:history`; um campo em `people:payroll` (§4.8; L-08, L-10).

**Exclui**
- pilotos: elenco, mercado, papel, atributos e comparação (DEV-028B); jovens (DEV-028C);
- comparação de funcionários (T-12), atributos deles e qualquer efeito no trabalho da equipe (0.3.0);
- trocar uma pessoa por outra numa confirmação só (T-10), cancelar proposta e renovar contrato: não há comando;
- aviso de pessoa contratada por rival (DEV-030B) e disputa por profissionais (DEV-025B);
- salário pedido, vagas, multa, escore e qualquer outra regra; saves, catálogos e APK.

## 3. Arquivos

| Pode alterar ou criar | Motivo |
| --- | --- |
| `ui/screens/people/people_panel.gd`, `staff_view.gd`, `staff_detail.gd` (novos) | Área Pessoas |
| `ui/screens/market/market_panel.gd`, `hiring_view.gd`, `offer_form.gd`, `offers_view.gd`, `rival_view.gd` (novos) | Área Mercado. `rival_view.gd` só com a §4.7 |
| `ui/composition/area_panels.gd` e o registro das áreas da DEV-027A | Uma linha por área; Pessoas e Mercado abertos, com as abas da §4.1 |
| `modules/market/market_queries.gd` | `market:quote` ampliada (§4.8) |
| `modules/people/people_queries.gd`, `people_module.gd` | `people:history` e o campo de `people:payroll` (§4.8) |
| `localization/modules/people/`, `localization/modules/market/` | Textos novos, pt-BR e en |
| `tests/…/test_dev028a_*`, fixtures de `tests/` e as adaptações da §6 | Testes |
| `docs/NAVEGACAO.md`, `docs/CONTRATOS-TECNICOS.md` §18, `docs/REFERENCIAS-EXTERNAS.md`; relatório e capturas em `docs/entregas/` | Contratos e registro |

**Proibido:** `core/domain/`, `simulation/`, `persistence/`, `data/`, os demais arquivos de `modules/`, `core/application/`, `ui/composition/` fora do registro, a moldura (`manager_home_screen.gd`, `manager_header.gd`, `ui_responsive_shell.gd`), `time_flow.gd`, os componentes de `ui/components/`, `project.godot` e `export_presets.cfg`. Nenhuma versão de save, seção ou catálogo muda.

## 4. Projeto

### 4.1 Áreas e abas

| Área | Abre nesta entrega | Continua bloqueada, com motivo |
| --- | --- | --- |
| Pessoas | Funcionários | Pilotos e Academia (0.2.0, até a DEV-028B e a DEV-028C) |
| Mercado | Contratações | Materiais e Componentes (0.3.0) |

- **Seletor de Contratações:** Funcionários e **Propostas (n)**, com o número das que aguardam resposta. A opção Pilotos, da VISUAL-020 §5.1, entra entre as duas com a DEV-028B, porque o seletor da base não tem opção bloqueada. Propostas fica no seletor, e não numa linha da lista: não gasta altura e dá um lugar próprio ao atalho. As três opções cabem em uma linha de 48 (50 com texto grande) na largura de 740, nos dois idiomas, medido com o componente da `main`.
- Os dois painéis seguem o contrato da DEV-027A §4.2: só consultam, enviam comandos e emitem `confirm_requested`, `state_changed` e `open_area_requested`.
- **Voltar:** cada painel guarda a pilha dele. Do detalhe volta à lista, na mesma posição; da lista de pessoas, às funções; dali, a moldura leva ao Início. Trocar de aba ou de seção não cria passo.
- **Depois de cada comando aceito,** o painel relê tudo e emite `state_changed`. Depois de avançar, a moldura chama `reload()`. Se o item aberto não existe mais, o painel volta à lista com "Este item não está mais disponível".

**Chegada por atalho.** Vale o contrato único da DEV-030A rev. 1.3 §4.5: o atalho chama `open_tab` e sempre `open_item(item_id)`; o menu e o toque na aba, só `open_tab`, e o painel volta à última seção.

| `open_item` | Em Pessoas / Funcionários | Em Mercado / Contratações |
| --- | --- | --- |
| `""` | Quadro, na lista | Funcionários, nas funções |
| `personId` | Detalhe da pessoa no quadro | Detalhe da pessoa livre, com a proposta. Voltar leva à lista da função dela |
| `staff` | — | Funcionários, nas funções |
| `offers` | — | Propostas (§4.5) |
| Pessoa que não está ali | `false`: quadro, com o aviso | `false`: funções, com o aviso |

`drivers` é reservado para a DEV-028B; até lá, nenhum atalho o usa.

| Atalho | Destino |
| --- | --- |
| Contrato no último ano, um funcionário / vários | Pessoas / Funcionários, `personId` / `""` |
| Proposta enviada ou resposta recebida, uma ou várias | Mercado / Contratações, `offers` |
| "Ir ao Mercado", no quadro vazio | Mercado / Contratações, `staff` |
| Proposta aceita (§4.5) | Pessoas / Funcionários, `personId` |
| Função sem vaga (§4.3) | Empresa / Instalações, `facilityId` da instalação que a oferece; `""` para centros de pesquisa, que são vários |

### 4.2 Pessoas / Funcionários

Seletor de seção: **Quadro** e **Histórico**.

**Quadro**, nesta ordem:

| Bloco | Conteúdo | Consulta |
| --- | --- | --- |
| Folha dos funcionários | Total por mês e quanto conta no teto e fora dele. Os pilotos não entram: aparecem na DEV-028B | `people:payroll` |
| Vagas | Uma linha por grupo: instalação, funções que dividem as vagas, "3 de 6 ocupadas". Grupo sem vaga diz "Nenhuma vaga" e por quê | `people:capacity` |
| Um bloco por departamento com gente | Nome, quantidade e folha do departamento; abaixo, a lista tocável | `people:staff`, `people:payroll` |

- **Linha da pessoa:** nome; função e salário por mês; estado com o fim do contrato. No último ano, com até 90 dias, o estado vira aviso e, com até 30, fica mais forte (T-11). Dias e nível vêm de `contract_notice(today, end_season)`, em `pending_items.gd` (DEV-030A rev. 1.3 §4.5), com a data de `calendar:now`. A tela não faz a conta nem copia os limites.
- **Vazio:** "Você ainda não tem funcionários." [Ir ao Mercado]. É o que todo jogador vê primeiro, porque a carreira começa sem ninguém. As vagas continuam visíveis.
- Os grupos usam o nome da instalação, pela consulta de nomes. A exceção é `research_centers`, que não é item de catálogo e recebe texto próprio: "Centros de pesquisa" / "Research centers".

**Detalhe da pessoa**
1. Nome, idade, país, função e departamento.
2. Contrato: salário por mês, início e fim ("31/12, temporada 2"). Vencendo: "A renovação chega com a virada de temporada, em versão futura".
3. **Faixa salarial** ("Faixa 3, intermediária"), com a frase "Define o salário pedido". Nunca como nota ou nível da pessoa.
4. Atributos: bloqueados, "Chegam na versão 0.3.0".
5. Histórico na equipe.
6. Rescindir (§4.6).

**Histórico** (T-13): contratações e rescisões de funcionários, da mais nova para a mais antiga: data, nome, função e salário, ou multa. Inclui quem já saiu e, por isso, não está no quadro. Pontos ganhos por atributo são de piloto e jovem, nas DEV-028B e 028C.

### 4.3 Mercado / Contratações

**Primeiro as funções, depois as pessoas** (D-04). A primeira tela traz, nesta ordem:

1. o seletor da §4.1;
2. **as sete funções**, em lista tocável: nome; dois dados, "15 livres" e "a partir de US$ 2.500"; estado "3 vagas" ou "Sem vaga";
3. **Equipes da categoria** (§4.7).

Ao tocar numa função, a lista das pessoas livres: nome; faixa salarial e salário pedido; estado "Proposta enviada", se for o caso. Ordem: faixa, depois código da pessoa.

- **Por que não um filtro com as funções:** são oito opções com nomes como "Desenvolvimento de pilotos". No seletor da base elas ocupariam de duas a três linhas de 48, em cerca de 299 de altura útil. A lista por função mostra as vagas antes de procurar e nunca monta 105 linhas (D-04).
- **Função sem vaga** continua tocável, para consulta. No começo é o caso de engenheiro e de desenvolvimento de pilotos, sem centros. A tela diz qual instalação oferece a vaga e leva a Empresa / Instalações; enquanto essa área estiver bloqueada, a linha não é tocável e diz a versão, como na DEV-030A §4.5.
- Vaga compartilhada vale para as duas funções: mecânico e engenheiro de corrida; administrativo e comercial. Quem divide aparece no topo da tela da função, com as vagas: "3 de 6 vagas livres, divididas com Engenheiro de corrida". A linha da função não cabe um terceiro dado.
- **Conta permitida na tela:** contar linhas e tomar o menor pedido de `market:list`. Somar ou subtrair dinheiro, não.
- **Vazio:** "Nenhum profissional livre nesta função agora".

### 4.4 Proposta (T-09)

O detalhe da pessoa livre traz a identificação da §4.2 e, no lugar do contrato, o formulário:

| Campo | Comportamento |
| --- | --- |
| Salário por mês | Seletor de valor, até `topMonthlyCents`. Começa no **pedido**, que é também o mínimo. Máximo: 150% do pedido (D-01). Passo de US$ 100; digitação em dólares inteiros |
| Duração | De 1 a 5 temporadas, começando em 1. Mostra o fim: "até 31/12, temporada 3" |

**Ordem dos blocos**, para caber na primeira dobra. Em 960 × 540 com texto grande há 281 de altura útil, e cada seletor de valor ocupa 95 (medida do Code 4):
1. nome; função e faixa salarial, em até duas linhas ao todo;
2. salário por mês;
3. **situação da proposta:** "Pode ser enviada" ou o motivo do bloqueio;
4. duração;
5. a cotação;
6. os avisos;
7. o botão, com o mesmo motivo ao lado se estiver bloqueado;
8. idade, país, atributos bloqueados e histórico.

**Uso dos seletores.** `configure()` interrompe o toque longo e repõe o valor. Por isso:
- é chamado só ao abrir a pessoa; a resposta da cotação atualiza os textos, nunca o seletor;
- o envio chama antes `commit()` nos dois seletores, refaz a cotação e só então envia, com o número que estava sendo digitado. Se esse valor for bloqueado, ou se o texto digitado não servir, nada é enviado e o motivo aparece.

**A cada mudança a cotação é refeita** e mostra:

| Mostra | Campo |
| --- | --- |
| Pago ao começar e data de início | `immediateCents`, `startsAt` |
| "Compromisso até 31/12, temporada N", com a temporada de `startsAt` | `untilSeasonEndCents` |
| Folha por mês, antes e depois | `payrollMonthlyCents`, `payrollMonthlyAfterCents` |
| Caixa livre e, se conta no teto, margem, em blocos separados | `freeCashCents`, `freeMarginCents`, `insideCap` |
| Vagas livres | `freeVacancies` |

**Em 31/12** a pessoa começaria em 1/1, e o compromisso é o da temporada 2 inteira: US$ 72.000 para US$ 6.000 por mês. A tela mostra a temporada e chama o caixa livre de "Caixa livre de hoje", porque os dois números são de temporadas diferentes. A conferência continua a da regra.

**Avisos fixos:**
- "Salário não é o único critério: a duração e a reputação da equipe também contam quando há disputa."
- "Hoje nenhuma outra equipe disputa esta pessoa: pagar mais não traz vantagem." Sai com a DEV-025B (PEND-028A-02).
- "Quanto mais longo o contrato, maior pode ser a multa para rescindir."

**De onde vem o máximo.** No escore, a oferta só conta até 150% do pedido (`offerRatioLimitBp`). Acima disso o jogador pagaria mais sem nenhum efeito, nem depois da DEV-025B. O limite é **da tela**, com o valor vindo da cotação; o comando continua aceitando mais. O mínimo evita uma recusa certa por `below_asking`.

**Propostas já enviadas contam.** Achado do ensaio, no código atual: `market:quote` olha cada proposta sozinha, e o envio só confere a vaga de hoje. Com 13 vagas livres, o jogo aceitou **30 propostas no mesmo dia, e 17 foram recusadas por falta de vaga**. Todas são respondidas no mesmo instante, em ordem de envio, somando vagas, caixa e teto.

A cotação passa a usar a mesma regra da resposta (`Resolution.resolve`) sobre as pendentes mais a nova. Ensaio com 124 propostas a funcionários e pilotos, em 12 carreiras, com caixa e teto apertados:

| Cotação | Acertou a resposta do dia seguinte |
| --- | ---: |
| Atual, isolada | 92 de 124 |
| Com as pendentes | **124 de 124** |

O acerto vale enquanto nada mais muda até a resposta; receitas, pagamentos ou ações do jogador podem alterá-la.

**Botão "Enviar proposta de US$ X por mês":**
- Bloqueado quando a cotação diz que seria recusada (D-03). A tela mostra **um** motivo, o primeiro desta ordem:

| Ordem | Condição | Motivo |
| ---: | --- | --- |
| 1 | `freeVacancies` = 0 | Não há vaga para a função |
| 2 | `blockedBy` preenchido | O motivo dele: não cabe nem sozinha |
| 3 | `freeVacanciesWithPending` = 0 | "As propostas que você já enviou ocupam as vagas" |
| 4 | `blockedWithPending` preenchido | "Com as propostas que você já enviou, o caixa livre não cobre esta" (ou a margem do teto) |

  A vaga vem primeiro porque a regra confere caixa, teto e só depois vaga. Sem vaga e sem caixa, a cotação responde `insufficient_free_cash`, e o comando recusaria por `capacity_exceeded`: o jogador resolveria o caixa à toa.
- **Sem diálogo** (V-06), porque o painel já mostra custo e efeito, e avisa ao lado: "Depois de enviada, a proposta não pode ser cancelada".
- **Exceção, em 31/12** (T-08): `season_notice.gd` detecta a resposta depois do fim, e a tela pede confirmação. O texto comum diz "Termina em", que não serve para proposta. O próprio: "A resposta chega em 1/1; esta versão para em 31/12. Enviar mesmo assim?".
- Enviada: o formulário dá lugar a "Proposta enviada: US$ X por mês, 2 temporadas. Resposta em 5/1".
- **Recusa depois do toque:** o motivo aparece no mesmo lugar, com "Nada foi cobrado". Os valores escolhidos ficam.
- Crise financeira não bloqueia proposta (E8). Carreira encerrada bloqueia, com o motivo. `market:quote` não informa isso: vem de `endedAt`, em `economy:delinquency`, que o parecer do PR nº 195 mediu em 1 ms, contra 47 ms de `career:get_state` num save pesado.

### 4.5 Propostas e respostas

Duas listas, de `market:offers`, só com `role` vazio até a DEV-028B:

- **Aguardando:** nome; função e salário; estado "Resposta em 5/1".
- **Respondidas**, da mais nova para a mais antiga: nome; salário e duração; "Aceita" ou "Recusada". No detalhe, a data e o motivo por extenso.

- Nome e função vêm de `people:identify` (DEV-030A §4.4); sem resposta, "—" e linha não tocável.
- **Aceita e ainda na equipe:** leva à pessoa em Pessoas. **Recusada e ainda livre:** leva ao detalhe dela, para propor de novo. Nos outros casos, só o texto.
- O save guarda a **última** resposta de cada pessoa, sem prazo. A tela diz "Última resposta de cada profissional". O destaque de sete dias é da pendência, na DEV-030A.

### 4.6 Rescisão (028.25)

O detalhe da pessoa já mostra a cotação de `people:terminate_quote`. O botão **Rescindir** é crítico e pede confirmação por `confirm_requested`.

| O diálogo diz | Quando |
| --- | --- |
| Multa: US$ X, **paga agora** | `dueAt` nulo |
| Multa: US$ X, **vence em 1/3**. "Como há conta vencida, ela não é cobrada agora" | `dueAt` preenchido (PEND-021C-01) |
| "Só vence na temporada 2 e por isso não aparece no caixa livre desta temporada" | `dueAt` na temporada seguinte |
| Folha que deixa de ser paga até 31/12 | Sempre |
| "O salário vencido de US$ X continua devido" | `overdueCents` maior que zero |
| Caixa livre depois | Sempre |
| "A pessoa sai hoje e volta ao mercado. Não dá para desfazer" | Sempre |

- Cancelar tem o foco inicial. O botão de confirmar repete a ação: "Rescindir, multa de US$ X".
- `blockedBy` preenchido: botão bloqueado, com o motivo. Rescindir o último funcionário é permitido.
- **DEV-021C fora do código:** `dueAt` não existe e a tela o trata como nulo. Com conta vencida, vale a regra de hoje, bloqueio por caixa livre. Quando ela entrar, os textos já estão prontos, e nada muda na tela. O texto nunca usa a palavra "crise" para esse caso (DEV-021C §4.1).
- Aceita: volta ao quadro, na mesma posição, com "Contrato rescindido".

### 4.7 Equipes rivais (T-17)

**Só com a DEV-025A no código.** Senão, a parte inteira passa à DEV-028B, sem deixar linha vazia na tela.

A T-17 manda abrir o perfil "pelo nome da equipe em Mercado", mas **nenhuma consulta de funcionários traz o nome de uma rival**: a recusa por `outbid` não diz quem venceu. A proposta é a linha "Equipes da Empire Bronze" no fim de Contratações, com a lista de `rivals:teams` da categoria do jogador (D-02).

**Perfil curto**, de `rivals:team`:
- nome, país, símbolo, cores e perfil de administração;
- reputação e histórico curto;
- situação em símbolo, cor e texto: **saudável**, **atenção** ou **crise**, com uma frase do que significa. Nenhum valor em dinheiro;
- os quatro pilotos: nome, idade e papel. Estimativas de atributos, só na DEV-028B.

Sem botão nem comando. Situação nula mostra "—", sem inventar. Rivais ainda não nascidas numa carreira antiga: "As equipes rivais aparecem depois do próximo avanço".

### 4.8 Consultas

Só leitura; nenhum comando novo.

**`market:quote`** aceita também `monthlyCents` e `durationSeasons`, opcionais e independentes. Sem eles valem o salário pedido e a menor duração. **Os campos de hoje, chamados como hoje, dão os mesmos valores.**

| Campo novo | Conteúdo |
| --- | --- |
| `monthlyCents`, `durationSeasons`, `endSeason` | O que foi cotado e a última temporada do contrato, contada a partir de `startsAt` |
| `topMonthlyCents` | O menor salário que chega ao limite da razão do escore (§4.4) |
| `minSeasons`, `maxSeasons` | Limites da duração, do catálogo |
| `pendingOffers` | Quantas propostas da equipe aguardam resposta |
| `freeVacanciesWithPending` | Vagas que sobram depois das pendentes que seriam aceitas, na mesma conta; nunca negativo |
| `blockedWithPending` | Motivo que recusaria a proposta depois das pendentes, em ordem de envio; `null` = caberia |

- Custo, folha depois e `blockedBy` passam a usar o salário informado. `blockedBy` continua isolado, para a tela distinguir "não cabe" de "não cabe junto com as outras".
- Recusas iguais às do comando: `invalid_duration`, `amount_not_positive`, `salary_out_of_range`.
- Havendo proposta pendente pela **mesma** pessoa, ela não entra na conta; a tela nem mostra o formulário.
- Serve também a piloto e jovem, com `role`, para as DEV-028B e 028C.

**`people:history`** `{personId}` ou `{kind: "staff" | "driver"}` devolve, da mais nova para a mais antiga:

```
[{at, kind: "hired" | "terminated", personId, name, functionId, role, contractId, monthlyCents, endSeason, penaltyCents}]
```

- `penaltyCents` é nulo na contratação; na rescisão, papel, salário e fim vêm da contratação do mesmo contrato. Empate de instante: maior número de contrato antes e, no mesmo contrato, rescisão antes.
- **Só entradas da equipe do jogador.** Pessoa de rival responde lista vazia, igual a uma que não existe. Se a DEV-025A entrar depois, o ajuste é dela.
- Nenhum valor interno de piloto.
- É consulta própria e não campo de `people:staff`, porque quem foi rescindido sai do quadro.

**`people:payroll`** ganha `staffMonthlyCents`, o total sem pilotos. A tela não soma.

### 4.9 Convivência com outras entregas

| Entrega | Arquivo em comum | Como evitar conflito |
| --- | --- | --- |
| DEV-027B, em paralelo | Registro das áreas, `NAVEGACAO.md`, `CONTRATOS-TECNICOS.md`, `REFERENCIAS-EXTERNAS.md` e a lista de consultas conhecidas do teste de arquitetura | Linhas diferentes; quem integrar depois mantém as duas |
| DEV-025A | `people_queries.gd`, `people_module.gd` | Quem integrar depois aplica o filtro por equipe a `people:history` |
| DEV-021C | `people_queries.gd` (`terminate_quote`) | Esta entrega não toca essa função |
| DEV-028B | Os dois painéis | Ela acrescenta aba, opção do seletor e telas de piloto; o formulário e a cotação já aceitam papel |

## 5. Aceite

| ID | Critério |
| --- | --- |
| A01 | Pessoas e Mercado abrem com as abas da §4.1; as demais continuam bloqueadas com motivo e versão |
| A02 | Ciclo completo pela tela: propor, avançar, ver a resposta, achar a pessoa no quadro, rescindir e achá-la livre de novo |
| A03 | Folha, vagas e departamentos iguais às consultas, em centavos; a tela só conta linhas e toma o menor pedido (§4.3), sem somar dinheiro |
| A04 | A cotação muda com salário e duração; custo cotado igual ao cobrado quando a proposta é aceita |
| A05 | Com várias pendentes e sem mudança até a resposta, `blockedWithPending` prevê todas as respostas, e `freeVacanciesWithPending` é a vaga que sobra depois delas |
| A06 | Salário entre o pedido e 150%; avisos da §4.4 visíveis |
| A07 | Proposta sem chance bloqueada com o motivo certo, isolado ou por causa das pendentes, na ordem da §4.4: falta de vaga nunca aparece como falta de caixa |
| A08 | Rescisão só depois de confirmar, com multa, vencimento, folha e caixa livre iguais aos da cotação; cancelar não muda nada |
| A09 | Aviso de vencimento a 90 e 30 dias; atalhos levam à pessoa ou à lista, com aviso se ela não existe mais |
| A10 | Histórico com contratações e rescisões, inclusive de quem saiu, igual depois de salvar e reabrir |
| A11 | Rivais: sem valor em dinheiro; ou a §4.7 inteira ausente, se a DEV-025A não estiver no código |
| A12 | Vazio, erro, bloqueado, encerrado e 31/12 nos dois idiomas e nos tamanhos da VISUAL-020 §8, sem corte nem rolagem horizontal; nenhum código interno |
| A13 | Telas não importam `core/domain`, `modules/` nem `persistence/`; arquivos proibidos sem diferença; save igual ao dos mesmos comandos sem a tela |
| A14 | Suíte completa local registrada (OPS-CI-02) |

## 6. Testes

| ID | Tipo | Conteúdo |
| --- | --- | --- |
| T01 | Integração | `market:quote`: chamada antiga idêntica nos campos de hoje; salário e duração, cada um e juntos; limites, recusas, `endSeason` e `topMonthlyCents` com pedido que não divide exato; dia 1, último dia do mês, dezembro e 31/12 |
| T02 | Integração | Pendentes: vagas, caixa e teto, cada um esgotado só pela soma; vaga dividida por duas funções; piloto, reserva e jovem na fila; previsão contra a resposta real em pelo menos 100 propostas, com sementes fixas |
| T03 | Integração | `people:history`: contratado, rescindido, recontratado, livre, piloto, desconhecido, parâmetro errado; ordem e empate; depois de salvar e reabrir. `staffMonthlyCents` com e sem pilotos |
| T04 | Integração | Ciclo do A02 pela tela, por toque e por teclado, com save no meio |
| T05 | Integração | Formulário: valor inicial, limites, digitação, envio com o número ainda em edição e com texto inválido, toque longo que atravessa várias cotações sem parar, os quatro motivos da §4.4 em separado e juntos, cotação a cada mudança, toque duplo, recusa com lista desatualizada, 31/12 confirmando e cancelando, com a temporada do compromisso |
| T06 | Integração | Rescisão: à vista, sem caixa, com salário vencido; `dueAt` ausente, nulo, no mês seguinte e na temporada seguinte (sessão dublê até a DEV-021C, real depois); confirmação vencida não executa |
| T07 | Integração | Quadro: vazio, uma pessoa, todas as vagas; 31, 30, 91 e 90 dias; grupo sem vaga; `research_centers` com nome |
| T08 | Integração | Navegação: pilha de voltar, posição mantida, cada linha das tabelas da §4.1: menu, atalho sem item, atalho com pessoa, `offers`, e pessoa que sumiu; área de destino bloqueada |
| T09 | Integração | Respostas: aceita, cada motivo `response`, pessoa que saiu depois, nome desconhecido |
| T10 | Integração | Rivais: três situações, nula, ainda não nascidas; varredura atrás de dinheiro e de valor interno |
| T11 | Integração | Falha injetada em cada consulta e comando: sem dado antigo como atual, com "Tentar novamente"; carreira encerrada |
| T12 | Layout | Tamanhos, idiomas, margens e textos longos da VISUAL-020 §8; primeira dobra mostra folha e vagas, e funções; no formulário, salário e motivo do bloqueio, também com texto grande; alvos de 48 e 64; `missing()` vazio |
| T13 | Desempenho | Cotação até 20 ms, para acompanhar o toque longo (0,1 s por passo); abrir cada painel até 100 ms, no contêiner, pela menor de até 5. Referência atual, sem rivais: `market:quote` 0,7 ms, `market:list` 2,6 ms |

**Adaptações previstas:** os testes da DEV-027A e da DEV-030A que esperam Pessoas e Mercado bloqueados passam a usar uma área que continua bloqueada; a lista de consultas conhecidas de `test_dev007_t09_architecture.gd` recebe `people:history`; a tabela de motivos da DEV-027A §4.7 recebe os códigos que `market:quote` passa a devolver. `test_dev027a_p1_scope.gd` (parte 1 da DEV-027A) proíbe o jogo de usar os componentes novos e `catalog_names.gd`: sai da lista o que esta entrega passar a usar, se a parte 2 ou a DEV-030A não o tiverem feito. Nenhuma outra trava é removida.

**Mutações,** todas devem ser detectadas: M1 cotação ignora o salário informado; M2 cotação ignora as pendentes; M3 pendentes avaliadas depois da nova; M4 `endSeason` contado de hoje em 31/12; M5 `blockedBy` passa a incluir as pendentes; M6 mínimo abaixo do pedido; M7 máximo acima do limite do escore; M8 cotação não refeita ao mudar a duração; M9 dois envios no toque duplo; M10 rescindir sem confirmar; M11 multa adiada mostrada como paga agora; M12 aviso da temporada seguinte ausente; M13 salário vencido escondido; M14 folha dos pilotos somada; M15 histórico sem quem saiu, ou fora de ordem; M16 limite de 30 ou 90 dias deslocado em um; M17 volta do detalhe perde a posição; M18 item que sumiu abre tela vazia; M19 dado antigo depois de falha; M20 `state_changed` não emitido; M21 envio em 31/12 sem confirmação; M22 faixa mostrada como nota; M23 valor em dinheiro no perfil da rival; M24 vaga dividida contada em separado; M25 atalho `offers` abre as funções; M26 falta de caixa mostrada no lugar da falta de vaga; M27 cotação reconfigura o seletor; M28 envio sem `commit()`; M29 compromisso de 31/12 sem a temporada seguinte.

**Capturas** em `docs/entregas/evidencias/DEV-028A/`: quadro vazio e cheio, detalhe, histórico, funções, livres, proposta liberada, bloqueada isolada e pelas pendentes, propostas, rescisão à vista e adiada, perfil de rival, erro e encerrada, em 960 × 540 com texto normal e grande, nos dois idiomas.

## 7. Riscos

| Risco | Tratamento |
| --- | --- |
| Jogador contrata esperando ganho que ainda não existe | Atributos bloqueados com a versão; nenhum texto promete efeito no carro ou na pista |
| Faixa salarial lida como qualidade da pessoa | Sempre "faixa salarial", com a frase do que ela define |
| Muitas propostas enviadas para poucas vagas | Cotação com as pendentes e botão bloqueado (§4.4) |
| Bloquear por caixa o que melhoraria até o dia seguinte | O jogador resolve o caixa e envia; a resposta leva só um dia |
| Cotação lenta com as rivais no código | T13, refeito se a DEV-025A já estiver na `main` |
| Formulário comprido em 960 × 540 | Salário e motivo do bloqueio na primeira dobra (T12) |
| Base mudar antes do código | Revisão desta especificação |

## 8. Pendências

- **PEND-028A-01:** código da DEV-026A, DEV-027A e DEV-030A na `main`. Bloqueia a implementação.
- **PEND-028A-02:** a DEV-025B retira o aviso "nenhuma outra equipe disputa esta pessoa" e decide se a recusa por `outbid` passa a dizer qual equipe venceu.
- **PEND-028A-03:** troca de uma pessoa por outra numa confirmação só (T-10, GDD §13D.5), fora da 0.2.0.
- **PEND-028A-04:** `market:offer` aceita mais propostas do que há vagas. Não é defeito, porque a resposta confere; a tela evita o caso. Travar também no comando seria mudança de regra e não está proposta.
- **PEND-021C-01:** a parte de funcionários é resolvida aqui; a de pilotos fica na DEV-028B.

## 9. Pontos resolvidos

**Decisões do criador**, aprovadas em 26/12/2026 21:49, como recomendadas

| ID | Pergunta | Decisão |
| --- | --- | --- |
| **D-01** | Entre que valores o jogador escolhe o salário? | **Do pedido até 150% dele**, para funcionários. Abaixo, a recusa é certa; acima, nunca há vantagem. Reserva: DEV-028B, D-03 |
| **D-02** | Por onde se abre o perfil das rivais (T-17)? | **Por uma linha "Equipes da categoria" em Contratações.** Hoje nenhum nome de rival aparece no Mercado de funcionários |
| **D-03** | Bloquear o envio quando a cotação já mostra que será recusado? | **Sim, com o motivo.** Hoje só a falta de vaga impede; sem caixa ou teto, o jogo aceita o envio e recusa no dia seguinte |
| **D-04** | Escolher primeiro a função e depois a pessoa, em vez de lista única com filtro? | **Sim.** Mostra as vagas antes e cabe melhor na tela pequena |

**Pontos técnicos**, aceitos pelo Code 4

| ID | Pergunta | Resultado |
| --- | --- | --- |
| **O-01** | Quem leva o código da pessoa do atalho ao painel? | **`open_item`, na DEV-030A rev. 1.3** (PR nº 200), o mesmo contrato para a DEV-027B, a DEV-028A e a DEV-028B |
| **O-02** | Histórico em consulta nova? A T-13 fala em "acrescentar campos a consultas" | **Consulta nova.** Quem saiu não está em `people:staff`. O save não muda |

## 10. Revisão

- **Revisão documental** por FEM-CCD. `code-review` não aplicado, por não haver alteração de código. Suíte não executada, pelo mesmo motivo; CI não disparado (OPS-CI-02).
- **CCGS 1.3.0:** nenhum arquivo do pacote lido, porque o zip está indisponível nesta sessão (limitação registrada).
- **Medidas de altura (281 e 95) e ensaio de vaga sem caixa:** do parecer do Code 4, não refeitos. O parecer também repetiu o ensaio das pendentes com 170 propostas: 170 previstas.
- **`freeVacanciesWithPending`** é novo na rev. 1.1 e não foi ensaiado; sai da mesma simulação.
- **Ensaios da §4.4 e tempos do T13:** dois scripts em cópia descartável da `main` `c296537`, Godot 4.7.2-stable, em contêiner, sem rivais e sem a DEV-021C. A cópia foi removida. As telas ainda não existem: larguras e primeira dobra são metas, não medidas.
