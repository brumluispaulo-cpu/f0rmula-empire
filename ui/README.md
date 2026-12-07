# ui/

Apresentação: componentes Control/Container, tema centralizado, layout responsivo em paisagem. A UI envia comandos a controladores e recebe estados de leitura; não contém regras de jogo. Guia completo: [`docs/SISTEMA-VISUAL.md`](../docs/SISTEMA-VISUAL.md).

| Pasta | Conteúdo |
| --- | --- |
| `boot/` | Cena de abertura do DEV-001 (texto de estado), mantida sem alteração |
| `theme/` | `ui_tokens.gd` (paleta 027.03, tokens auxiliares, perfis de texto, contraste) e `theme_factory.gd` (Theme único por perfil, em cache e somente leitura) — UI01 |
| `components/` | UI02 `ui_button.gd`, UI03 `ui_card.gd`, UI04 `ui_badge.gd`, UI05 `ui_progress.gd`, UI06 `ui_field.gd`, UI07 `ui_table.gd`, UI08 `ui_confirm_dialog.gd`, UI10 `ui_content_state.gd`, UI11 `ui_simple_chart.gd`; apoio `ui_icon.gd` (ícones geométricos próprios) e `ui_text_fit.gd` |
| `layout/` | UI09 `ui_responsive_shell.gd` e `ui_nav_rail.gd`; `ui_card_grid.gd` (1–3 colunas); `safe_area.gd` (margens seguras px → unidades lógicas) |
| `screens/team_creation/` | DEV-006: tela funcional de criação da equipe (`team_creation_screen.gd`), textos PT-BR com chaves (`team_creation_text.gd`) e prévia 2D abstrata da identidade (`identity_preview.gd`). Recebe a sessão por `setup(session)`; não é boot nem menu |
| `composition/` | DEV-005: `career_composition.gd`, a composição de produção da sessão de carreira (leitor do DEV-004 e RNG pm48271-v1). É `RefCounted`, não é chamada no boot nem por telas e é o único arquivo de runtime que conhece os adaptadores concretos |

Menus, dashboard e navegação real: DEV-007.
