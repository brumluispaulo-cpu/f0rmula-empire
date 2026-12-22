# UX-UI-04: barra de rolagem com área de toque de 48 — relatório

Revisão 1.0 | 22/12/2026 | Executor: FEM-CCD | Branch `dev/ux-ui-04-rolagem`, a partir da `main` em `fd3ac44`

**Pedido do criador.** A barra de rolagem vertical das telas (por exemplo, Criar equipe) era estreita demais para arrastar com o dedo no celular. O pedido tem três partes:

- área de toque de pelo menos 48 dp;
- visual um pouco mais largo;
- a rolagem por arraste no conteúdo continua funcionando.

A mudança vale para todas as telas que usam a mesma rolagem. A entrega tem teste de regressão e não tem merge nem APK.

## 1. Causa

Todas as telas montam o conteúdo no shell responsivo (`ui/layout/ui_responsive_shell.gd`, `content_scroll`). A barra vertical desse `ScrollContainer` usava o estilo comum do tema, com 12 de largura (`SCROLLBAR_THICKNESS`), e era essa largura que recebia o toque.

## 2. Correção

- **Tokens** (`ui_tokens.gd`):
  - `SCROLLBAR_TOUCH_WIDTH = TOUCH_TARGET_SECONDARY` (48, a mesma meta de ~48 dp dos demais alvos de toque, aferida no DEV-010);
  - `SCROLLBAR_TOUCH_VISUAL = 16`.
- **Tema** (`theme_factory.gd`): nova variação `TouchVScrollBar`, baseada em `VScrollBar`.
  - As margens de conteúdo laterais (24 + 24) dão à barra largura de 48. No Godot, essa largura é também a área que recebe o clique e o toque.
  - A margem de expansão negativa (−16 de cada lado) desenha só a faixa central de 16, com cantos arredondados.
  - O puxador tem comprimento mínimo de 48 (margens verticais), o que também ajuda o toque.
  - As cores são as mesmas da barra comum.
- **Shell:** `content_scroll.get_v_scroll_bar().theme_type_variation = TouchVScrollBar`. A mudança vale para as seis telas que usam o shell: créditos, menu principal, início do gerente, configurações, slots e criação de equipe.
- **Rolagem por arraste no conteúdo:** nenhuma propriedade do `ScrollContainer` mudou.
  - No Godot 4.7.2, o arraste no conteúdo só existe com tela de toque (`scroll_container.cpp`, tag 4.7.2-stable, conferido no fonte).
  - O teste liga a emulação de toque pelo mouse para exercitar esse caminho.
- **Sem alteração:**
  - a barra da navegação, que continua reservando 12, como pede o DEV-003-C04, e mantém a largura dos itens;
  - as barras das tabelas e dos diálogos;
  - `core/`, `simulation/`, `persistence/`, `data/`, regras e save.
- **Efeito no layout:** a coluna de conteúdo fica 36 mais estreita quando a barra aparece. O teste e as capturas confirmam que nada ultrapassa a largura em 960×540 com texto grande.
- **Documentação:** `docs/SISTEMA-VISUAL.md` registra a nova medida.

## 3. Testes

O arquivo novo `tests/integration/test_ux_ui_04_scroll.gd` tem 6 testes, com cliques, arrastos e roda reais pela fila de entrada da viewport:

| Teste | O que prova |
| --- | --- |
| `test_theme_touch_bar_sizes` | Nos três perfis de texto, a variação tem largura de toque de 48, visual de 16 (maior que os 12 de antes) e puxador de pelo menos 48; a barra comum continua com 12 |
| `test_shell_bar_is_touch_sized` | Em 960×540, 1280×720 e 1920×1080, com texto normal e grande: a barra do conteúdo tem 48, fica dentro da área de rolagem e não cobre o conteúdo; a navegação não muda |
| `test_tap_and_drag_on_touch_area` | Um toque a 44 da borda da área de rolagem (fora da faixa visível de 16 e fora da barra antiga de 12) avança a rolagem; arrastar o puxador nesse ponto rola o conteúdo |
| `test_drag_on_content_still_scrolls` | Com tela de toque (emulada), arrastar o conteúdo rola; a roda do mouse também |
| `test_real_team_creation_screen` | Na tela Criar equipe, em 960×540 com texto grande, a barra tem 48 e nada ultrapassa a largura do conteúdo |
| `test_all_screens_share_the_shell_scroll` | As seis telas usam o shell e nenhuma troca a barra do conteúdo; a lista de telas está completa |

**Prova de regressão (executada).** Retirei temporariamente a variação do shell, o que devolve a barra antiga de 12. Três testes falharam: `test_shell_bar_is_touch_sized`, `test_real_team_creation_screen` e `test_tap_and_drag_on_touch_area`. A primeira versão do teste de toque media os pontos a partir da própria barra, então não falhava com a barra antiga. Passei a medir a partir da borda da área de rolagem.

**Suíte:** `tools/run_tests.sh` local (Godot 4.7.2-stable) terminou em SUCESSO nas cinco etapas, com 503/503. Nenhum teste anterior precisou mudar.

**Capturas:** foram geradas com `tools/capture_team_creation.sh`, que ganhou três linhas, e estão em [`evidencias/UX-UI-04/`](evidencias/UX-UI-04/):

| Arquivo | SHA-256 (16) |
| --- | --- |
| `UX-UI-04-01-rolagem-compacto-960x540.png` | `c63406b257c13ad7` |
| `UX-UI-04-02-rolagem-texto-grande-960x540.png` | `be4ffa05625259e2` |
| `UX-UI-04-03-rolagem-1280x720.png` | `ecc4aad6b300d54d` |

## 4. Revisão complementar

O zip do CCGS 1.3.0 não estava disponível nesta sessão, então nenhum arquivo do pacote foi lido. A limitação fica registrada.

A revisão foi feita nestes eixos:

- **`code-review`.** Sem problemas encontrados. Pontos conferidos:
  - os StyleBoxes são criados uma vez por perfil, dentro da fábrica com cache, sem criação por quadro;
  - a mudança é local ao shell;
  - a barra reservada da navegação não foi afetada.
- **`godot-gdscript-specialist` / `engine-reference/godot`.** Pontos conferidos:
  - a largura mínima do `ScrollBar` vem do tamanho mínimo dos StyleBoxes (margens de conteúdo), e a margem de expansão afeta só o desenho;
  - as duas coisas foram verificadas na captura e no teste de clique fora da faixa;
  - o arraste no conteúdo depende de `is_touchscreen_available()`, conforme o fonte do `ScrollContainer` 4.7.2-stable (`raw.githubusercontent.com`).
- **`ux-review`.** Pontos conferidos:
  - área de toque de 48, puxador de pelo menos 48 de comprimento;
  - visual de 16, visível sem competir com o conteúdo;
  - o layout compacto continua sem corte.
  - O efeito real no aparelho depende do teste físico (C10).

**Pendências para o criador** (fora do escopo, não alteradas):

- **PEND-UX-UI-04-01.** As barras das tabelas (`ui_table.gd`), da mensagem dos diálogos (`ui_confirm_dialog.gd`) e da navegação continuam com 12. Falta decidir se recebem a mesma área de toque. Na navegação, isso alarga a coluna em 36 nos dois modos.

## 5. Resultado

- `tools/run_tests.sh`: SUCESSO, 503/503.
- SHA do commit e CI do GitHub: registrados no PR.
- Sem merge e sem APK.
