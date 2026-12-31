# DEV-030A — Início e avanço do tempo

**Revisão 1.4 · 30/12/2026 · FEM-CCD** — três acertos de texto, pedidos pelo parecer do Code 6 no PR nº 199 (DEV-028C): `people:identify` cita jovem, como o código já faz (§4.4); Pessoas ganha destinos reservados na aba Academia (§4.5); o financiamento de jovem segue a D-01 da DEV-028C, e não o texto comum (§4.9). O código desta entrega não muda.

**Revisão 1.3 · 27/12/2026 · FEM-CCD** — aplica B1, B2 e C6 do parecer do Code 4 no PR nº 194 (DEV-028A), autorizada pelo criador em 26/12/2026 21:49: dias até o fim do contrato numa função comum (§4.5), destino explícito dos atalhos (§4.5) e aviso próprio de proposta em 31/12 (§4.9). O contrato do atalho resolve também a DIV-27B-01, da DEV-027B (PR nº 195), e o B1 do parecer do Code 2 no PR nº 197 (DEV-028B). Nada mais muda.

**Revisão 1.2 · 26/12/2026 · FEM-CCD** — aplica os quatro pontos do Code 6 no PR nº 188, a pedido do criador: obra em andamento, ensaio sem caixa, confirmação de saída com datas e destino das chaves `home.*`.

**Revisão 1.1 · 26/12/2026 · FEM-CCD** — aplica o parecer do Code 2 no PR nº 188 (B1 a B3, C1 a C12), registra as decisões do criador sobre a O-01 e a obra concluída, e passa a partir da DEV-027A rev. 1.1.

**Revisão 1.0 · 26/12/2026 · FEM-CCD · Motorsport Empire · Fórmula Empire (en: Formula Empire)**

**Especificado, não implementado.** Segunda entrega da ordem do [`LEV-027-030.md`](../analises/LEV-027-030.md) §7. Parte da **DEV-027A** rev. 1.1 (PR nº 185, `12a12b1`) e não repete o que é dela: divisão do `app_root`, áreas e abas, textos por módulo, nomes, componentes e motivos de recusa.

| Condição para virar código | Situação em 26/12/2026 |
| --- | --- |
| Auditoria desta especificação | Parecer do Code 2 aplicado na rev. 1.1 e pontos do Code 6 na rev. 1.2. A rev. 1.3 aguarda conferência |
| **Código da DEV-026A e, depois, da DEV-027A na `main`** | **Pendente.** Da DEV-026A só a especificação está na `main`; a especificação da DEV-027A rev. 1.1 também já está (PR nº 185). A parte 1 dela (nomes e componentes) já foi autorizada; esta entrega precisa também da parte 2 |
| Decisão da O-01 (§9) | **Decidida** em 26/12/2026: margem de até 10% do teto |
| Autorização do criador para implementar | Pendente |

Se a auditoria mudar um contrato da DEV-027A usado aqui, esta especificação recebe revisão antes do código.

## 0. Fontes

| Fonte | Uso |
| --- | --- |
| [`LEV-027-030.md`](../analises/LEV-027-030.md) §§3 a 9 | T-01, T-06, T-07, T-08, T-11 e T-15; lacunas L-03, L-04 e L-05 |
| [`VISUAL-020.md`](../VISUAL-020.md) §§3.3, 3.4, 4 a 6 e 8 | V-02 a V-05 e V-07 a V-09, aprovadas em 26/12/2026 |
| DEV-027A rev. 1.1 (PR nº 185) §§4.1, 4.2, 4.5, 4.6 e O-04 | Base. Pela O-04, aprovada, as mudanças visíveis aprovadas entram aqui |
| [`GDD-CONSOLIDADO.md`](../GDD-CONSOLIDADO.md) UX-01, UX-03, UX-04, UX-07, UX-08, §13C.1, §13D.5; registro 015.25, 027.07, 027.26 | Conteúdo do Início, alertas e marcos de atraso |
| [`DEV-013.md`](DEV-013.md) §§4.4 a 4.6; [`DEV-016-017.md`](DEV-016-017.md) | Turno, paradas, 31/12 e fim de carreira |
| [`PEND-015-03-RELATORIO.md`](PEND-015-03-RELATORIO.md) §5 | PEND-015-04: textos vencidos e lista sem limite |
| Código da `main` `deb60c9` | Lido e, no ensaio da §4.3, executado |

## 1. Objetivo

Deixar o jogador **avançar o tempo** e entender o que aconteceu, com o Início mostrando o que importa: situação, pendências, caixa, teto e próximos vencimentos. É a primeira entrega que muda a tela.

## 2. Escopo

**Inclui**
- "Avançar 3 dias" e "Até o fim do mês", com interrupção (§4.1 a §4.3; T-01, T-07);
- resumo do último avanço (§4.4; L-04);
- pendências calculadas, sem guardar no save (§4.5; T-06, L-05);
- Início em duas abas, Painel e Notificações, com Calendário bloqueado (§4.6; V-09);
- cabeçalho, ordem dos menus, motivo do bloqueio, avançar no rodapé, ícones e cor da categoria (§4.7; V-02 a V-05, V-07, V-08);
- situação do save com a data do último (§4.8; T-15);
- 31/12, fim de carreira e o aviso comum de "passa de 31/12" (§4.9; T-08);
- textos vencidos do Início e limite na lista de lançamentos (PEND-015-04).

**Exclui**
- telas de Empresa, Pessoas e Mercado, que continuam bloqueadas (DEV-027B, 028A, 028B e 028C);
- movimentações por mês: DEV-027B;
- confirmação de empréstimo e patrocínio (V-06): na tela que envia o comando;
- pendências da academia (DEV-028C) e das rivais (DEV-030B);
- renovação de contrato, virada de temporada e salvamento automático;
- notificação lida, filtros e histórico; notificação do Android;
- regra do tempo, saves, catálogos e APK.

## 3. Arquivos

