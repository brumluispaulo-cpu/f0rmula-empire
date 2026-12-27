# DEV-027A — Base das telas: divisão do controlador raiz, áreas e abas, textos por módulo, nomes e componentes

**Revisão 1.1 · 26/12/2026 · FEM-CCD** — aplica o parecer do Code 4 no PR nº 185 (B1 a B3, C1 a C9 e as sugestões sobre a DEV-026A) e registra a O-04 aprovada.

**Revisão 1.0 · 26/12/2026 · FEM-CCD · Motorsport Empire · Fórmula Empire (en: Formula Empire)**

**Especificado, não implementado.** Decisões T-01 a T-18 do [`LEV-027-030.md`](../analises/LEV-027-030.md) aprovadas pelo criador em 26/12/2026, 02:30 UTC. Primeira entrega da ordem da §7: **DEV-027A** → DEV-030A → DEV-027B e DEV-028A → DEV-028B → DEV-028C → DEV-030B.

**Parte 1 autorizada pelo criador em 26/12/2026 16:28** (depois da conferência da rev. 1.1, feita pelo FEM-CCD na sessão Code 2, e do merge desta especificação, autorizado às 16:34) (N2).

**Só vira código depois de três condições** (a única exceção é a parte 1 da §4.9, que não espera a DEV-026A):

| Condição | Situação em 26/12/2026 |
| --- | --- |
| Auditoria desta especificação | Parecer de 26/12/2026 aplicado na rev. 1.1; falta a conferência |
| **Código da DEV-026A integrado** | **Pendente.** Só a especificação está na `main` (PR nº 177, rev. 1.2) (§4.9) |
| Autorização do criador para implementar | Pendente |

**Documento visual da T-03: já não está pendente.** O [`VISUAL-020.md`](../VISUAL-020.md) entrou na `main` em 26/12/2026 (PR nº 183), com V-01 a V-09 aprovadas pelo criador. Esta especificação já o segue (§4.8).

## 0. Fontes

| Fonte | Uso |
| --- | --- |
| [`LEV-027-030.md`](../analises/LEV-027-030.md) §5, §7, §9 e §10 | Lacunas L-01, L-06, L-11 e L-12; escopo; T-02, T-03, T-04, T-05 e T-12 |
| [`DEV-011.md`](DEV-011.md) §5.9, A12, T12 e DP-03 | Fragmentos de texto por módulo. A **T-04 aprova a DP-03**, que estava aberta |
| [`TECH-DEBT-0.1.md`](TECH-DEBT-0.1.md) TD-16 e TD-23 | Controlador raiz concentrado; referências sem tipo |
| [`NAVEGACAO.md`](../NAVEGACAO.md), [`PREFERENCIAS-E-LOCALIZACAO.md`](../PREFERENCIAS-E-LOCALIZACAO.md) §4, [`SISTEMA-VISUAL.md`](../SISTEMA-VISUAL.md) | Contratos atuais de rotas, textos e componentes |
| [`GDD-CONSOLIDADO.md`](../GDD-CONSOLIDADO.md) §9; registro 027.04, 027.26, 028.25 | Oito menus, símbolo além da cor, confirmação |
| [`DEV-026A.md`](DEV-026A.md) rev. 1.2 §3, §4.2 e §4.8 | Arquivos em comum |
| [`VISUAL-020.md`](../VISUAL-020.md) §4.2, §4.3, §5 e §6 (V-01 a V-09) | Componentes, menus, abas, voltar e estados |
| Código da `main` `235c8bf` | Lido. Linhas e contagens são desse SHA; até `deb60c9` só entraram documentos |

## 1. Objetivo

Preparar o código para que as próximas telas entrem **sem disputar os mesmos arquivos** e sem repetir trabalho. Hoje, cada tela mexeria em `app_root.gd` (759 linhas) e em dois arquivos únicos de texto, e nenhuma teria nome para mostrar no lugar de códigos como `sponsor:drovanta`.

**O jogador não vê nenhuma diferença.** Mesmas telas, textos, ordem, foco, botões bloqueados e comportamento do voltar.

## 2. Escopo

**Inclui**
- divisão de `app_root.gd` em partes com responsabilidade própria (§4.1; TD-16 e TD-23 no que toca ao controlador raiz);
- áreas do menu gerencial e abas dentro delas, com registro por linha (§4.2);
- textos por módulo em fragmentos, com a migração dos textos de módulo já existentes (§4.3; T-04, DP-03);
- consulta única de nomes por código (§4.4; L-01);
- componentes da VISUAL-020 §4.2: abas, lista tocável, seletor de seção, seletor de valor e painel de carregamento, mais os ícones dos oito menus (§4.5; L-11, V-07);
- textos dos motivos de recusa que faltam e o teste que exige texto para todo motivo que possa chegar ao jogador (§4.6 e §4.7; L-06).

**Exclui**
- qualquer tela, painel, botão ou texto novo visível;
- avanço do tempo, resumo do turno, pendências e limpeza do Início (L-03, L-04, L-05, PEND-015-04): DEV-030A;
- consultas novas de cada tela (L-02, L-07, L-08, L-10): na entrega que as usa;
- divisão de `team_creation_screen.gd` (942 linhas): não é tocada pelas próximas telas; a parte da TD-16 sobre ela continua aberta;
- **ligar na tela** as mudanças visíveis já aprovadas: cabeçalho em duas linhas (V-02), ordem dos menus (V-03), motivo ao tocar no bloqueado (V-04), avançar no rodapé (V-05), ícones (V-07), cor da categoria (V-08) e abas do Início (V-09). Entram na **DEV-030A** (PR nº 188), por decisão do criador (O-04);
- comparação lado a lado e lista de atributos (DEV-028B), resumo do turno e pendências (DEV-030A), conforme a VISUAL-020 §4.3;
- regras de jogo, saves, catálogos e APK.

## 3. Arquivos

