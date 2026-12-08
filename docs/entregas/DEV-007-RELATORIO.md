# DEV-007 — Relatório de entrega: Menu principal, navegação e painel inicial

Status: **APROVADO TECNICAMENTE** (auditoria ChatGPT, rodada 3, SHA `968e603`; ver [DEV-007-AUDITORIA.md](DEV-007-AUDITORIA.md)) — merge autorizado pelo criador | Alvo: v0.1.0 | Data: 07/12/2026
Branch: `dev/007-main-navigation` | Base: `main` @ `11b3e56` (DEV-006 e TEC-001 integrados) | Executor: Claude
Especificação: `docs/entregas/DEV-007.md` no PR nº 21 (SHA `d362627`), integrado à `main` em 08/12/2026 pelo merge `f97992e`, com autorização do criador e CI do PR aprovado (§13).

## 1. Resumo

O aplicativo abre num menu real. A partir dele o jogador:

1. cria uma carreira nova, com identidade gerada por entropia local;
2. passa pela criação da equipe do DEV-006;
3. confirma a criação e entra no shell gerencial, com o painel Início.

O painel mostra só dados reais, com nomes do catálogo, também numa sessão restaurada (R-DEV006-01). Os sete destinos futuros aparecem bloqueados e explicados em texto. Créditos mínimos vêm do próprio motor. Voltar e Escape seguem um contrato explícito (R-DEV003-04), e o foco é explícito (R-DEV003-02).

A entrega também corrige o **TEC-002-P05**, o cursor que voltava ao início a cada letra digitada (§4).

**Não implementado**, por escopo:

- saves e lista de slots (DEV-008);
- configurações e tradução (DEV-009);
- tutorial;
- os sete destinos gerenciais;
- calendário, economia recorrente e corridas.

Não há APK nem teste em aparelho (§10).

**Resultado:**

| Item | Valor |
| --- | --- |
| Testes | **378/378**: os 343 anteriores preservados e 35 novos |
| Asserções | **7.319**, sendo 1.301 dos testes novos |
| Smoke | 12 verificações do DEV-001 preservadas, mais 6 do boot real |
| Catálogos | 92 registros; PCK dos dois presets com controle negativo |
| Mutações | 10 detectadas |
| Capturas reais | 10 |

## 2. Revisão documental da especificação (PR nº 21)

A especificação é coerente com a `main` `11b3e56`, com o DEV-006 (C03) e com a arquitetura. Não encontrei divergência normativa. Duas observações estão registradas no comentário do PR:

- **Integração do PR nº 21:** o §8 da especificação exige autorização expressa do criador para integrá-lo, e a mensagem de início do DEV-007 não a trazia. Por isso **não fiz merge**. A implementação parte da `main` `11b3e56` e cita a especificação pelo SHA `d362627`. A integração depende da sua autorização.
- **Nome do executor:** a especificação nomeia "Claude Chat" como executor. A execução seguiu o fluxo de sempre (branch `dev/*`, PR, auditoria).

## 3. Implementação

| Requisito | Onde |
| --- | --- |
| §2 Menu (6 opções, bloqueios com motivo em texto e ícone, foco explícito, aviso de não salvamento) | `ui/screens/main_menu/main_menu_screen.gd` |
| §2 Créditos verificáveis | `ui/screens/credits/credits_screen.gd`: versão, licença e componentes de terceiros lidos de `Engine.get_version_info/get_license_text/get_copyright_info`; nome de trabalho; nenhum participante, patrocínio ou rede |
| §3 Dono único da sessão, criação, descarte confirmado, voltar e saída | `ui/composition/app_root.gd` e `.tscn` (cena principal) |
| §3 careerId e seed | `ui/composition/career_identity_generator.gd` com `ui/composition/os_entropy_source.gd` |
| §3 Rotas e transições | `ui/navigation/app_router.gd`; contrato em [docs/NAVEGACAO.md](../NAVEGACAO.md) |
| §4 Shell e oito destinos | `ui/screens/manager_home/manager_home_screen.gd` |
| §5 Consulta somente leitura | `core/domain/career/career_overview.gd` e `career:get_overview` em `career_handlers.gd`; DTO em [ESTADO-DA-CARREIRA.md](../ESTADO-DA-CARREIRA.md) §9 |
| §6 Boot | `project.godot`: só `run/main_scene` passa a `res://ui/composition/app_root.tscn`; `ui/boot/` intacto, como diagnóstico |
| DEV-006 | Tela de criação ganha "Menu principal" (sinal `main_menu_requested`) e `handle_back()`; nenhuma regra mudou |
| Textos | `ui/screens/app_text.gd`: chaves PT-BR prontas para tabela EN no DEV-009 |