| Pode alterar ou criar | Motivo |
| --- | --- |
| `core/application/time/advance_run.gd`, `turn_summary.gd`, `season_notice.gd` (novos) | Avanço em passos, resumo e aviso de 31/12 |
| `core/application/time/turn_service.gd` | Turno executável passo a passo, com `advance` igual ao de hoje |
| `core/application/notices/pending_items.gd` (novo) | Pendências e a conta do fim de contrato (§4.5) |
| `modules/people/people_queries.gd`, `people_module.gd` | Consulta `people:identify`, só leitura (§4.4) |
| `ui/composition/time_flow.gd` (novo); `app_root.gd`, `app_context.gd`, `screen_factory.gd`, `area_panels.gd` | Ligar o avanço à tela; trava do avanço e último resumo no contexto |
| `ui/composition/career_flow.gd`, `slots_flow.gd`, `settings_flow.gd`, `confirmations.gd` | **Só** ler a trava do avanço (§4.2). Em `confirmations.gd`, também o texto da confirmação de saída (§4.8) |
| `ui/layout/ui_responsive_shell.gd` | **Só** a região fixa entre o cabeçalho e o conteúdo (§4.7) |
| `ui/composition/save_coordinator.gd` | Só acrescentar a data e o estado curto em `status` (§4.8) |
| `ui/screens/manager_home/manager_home_screen.gd`, `start_panel.gd`; `notifications_view.gd`, `manager_header.gd` (novos) | Moldura e Início; entrega do item do atalho ao painel (§4.5) |
| `ui/layout/ui_nav_rail.gd`, `ui/theme/ui_tokens.gd` | Opção, por item, de menu bloqueado que responde ao toque; três cores de categoria |
| `ui/screens/app_text.gd` | Formatos de data curta e longa |
| `localization/modules/home/`, `calendar/`; `localization/pt_br.gd`, `en.gd` | Textos novos; retirar os vencidos; passar as chaves `home.*` ao fragmento (§4.6) |
| `tests/…/test_dev030a_*`, fixtures de `tests/` e as adaptações da §4.10 | Testes |
| `docs/NAVEGACAO.md`, `docs/SISTEMA-VISUAL.md`, `docs/CONTRATOS-TECNICOS.md`, `docs/REFERENCIAS-EXTERNAS.md` | Contratos e registro de uso |

**Proibido:** `core/domain/`, `simulation/`, `persistence/`, `data/`, `modules/` fora dos dois arquivos de `people`, `core/application/application_session.gd`, `module_transaction.gd`, `core/application/career/`, `ui/screens/team_creation/`, `ui/screens/slots/`, `project.godot` e `export_presets.cfg`. Nenhuma versão de save, seção ou catálogo muda.

## 4. Projeto

### 4.1 Os dois botões

| Botão | O que faz | Para em |
| --- | --- | --- |
| **Avançar 3 dias** (principal) | Um turno de até 72 h, a regra da DEV-013 | Obrigatório, 31/12 às 23h ou fim de carreira |
| **Até o fim do mês** (secundário) | Repete o mesmo turno. O último é encurtado para terminar às **23h do último dia do mês** | O mesmo e, **ao fim do turno em que ocorrer**: resposta de proposta, oferta nova de patrocínio ou pedido de parar |

- **Oferta nova:** código em `commercial:offers` depois do turno que não estava lá antes **desse turno**. O item `offers` do passo não serve, porque também aparece quando nenhuma oferta é gerada.
- **Resposta:** proposta que não estava respondida antes do turno e está depois dele.
- Às 23h do último dia do mês, o botão mira o fim do mês seguinte. É o mesmo horário em que a temporada termina.
- Conta vencida, marco de crise ou insolvência e obra concluída já são obrigatórios no código. Não há regra nova para eles.
- Resposta e oferta **não** cortam o turno no meio: T-07 manda repetir o turno de três dias sem mudar a regra do tempo.
- Nenhum dos dois pede confirmação nem salva.

### 4.2 Avanço em passos

**`TurnService`** ganha `begin(hours)`, que devolve um turno com `step()` e `result()`. Cada `step()` é um `calendar:step`, uma transação confirmada. `advance(hours)` passa a ser "começar e repetir até acabar", com **o mesmo resultado, erros e textos de motivo de hoje**.

**`advance_run.gd`** junta turnos e não conhece tela:

```
AdvanceRun.open(session, "turn" | "month") → Result
step()          → um passo; no fim do turno, decide se para
request_stop()  → nenhum turno novo começa; o turno em curso sempre termina
is_done(), position()
result()        → {from, to, stoppedBy, reasons, steps, summary}
```

**Regra da parada:** decide-se **só no fim do turno**. `reasons` traz todos os motivos daquele turno, e `stoppedBy` é o **mais forte**, nesta ordem: `error`, `career_ended`, `season_end`, `mandatory`, `answer`, `offers`, `stopped`, `limit`. A hora em que cada um ocorreu dentro do turno não muda a escolha.

- O resumo mostra **todos** os motivos, o mais forte primeiro. Resposta no dia 2 e conta vencida no dia 3 do mesmo turno: para por `mandatory`, e a resposta também aparece.
- Em 31/12, `season_end` prevalece sobre o obrigatório (DEV-013 §4.6), e a conta vencida nesse instante continua no resumo.
- `limit` só aparece quando não há outro. No modo de 3 dias, `answer` e `offers` entram em `reasons`, mas não mudam nada: o turno acaba de qualquer forma.
- `error` encerra o avanço no passo que falhou; é a única parada no meio do turno além das que o próprio `TurnService` já faz.

**`time_flow.gd`** (composição), na ordem:
1. recusa se já há avanço, salvamento ou carga em curso, e liga a trava;
2. mostra o painel de carregamento da DEV-027A e **espera ele ser desenhado**;
3. roda **um passo por quadro**, atualizando a data. Sem relógio, sem `_process` e sem thread;
4. no fim, relê a moldura e o painel **uma vez**, atualiza o estado do save, solta a trava e vai para **Início / Painel, no cartão "Último avanço"**. O resumo inteiro fica em Notificações.