| Pode alterar ou criar | Motivo |
| --- | --- |
| `ui/composition/app_root.gd` | Divisão (§4.1) |
| `ui/composition/app_context.gd`, `career_flow.gd`, `slots_flow.gd`, `settings_flow.gd`, `confirmations.gd`, `screen_factory.gd` (novos) | Partes do controlador raiz |
| `ui/composition/area_panels.gd` (novo) | Registro dos painéis das áreas |
| `ui/navigation/area_router.gd` (novo) | Áreas e abas, sem conhecer telas |
| `ui/screens/manager_home/manager_home_screen.gd`, `start_panel.gd` (novo) | Moldura gerencial separada do conteúdo do Início |
| `ui/components/ui_tabs.gd`, `ui_touch_list.gd`, `ui_section_picker.gd`, `ui_stepper.gd`, `ui_loading.gd` (novos); `ui_icon.gd` | Componentes e ícones (§4.5) |
| `ui/screens/ui_locale.gd`, `ui/screens/app_text.gd`; `ui/screens/reason_text.gd`, `catalog_names.gd` (novos) | Busca de textos, motivos e nomes |
| `ui/composition/localization_setup.gd` | Lista e junção dos fragmentos |
| `localization/pt_br.gd`, `localization/en.gd` | **Só retirar** as chaves migradas |
| `localization/modules/<id>/pt_br.gd` e `en.gd`, `localization/modules/README.md` (novos) | Fragmentos |
| `core/application/career/career_handlers.gd`, `core/domain/career/career_catalog.gd` | Consulta de nomes, só leitura (§4.4) |
| `tests/…/test_dev027a_*`, `tests/fixtures/ui_preview/`, `tests/fixtures/app/`, `tests/fixtures/ui/reason_table.gd` (novo) e as adaptações da §4.10 | Testes |
| `docs/NAVEGACAO.md`, `docs/PREFERENCIAS-E-LOCALIZACAO.md`, `docs/SISTEMA-VISUAL.md`, `docs/CONTRATOS-TECNICOS.md`, `modules/README.md`, `ui/README.md`, `localization/README.md`, `docs/REFERENCIAS-EXTERNAS.md` | Contratos e registro de uso |

**Proibido:** `persistence/`, `simulation/`, `modules/*/*.gd`, `data/`, `ui/composition/save_coordinator.gd`, `ui/composition/career_composition.gd`, `ui/composition/production_modules.gd`, `ui/screens/slots/`, `ui/screens/team_creation/`, `core/application/career/career_session.gd`, `core/domain/career/career_snapshot.gd`, `project.godot` e `export_presets.cfg`. Nenhuma versão de save, seção ou catálogo muda.

## 4. Projeto

### 4.1 Divisão do `app_root` (TD-16, TD-23)

| Arquivo | Responsabilidade | Funções que recebe |
| --- | --- | --- |
| `app_root.gd` | Entrada na árvore, dependências injetadas, voltar e sair, margens, troca de tela, erro na tela atual e reconstrução | `configure*`, `_ready`, `set_insets`, `current_route_id`, `navigate`, `_guard`, `_route_refused`, `_back_to_menu`, `handle_back`, `request_quit`, `_notification`, `_unhandled_input`, `_mount`, `_screen_error`, `_rebuild_current` |
| `app_context.gd` | **Único dono** do estado compartilhado: sessão, `careerId` da sessão, `saves`, `prefs`, roteador, **`area_router`** (§4.2), modo dos slots, `_creating`, `_mount_serial` e o rascunho das configurações | Campos hoje soltos no controlador |
| `career_flow.gd` | Nova carreira, continuar, ir ao Início e **trocar a sessão viva** | `_menu_availability`, `_menu_continue`, `_continue_from_saves`, `_state`, `_on_menu_action`, `_refresh_menu`, `_menu_error`, `_continue`, `_continue_failed`, `_go_home_from_creation`, `_start_new`, `_load_from_slot` |
| `slots_flow.gd` | Ações da tela de slots, salvar e estado do salvamento | `_on_slot_action`, `_ask_load`, `_delete_slot`, `_refresh_slots`, `_save_now`, `_push_save_status` |
| `settings_flow.gd` | Rascunho, aplicação e efeitos das configurações | `_settings_*`, `_apply_effective` |
| `confirmations.gd` | Confirmação presa à tela e à sessão em que foi aberta (C03 da DEV-007) | `_open_dialog*`, `_close_dialog`, `_dialog_valid`, `_on_dialog_confirmed` |
| `screen_factory.gd` | Monta a tela de cada rota e liga os sinais | `_build_screen` |

**Regras**
1. **Mover, não reescrever.** O corpo das funções muda só no acesso ao contexto. Correção ou melhoria encontrada no caminho vira pendência.
2. **Interface pública mantida:** `session`, `screen`, `dialog`, `router`, `saves`, `prefs`, `new_career_requests`, `route_changed`, `configure`, `configure_preferences`, `navigate`, `current_route_id`, `handle_back`, `request_quit` e `set_insets`. `session`, `router`, `saves` e `prefs` passam a ler o contexto; não há segunda cópia.
3. **Sem ciclo de importação.** As partes recebem o contexto e chamadas (`Callable`) para navegar, mostrar erro e atualizar a tela; nenhuma importa `app_root.gd`. As partes são `RefCounted`, e as ligações de sinal morrem com a tela.
4. **Uma ação por parte.** A ação confirmada no diálogo vai à parte que a pediu, por tabela. Ação sem dono falha no teste.
5. **Tipos (TD-23):** `RefCounted` onde os testes injetam dublês (sessão, armazenamento, efeitos) e tipo exato no resto. Nenhum campo novo sem tipo.
6. **Uma cópia só das travas.** `_creating` é lido pelo voltar, pelo menu e pelos slots; `_mount_serial`, pela troca de tela e pelas confirmações; o rascunho das configurações, pelo menu, pela tela e pelas confirmações. Os três ficam só no contexto. Ação, dados e vínculo do diálogo ficam só em `confirmations.gd`. A sessão só é trocada ou encerrada por funções do contexto, que cuidam junto do `careerId` e da posição (§4.2); só `_start_new`, `_load_from_slot` e `_delete_slot` as chamam.
7. **Nenhuma função sem dono:** as 46 do controlador atual estão na tabela. A lista é refeita sobre a `main` com a DEV-026A (§4.9).
8. **Guardas inalteradas:** reentrância (`_creating`, `is_busy`), leitura da fase no momento da navegação (C01), identidade da sessão (C02) e confirmação vencida (C03).
9. Meta de tamanho: `app_root.gd` até 350 linhas e nenhuma parte nova acima de 300. É uma meta; não justifica fragmentar uma função.