**Decisões técnicas delegadas** (especificação §3), detalhadas em NAVEGACAO.md:

- **careerId:** `career:` mais 32 hex de 16 bytes. Em colisão com a carreira viva, até 4 tentativas.
- **seed:** 31 bits baixos de um inteiro de 32 bits, com rejeição de 0 e de 2³¹−1, o que dá distribuição uniforme e sem viés em [1, 2147483646]. Até 16 tentativas.
- **Falhas:** sempre explícitas (`entropy_unavailable`, `career_id_collision`, `seed_rejection_limit`), sem fallback.
- **Entropia:** só `os_entropy_source.gd` a lê, e só o controlador raiz o usa.
- **Saída:** o controlador intercepta voltar e fechar em tempo de execução (`quit_on_go_back = false`, `auto_accept_quit = false`) para confirmar a perda da carreira em memória, sem mudar o `project.godot`.
- **Nova carreira:** a sessão nova é composta antes de a antiga ser descartada. Qualquer falha mantém a sessão anterior e a rota.
- **Painel:** o Início só abre depois que a criação lê `team_created` (C03 do DEV-006). Se a leitura do painel falhar, ele é limpo e só "Tentar novamente" e "Menu principal" ficam ativos.
- **Salvar no shell:** aparece como "Salvar (indisponível)", com o motivo na descrição acessível. A linha de motivo sob o botão ficava estreita demais no rodapé (vista nas capturas).

**Exceções da arquitetura**, por arquivo exato e nunca por pasta: `AUTHORIZED_COMPOSITION_FILES` em `test_dev003_t10_scope.gd` lista `app_root.gd`, `app_root.tscn`, `career_composition.gd`, `career_identity_generator.gd` e `os_entropy_source.gd`.

- O verificador de dependências não mudou.
- As telas novas ficam na camada `ui` e só dependem de ui, contratos e aplicação.

## 4. TEC-002-P05 — cursor voltando ao início

**Causa, reproduzida no binário 4.7.2.** No Godot 4.7.2, atribuir `LineEdit.max_length`, mesmo com o mesmo valor, leva o cursor à coluna 0 e desfaz a seleção. `UiField.set_error` chamava `_refresh()` a cada tecla, e `_refresh()` reatribuía `max_length`.

| Situação | Texto obtido | Cursor |
| --- | --- | --- |
| Antes da correção, "Brum" um caractere por quadro | `murB` | coluna 0 |
| Depois da correção | `Brum` | coluna 4 |
| Sem `set_error` ligado | `Brum` | coluna 4 |

Os editores (`editable`, `focus_mode`, tema, placeholder) foram testados isoladamente e não movem o cursor.

**Correção** em `ui/components/ui_field.gd`:

- a configuração estática é separada da apresentação do erro;
- cada propriedade do LineEdit só é atribuída quando muda;
- `set_error` não faz nada se a mensagem é a mesma e só atualiza erro e ajuda;
- não há setter de texto, cursor ou seleção na digitação, e o cursor não é forçado para o fim.

**Testes** em `test_dev007_p05_text_entry.gd` (6 testes, 40 asserções), com eventos de tecla reais e **um caractere por quadro**. O harness antigo enviava tudo no mesmo quadro, e o `text_changed` adiado do LineEdit mascarava o defeito; o novo `type_text_per_frame` corrige isso. Cobrem:

- entrada letra a letra;
- erro aparecendo e sumindo no meio da digitação;
- inserção no meio, seleção e substituição, Backspace e Delete;
- acentos e CJK;
- rajada no mesmo quadro, como numa colagem ou no commit do IME;
- limite de 7 caracteres;
- nome real e cores `#RRGGBB` na tela de criação.