**Trava única:** `advancing`, no `app_context`, ao lado de `_creating`. Só `time_flow.gd` a liga e desliga, também na falha. Leem: `app_root.gd` (navegar, voltar, sair), `career_flow.gd`, `slots_flow.gd` (inclusive Salvar), `settings_flow.gd` e `confirmations.gd`. Nenhuma parte guarda cópia.

**Durante o avanço:**

| Situação | Comportamento |
| --- | --- |
| Qualquer outro botão, menu ou comando | Bloqueado |
| Voltar, no modo mês | Igual a "Parar": interrompe ao fim do turno |
| Voltar, no modo de 3 dias | Não faz nada; não há "Parar" |
| Aplicativo vai para segundo plano | O avanço pausa entre dois passos e continua na volta |
| Pedido de fechar o aplicativo, nos dois modos | Termina o turno em curso, não começa outro e só então mostra a confirmação de saída atual. Se o jogador cancelar, fica no Painel, com o resumo |

**Falha num passo:** o que foi confirmado continua valendo. A tela relê, mostra o resumo até ali e avisa: "O avanço parou em {data} por um problema. O que aconteceu até aqui foi mantido." Nunca aparece código interno.

### 4.3 Quantos toques custa um ano

Ensaio desta especificação: cópia descartável de `deb60c9`, Godot 4.7.2-stable, módulos de produção, sem rivais, repetindo turnos com as paradas da §4.1.

| Carreira | Toques em "Até o fim do mês" | Paradas antes do fim do mês |
| --- | ---: | --- |
| Sem assinar nada | **23** | 11 por oferta nova, no começo de cada mês |
| Com sete patrocínios e seis propostas em 1/1 | **13** | 1 por resposta, em 4/1 |

**Terceiro cenário, carreira sem caixa.** Ensaio do Code 6 na mesma base, com carreira sintética e conta impagável, só com "Até o fim do mês":

| Toques | Turnos | Paradas por atraso |
| ---: | ---: | --- |
| 13 | 64 | Conta vencida em 1/3, crise em 30/5 e fim de carreira em 29/6 |

Depois do fim, avançar devolve `career_ended`, e a captura para salvar continua válida, o que sustenta a §4.9 e a A10. O cenário vira fixture de T03 e T10.

- Só com "Avançar 3 dias" são 122 toques (LEV-027-030 §1).
- Pior turno: 43 ms e quatro passos, **em contêiner e sem rivais**. A meta é 3 s por turno no aparelho com 42 equipes; a medição final é da DEV-030B.
- Nos três cenários, a soma dos lançamentos novos foi igual à variação do caixa. A §4.4 usa essa igualdade.

### 4.4 Resumo do último avanço

**`turn_summary.gd`** tira uma fotografia antes e outra depois do avanço **inteiro**, só com consultas, e compara. Como nenhum comando do jogador entra no meio, tudo que mudou veio do tempo.

| Bloco | De onde vem |
| --- | --- |
| **Por que parou** (primeiro) | `reasons`, o mais forte antes, e o item obrigatório |
| Entrou e saiu | Lançamentos novos do razão, somados por tipo; total de cada lado e variação do caixa |
| Contas que venceram | Obrigações vencidas depois e não antes |
| Respostas de propostas | Propostas sem resposta na fotografia de antes e respondidas na de depois; aceita, ou recusada com o motivo |
| Ofertas de patrocínio | Quantidade de códigos de oferta que não estavam na fotografia de antes |
| Obras concluídas | Itens de obra dos passos, com tipo e nível lidos na fotografia de antes. A linha tem **atalho para Empresa / Instalações**, com o `facilityId` se for uma só |

- Bloco vazio não aparece. Sem nada: "Nada de novo entre {data} e {data}".
- **Nome da pessoa:** `market:offers` só traz o código. A consulta nova **`people:identify {personIds}`** devolve `[{personId, name, functionId}]`, com `functionId` vazio para piloto, contratado ou livre, e para jovem (rev. 1.4). Sem estimativas nem valor interno. Código desconhecido fica de fora da resposta, e a tela mostra "—".
- O resumo é entregue como dados; os textos ficam na tela, nos dois idiomas.
- **Obra concluída** aparece só aqui, e não nas pendências, por **decisão do criador** (26/12/2026). O atalho segue a regra da §4.5 para área ainda bloqueada: até a DEV-027B abrir Empresa, a linha não é tocável e diz a versão.
- **Vida do resumo:** fica **só na memória**, no `app_context`, junto da posição das áreas (DEV-027A §4.2), e segue as mesmas regras:

| Caso | Resumo |
| --- | --- |
| Outro avanço | Substituído |
| Início → menu → Configurações (idioma, texto) → Continuar | Mantido, no idioma novo |
| Salvar, excluir outro slot | Mantido |
| Carreira criada ou carregada com sucesso; slot ativo excluído | Apagado |
| A troca falhou e a sessão anterior voltou | Restaurado junto com ela |

### 4.5 Pendências (T-06)

**`pending_items.gd`** calcula a lista na hora, por consultas. Nada é guardado, nada é marcado como lido, e o item some quando o assunto se resolve.

```
item: {id, level, kind, args, target: {area, tab, itemId}}
```

| Assunto | Aparece quando | Nível | Leva a |
| --- | --- | --- | --- |
| Insolvência próxima ou carreira encerrada | Estágio `crisis` ou `insolvent` | Crítica | Empresa / Finanças |
| Conta vencida | Há vencida, com dias de atraso e próximo marco | Crítica | Empresa / Finanças |
| Teto: "Gasto e compromissos acima do teto" | Margem negativa | Crítica | Empresa / Finanças |
| Teto perto do limite | Margem de zero até **10% do teto**, inclusive (O-01, decidida) | Importante | Empresa / Finanças |
| Caixa projetado negativo | Primeiro dia abaixo de zero até 31/12, só com receita garantida | Importante | Empresa / Finanças |
| Oferta de patrocínio | Há oferta válida; importante se alguma vence em até 3 dias | Informação | Empresa / Contratos |
| Contrato no último ano | Faltam até 90 dias; importante a partir de 30 (T-11) | Informação | Pessoas ou Empresa / Contratos |
| Proposta enviada | Aguarda resposta | Informação | Mercado / Contratações |
| Obra em andamento | Enquanto houver obra: instalação, nível de destino e data de término | Informação | Empresa / Instalações |
| Resposta recebida | Até o fim do **sétimo dia** depois do dia da resposta: respondida em 4/1, aparece até 11/1 às 23h e some em 12/1 | Informação | Mercado / Contratações |