### 4.2 Rotas, áreas e abas

**Rotas do aplicativo não mudam.** As seis rotas e as transições do `AppRouter` ficam iguais. As áreas do menu gerencial ficam **dentro** da rota `manager_home`: trocar de área não remonta o menu lateral nem o estado do salvamento.

**`area_router.gd`** é puro, sem tela nem sessão. O objeto **fica no `app_context`**, e a moldura só o recebe: `_mount` descarta a tela a cada troca de rota, e a posição se perderia com ela.

```
areas:  [{id, enabled, tabs: [{id, enabled}]}]   a ordem da lista é a ordem de exibição
estado: {area, tab}
open(area, tab = "")  → sucesso ou recusa: unknown_area, area_blocked, unknown_tab, tab_blocked, same_place, navigation_in_progress
finish(ok)            → confirma ou desfaz, como no AppRouter
reset()               → Início, sem aba guardada
state() / restore(x)  → guarda e devolve a posição, para desfazer uma troca que falhou
back()                → de outra área, volta ao Início; de outra aba do Início, volta à primeira; na primeira, não trata
```

- **Trocar de aba não cria passo para voltar** (VISUAL-020 §5.3). Antes do `back()` da moldura, o diálogo e o painel têm a vez: do detalhe volta-se à lista, na mesma posição e com os mesmos filtros.
- A aba aberta por último em cada área fica guardada **só na memória** e volta ao reabrir a área.
- A ordem de exibição vem do registro. Nesta entrega é a de hoje (GDD); a V-03 é trocar a ordem das linhas.
- **Passar pelo menu principal não perde a posição.** Com a sessão viva, "Continuar" volta à área e à aba em que o jogador estava. É também o caminho de quem troca idioma ou tamanho do texto: Início → menu → Configurações → Continuar, porque Configurações só abre pelo menu. Rolagem e detalhe aberto não são guardados.
- **Reinício:** só onde a sessão é trocada:

| Caso | Posição |
| --- | --- |
| Carreira nova (`_start_new`) ou carregada (`_load_from_slot`), com sucesso | Reiniciada **antes** de montar a tela nova |
| A troca falhou e a sessão anterior foi restaurada | Restaurada junto com ela, como o vínculo do slot |
| Carga ou criação recusada antes da troca | Não muda |
| Exclusão do slot ativo (`_delete_slot` encerra a sessão) | Reiniciada |
| Exclusão de outro slot, salvar, "Continuar" com sessão viva | Não muda |

- Nesta entrega só `start` está habilitada e sem abas. Por isso o voltar continua levando ao menu principal.

**Abas aprovadas** (VISUAL-020 §5.1), para as próximas entregas ligarem:

| Área | Abas | Bloqueadas, com versão | Entrega |
| --- | --- | --- | --- |
| Início | Painel, Notificações | Calendário (0.4.0) | DEV-030A |
| Empresa | Finanças, Instalações, Contratos | — | DEV-027B |
| Pessoas | Funcionários, Pilotos, Academia | — | DEV-028A; 028B; 028C |
| Mercado | Contratações, com seletor funcionários/pilotos | Materiais, Componentes (0.3.0) | DEV-028A; 028B |

O registro guarda, para área e aba bloqueada, a chave do motivo e a versão prevista. Aba cuja entrega ainda não chegou fica bloqueada.

**Moldura e painéis.** `manager_home_screen.gd` fica com cabeçalho, menu lateral, estado do salvamento, rodapé e erro de leitura. O conteúdo do Início passa a `start_panel.gd`, com os mesmos cartões. Todo painel de área segue um contrato:

| Função ou sinal | Uso |
| --- | --- |
| `setup(session, names)` | Recebe a sessão e os nomes; só consulta e envia comandos |
| `reload() -> bool` | Relê. Se falhar, não mostra dado antigo como atual |
| `open_tab(id)` | Aba pedida pela moldura |
| `focus_first()`, `handle_back() -> bool` | Foco e voltar próprios (detalhe para a lista) |
| sinal `confirm_requested(texts, on_confirm)` | Pede confirmação. O diálogo é o do controlador raiz, preso à tela, à sessão, à área e à aba em que foi aberto; confirmação vencida não executa. Cancelar tem o foco inicial. O painel não importa a composição nem tem diálogo próprio, e a DEV-027B e a DEV-028A não mexem no controlador |
| sinal `state_changed` | Um comando foi aceito; a moldura atualiza o estado do salvamento |
| sinal `open_area_requested(area, tab)` | Atalho para outra área, como o de uma pendência no Início |

**`area_panels.gd`** liga cada área ao painel, com **uma linha por área** e `preload` explícito, porque o verificador proíbe carga dinâmica (R05). Área sem linha continua bloqueada, com o motivo de hoje. O registro é injetado na moldura; a tela não importa a composição.

### 4.3 Textos por módulo (T-04, DP-03 da DEV-011)

**Fragmentos.** `localization/modules/<id>/pt_br.gd` e `en.gd`, cada um com uma constante `TEXTS`. O `<id>` é o de um módulo (`economy`, `facilities`, `commercial`, `people`, `market`, `calendar`; `academy` quando existir) ou o de uma área sem módulo próprio (`home`, `company`). `people` e `market` usam o mesmo fragmento para o módulo e para a área.

**Regras, na montagem das tabelas:**
- toda chave começa com `<id>.`; prefixo errado é erro;
- chave repetida entre fragmentos, ou entre fragmento e `APP`/`CREATION`, é erro;
- os dois idiomas têm as mesmas chaves e os mesmos marcadores, na mesma ordem;
- `localization_setup.gd` lista os fragmentos com `preload`, **uma linha por fragmento e por idioma**;
- a junção produz a tabela `MODULES`, com a busca descrita em "Fachada"; sem resultado, devolve vazio, como hoje.

