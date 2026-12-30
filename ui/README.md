# ui/

Apresentação: componentes Control/Container, tema centralizado, layout responsivo em paisagem. A UI envia comandos a controladores e recebe estados de leitura; não contém regras de jogo. Guia completo: [`docs/SISTEMA-VISUAL.md`](../docs/SISTEMA-VISUAL.md).

| Pasta | Conteúdo |
| --- | --- |
| `boot/` | Cena de diagnóstico do DEV-001 (texto de estado), mantida sem alteração e verificada pelo smoke. Desde o DEV-007 não é a cena principal |
| `theme/` | `ui_tokens.gd` (paleta 027.03, tokens auxiliares, perfis de texto, contraste) e `theme_factory.gd` (Theme único por perfil, em cache e somente leitura) — UI01 |
| `components/` | UI02 `ui_button.gd`, UI03 `ui_card.gd`, UI04 `ui_badge.gd`, UI05 `ui_progress.gd`, UI06 `ui_field.gd`, UI07 `ui_table.gd`, UI08 `ui_confirm_dialog.gd`, UI10 `ui_content_state.gd`, UI11 `ui_simple_chart.gd`; apoio `ui_icon.gd` (ícones geométricos próprios) e `ui_text_fit.gd` |
| `layout/` | UI09 `ui_responsive_shell.gd` e `ui_nav_rail.gd`; `ui_card_grid.gd` (1–3 colunas); `safe_area.gd` (margens seguras px → unidades lógicas) |
| `screens/team_creation/` | DEV-006: tela funcional de criação da equipe (`team_creation_screen.gd`), textos PT-BR com chaves (`team_creation_text.gd`) e prévia 2D abstrata da identidade (`identity_preview.gd`). Recebe a sessão por `setup(session)`; não é boot nem menu |
| `composition/` | Pontos de composição autorizados, por arquivo exato: `app_root.gd`/`.tscn` (DEV-007, cena principal) e as partes dele, com o estado compartilhado em `app_context.gd` (DEV-027A, [docs/NAVEGACAO.md](../docs/NAVEGACAO.md)); `area_panels.gd` (painel de cada área do menu gerencial, uma linha por área), `career_composition.gd` (DEV-005: leitor do DEV-004 e RNG pm48271-v1), `career_identity_generator.gd` (careerId e seed de carreira nova) e `os_entropy_source.gd` (único uso de entropia local do runtime) |
| `navigation/` | DEV-007: `app_router.gd`, contrato de rotas e transições ([docs/NAVEGACAO.md](../docs/NAVEGACAO.md)); DEV-008 acrescenta a rota `slots`; DEV-027A, `area_router.gd` (áreas e abas dentro de `manager_home`) |
| `screens/slots/` | DEV-008: tela dos cinco slots (nova carreira e carregar). `composition/save_coordinator.gd` vincula a sessão ao slot e calcula o estado de salvamento ([docs/SALVAMENTOS.md](../docs/SALVAMENTOS.md)) |
| `screens/main_menu/`, `screens/credits/`, `screens/manager_home/` | DEV-007: menu inicial, créditos e shell gerencial; o conteúdo do Início é `start_panel.gd` (DEV-027A). Textos em `screens/app_text.gd`, motivos de recusa em `screens/reason_text.gd` e nomes do catálogo em `screens/catalog_names.gd` |

Configurações e tradução: DEV-009.