- **Uma linha por assunto**, com a quantidade. Contratos se dividem em funcionários, pilotos e patrocínios; com um só, a linha leva à pessoa.
- **Teto:** `marginCents` já desconta o comprometido. A margem pode ficar negativa **sem** o gasto ter passado do teto; por isso o texto não diz "teto estourado", e o detalhe mostra gasto e comprometido separados.
- **Dias até o fim do contrato, numa função só (rev. 1.3).** `pending_items.gd` ganha **`contract_notice(today, end_season) -> {days, level}`**, pura: `today` é a data de `calendar:now`, `end_season` é o campo do contrato, `days` são os dias até 31/12 daquela temporada e `level` é `""` (mais de 90), `"info"` (de 90 a 31) ou `"important"` (30 ou menos). A pendência usa essa função, e também os quadros da DEV-027B, da DEV-028A e da DEV-028B, que podem importar `core/application` mas não `SimDate`. Nenhuma tela refaz a conta nem compara com os limites.

| Hoje | Contrato até | `days` | `level` |
| --- | --- | ---: | --- |
| 1/10, temporada 1 | temporada 1 | 91 | `""` |
| 2/10 | temporada 1 | 90 | `info` |
| 30/11 | temporada 1 | 31 | `info` |
| 1/12 | temporada 1 | 30 | `important` |
| 31/12 | temporada 1 | 0 | `important` |
| 31/12 | temporada 2 | 365 | `""` |

- **Limites num só lugar:** 3, 7, 30 e 90 dias e 10% são constantes nomeadas em `pending_items.gd`. São de **apresentação**: dizem quando avisar e não mudam regra, por isso não entram no catálogo. Todo limite inclui o próprio valor.
- **Obra em andamento:** vem de `facilities:works`. Várias obras formam uma linha, com a quantidade e o término mais próximo. Se alguma termina depois de 31/12, a linha traz também o aviso da T-08, sem a pergunta: "Termina em {data}; esta versão para em 31/12". Some ao concluir ou cancelar. Não muda a decisão sobre a obra **concluída**, que fica só no resumo.
- Conta vencida em crise gera **uma** linha, com o nível mais alto.
- O texto do contrato diz que a renovação chega com a virada de temporada, em versão futura.
- Ordem: nível, depois data, depois `id`. O mesmo estado dá sempre a mesma lista.
- **Obra concluída** não vira pendência. A VISUAL-020 §5.4 a lista entre elas, mas o save não guarda a data da conclusão; o criador decidiu mostrá-la só no resumo do avanço, com o atalho (§4.4).
- Cada assunto é uma função numa lista. A DEV-028C e a DEV-030B acrescentam as suas com uma linha.
- **Atalho para área ainda bloqueada:** a linha não é tocável e diz a versão prevista. Quando a entrega abrir a área, o atalho passa a funcionar sem mudar este arquivo. Se o item não existir mais, vale o aviso da VISUAL-020 §5.4. O mesmo vale para **aba** ainda bloqueada dentro de área aberta, como Pilotos antes da DEV-028B.

**Contrato único do atalho (rev. 1.3).** Muda a DEV-027A §4.2 em dois pontos, que passam a valer para todos os painéis:

| Peça | Contrato |
| --- | --- |
| Sinal `open_area_requested(area, tab, item_id)` | Sempre com os três; `item_id` pode ser `""`. **Substitui** o sinal de dois argumentos da DEV-027A §4.2 |
| `open_item(item_id) -> bool`, no painel | Leva ao item, à seção ou, com `""`, ao começo da aba |
| `open_tab(id)` | Sem mudança |

| Quem abre | A moldura chama | Resultado |
| --- | --- | --- |
| Menu lateral ou toque na aba | Só `open_tab` | A última seção usada, como na DEV-027A |
| Atalho | `open_tab` e, **sempre**, `open_item`, também com `""` | O destino pedido. Com `""`, a primeira seção da aba, na lista, sem detalhe aberto |

- É a chamada de `open_item` que distingue o atalho do menu. Quem deixou Finanças em Empréstimos e toca em "Conta vencida" chega ao Resumo.
- **`item_id` é código de entidade ou destino reservado.** O código tem dois-pontos (`person:12`, `facility:garage`); o destino, não (`offers`). Nunca se confundem. Cada painel declara os seus destinos reservados; destino desconhecido é erro de programação, reprovado em teste.
- **`open_item("")` devolve sempre `true`.** `false` tem um só sentido: o item não existe mais. O painel já mostra a lista com "Este item não está mais disponível"; a moldura não acrescenta aviso.
- **Falha de leitura** não é item inexistente: o painel mostra o erro, devolve `true`, e "Tentar novamente" abre o item pedido.
- Área ou aba recusada pelo `area_router`: `open_item` não é chamada.

**`itemId` de cada atalho.** Linha com vários itens leva `""`, exceto onde a tabela fixa um destino.

| Atalho | Área / aba | `itemId` |
| --- | --- | --- |
| Atraso, crise, teto, caixa projetado | Empresa / Finanças | `""` |
| Oferta de patrocínio | Empresa / Contratos | `slotId` |
| Patrocínio no último ano | Empresa / Contratos | `contractId` |
| Obra em andamento, obra concluída | Empresa / Instalações | `facilityId`, que vale antes, durante e depois da obra; nunca o código da obra |
| Funcionário no último ano | Pessoas / Funcionários | `personId` |
| Piloto no último ano | Pessoas / Pilotos | `personId` |
| Proposta enviada, resposta recebida | Mercado / Contratações | **`offers`, sempre**, com uma ou com várias |