**Se a montagem falhar.** `localization_setup.problems()` devolve a lista de erros, e o teste exige lista vazia. No aplicativo, o fragmento com erro é ignorado por inteiro, os demais funcionam e há um `push_error`. O jogo não deixa de abrir por causa de um texto, e a suíte falha com qualquer erro registrado.

**Fachada.** `app_text.gd` continua sendo a porta das telas: `Text.t("economy.stage.alert")` procura a chave **em `APP` e em `MODULES` no idioma atual e, se não achar, nas duas em pt-BR**. O prefixo não decide a tabela: 25 chaves `home.*` ficam em `APP`, e `home` também é nome de fragmento. Como chave repetida é erro de montagem, há no máximo um resultado por idioma. Nenhuma tela lê `localization/`.

**Migração do que já existe.** 62 das 319 chaves de `APP` pertencem a módulos e mudam de arquivo e de prefixo, **sem mudar uma letra do texto**:

| Chaves de hoje | Quantas | Nova chave |
| --- | ---: | --- |
| `home.ledger_<tipo>` | 18 | `economy.ledger.<tipo>` |
| `finance.stage.*`, `finance.career_ended` | 4 | `economy.stage.*`, `economy.career_ended` |
| `reason.*` de dinheiro: `financial_crisis`, `below_minimum_principal`, `term_not_available`, `loan_limit_reached`, `debt_limit_exceeded`, `insufficient_free_cash`, `overdue_installments`, `loan_already_repaid`, `cap_margin_exceeded` | 9 | `economy.reason.*` |
| `reason.*` de instalações: `facility_owned`, `max_level`, `work_in_progress`, `activity_in_progress`, `below_category_minimum` | 5 | `facilities.reason.*` |
| `reason.*` de pessoas: `person_unavailable`, `capacity_occupied`, `invalid_role`, `roster_full`, `contract_not_found`, `contract_expired`, `salary_out_of_range` | 7 | `people.reason.*` |
| `staff.*`, `driver.*` | 11 | `people.staff.*`, `people.driver.*` |
| `reason.*` de propostas: `person_not_found`, `offer_already_pending`, `invalid_duration`, `amount_not_positive`, `capacity_exceeded`, `below_asking`, `outbid`, `calculation_failed` | 8 | `market.reason.*` |

Ficam em `APP` os textos do aplicativo (`menu`, `slots`, `save`, `settings`, `io`, `shell`, `dest`, `credits`, `app`, `fmt`), o resto de `home.*` e cinco motivos do próprio aplicativo ou do núcleo: `refresh_failed`, `compose_failed`, `identity_failed`, `state_unreadable` e `career_ended`. `CREATION` não muda. O `reason.refresh_failed` existe nas duas seções com textos diferentes, e assim continua.

**Resultado para as próximas entregas:** a DEV-027B mexe em `company`, `economy`, `facilities` e `commercial`; a DEV-028A, em `people` e `market`. Nenhum arquivo de texto em comum, exceto uma linha de registro.

### 4.4 Consulta de nomes (L-01)

**`career:get_catalog_names`**, sem parâmetros, só leitura:

```
{"names": {"<código>": {"namePtBr": "…", "nameEn": "…"}, …}}
```

- Montada **uma vez**, em `career_catalog.gd`, quando a sessão abre os catálogos, que já são todos lidos ali. Não há leitura de disco a mais.
- Traz **todos** os itens com nome nos dois idiomas (países, instalações, funções, departamentos, atributos e faixas de piloto, categorias, investidores e perfis, setores e espaços de patrocínio, símbolos, pinturas, classes do teto, faixas e eventos de reputação) e os patrocinadores, cujo catálogo tem um só `name`: os dois idiomas recebem o mesmo texto. A quantidade acompanha o catálogo e não é fixa: eram 216 (156 e 60) quando esta especificação foi escrita e são **217** (157 e 60) no 2.6.0, com a classe do teto das mensalidades da academia.
- **Código repetido entre catálogos reprova o teste (T08), mas não impede abrir a carreira.** O índice é refeito a cada criação e carga, e um nome não pode bloquear um save. No jogo, vale o primeiro na ordem dos catálogos, com `push_error`. Hoje não há nenhum repetido.
- Funciona em qualquer fase da carreira, inclusive depois de criada a equipe, encerrada ou em 31/12.
- **Não traz** nomes de pessoas nem de equipes, que são da carreira e vêm nas consultas dos módulos, nem os prenomes e sobrenomes de `person_names`.

**Fachada `ui/screens/catalog_names.gd`:** guarda a resposta da sessão aberta e devolve o nome no idioma atual pela regra existente (`ui_locale.catalog_name`). Trocar de idioma não repete a consulta; trocar de sessão, sim. **Código desconhecido devolve o texto "—"**, nunca o código, e fica registrado em `missing()`, que o teste de cada tela exige vazio.

Os nomes que hoje já vêm prontos (`career:get_overview`, opções da criação) não mudam.

### 4.5 Componentes (L-11)

Prontos e testados na vitrine de `tests/`, **sem uso no jogo** nesta entrega.

| Componente | Comportamento |
| --- | --- |
| **`ui_tabs.gd`** | `set_items([{id, label, blockedReason}])`, `select(id)`, sinal `tab_selected(id)`. Uma linha, sempre visível acima do conteúdo, altura mínima de 48. Aba ativa marcada por símbolo e não só por cor. Aba bloqueada continua na linha e, ao toque, mostra o motivo |
| **`ui_touch_list.gd`** | `set_items([{id, title, details, status, icon}])`, com até dois dados e um estado; sinal `item_activated(id)`. Linha inteira tocável, mínimo de 64, foco por teclado e descrição de acessibilidade. Rolar **não** ativa a linha. Guarda e devolve posição e foco, para a volta do detalhe |
| **`ui_section_picker.gd`** | Escolha de seção ou filtro dentro do conteúdo; rola com ele. Sinal `section_selected(id)`. Aparência distinta das abas: nunca duas linhas fixas de abas |
| **`ui_stepper.gd`** | Valor inteiro com mínimo, máximo e passo, os dois limites visíveis; botões − e + de 64; toque longo repete; digitação opcional; lista fixa de valores aceita, como os prazos de empréstimo. Sinal `value_changed(value)`. O texto do valor vem pronto da tela; o valor em centavos não aparece |
| **`ui_loading.gd`** | O que está sendo feito, **sem** porcentagem. Bloqueia os botões, e o voltar não sai da tela. Botão "Parar" opcional, com o sinal `stop_requested`, que a DEV-030A usa. Garante que o painel foi desenhado **antes** de avisar que a operação pode começar |
| **`ui_icon.gd`** (ampliado) | Oito ícones de menu desenhados em código, sem arquivo externo (V-07). **Aqui só são desenhados;** quem os mostra é a DEV-030A (O-04) |