**Limitações:**

- a colagem real pela área de transferência não roda no modo headless;
- a composição IME não foi testada no Android;
- a captura DEV-007-03 mostra "Brum Racing" digitado letra a letra;
- a **revalidação em aparelho físico fica pendente**, e não gerei APK para isso, conforme sua orientação.

O TEC-002.1 deve consumir esta mesma correção depois da auditoria, sem implementação paralela. Nenhum texto digitado entra em diagnóstico.

## 5. Testes

| Teste | Arquivo | Testes / asserções | Cobertura |
| --- | --- | --- | --- |
| T01 | runner completo | 343 anteriores | regressão (§6) |
| P05 | `test_dev007_p05_text_entry.gd` | 6 / 40 | §4 |
| T02 | `test_dev007_t02_menu.gd` | 4 / 87 | Ordem e rótulos; estados sem sessão, com rascunho e com equipe criada; bloqueadas sem operação (botão, sinal, método e controlador); motivos acessíveis; foco inicial, cadeia e teclado; créditos reais; voltar preserva sessão, estado e RNG |
| T03 | `test_dev007_t03_new_career.gd` | 4 / 32 | careerId; limites e rejeição da seed; falha e colisão; fonte local; RNG nasce na seed, sem consumo; sucesso, cliques repetidos, cancelamento, falha de composição e de entropia sem perda, confirmação dupla |
| T04, T06 | `test_dev007_t04_t06_flow_shell.gd` | 5 / 76 | Fluxo real até o Início com confirmação única; 3 idas e voltas com rascunho e 3 com equipe criada, com estado, sequência e RNG exatos; nenhuma gravação em `user://`; 8 destinos, 7 bloqueados; Salvar indisponível; contrato do roteador; rotas inválidas; voltar, Escape e modal |
| T05 | `test_dev007_t05_overview.gd` | 4 / 226 | 5 investidores × seleção mínima e máxima; restauração sem opções em cache; cópia defensiva; sem efeitos; fase e parâmetros inválidos; referência ausente; painel com valores reais, sem IDs técnicos e "Ainda indisponível." nos três campos futuros |
| T07 | `test_dev007_t07_failures.gd` | 4 / 29 | Leitura do painel falha na abertura e depois de exibir dados; retry; leitura do estado no menu; criação aceita com releitura falha não entra no Início; modal atrasado; 20 navegações sem telas ou listeners duplicados |
| T08 | `test_dev007_t08_ui.gd` | 3 / 140 | Matriz 1280×720, 1440×720, 1439×720 (limiar), 1600×720, 1920×1080 e 960×540, com os três perfis, para menu vazio, Início, menu com sessão e créditos; insets assimétricos e modal na área segura; nome longo em 960×540 com texto grande |
| T09 | `test_dev007_t09_architecture.gd` | 5 / 671 | Verificador; camadas das telas novas; entropia, E/S e aleatoriedade restritas; só uma consulta nova no núcleo; boot e diagnóstico; presets; negativos do verificador |
| T10 | relatório, CI e capturas | — | este documento |

## 6. Regressão (T01) e ajustes de expectativa

Comparação teste a teste com a `main` `11b3e56`: os 343 testes passam, e só cinco ganharam asserções.

| Teste | Antes | Agora | Motivo |
| --- | --- | --- | --- |
| DEV-003-T10 `test_preview_isolated_from_runtime` | 62 | 73 | Percorre os arquivos novos de runtime; a expectativa de `main_scene` passa a ser `app_root.tscn`, mais uma asserção de que a cena DEV-001 continua existindo |
| DEV-003-T10 `test_ui_dependencies_and_purity` | 106 | 143 | Arquivos novos de UI; exceção de composição por lista de arquivos exatos |
| DEV-004-T10 `test_runtime_does_not_use_tests_or_ui_composition` | 355 | 439 | Arquivos novos; `ui/composition` deve conter exatamente a lista autorizada |
| DEV-006-T07 `test_preview_and_layouts` | 36 | 48 | O rodapé da criação ganhou "Menu principal" |
| DEV-006-T08 `test_no_new_exceptions_and_boot_untouched` | 62 | 71 | Composição pela lista exata; abrir a tela de criação passa a ser permitido só ao controlador raiz |