Destinos reservados do Mercado: `staff`, `drivers` e `offers`. Destinos reservados de Pessoas, só na aba Academia: `youths`, `funded` e `watched` (rev. 1.4). Empresa não tem nenhum. O significado de cada um fica na DEV-028A, na DEV-028B e na DEV-028C.

### 4.6 Início

**Aba Painel**, nesta ordem:

| Bloco | Conteúdo |
| --- | --- |
| Aviso fixo, se houver | Atraso, crise, 31/12 ou fim de carreira (§4.9) |
| Último avanço | Por que parou, com todos os motivos, e a variação do caixa; "Ver tudo" abre Notificações |
| Pendências | As três primeiras e "Ver todas (n)"; vazio: "Nenhuma pendência" |
| Caixa | Caixa, livre até 31/12 e vencido, se houver |
| Teto da temporada | Gasto, comprometido e margem. **Bloco próprio**, nunca somado ao caixa |
| Próximos vencimentos | As três próximas datas, com o total por tipo |
| Últimas movimentações | **Cinco** lançamentos, do mais novo para o mais antigo, com data |
| Equipe | Identidade, reputação, investidor e meta, e número de instalações |
| Campeonato, próximo evento e pontos de acesso | Uma linha: "Chegam na versão 0.4.0" |

Em 960 × 540, com texto normal e grande, **também com uma faixa aberta** (§4.7), a primeira dobra mostra o motivo da parada e a primeira pendência, ou caixa e teto quando não há nenhum dos dois.

**Aba Notificações:** o resumo inteiro do último avanço e, abaixo, todas as pendências, com o nível em símbolo, cor e texto. O título da aba traz a quantidade. Sem avanço na sessão: "Nenhum avanço desde que a carreira foi aberta".

**Aba Calendário:** bloqueada, versão 0.4.0.

**Chaves `home.*`:** 25 ainda ficam em `APP` depois da DEV-027A. Aqui as que perdem o uso saem, e **todas as outras passam ao fragmento `home`, com a mesma chave e o mesmo texto**. O Início fica com uma tabela só, e nenhuma chave `home.*` sobra em `APP`, nos dois idiomas. `home.date`, que `save_coordinator.gd` também usa, continua achada, porque a busca cobre as duas tabelas. O T06 da DEV-027A, que prova essa busca com uma chave `home.*` em cada tabela, passa a usar tabelas de teste, sem deixar de verificar nada.

**PEND-015-04 e textos que saem:** "Nenhum tempo passa nesta versão", "Livro-caixa inicial", "Finanças iniciais (USD)", o cartão "Áreas em desenvolvimento" (substituído pelo toque no menu bloqueado) e a lista integral de lançamentos.

### 4.7 Moldura gerencial (V-02 a V-05, V-07, V-08)

**Região fixa** (`ui_responsive_shell.gd`): hoje a estrutura só tem cabeçalho, menu, conteúdo com rolagem e rodapé. Entra o espaço `fixed`, à direita do menu e acima da rolagem, que não rola. Contém, de cima para baixo:
1. as **abas** da área;
2. **uma faixa** por vez. As abas vêm antes para não mudarem de lugar sob o dedo quando a faixa abre ou fecha.

| Faixa, da mais forte para a mais fraca | Fica até |
| --- | --- |
| Erro de leitura, com "Tentar novamente" | A leitura dar certo |
| Motivo do menu ou da aba bloqueada | O próximo toque em menu ou aba |
| Situação do save que pede atenção (§4.8) | A situação mudar |

A mais fraca volta quando a mais forte sai. Vazio, o espaço fica oculto, sem altura nem separação: menu principal, créditos, slots, criação e configurações **não mudam de posição nem de tamanho**.

**Cabeçalho em duas linhas** (`manager_header.gd`):
1. nome da equipe, em tamanho de seção, e selo da categoria com nome e cor;
2. data e temporada, caixa e situação do save.

Nome longo quebra a linha; nada é cortado. As cores `#B68A5F`, `#B8C5D8` e `#D6B75B` entram em `ui_tokens.gd` e **só no selo**. Depois de cada comando aceito, a segunda linha é relida.

**Ordem dos menus:** Início, Empresa, Pessoas, Mercado; depois Engenharia, Garagem, Competição e Análises. É a ordem das linhas do registro da DEV-027A. A ordem do GDD volta quando os quatro últimos abrirem.

**Menu compartilhado:** a criação de equipe usa o mesmo `ui_nav_rail.gd`. O bloqueado que responde ao toque é uma **opção por item, desligada por padrão**; só a moldura gerencial a liga. Na criação, tudo continua desabilitado como hoje.

**Menu ou aba bloqueada:** responde ao toque e ao teclado, mas não é selecionada nem troca a tela. O motivo aparece na faixa, também para o leitor de tela, até o próximo toque em menu ou aba.

| Área | Versão mostrada |
| --- | --- |
| Empresa, Pessoas, Mercado | 0.2.0, até a entrega delas abrir cada uma |
| Engenharia, Garagem | 0.3.0 |
| Competição, Análises | 0.4.0 |

**Ícones:** o menu passa a usar os oito da DEV-027A. O ✕ continua, ao lado, só no bloqueado. O item ativo tem marca além da cor.

**Rodapé**, igual em todas as áreas: Menu principal, Salvar, Até o fim do mês, **Avançar 3 dias**. Uma linha em 960 × 540, nos dois idiomas, com texto grande. A VISUAL-020 mediu 804 de 928 em português; o inglês é medido aqui. Bloqueado, o motivo fica no aviso do conteúdo, e não no rodapé.

**Falha de leitura:** "Tentar novamente" deixa de ser o quinto botão do rodapé e passa para a faixa de erro, com o foco inicial. Nesse estado, os dois botões de avançar, Salvar e o item Início ficam bloqueados, e nenhum dado antigo aparece. Menu principal continua livre. Bloquear Salvar é novo: a carreira em memória não se perde, e o botão volta quando a leitura der certo.