- Medidas e cores só pelos `ui_tokens` e pelo tema, sem número solto no componente.
- Os componentes não conhecem sessão, consulta nem regra. Limites do seletor vêm de quem o usa.
- `ui_table.gd` **não muda**: a lista tocável cobre o caso da L-11, e a tabela segue para números, com até cinco colunas.
- Vazio, erro e bloqueado continuam no `UiContentState`, que já existe.
- Lista tocável: 105 itens (os livres do mercado) montados em até 500 ms no contêiner, pela menor de até 5 medições.
- A vitrine também mede a altura do conteúdo com abas em 960 × 540, que na VISUAL-020 é conta (299 com texto normal, 288 com grande).

### 4.6 Motivos de recusa (L-06)

**Fachada `ui/screens/reason_text.gd`:** `Reason.text(code)` devolve o texto do motivo no idioma atual. A montagem reúne as chaves `<id>.reason.<código>` dos fragmentos e as `reason.<código>` de `APP`. **Cada código tem um só dono**; dono repetido é erro de montagem. Código sem texto devolve o genérico `io.unknown`, nunca o código.

`Text.reason` (`io.*`, salvamento) e o `reason` da criação continuam como estão.

**Nove textos que faltam** (os três da L-06 e seis achados no código). Pelo ensaio do Code 4 no jogo de produção, **cinco chegam ao jogador** e quatro só saem da regra pura ou do comando cru:

| Código | Classe (§4.7) | Quando acontece | pt-BR | en |
| --- | --- | --- | --- | --- |
| `unknown_offer` | `player` | Aceitar duas vezes, ou aceitar outra oferta do mesmo espaço com a lista desatualizada | Esta oferta não está mais disponível. | This offer is no longer available. |
| `offer_expired` | `player` | Aceitar patrocínio vencido, com a lista desatualizada | Esta oferta já venceu. | This offer has expired. |
| `unknown_work` | `player` | Cancelar a mesma obra duas vezes | Esta obra não está mais em andamento. | This construction is no longer under way. |
| `unknown_instance` | `player` | Vender duas vezes o último nível | Esta instalação não foi encontrada. | This facility was not found. |
| `principal_too_large` | `player` | Valor de empréstimo enorme | O valor é alto demais para ser calculado. | The amount is too high to be calculated. |
| `slot_occupied` | `defensive` | Só na regra pura: ao assinar, o jogo já retira as outras ofertas do espaço | Este espaço de patrocínio já está ocupado. | This sponsorship slot is already taken. |
| `sponsor_already_contracted` | `defensive` | Só na regra pura: as ofertas da marca saem ao assinar, e o sorteio exclui marca contratada | Este patrocinador já tem contrato com a equipe. | This sponsor already has a contract with the team. |
| `unknown_loan` | `defensive` | Só com código inventado: o empréstimo quitado continua na lista e dá `loan_already_repaid` | Este empréstimo não foi encontrado. | This loan was not found. |
| `season_turn_not_available` | `defensive` | Só no comando cru: em 31/12 às 23h, `TurnService.advance` responde sucesso, com parada `season_end` | Esta versão termina em 31 de dezembro. A próxima temporada chega em uma versão futura. | This version ends on December 31. The next season arrives in a future version. |

Donos: `commercial` (`unknown_offer`, `offer_expired`, `slot_occupied`, `sponsor_already_contracted`), `economy` (`unknown_loan`, `principal_too_large`), `facilities` (`unknown_work`, `unknown_instance`) e `calendar` (`season_turn_not_available`). Nenhuma tela os mostra ainda.

### 4.7 Teste de motivos de recusa

**Tabela única** em `tests/fixtures/ui/reason_table.gd`: cada código de recusa aparece uma vez, com a classe e, se não for técnico, o comando, a cotação, a resposta ou a regra que o produz.

| Classe | Significado | Exigência |
| --- | --- | --- |
| `player` | O jogador pode provocar com uma tela correta, inclusive com lista desatualizada ou toque duplo | Texto próprio nos dois idiomas |
| `response` | Motivo guardado em proposta respondida | Texto próprio nos dois idiomas |
| `defensive` | Só a regra pura ou o comando cru alcança; uma tela correta não o provoca | Texto próprio nos dois idiomas, por segurança |
| `technical` | Só erro de programação, save ou catálogo | **Sem** texto; cai no genérico. A tabela diz por quê |

**O teste faz quatro conferências:**
1. **Inventário:** lê os arquivos de `modules/`, das regras puras de `commercial`, `economy`, `facilities`, `people` e `market` e de `core/application/`. Reúne os códigos escritos direto em `"reason"`, os passados às funções de recusa, os guardados em constantes usadas como motivo e os devolvidos como texto por função (`return "codigo"`). **Ficam fora** os arquivos `*_section.gd` e as funções que validam save (como as de `loans.gd` e `obligations.gd`), numa lista exata por arquivo e função: esses códigos são de save inválido, não de recusa. Código encontrado fora da tabela, ou linha da tabela que não existe mais, **falha**. Assim, toda recusa nova obriga a uma classificação.
2. **Texto:** todo `player`, `response` e `defensive` tem texto próprio, não vazio, diferente do genérico, sem marcador solto e sem código interno.
3. **Execução:** para os 11 comandos do jogador (`commercial:accept_offer`, `decline_offer`; `economy:take_loan`, `repay_loan`; `facilities:order_build`, `order_upgrade`, `sell_level`, `cancel_work`; `people:terminate`; `market:offer`; `calendar:step`), provoca de verdade cada recusa `player` e confere que o código devolvido é o da tabela. Faz o mesmo com:
   - as **cotações**, em que a tela mostra o bloqueio antes do toque: `facilities:quote` (`workReason`, `saleReason`), `market:quote` e `people:terminate_quote` (`blockedBy`), `economy:loan_quote` e `economy:can_charge` (`reason`);
   - **`TurnService.advance`**, que troca a recusa do passo por `due_processing_refused` e guarda a original em `cause`: a tela mostra o genérico, e nenhum código aparece.

   `defensive` usa a regra pura ou o comando cru, e a tabela diz qual.