**Smoke** (`tests/smoke/bootstrap_test.gd`): as 12 verificações do DEV-001 continuam. As 7 de configuração e as 5 de abertura e estado agora exercitam explicitamente `ui/boot/boot.tscn`. A única expectativa ajustada é a da cena principal, que passa a ser `app_root.tscn`. Mais 6 verificações cobrem o boot real:

- carrega;
- é um `Control`;
- abre no menu;
- não cria carreira;
- mostra as 6 opções em ordem;
- Continuar bloqueado e Nova carreira disponível.

O T11 (`test_boot_scene_unchanged`) continua passando sem alteração.

```
[smoke] RESULTADO: SUCESSO
[tests] RESUMO: 64 arquivos, 378 testes, 378 aprovados, 0 falhos, 7319 asserções, 0 erros fora de testes, 0 avisos
[catalogs] TOTAL: 9 catálogos, 92 registros
[pck] controle negativo: falha detectada pelo motivo esperado
== tools/run_tests.sh: SUCESSO
```

## 7. Mutações (T09)

| ID | Mutação | Testes que falharam |
| --- | --- | --- |
| MU1 | Perda de sessão: descarta antes de compor | 1 (T03) |
| MU2 | Rota bloqueada: "Carregar partida" habilitada | 2 (T02) |
| MU3 | Dado falso: caixa = capital recebido | 2 (T05) |
| MU4 | Navegação envia comando (altera sequência) | 1 (T04) |
| MU5 | Seed fixa silenciosa | 1 (T03) |
| MU6 | Falha de consulta mantém dado antigo no painel | 1 (T07) |
| MU7 | P05: `max_length` reaplicado sempre | 1 (P05) |
| MU7b | P05: `set_error` volta a chamar a configuração completa | 3 (P05) |
| MU8 | Modal atrasado descarta fora do menu | 1 (T07) |
| MU9 | Início sem leitura confiável (`team_created` antes de reler) | 3 (DEV-006 T07 ×2, DEV-007 T07) |

Todos os arquivos foram restaurados.

**Duas mutações iniciais não foram detectadas e foram corrigidas antes do PR:**

- na MU6, o teste só cobria a falha na abertura; acrescentei a falha depois de dados exibidos;
- a MU9 original não mudava comportamento e foi trocada pela mutação real acima.

## 8. Evidências

As capturas são reais (Godot 4.7.2, Compatibility/OpenGL, Mesa llvmpipe via `xvfb-run`; `tools/capture_app.sh`, prévia em `tests/fixtures/app_preview/`, fora do APK) e estão em `docs/entregas/evidencias/`:

| Arquivo | Cenário | SHA-256 (16) |
| --- | --- | --- |
| DEV-007-01-menu-vazio-1280x720.png | Menu sem sessão, bloqueios com motivo, aviso de não salvamento | 3eed9ac27a826f64 |
| DEV-007-02-menu-compacto-texto-grande-960x540.png | Menu compacto, texto grande | 2e501fcec0723e29 |
| DEV-007-03-criacao-nome-digitado-1280x720.png | Criação com "Brum Racing" digitado letra a letra (P05) | 5e24c5dabc5b14be |
| DEV-007-04-inicio-largo-1600x720.png | Início largo: 8 destinos (✓ e ✗), identidade | 9ef2af804a3bc06a |
| DEV-007-05-inicio-areas-futuras-1280x720.png | Início rolado: "Ainda indisponível." e áreas futuras em texto | c41ff1b37061489f |
| DEV-007-06-menu-com-sessao-1280x720.png | Retorno ao menu com equipe criada | f9c75183525ec132 |
| DEV-007-07-modal-perda-1280x720.png | Confirmação de descarte | b5e73bc60884f44b |
| DEV-007-08-falha-leitura-inicio-1280x720.png | Falha de leitura do Início: motivo e "Tentar novamente" | 4a48df49eb55292f |
| DEV-007-09-creditos-1600x720.png | Créditos com dados do motor | 231a2755ee8129fb |
| DEV-007-10-inicio-1920x1080-safe-area.png | Início 1920×1080 com insets assimétricos | 1744208ec7c83679 |