**Voltar:** a ordem da VISUAL-020 §5.3, já na DEV-027A. De Notificações volta ao Painel; do Painel, ao menu principal.

### 4.8 Situação do save (T-15)

O salvamento continua **só manual**. `SaveCoordinator.status` ganha dois campos: `state` (`never`, `clean`, `dirty`, `migrated`, `failed`, `uncertain`, `blocked`, `unavailable`) e `savedOn`, a data da carreira no último save, ou `null`.

| Estado | Cabeçalho |
| --- | --- |
| `clean` | Salvo em 10 jan |
| `dirty` | Não salvo desde 10 jan |
| `never` | Ainda não salvo |
| `migrated` | Convertido, falta salvar (en: Converted, not saved yet). Na faixa, o texto completo de hoje, `save.migrated` |
| `failed`, `uncertain`, `blocked`, `unavailable` | Frase curta com símbolo; na faixa, o texto completo de hoje |

- **Convertido só na memória** (`SALVAMENTOS.md`, Snapshot convertido, C03): save antigo recém-aberto não conta como alterado, mas **nunca** aparece como "Salvo em". Com a DEV-026A, será o caso comum na primeira abertura. Salvar passa a `clean`; avançar, a `dirty`. A saída não pede confirmação, como hoje.
- **Ordem:** a do código atual. `unavailable` e `blocked` vencem todos; depois `uncertain`, `failed`, `never`, `dirty`, `migrated` e `clean`.
- `text`, `canSave` e `storage` não mudam. Os estados criados pela DEV-026A, como o de salvar em outro slot, entram na tabela na implementação.
- A comparação que decide `dirty` roda **uma vez**, no fim do avanço, e não a cada passo.
- **Confirmação ao sair:** aparece nos mesmos casos de hoje, e não aparece em `migrated`. Só o texto muda, para mostrar o que se perde. O atual ainda diz "esta versão não salva", o que deixou de ser verdade. O botão (`menu.quit_confirm`) passa de "Sair e perder a carreira" para **"Sair sem salvar"** / **"Quit without saving"** nos três casos (N1 da conferência).

| Caso | Texto |
| --- | --- |
| Há save anterior | "O que mudou desde o último save será perdido. Agora: 13 jan. Último save: 10 jan." |
| Nenhum save | "Esta carreira ainda não foi salva e será perdida." |
| Último save incerto | O primeiro texto, com "Último save confirmado" |

  As datas são as do jogo; a segunda é `savedOn`, que guarda só save confirmado. Com as duas iguais, a primeira frase ainda diz que há mudança. Sem data confirmada, vale o texto de nenhum save, ou, se incerto, "Não foi possível confirmar o último save." As outras confirmações (carregar, trocar e descartar carreira) não mudam.

### 4.9 31/12, fim de carreira e compras que passam do fim (T-08)

| Situação | Aviso fixo no topo do Painel | Avançar | Salvar e consultar |
| --- | --- | --- | --- |
| Alerta de atraso | Dias de atraso e quantos faltam para a crise | Livre | Livre |
| Crise | Regra da crise e quantos dias faltam para a insolvência | Livre | Livre |
| 31/12, 23h | "Esta versão termina em 31 de dezembro. Você ainda pode consultar e salvar." | Bloqueado, com motivo | Livre |
| Carreira encerrada por insolvência | "A equipe não pagou as dívidas a tempo e a carreira terminou", com a data e a conta que venceu primeiro | Bloqueado, com motivo | Livre |

- Não há tela separada de fim de jogo: o Painel mostra o aviso, e as áreas continuam abertas para consulta.
- Encerrada em 31/12, vale o aviso de carreira encerrada.
- O bloqueio vem de `calendar:now` e `career:get_state`, sem tentar avançar.

**Compra que passa de 31/12.** `season_notice.gd` responde se um instante cai depois do fim da temporada atual. A DEV-027B, a DEV-028A, a DEV-028B e a DEV-028C usam essa função. **Obra** usa o texto comum: "Termina em {data}; esta versão para em 31/12. Continuar?". **Financiamento de jovem** não tem data de fim: confirma só quando não há mais treino na temporada, com texto próprio (D-01 da DEV-028C, decisão do criador; rev. 1.4). **Proposta a pessoa** não termina, é respondida; usa texto próprio, da DEV-028A: "A resposta chega em {data}; esta versão para em 31/12. Enviar mesmo assim?" (rev. 1.3). Avisa e confirma, sem proibir. Aqui entram só a função, o texto comum e o teste, porque nenhuma compra tem tela ainda.

### 4.10 Convivência com outras entregas

- **Ordem:** DEV-026A, DEV-027A, DEV-030A. A branch `dev/030a` nasce da `main` com as duas primeiras **no código**, a DEV-027A com as duas partes. Do contrato do painel, muda só o atalho (§4.5). Usa dela, sem mudar: `area_router` e a troca de sessão no `app_context`, `confirm_requested`, `stop_requested` do painel de carregamento e a busca de textos em `APP` e `MODULES`.
- **`save_coordinator.gd`:** só os dois campos da §4.8. Defeito de salvamento encontrado no caminho vira pendência.
- **DEV-021C** (especificação integrada, PR nº 184) e **DEV-023+024:** podem acrescentar tipos de obrigação e motivos. O resumo soma por tipo e reprova tipo sem texto (T03).
- **DEV-027B e DEV-028A,** em paralelo depois desta: cada uma abre a própria área no registro, sem mexer em `time_flow.gd` nem na moldura.

**Testes existentes que mudam,** só no que a tela deixou de mostrar ou mudou de lugar: `test_dev007_t04_t06_flow_shell`, `test_dev007_t05_overview`, `test_dev007_t07_failures` (lugar de "Tentar novamente"), `test_dev007_t08_ui` (título e nome longo do Início), o T06 da DEV-027A (§4.6), `test_dev007_c01_c03`, `test_dev008_t04_ui`, `test_dev008_t08_layout`, `test_pend_015_03_overview`, `test_dev009_t04_localization` e a lista de arquivos de `test_dev003_t10_scope`. A varredura de "não salva sozinho" passa a ler também `time_flow.gd` e `advance_run.gd`. Os testes da DEV-013, `test_dev006_t07_ui` (menu desabilitado na criação) e `test_dev003_t07_responsive` **não mudam**.