4. **Controle negativo:** um arquivo de exemplo com motivo novo, escrito das **quatro** formas da conferência 1, tem de ser apanhado; o mesmo código numa função de validação de save da lista **não** pode ser. Função da lista que não existe mais falha.

A leitura de código não vê um motivo montado por concatenação. Por isso o teste também proíbe `"reason":` seguido de texto somado ou formatado nesses arquivos.

### 4.8 Relação com o documento visual (T-03)

O pedido desta especificação citava o documento do Code 1 como pendente. Ele foi publicado e aprovado enquanto ela era escrita, e já está aplicado aqui.

| Ponto | Como fica |
| --- | --- |
| Componentes da §4.2 dele | Criados aqui, sem uso no jogo |
| Comparação lado a lado | O LEV-027-030 (L-11) a deixava nos componentes comuns; a VISUAL-020 §4.3 a põe na DEV-028B. Vale a mais recente |
| Abas e voltar | §4.2, conforme a §5 dele |
| Ícones dos menus (V-07) | A VISUAL-020 ainda diz "na DEV-027A". Aqui eles **só são desenhados**; mostrá-los é da DEV-030A, pela O-04 |
| V-02 a V-05, V-08 e V-09 | DEV-030A (PR nº 188), pela O-04 |

O PR nº 44 **não** é fonte para esta entrega.

### 4.9 Convivência com a DEV-026A

A DEV-026A muda como o jogo salva, carrega e escolhe o slot. Parte disso fica em funções que esta entrega **move de arquivo**; as duas ao mesmo tempo dariam conflito, com risco de perder uma correção de salvamento na junção.

| Arquivo | DEV-026A | DEV-027A | Como evitar |
| --- | --- | --- | --- |
| `app_root.gd` | Carga sem segunda captura; aviso e outro slot | Divide | **Ordem** |
| `localization/pt_br.gd`, `en.gd` | Acrescenta avisos de slot | Retira chaves de módulo | Ordem; as chaves da 026A são do aplicativo e ficam onde ela as puser |
| `save_coordinator.gd`, `career_composition.gd`, tela de slots | Altera | **Não toca** | Proibidos na §3 |
| `career_session.gd`, `career_snapshot.gd`, `application_session.gd`, `module_transaction.gd`, `persistence/` | Altera | **Não toca** | Proibidos; a consulta de nomes fica em `career_handlers.gd` e `career_catalog.gd`, fora da §3 da 026A |
| `docs/CONTRATOS-TECNICOS.md`, `docs/REFERENCIAS-EXTERNAS.md` | Contrato do save; registro de uso | Contratos da base; registro de uso | Ordem |
| `tests/…/test_dev008_c01_c04.gd` | Regra nova de outro slot | Só o acesso ao controlador | Ordem |

**Regra principal:** a branch `dev/027a` nasce da `main` **já com o código da DEV-026A integrado**. A especificação integrada não basta. Antes disso, nada de código além da parte 1, abaixo.

**No começo da implementação:**
1. Refazer a lista de funções da §4.1, a partir dos pontos de atenção abaixo, e as contagens da §4.3 sobre a `main` nova e registrar as diferenças no relatório.
2. O que a 026A tiver criado no controlador vai para a parte correspondente: carga e troca de sessão em `career_flow`; avisos e escolha de slot em `slots_flow`.
3. **Primeiro commit só de movimentação** do `app_root`, sem mudança de comportamento, para a auditoria comparar função por função.
4. Os testes da DEV-026A passam sem mudança no que verificam. Os que leem o texto de `app_root.gd` ou contam validações por ele entram na lista da §4.10 e passam a ler também as partes novas.

**Pontos de atenção no `app_root.gd`:** `_load_from_slot` (a segunda captura sai), `_continue_from_saves` e `_continue` ("Continuar" pode levar aos slots), `_on_slot_action`, `_ask_load` e `_save_now` (outro slot).

**Pedido ao Code 1, sem mudar o escopo da DEV-026A:** não reorganizar o `app_root.gd`, pôr a lógica nova no `save_coordinator.gd` e listar no relatório as funções e os textos alterados.

**Correção da 026A depois de integrada:** entra primeiro na `main`, em PR próprio; a `dev/027a` traz a `main` e aplica a correção na parte nova. A DEV-027A nunca corrige salvamento.

**Parte 1, antecipada.** Com autorização do criador, a entrega pode ser feita em duas partes, cada uma com branch e PR próprios.

| Parte | Conteúdo | Quando |
| --- | --- | --- |
| **1** | **Só a §4.4 (nomes) e a §4.5 (componentes e ícones)**, com A07, A08, A10, A11, A12, T08, T09 e o que lhes cabe de T11 | Pode vir antes da DEV-026A |
| **2** | Textos por módulo (§4.3), motivos (§§4.6 e 4.7), controlador (§4.1), rotas, áreas e abas (§4.2) | Só com o código da DEV-026A na `main` |

**A parte 1 só pode mexer em:** `career_handlers.gd`, `career_catalog.gd`, `catalog_names.gd`, os cinco componentes novos, `ui_icon.gd`, a vitrine e os testes, a lista de consultas conhecidas de `test_dev007_t09_architecture.gd`, a linha do registro de uso e o **relatório da parte 1** (`docs/entregas/DEV-027A-P1-RELATORIO.md`) com as evidências (N1). Nenhum desses arquivos de código está na §3 da DEV-026A.
- **Não toca** `pt_br.gd`, `en.gd`, `app_root.gd`, `save_coordinator.gd` nem qualquer arquivo de salvamento, e não cria o teste de motivos.
- Os textos dos componentes vêm de quem os usa; na vitrine, da própria vitrine.
- O contrato da consulta fica no relatório da parte 1 e entra em `CONTRATOS-TECNICOS.md` na parte 2, porque a DEV-026A altera esse documento.
- Se a DEV-026A passar a mexer em algum desses arquivos, a parte 1 para e espera.