## 9. Revisão complementar (REF-001)

**Limitação:** o zip do CCGS 1.3.0 não estava disponível nesta sessão efêmera. Por isso nenhum arquivo do pacote foi lido, nenhum hook foi executado e o SHA-256 não foi conferido, conforme o CLAUDE.md.

Fiz a revisão complementar nos eixos dos recursos autorizados, com evidência verificável:

- **`code-review`:** funções novas com até 40 linhas, conferidas por script. A cobertura de duas mutações foi corrigida (§7).
- **`ux-review`:**
  - indisponibilidade sempre com texto e símbolo (ícone de informação no menu; ✓ e ✗ mais o cartão de áreas no shell);
  - o motivo de "Salvar" foi movido para o rótulo, porque as capturas mostraram que a linha sob o botão ficava estreita demais no rodapé;
  - a coluna do menu foi centralizada;
  - foco explícito.
- **`security-audit`:**
  - entropia isolada num arquivo, sem fallback;
  - nenhuma E/S de save ou rede no runtime (T09);
  - o diagnóstico não guarda texto digitado.
- **Engine:** o comportamento do `LineEdit.max_length` foi verificado no binário 4.7.2 (§4). `quit_on_go_back` e `auto_accept_quit` foram usados como propriedades de `SceneTree`.

O registro de uso está em `docs/REFERENCIAS-EXTERNAS.md`.

## 10. Limitações e testes não executados

- **Aparelho físico e APK:** não houve APK, e não foram testados o voltar do Android, o IME, a colagem ou a área segura física. A revalidação do P05 em aparelho continua pendente. As pendências P01–P06 seguem até o DEV-010; o TEC-002 é independente.
- **Fechamento pelo sistema:** um encerramento forçado não pode ser interceptado. O aviso permanente do menu diz isso.
- **Créditos:** listam os componentes de terceiros embutidos no motor com a licença de cada um. O texto integral de cada licença de terceiros não é exibido; a licença integral mostrada é a do Godot.
- **Tela de criação já criada:** só é alcançável fora do aplicativo, porque Continuar com a equipe criada abre o Início. Ela continua usando os nomes das opções carregadas no fluxo. A R-DEV006-01 fica resolvida pelo painel.
- **Textos:** só em PT-BR, com chaves preparadas.

## 11. Pendências

- **Resolvidas:**
  - R-DEV006-01: nomes do catálogo no painel, também após restauração;
  - R-DEV003-02: foco explícito;
  - R-DEV003-04: contrato de navegação;
  - TEC-002-P05: corrigido em código; falta a revalidação física.
- **Preservadas:**
  - R-DEV006-02 e R-DEV006-03 (DEV-008);
  - R-DEV005-02, R02 e R-DEV004-06 (DEV-008);
  - P01–P06 (DEV-010);
  - R-DEV004-01 a 05;
  - R06 e R07;
  - R-DEV003-01 e R-DEV003-03;
  - limites da política Unicode;
  - definição definitiva do `applicationId` antes do DEV-008, como decisão separada do criador.
- **Nova:**
  - **R-DEV007-01:** revalidar em aparelho Android o voltar do sistema, a confirmação de saída e a entrada de texto do P05, inclusive com IME e colagem. Fica para o DEV-010 ou para o TEC-002.1 com a correção auditada.

## 12. Arquivos

**Novos:**

- `ui/composition/app_root.gd` e `app_root.tscn`, `career_identity_generator.gd` e `os_entropy_source.gd`;
- `ui/navigation/app_router.gd`;
- `ui/screens/app_text.gd`, `main_menu/main_menu_screen.gd`, `credits/credits_screen.gd` e `manager_home/manager_home_screen.gd`;
- `core/domain/career/career_overview.gd`;
- os fixtures `tests/fixtures/app/{app_fixture, scripted_entropy}.gd` e a prévia `tests/fixtures/app_preview/`;
- 8 arquivos `test_dev007_*`;
- `tools/capture_app.sh`;
- `docs/NAVEGACAO.md`, 10 capturas e este relatório.