## 5. Aceite

| ID | Critério |
| --- | --- |
| A01 | "Avançar 3 dias" produz o mesmo estado, sequência e RNG que `TurnService.advance(72)` |
| A02 | "Até o fim do mês" equivale aos mesmos turnos dados à mão, termina às 23h do último dia e para nos casos da §4.1. Com vários motivos no turno, vale o mais forte e todos aparecem |
| A03 | Interromper ou fechar, nos dois modos, termina o turno em curso e não perde nem repete passo; a confirmação de saída só abre depois; toque duplo não abre dois avanços |
| A04 | A tela é desenhada antes do primeiro passo e entre os passos; nada mais responde durante o avanço |
| A05 | Resumo: entradas menos saídas é igual à variação do caixa em todo avanço de um ano; motivo da parada primeiro; nenhum código na tela; obra concluída com atalho para Instalações; o resumo segue a tabela de vida da §4.4 |
| A06 | Pendências: cada linha da §4.5 aparece, muda de nível e some no limite certo; ordem estável; nada gravado |
| A07 | Início conforme a §4.6, com no máximo cinco lançamentos e nenhum dos textos vencidos; nenhuma chave `home.*` em `APP` |
| A08 | V-02 a V-05 e V-07 a V-09 conferidas em captura; abas e faixa não rolam; as outras cinco telas têm a mesma posição e o mesmo tamanho de antes |
| A09 | A situação do save mostra a data certa e muda depois de cada avanço; save convertido nunca aparece como "Salvo em"; a confirmação de saída mostra as duas datas do jogo; o jogo nunca salva sozinho |
| A10 | 31/12 e fim de carreira bloqueiam o avanço com motivo e mantêm consulta e save, inclusive depois de carregar |
| A11 | Vazio, erro, bloqueado e encerrado, nos dois idiomas, nos tamanhos da VISUAL-020 §8, sem corte nem rolagem horizontal |
| A12 | Telas não importam `core/domain`, `modules/` nem `persistence/`; arquivos proibidos sem diferença; save byte a byte igual ao dos mesmos turnos sem a tela |
| A13 | Suíte completa local registrada (OPS-CI-02) |

## 6. Testes

| ID | Tipo | Conteúdo |
| --- | --- | --- |
| T01 | Unidade | `TurnService`: passo a passo contra `advance`, um ano, com obrigatório, falha, 31/12 e fim de carreira |
| T02 | Unidade | `AdvanceRun`: fim de cada mês, início às 23h do último dia, cada parada, prioridade entre paradas no mesmo turno, nas duas ordens de ocorrência, com todos os motivos em `reasons`; conta vencida em 31/12 às 23h; interrupção; oferta nova contra passo `offers` sem oferta; resposta no primeiro instante |
| T03 | Integração | Resumo: cada bloco, vazio, vários turnos, falha no meio, contratado e recusado, obra; conta do caixa fechada em um ano e na carreira sem caixa; todo tipo do razão com texto |
| T04 | Unidade | Pendências: tabela da §4.5 nos dois lados de cada limite (3, 7, 30 e 90 dias; 10%), com o sétimo e o oitavo dia da resposta; `contract_notice` na tabela da §4.5, com a pendência e a função sempre de acordo; margem negativa com gasto acima e com gasto abaixo do teto; margem zero; obra: aparece ao iniciar, some ao concluir e ao cancelar, várias numa linha, término antes, em e depois de 31/12; ordem, vencida em crise em uma linha, carreira encerrada |
| T05 | Integração | `people:identify`: funcionário, piloto, livre, contratado, desconhecido, parâmetro errado; nenhum valor interno |
| T06 | Integração | Fluxo na tela: tocar, painel desenhado, avançar, resumo, salvar, carregar, avançar de novo; toque duplo; voltar e "Parar"; segundo plano; fechar durante o avanço nos dois modos, confirmando e cancelando; cada parte que lê a trava recusa, e a trava solta depois de falha; vida do resumo, caso a caso |
| T07 | Integração | Falha injetada num passo e na releitura: sem dado antigo como atual, com o progresso mantido |
| T08 | Integração | Atalho, com painel dublê: menu e aba não chamam `open_item`; atalho chama sempre, com código, destino reservado e `""`; `false`; falha de leitura; área e aba bloqueadas; o `itemId` de cada linha da tabela da §4.5, com um e com vários. Moldura: região fixa sem rolar, ordem abas e faixa, prioridade e volta das faixas, falha de leitura com "Tentar novamente" na faixa e quatro botões no rodapé; posição e tamanho das outras cinco telas iguais aos da base; menu da criação sem resposta no bloqueado; ordem, bloqueados por toque e teclado, seleção intacta, ícones, selo, rodapé em uma linha, voltar, troca de idioma e de tamanho com resumo e aba preservados |
| T09 | Integração | Save: todos os estados da §4.8 e a ordem entre eles; convertido ao abrir, depois de salvar e depois de avançar; confirmação de saída com save, sem save, incerto, mesma data e convertido (não aparece), com o texto do botão "Sair sem salvar"; data depois de salvar, avançar e carregar; varredura de salvamento automático |
| T10 | Integração | 31/12; alerta, crise e encerrada pela carreira sem caixa da §4.3; na sessão e depois de carregar; `season_notice` antes, em e depois de 31/12 23h |
| T11 | Layout | Tamanhos, idiomas, margens e dados extremos da VISUAL-020 §8; primeira dobra sem faixa e com cada faixa aberta; alvos de 48 e 64 |
| T12 | Desempenho | Releitura do Início com um ano de razão (355 lançamentos) até 100 ms no contêiner, menor de até 5; custo do avanço em passos, sem contar a espera dos quadros, até 10% **ou** até 25 ms acima de `advance` em três meses, lado a lado; basta uma das duas (decisão do criador, 31/12/2026, na DEV-025A) |