Sem essa autorização, a entrega inteira espera a DEV-026A.

**Outras entregas em curso:** a DEV-023+024, a DEV-025A (PR nº 189, que ainda prevê textos em `pt_br.gd` e `en.gd`) e a DEV-025B também acrescentam textos e motivos. A que entrar **antes** usa `pt_br.gd` e `en.gd`, e a DEV-027A migra as chaves; a que entrar **depois** usa fragmento próprio e classifica os próprios motivos.

### 4.10 Testes existentes que mudam

Só o caminho de acesso muda; **nenhuma verificação é retirada ou afrouxada**.

- **Campos internos do controlador:** 39 usos de `_on_menu_action` (16), `_on_slot_action` (6), `_on_dialog_confirmed` (5), `_dialog_action` (4), `_refresh_menu` (3), `_session_career_id` (2), `_dialog_binding` (2) e `_continue` (1). Passam a chamar a parte nova. Não ficam atalhos no `app_root` só para os testes.
- **`test_dev003_t10_scope.gd`:** os sete arquivos novos de `ui/composition/` entram na lista exata de autorizados, um a um.
- **`test_dev006_t08_architecture.gd`:** quem pode abrir a tela de criação passa a ser `screen_factory.gd` e, para a verificação de tipo, `career_flow.gd`, no lugar do `app_root.gd`.
- **`test_dev008_t05_t07_policy_determinism.gd`:** a verificação de que o jogo não salva sozinho lê o texto de `app_root.gd` e `save_coordinator.gd`. **Tem de ler também todas as partes novas**; sem isso continuaria verde sem proteger nada.
- **`test_dev007_t09_architecture.gd`:** a exceção de entropia continua restrita à composição, com os arquivos exatos; a consulta nova entra na lista das conhecidas.
- **Chaves migradas:** `test_dev017_t06_loans`, `test_dev018_t05_year`, `test_dev020_t05_offers`, `test_dev022_t05_roster` e `test_pend_015_03_overview`.
- **`test_dev009_t04_localization.gd`:** a paridade passa a cobrir os fragmentos.

## 5. Aceite

| ID | Critério |
| --- | --- |
| A01 | **Nada novo visível.** Em menu, créditos, slots, criação (quatro passos), Início e configurações, são iguais aos da `main` de partida: textos, botões, posição e tamanho globais, habilitado, foco inicial, ordem do foco e acessibilidade; e também a **captura de tela**. Contêiner sem desenho próprio não conta, porque separar o painel do Início pode acrescentar um. Nos dois idiomas, em 960 × 540 e 1280 × 720 com texto normal e grande, e em **1600 × 720** com texto normal |
| A02 | `app_root.gd` dividido conforme a §4.1; um só dono da sessão, das travas e da posição; nenhuma função sem dono; sem ciclo; primeiro commit só de movimentação |
| A03 | As guardas C01 a C04 da DEV-007, os fluxos da DEV-008 e da DEV-009 e os da DEV-026A passam sem afrouxar verificação |
| A04 | Áreas e abas: recusas, voltar na ordem da VISUAL-020 §5.3, última aba; posição mantida em menu → Configurações → Continuar, com idioma e tamanho trocados; reinício e restauração conforme a tabela da §4.2; só Início habilitado |
| A05 | Painel novo entra com uma linha de registro, provado com um painel de `tests/` que também pede confirmação, sem mudança no controlador |
| A06 | Fragmentos: busca nas duas tabelas, prefixo, repetição e paridade verificados; as chaves migradas têm o texto idêntico ao anterior nos dois idiomas |
| A07 | A consulta devolve nome para todo item nomeado do catálogo, em quantidade contada nos próprios arquivos (217 no 2.6.0); código desconhecido vira "—" e fica registrado |
| A08 | Os cinco componentes e os oito ícones funcionam por toque e teclado, nos dois idiomas, com texto normal e grande, na vitrine; nenhum aparece no jogo; `ui_table.gd` sem diferença |
| A09 | Todo motivo classificado; os de jogador, de resposta e defensivos com texto nos dois idiomas; motivo novo sem classificação falha |
| A10 | Nenhuma tela ou componente importa `core/domain`, `modules/`, `persistence/` ou `localization/` |
| A11 | Saves, sequência, RNG e catálogos inalterados; arquivos proibidos da §3 sem diferença |
| A12 | Suíte completa local registrada (OPS-CI-02), com contagem de testes e adaptações listadas |

## 6. Testes

| ID | Tipo | Conteúdo |
| --- | --- | --- |
| T01 | Integração | Comparação das telas e das capturas antes e depois (A01), com um controle negativo: um texto e uma posição trocados de propósito têm de reprovar. A referência é gerada pela `main` de partida; resultado e capturas vão para `docs/entregas/evidencias/DEV-027A/`. Não fica como teste permanente, porque a DEV-030A muda o Início |
| T02 | Integração | Fluxos do controlador pelas partes novas: criar, continuar, carregar, excluir o slot ativo, salvar, sair, configurar, confirmação vencida, toque duplo |
| T03 | Arquitetura | Dono único da sessão, de `_creating`, de `_mount_serial`, do rascunho e da posição; sem ciclo; arquivos autorizados; varredura de "não salva sozinho" em todas as partes |
| T04 | Unidade | `area_router`: ordem, `reset`, `state` e `restore`, bloqueada, desconhecida, mesma posição, troca em andamento, falha ao montar, voltar, última aba |
| T05 | Integração | Painel de teste registrado: abrir, aba, comando que atualiza o estado do salvamento, falha de leitura; confirmação aceita, cancelada e vencida por troca de área, tela ou sessão; menu → Configurações (idioma e tamanho) → Continuar na mesma área e aba; carreira nova, carregada, carga e criação que falham depois da troca, exclusão do slot ativo e de outro |
| T06 | Unidade | Fragmentos: uma chave `home.*` em `APP` e outra no fragmento `home`, as duas achadas; ausente no idioma atual e presente em pt-BR, em cada tabela; prefixo errado, repetida entre fragmentos, repetida com `APP`, marcador diferente, idioma ausente, fragmento com erro ignorado |
| T07 | Unidade | Chaves migradas: texto igual ao de uma cópia congelada das 62, nos dois idiomas; nenhuma chave antiga sobrando em `localization/` nem em uso |
| T08 | Integração | Nomes: cobertura varrendo os catálogos, patrocinadores, nenhum repetido nos catálogos reais, repetido sintético (carreira abre, vale o primeiro, erro registrado), todas as fases, desconhecido, troca de idioma e de sessão |
| T09 | Integração | Componentes: toque, teclado, limites, digitação, lista fixa, toque longo, rolar sem ativar, posição da lista na volta, painel de carregamento desenhado antes da operação e sinal de parar, texto grande em 960 × 540, bloqueio com motivo |
| T10 | Integração | Motivos: as quatro conferências da §4.7, com as cinco cotações e `TurnService.advance` |
| T11 | Desempenho | Lista de 105 itens; consulta de nomes; abrir o Início sem ficar mais lento que na `main` de partida além de 10%, medido lado a lado |