**Alterados:**

- `project.godot` (só `run/main_scene`);
- `ui/components/ui_field.gd` (P05);
- tela de criação e textos dela (Menu principal e voltar);
- `career_handlers.gd` (consulta nova);
- `tests/smoke/bootstrap_test.gd`, `tests/support/ui_harness.gd` e três testes de escopo (§6);
- `docs/ESTADO-DA-CARREIRA.md` §9, `docs/REFERENCIAS-EXTERNAS.md` e os READMEs de `ui/`, `core/` e `tools/`.

**Não alterados:** GDD, catálogos e dados, presets, workflow, `ui/boot/`, TEC-001, TEC-002 e LABs.

## 13. Correções da auditoria — rodada 1

Parecer: [comentário 7512828336](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/30#issuecomment-7512828336), sobre o SHA `3917849`.

**PR nº 21.** Integrado com autorização do criador (08/12/2026), pelo merge commit `f97992e`. O CI do PR (run 47929265545) estava aprovado, e o PR altera só `docs/entregas/DEV-007.md`. A branch de implementação não foi rebaseada, porque o PR nº 30 continua sem conflitos.

| ID | Problema apontado | Correção |
| --- | --- | --- |
| C01 | `navigate` aceitava o Início com sessão em rascunho ou ilegível, e a criação com equipe criada | `AppRoot._guard()` roda antes do roteador e lê a fase na hora: `team_creation` exige `setup_pending` e `manager_home` exige `team_created`; as recusas são `no_session`, `state_unreadable` e `phase_mismatch`. Na falha, rota, tela, sessão e RNG ficam intactos. Voltar ao menu e aos créditos não é bloqueado. Fase criada confirmada com visão geral falhando abre o painel de erro |
| C02 | Com a leitura da sessão falhando, `live_id` era nulo e a colisão não era verificada | O controlador registra `_session_career_id` ao compor e o atualiza só depois de um sucesso. A colisão é verificada contra esse valor. Sem identidade registrada, a nova carreira é recusada e a sessão fica preservada |
| C03 | Retry do menu, vínculo do diálogo e foco | **Menu:** com estado ilegível, mostra erro e "Tentar ler novamente" (`retry_read`), que reconstrói a disponibilidade na mesma rota sem recriar a sessão. **Diálogo raiz:** cada confirmação guarda `{mount, session}`; `_mount` fecha o diálogo aberto; cancelar limpa o vínculo; confirmação atrasada ou de outra tela é ignorada. **Painel com falha:** "Início" fica desabilitado e fora do foco, e o foco vai para "Tentar novamente" |

**Testes dirigidos** em `test_dev007_c01_c03.gd` (5 testes, 38 asserções):

- **C01:** chamada direta, sinal `team_created` espúrio, leitura falha, rota válida, criação recusada com a equipe criada e painel de erro aceito, sem comandos repetidos;
- **C02:** a primeira tentativa colide com a carreira viva enquanto a leitura falha, e a segunda é usada;
- **C03:** retry do menu, diálogo vinculado (troca de tela, ida e volta, saída atrasada, cancelamento, confirmação válida) e foco na falha do painel.

O teste do roteador no app passou a esperar `no_session` em vez de `route_unavailable`.

**Mutações dirigidas:**

| ID | Mutação | Testes que falharam |
| --- | --- | --- |
| MC1 | Sem guarda de fase | 2 |
| MC2 | Colisão sem identidade própria | 1 |
| MC3 | Confirmação sem vínculo | 1 |
| MC4 | Troca de tela mantém o diálogo | 1 |
| MC5 | Retry do menu ignorado | 2 |
| MC6 | Início ativo na falha | 1 |

Todos os arquivos foram restaurados.

**Regressão oficial (`tools/run_tests.sh`):**

```
[smoke] RESULTADO: SUCESSO
[tests] RESUMO: 65 arquivos, 383 testes, 383 aprovados, 0 falhos, 7357 asserções, 0 erros fora de testes, 0 avisos
[catalogs] TOTAL: 9 catálogos, 92 registros
[pck] controle negativo: falha detectada pelo motivo esperado
== tools/run_tests.sh: SUCESSO
```

Os testes do TEC-002-P05 continuam passando sem alteração. Os 378 testes anteriores continuam passando; só a expectativa citada acima mudou.

**Evidência:** só a captura `DEV-007-08-falha-leitura-inicio-1280x720.png` foi refeita (SHA-256 `f5b6f442a879a82a`), porque a tela mudou: "Início" desabilitado e foco em "Tentar novamente". As outras 9 não foram afetadas e não foram repetidas. Não houve APK.

**REF-001:** o zip continua indisponível nesta sessão; a revisão seguiu os eixos `code-review` e `ux-review`, sem ler arquivos do pacote.

**Pendências:** preservadas como no §11. O TEC-002.1 não foi misturado a esta entrega.

## 14. Correção do resíduo C04 — rodada 2

Parecer: [comentário 7513230348](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/30#issuecomment-7513230348), sobre o SHA `7d923bd`.

### Equipe criada e lida, mas Início recusado pela guarda

**Problema:** se a releitura da guarda falhava depois da primeira leitura bem-sucedida, a recusa era ignorada. O jogador ficava na tela de criação sem indicação.

**Correção:**

- `AppRoot._go_home_from_creation()` trata o `Result` de `navigate`. Se a navegação é recusada, chama `TeamCreation.show_transition_failed()`.
- A tela mostra o motivo ("A equipe foi criada, mas o Início não pôde ser aberto agora…") e "Tentar novamente", com foco nele.
- Nesse estado, "Tentar novamente" só emite `home_requested`. O controlador repete a navegação, com a guarda relendo a fase.
- A confirmação nunca é reenviada, porque a trava `_created_confirmed` do DEV-006 continua armada.

### Continuar falhando com o menu antes legível

**Correção:** `_continue_failed()` relê a disponibilidade na própria rota com `_refresh_menu()`. Se a leitura continua falhando, o menu mostra o erro, bloqueia "Continuar" e oferece "Tentar ler novamente". A sessão é mantida.

### Testes, mutações e regressão

**Teste de apoio:** `FlakySession.state_reads_before_failure` permite N leituras de estado boas e depois falha as seguintes.

**Testes dirigidos** em `test_dev007_c01_c03.gd` (2 testes, 17 asserções):

- **Criação aceita, primeira leitura boa e guarda falhando:** o app permanece na criação com o motivo; o retry com falha persistente mantém a rota; depois de recuperar, abre o Início uma vez, com um único comando de confirmação e uma única requisição, e estado, sequência e RNG exatos.
- **Continuar falhando com o menu legível:** mostra a recuperação no menu; depois do retry, Continuar retoma a criação sem recriar nem alterar a sessão.

**Mutações:**

| ID | Mutação | Testes que falharam |
| --- | --- | --- |
| MD1 | Transição recusada sem aviso | 1 |
| MD2 | Retry reenvia a confirmação | 1 |
| MD3 | Continuar falho sem recuperação no menu | 1 |

Todos os arquivos foram restaurados.

**Regressão oficial:**

```
[smoke] RESULTADO: SUCESSO
[tests] RESUMO: 65 arquivos, 385 testes, 385 aprovados, 0 falhos, 7374 asserções, 0 erros fora de testes, 0 avisos
[catalogs] TOTAL: 9 catálogos, 92 registros
[pck] controle negativo: falha detectada pelo motivo esperado
== tools/run_tests.sh: SUCESSO
```

Os 383 testes anteriores continuam passando sem mudança de expectativa, inclusive C01–C03 e TEC-002-P05.

Nenhuma captura foi refeita: o estado novo só aparece com uma falha simulada de leitura, e as telas já capturadas não mudaram. Não houve APK. Não houve refatoração: as mudanças se limitam a `app_root.gd`, à tela de criação (sinal, método e texto) e à sessão instável de teste.