**Mutações:** M1 turno do mês com 72 h fixas passa do fim do mês; M2 mês termina à 0h; M3 não para na resposta; M4 não para na oferta; M5 "Parar" corta no meio do turno; M6 dois avanços ao mesmo tempo; M7 passo antes de desenhar o painel; M8 comando aceito durante o avanço; M9 resumo só do último turno; M10 lançamento fora do resumo; M11 resumo sobrevive a outra carreira; M12 recusa sem motivo; M13 limite de 30 ou 90 dias deslocado em um; M14 teto conferido sem o comprometido; M15 pendência com ordem instável; M16 conta vencida repetida; M17 caixa e teto somados; M18 menu bloqueado fica selecionado; M19 área aberta fora da ordem; M20 avanço salva sozinho; M21 data do save trocada pela atual; M22 avançar livre em 31/12; M23 salvar bloqueado na carreira encerrada; M24 valor interno de piloto em `people:identify`; M25 falha no meio esconde o que já aconteceu; M26 save convertido aparece como "Salvo em"; M27 vale a primeira parada, e não a mais forte; M28 motivo mais fraco some do resumo; M29 fechar corta o turno; M30 parada por passo `offers` sem oferta; M31 trava não solta depois de falha; M32 resumo perdido quando a carga falha; M33 faixa ou abas rolam com o conteúdo; M34 região fixa vazia ocupa espaço; M35 bloqueado responde na criação; M36 sétimo dia excluído ou oitavo incluído; M37 obra concluída continua nas pendências; M38 obra que passa de 31/12 sem aviso; M39 confirmação de saída com a data atual no lugar da do save; M40 chave `home.*` repetida ou esquecida em `APP`; M41 atalho sem item não chama `open_item`; M42 menu chama `open_item` e perde a última seção; M43 obra com o código da obra no lugar da instalação; M44 `contract_notice` conta até 31/12 da temporada atual, e não da do contrato.

**Capturas** em `docs/entregas/evidencias/DEV-030A/`: Painel, Notificações, avançando, bloqueado, falha de leitura, save convertido, crise, 31/12 e encerrada, em 960 × 540 com texto normal e grande, nos dois idiomas.

## 7. Riscos

| Risco | Mitigação |
| --- | --- |
| Turno longo com 42 equipes trava a tela | Um passo por quadro. Um passo sozinho pode ser longo: medido na DEV-030B, no aparelho |
| Perda de progresso, sem salvamento automático | Situação e data sempre visíveis; Salvar no mesmo rodapé |
| Refazer `TurnService` muda a regra | T01 compara com o atual; testes da DEV-013 intocados |
| Jogador não nota a parada | Motivo da parada na primeira dobra |
| Oferta nova interrompe todo começo de mês | Medido: 11 vezes no pior caso, some com os espaços ocupados. É o que a T-07 pede |
| Início cheio demais em 960 × 540 | Ordem da §4.6, teste da primeira dobra e capturas |
| Áreas bloqueadas até as próximas entregas | O APK só sai no fim da DEV-030B (T-18) |
| Faixa aberta esconde o dado principal | Uma por vez; primeira dobra medida com cada uma |
| Mudar a estrutura comum desloca outras telas | Região vazia sem altura; T08 compara posição e tamanho |
| Base mudar antes do código | Revisão desta especificação |

## 8. Pendências

- **PEND-030A-01:** DEV-026A e DEV-027A no código. Bloqueia a implementação.
- **PEND-030A-02:** tempo do turno no aparelho com rivais: DEV-030B.
- **PEND-030A-03:** pendências da academia (DEV-028C) e das rivais (DEV-030B, T-17).
- **PEND-030A-04:** destaque de vencimento "uma vez por contrato" (GDD §13D.5). Com a T-06, o aviso fica visível enquanto valer, porque nada é guardado. Rever quando houver notificação lida.
- **PEND-015-04:** resolvida por esta entrega.
- **PEND-027A-01 (O-04):** resolvida por esta entrega.

## 9. Pontos resolvidos

| ID | Pergunta | Resultado |
| --- | --- | --- |
| **O-01** | A partir de quanto avisar que o teto está perto? | **Margem de até 10% do teto**, já descontado o comprometido. Decisão do criador, 26/12/2026. Na Empire Bronze, US$ 2,5 milhões de 25 milhões |
| O-02 | Nome da pessoa por consulta nova ou guardado em `market:offers`? | Consulta em `people`. Aceita pelo Code 2 |
| O-03 | Resposta de proposta visível por quanto tempo? | Sete dias, com o sétimo incluído. Aceita pelo Code 2 |
| **C3** | Obra concluída como pendência ou só no resumo? | **Só no resumo, com atalho para Instalações.** Decisão do criador, 26/12/2026 |
| DIV-27B-01 | Como o atalho leva o item ao painel? | **`open_item`, contrato único** (§4.5). Pareceres dos PRs nº 194, 195 e 197; a DEV-027B e as DEV-028A e 028B passam a segui-lo |

Os pontos 1 e 3 do Code 6 (obra em andamento e datas na saída) mudam o que o jogador vê e não estavam na VISUAL-020; entram por pedido do criador.

Nenhuma regra de jogo nova. Ao criador cabe autorizar a implementação.

## 10. Revisão

- **Revisão documental** por FEM-CCD. `code-review` não aplicado, por não haver alteração de código. Suíte não executada, pelo mesmo motivo; CI não disparado (OPS-CI-02).
- **CCGS 1.3.0:** nenhum arquivo do pacote lido, porque o zip está indisponível nesta sessão (limitação registrada).
- **Ensaio da §4.3:** script numa cópia fora do repositório, dois cenários sem obra nem atraso. O terceiro, sem caixa, é do Code 6 e não foi refeito. O tempo é de contêiner. As telas ainda não existem, então larguras e primeira dobra são metas, não medidas.