**Mutações:** M1 sessão duplicada no controlador; M2 confirmação vencida aceita; M3 guarda de fase removida; M4 ação de diálogo sem dono; M5 área bloqueada abre; M6 voltar sai da área direto para o menu, ou passa por cada aba; M7 posição não reiniciada em carreira nova, carregada ou slot ativo excluído; M8 posição perdida ao passar pelo menu, ou quando a troca falha; M9 prefixo errado aceito; M10 chave repetida aceita; M11 texto migrado alterado; M12 código exibido no lugar do nome; M13 catálogo fora da consulta de nomes; M14 nomes da sessão anterior; M15 aba bloqueada abre; M16 rolar ativa a linha; M17 seletor passa do limite; M18 operação começa antes de o painel de carregamento aparecer; M19 motivo novo sem classificação; M20 texto de motivo removido em um idioma; M21 dono repetido de motivo aceito; M22 parte nova fora da varredura de salvamento automático; M23 comando aceito sem atualizar o estado do salvamento; M24 busca decidida pelo prefixo; M25 nome repetido impede abrir a carreira; M26 confirmação de painel vale depois de trocar de área; M27 segunda cópia de `_creating`; M28 motivo devolvido por função não apanhado; M29 cotação com motivo sem texto.

## 7. Riscos

| Risco | Mitigação |
| --- | --- |
| Mover código e mudar comportamento sem perceber | Commit só de movimentação; comparação da árvore (T01); testes atuais mantidos |
| Perder correção de salvamento da DEV-026A | Ordem, arquivos proibidos e regra de correção da §4.9 |
| Teste que lê o texto de `app_root.gd` fica verde sem proteger | Lista da §4.10 e M22 |
| Criar estrutura que as telas não usem | Contratos mínimos, provados por um painel de teste; componentes só os da L-11 |
| Parte 1 cruzar com a DEV-026A | Lista fechada de arquivos e regra de parada (§4.9) |
| Leitura de código não ver um motivo | Quatro formas de escrita cobertas, proibição de montar motivo e execução real por comando e cotação |
| Classificar como técnico um motivo que o jogador provoca | Justificativa na tabela, execução por comando e conferência em cada tela nova |
| Conflito com DEV-023+024 e DEV-025 | Regra "antes migra, depois cria fragmento" (§4.9) |

## 8. Pendências

- **PEND-027A-01:** resolvida. V-02 a V-05 e V-07 a V-09 aparecem na DEV-030A (PR nº 188), pela O-04.
- **PEND-027A-02:** código da DEV-026A integrado. Bloqueia o código, salvo a parte 1 da §4.9.
- **PEND-027A-03:** divisão de `team_creation_screen.gd` (resto da TD-16), sem entrega definida.
- **PEND-027A-04:** textos do Início que deixam de valer com o tempo avançando (PEND-015-04): DEV-030A.
- **PEND-027A-05:** nomes das equipes rivais (CONT-003): a DEV-025A decide se entram na consulta de nomes ou nas consultas da própria carreira.
- **DP-03 da DEV-011:** resolvida pela T-04; A12 e T12 daquela entrega são cumpridos aqui por A06 e T06.

## 9. Pontos resolvidos

| ID | Pergunta | Resultado |
| --- | --- | --- |
| O-01 | Áreas dentro de `manager_home` ou como rotas do `AppRouter`? | **Dentro.** Aceita pelo Code 4; a posição fica no `app_context` (B2) |
| O-02 | Nomes numa consulta do núcleo ou num leitor da composição? | **Consulta do núcleo.** Aceita; repetição tratada como na C4 |
| O-03 | Migrar já as 62 chaves de módulo ou só criar o mecanismo? | **Migrar,** depois da DEV-026A. Aceita; busca nas duas tabelas (B3) |
| O-04 | Em que entrega aparecem V-02 a V-05 e V-07 a V-09? | **DEV-030A** (PR nº 188). Aprovada pelo criador em 26/12/2026 |

Nenhuma decisão nova de regra de jogo. Parte 1 antecipada autorizada pelo criador em 26/12/2026 16:28; a parte 2 ainda depende da DEV-026A na `main` e de autorização de implementação.

## 10. Revisão

- **Revisão documental** por FEM-CCD. `code-review` não aplicado, por não haver alteração de código. Suíte não executada, pelo mesmo motivo; CI não disparado (OPS-CI-02).
- **CCGS 1.3.0:** nenhum arquivo do pacote lido, porque o zip está indisponível nesta sessão (limitação registrada).
- **Contagens** (linhas, chaves, nomes, usos nos testes, motivos sem texto) tiradas do código em `235c8bf` por leitura e script. O inventário completo dos motivos é da implementação; esta especificação lista os nove sem texto encontrados na leitura.
- **Rev. 1.1:** as funções do controlador, os pontos de troca de sessão e as formas de motivo foram reconferidos no código. O ensaio dos nove motivos é do Code 4 e não foi refeito.
