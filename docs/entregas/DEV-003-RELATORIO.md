# DEV-003 — Relatório de implementação

Status: APROVADO TECNICAMENTE (2ª auditoria, commit `1c079ae`) — parecer em [DEV-003-AUDITORIA.md](DEV-003-AUDITORIA.md) | Alvo: v0.1.0 | Data: 06/12/2026 (correções: 07/12/2026)

> As seções 1–13 descrevem a entrega original (commit `61411a8`). As correções pedidas no parecer de auditoria do PR nº 6 estão na §14, que prevalece onde houver diferença (contagens, contratos alterados, evidências). O parecer final está na §15.
Branch: `dev/003-ui-theme` | Base: `main` @ `24cc98f5bb7510424fb9a9e001b7646c446cc930` (merge do PR nº 5, especificação DEV-003)
Executor: Claude | Especificação: [DEV-003.md](DEV-003.md) rev. 1.0 | Guia técnico: [SISTEMA-VISUAL.md](../SISTEMA-VISUAL.md)

Não foram alterados: GDD, paleta 027.03, arquitetura, cena principal (`ui/boot/`), presets Android, requisitos, núcleo/simulação (`core/`, `simulation/`), smoke e CI. Não foram implementados menus definitivos, dashboard, criação de equipe, carreira, catálogos, saves nem gameplay.

## 1. Pré-condições

| Item | Situação |
| --- | --- |
| PR documental nº 5 | CI aprovado em `f0fb14b`. Revisão documental registrada no PR (os contrastes citados na especificação conferem por cálculo independente). Merge commit `24cc98f` com autorização; CI da `main` aprovado |
| DEV-001/002 e REF-001 | Integrados; pendências P01–P06 e R01–R07 preservadas |

## 2. Arquivos

| Grupo | Arquivos |
| --- | --- |
| `ui/theme/` (UI01) | `ui_tokens.gd`, `theme_factory.gd` |
| `ui/components/` | UI02 `ui_button.gd`, UI03 `ui_card.gd`, UI04 `ui_badge.gd`, UI05 `ui_progress.gd`, UI06 `ui_field.gd`, UI07 `ui_table.gd`, UI08 `ui_confirm_dialog.gd`, UI10 `ui_content_state.gd`, UI11 `ui_simple_chart.gd`, apoio `ui_icon.gd`, `ui_text_fit.gd` |
| `ui/layout/` (UI09) | `ui_responsive_shell.gd`, `ui_nav_rail.gd`, `ui_card_grid.gd`, `safe_area.gd` |
| Vitrine (somente teste) | `tests/fixtures/ui_preview/ui_preview.tscn`, `ui_preview.gd`, `ui_preview_data.gd` |
| Testes | `tests/unit/test_dev003_t02_theme.gd`; `tests/integration/test_dev003_t03_buttons.gd`, `_t04_cards_status`, `_t05_form_modal`, `_t06_table_chart`, `_t07_responsive`, `_t08_text_language`, `_t10_scope`; `tests/support/ui_harness.gd` |
| Runner (alteração mínima justificada, §7.2) | `tests/support/suite_runner.gd`, `tests/run_tests.gd`, `tests/unit/test_c04_runner_errors.gd` |
| Ferramenta | `tools/capture_ui_preview.sh` |
| Docs | `docs/SISTEMA-VISUAL.md`, este relatório, `docs/entregas/evidencias/DEV-003-*.png` (8 capturas); README de raiz, `ui/`, `tests/`, `tools/` |

## 3. Tokens e contraste

- **Tokens:** as seis cores normativas exatas estão verificadas no T02. Os oito auxiliares são decisões técnicas listadas na especificação §3. Estados hover/pressed são derivados.
- **Contraste:** a fórmula sRGB/WCAG e a tabela completa de pares estão em [SISTEMA-VISUAL.md §3](../SISTEMA-VISUAL.md). O T02 verifica automaticamente **20 pares de texto (mínimo 4,5:1)** e **13 pares não textuais (mínimo 3:1)**, todos realmente usados.
- **Ajustes feitos pela verificação de contraste** (as cores normativas não mudaram):

| Ajuste | Motivo |
| --- | --- |
| Diálogo sobre `SURFACE` | BORDER/SURFACE_ELEVATED dava 2,64:1 |
| Gráfico com área própria em `BACKGROUND` | ACCENT/SURFACE dava 2,84:1 |
| Cabeçalho da tabela sem borda interna | A borda não é essencial ali |

- TEXT/ACCENT (4,19:1) não é usado: o botão principal usa texto branco (5,17:1).

## 4. Contratos e sinais

| Componente | Propriedades principais | Sinais / métodos |
| --- | --- | --- |
| UiButton | `variant`, `text`, `accessible_name`, `disabled`, `disabled_reason`, `icon`, `primary_target` | `activated` (uma vez por ativação; nunca quando desabilitado) |
| UiCard | `title`, `body`, `value_text`; slots `content`, `header_actions` | — |
| UiBadge | `status` (5), `text` | — |
| UiProgress | `title`, `unit`, `no_data_text`, `invalid_text` | `set_values(valor, limite) -> State`, `fraction()`, `classify()` |
| UiField | `label_text`, `help_text`, `placeholder`, `disabled`, `max_length` | `edited(texto)`, `submitted(texto)`, `set_error()`, `text()` |
| UiTable | colunas `{id, title, align, sortable, min_width}`, linhas `{id: texto}` | `set_data()`, `sort_requested(coluna, crescente)` (somente intenção), `set_sort_indicator()` |
| UiConfirmDialog | — | `open(título, mensagem, confirmar, cancelar, destrutivo)`, `confirmed`, `cancelled`, `cancel()` |
| UiResponsiveShell | slots `header`, `navigation`, `content`, `footer` | `set_insets()`, `mode_changed(compacto)`, `is_compact()`, `usable_size()` |
| UiNavRail | itens `{id, label, short_label, icon}` | `item_selected(id)`; `compact` |
| UiContentState | `kind` (4), `title`, `message`, `action_text` | `action_requested` |
| UiSimpleChart | `title`, `unit`, `legend` | `set_series(valores, rótulos, estilo, título_vazio, título_inválido) -> State`, `describe()` |
| ThemeFactory | — | `get_theme(perfil)` (cache, somente leitura), `apply_profile(root, perfil)`, `profile_of(nó)` |
| SafeArea | — | `from_logical()`, `from_pixels(janela_px, área_px)`, `from_display()`, `fallback()`, `stretch_scale()` |

## 5. Limiares e matrizes

- **Modo largo:** área útil ≥ 1440 de largura **e** ≥ 640 de altura. A área útil é o tamanho lógico menos as margens seguras e as margens externas de 32. Navegação: 232 no largo, 80 no compacto.
- **Matriz T07 (tamanhos lógicos):** 1280x720 (compacto), 1440x720 (compacto: área útil 1408), 1600x720 (largo), 1920x1080 (largo) e 960x540 (estresse, compacto).
- **Limiares testados:** largura 1471/1472/1473 e altura 671/672.
- **Margens assimétricas 48/16/24/16:** testadas em 1600x720, 1280x720 e 1528x720.
- **Matriz T08:** 2 idiomas × 3 perfis × 3 tamanhos = 18 combinações, com a verificação geométrica completa em cada uma.

## 6. Recursos complementares (REF-001)

- **Recursos consultados:** `ux-review` (checklist de biblioteca de padrões e acessibilidade), `godot-gdscript-specialist` (tipagem), `code-review` e `engine-reference/godot`. A documentação oficial prevalece (`assert`, Logger e API de margens seguras conferidos empiricamente no 4.7.2).
- **Achados aplicados (dentro do escopo):**
  - **Diálogo não prendia o foco do teclado:** com Tab, dava para chegar a controles atrás da sobreposição. A mutação confirmou o defeito. Corrigido com foco em ciclo fechado entre Cancelar e Confirmar, mais um teste no T05.
  - **Opacidade como literal:** o valor estava escrito direto no progresso e virou o token `INACTIVE_ALPHA`.
  - **Padrões documentados:** cada componente ganhou "quando usar / quando não usar / estados / acessibilidade" (SISTEMA-VISUAL §6).
- **Recomendações não aplicadas (fora do escopo; para decisão):**

| ID | Recomendação | Quando |
| --- | --- | --- |
| R-DEV003-01 | Tabela sem virtualização: recria todas as células a cada `set_data`. Medir com dezenas ou centenas de linhas | Antes de relatórios grandes |
| R-DEV003-02 | Ordem de foco usa a ordem da árvore; definir vizinhos explícitos nas telas reais | DEV-007 |
| R-DEV003-03 | Slider, dropdown, abas e toast não foram criados | Quando uma entrega precisar |
| R-DEV003-04 | A região de navegação propaga o modo por tipagem dinâmica (propriedade `compact`); formalizar uma interface se surgirem outros tipos de item | — |

## 7. Testes — resultados reais

Ambiente: Linux x86_64, Godot 4.7.2.stable.official.ed1daf0bf. Os testes rodam em headless. As capturas usam renderização real: `gl_compatibility`/`opengl3` (Mesa llvmpipe sob Xvfb). Comando: `GODOT=godot tools/run_tests.sh` a partir de `.godot/` limpo → **exit 0**.

```
[smoke] RESULTADO: SUCESSO                                                    (12/12, DEV-001)
[tests] RESUMO: 20 arquivos, 127 testes, 127 aprovados, 0 falhos, 1705 asserções, 0 erros fora de testes, 0 avisos
```

O total é composto por 83 testes e 632 asserções do DEV-001/002, preservados, mais **44 testes e 1.073 asserções do DEV-003**. O log contém 5 linhas `SCRIPT ERROR` **intencionais**, do autoteste C04, avisadas no log.

### 7.1 Esperado × obtido

| ID | Esperado | Obtido | Status |
| --- | --- | --- | --- |
| T01 | Importação limpa; smoke 12/12; 83 testes e 632 asserções preservados; sem erro inesperado | Importação exit 0; smoke 12/12; 83 anteriores aprovados; 0 erros fora de testes | APROVADO |
| T02 | Seis cores exatas, herança, estados, fonte, 3 perfis, Theme não mutado, contraste dos pares reais | 8 testes, 93 asserções. Tamanhos 27/22/18/14/25 · 30/24/20/16/28 · 36/29/24/19/34; mínimo 14; cache por perfil; perfil local sem vazamento; impressão digital do Theme idêntica após mudanças de estado na árvore; 33 pares aprovados | APROVADO |
| T03 | Variantes e estados, foco visível, uma emissão por ativação, desabilitado sem emissão, mouse e teclado reais | 6 testes, 22 asserções. Clique real de mouse e `ui_accept` com foco: 1 emissão cada; duplo disparo no mesmo frame: 1; desabilitado: 0 emissões (clique, teclado ou sinal), sem foco, motivo visível e acessível; alvos ≥ 64 / ≥ 48 sem sobreposição. Toque físico: ver T09 | APROVADO |
| T04 | Rótulo + texto + símbolo; conteúdo longo; progresso com limites, ausência, divisor zero, NaN/Inf e inválidos | 4 testes, 63 asserções. 5 símbolos distintos; texto longo quebra dentro do card; 16 casos de progresso (válidos, sem dados, limite 0, NaN, Inf, fora da faixa, texto) sem crash e sem zero inventado | APROVADO |
| T05 | Edição e erro visual; desabilitado; mensagem longa; Cancelar/Escape não confirmam; confirmação uma vez; foco seguro e restaurado | 7 testes, 25 asserções. Digitação real; erro com ícone e borda; foco inicial em Cancelar; Escape → `cancelled`; Enter no foco inicial → cancela; clique fora → nada; confirmação explícita 1x; foco restaurado; **foco preso no diálogo**; mensagem extensa em 960x540 no perfil grande cabe e rola | APROVADO |
| T06 | 0/1/muitas linhas, células extensas, rolagem contida, ordenação sem mutar; gráfico vazio, 1 ponto, constante, negativo, inválido | 5 testes, 42 asserções. Rolagem horizontal e vertical contidas, com barras visíveis (≥ 8); ordenação só como intenção (dados intactos, indicador ↑/↓); faixa do gráfico sempre com hi > lo; NaN/Inf/texto → estado de erro sem desenho; alternativa textual | APROVADO |
| T07 | Árvore real, matriz §4, limiar ±1, margens assimétricas, sem sobreposição ou corte, rolagem, troca sem duplicar | 6 testes, 279 asserções. Em cada caso: regiões dentro da tela e sem sobreposição; sem estouro horizontal da página; navegação 80/232; ações do rodapé acessíveis; todos os botões do conteúdo ≥ 48, sem corte e sem sobreposição. Troca 1280↔1600: `mode_changed` 1x por troca, mesmo número de nós, 0 recálculos em 10 frames ociosos. Conversão de margens seguras px → lógico e fallback | APROVADO |
| T08 | 3 perfis × pt-BR/en, acentos, strings longas (+30–50%), sem corte de ações, perfil sem reconstruir estado | 4 testes, 416 asserções. Matriz de 18 combinações; inglês demonstrativo +15% no total e ≥ 5 chaves com ≥ +30%; glifos pt-BR presentes; rótulo curto visível no compacto e nome acessível completo; campo e botão mantêm texto, erro, estado e identidade ao trocar de perfil | APROVADO |
| T09 | Capturas reais (§6), revisão UX, interação desktop, Android se disponível | 8 capturas reais Compatibility/OpenGL (§8) e revisão UX (§6); interação desktop automatizada (T03/T05). **A inspeção visual encontrou 8 defeitos que o headless não acusava**, todos corrigidos (§7.3). Android físico: **não executado por mim**; APK interno gerado (§9) | APROVADO no desktop (renderização por software); Android PENDENTE |
| T10 | Verificador DEV-002, UI sem domínio, vitrine fora do runtime, cena e presets preservados, sem segredos, rede, addons ou ativos de terceiros | 4 testes, 133 asserções. Verificador sem violações; `ui/` depende só de `ui/`; sem `_process`; sem referência a domínio; `ui/` só com scripts próprios; nenhuma referência de runtime à vitrine; presets excluem `tests/*`; preset API 29 intacto; cena de abertura intacta; evidências presentes com a resolução registrada | APROVADO |
| T11 | Testes anteriores e novos no SHA final; exit 0; regressão induzida falha e é restaurada | Local exit 0 (127/127). Regressões induzidas: §7.4. CI no SHA final: ver PR | APROVADO (local); CI no PR |

### 7.2 Alteração no runner

Os testes de layout precisam esperar frames reais, porque os Containers do Godot se reorganizam de forma adiada. Por isso, `suite_runner.gd` passou a **aguardar (`await`) cada teste**, e `run_script` virou corrotina, aguardada por `run_tests.gd` e pelo autoteste C04.

- Testes síncronos não mudam.
- Nenhum teste fica assíncrono em segundo plano: cada um termina antes do próximo começar.
- Cobertura não reduzida: a mutação "runner ignora erros" continua detectada pelo C04 (`exit 1`).
- Limitação: um teste que nunca retome travaria a execução até o timeout de 15 min do CI.

### 7.3 Defeitos encontrados pela inspeção das capturas reais (todos corrigidos e cobertos por teste)

| # | Defeito |
| --- | --- |
| 1 | Badge com rótulo de quebra automática colapsava para uma letra por linha |
| 2 | Botões mediam o texto antes de o Theme efetivo estar disponível (fonte 16 em vez de 20) e quebravam palavras; corrigido com medição adiada e agrupada |
| 3 | Navegação compacta mostrava o rótulo completo, porque o modo não era propagado ao conteúdo adicionado depois |
| 4 | A mensagem do diálogo ficava com altura zero |
| 5 | Células da tabela sem espaçamento interno |
| 6 | Ícone de ordenação com tamanho 0x0 |
| 7 | Barras de rolagem com espessura zero (rolagem sem indicação visual) |
| 8 | Pares de contraste abaixo de 3:1 em contexto (§3) |

### 7.4 Regressões induzidas (T11): cada uma aplicada isoladamente e restaurada

| Mutação | Detectada por |
| --- | --- |
| Botão desabilitado parece habilitado | T03 |
| Guarda de emissão do desabilitado removida | T03 |
| Texto auxiliar escurecido (contraste) | T02 contraste |
| Navegação não recebe o modo | T08 |
| Navegação larga no modo compacto | T07 (3 testes) + T08 |
| Foco inicial em Confirmar | T05 (2 testes) |
| Foco não preso no diálogo | T05 |
| Progresso aceita limite zero | T04 |
| Tabela ordena/muta os dados | T06 |
| Badge altera StyleBox compartilhado | T02 imutabilidade |
| Barra de rolagem sem espessura | T06 |
| Runner ignora erros (C04, com runner assíncrono) | autoteste C04 |

Duas mutações **não foram detectadas na primeira rodada**: "botão desabilitado parece habilitado" e "badge altera StyleBox". Os testes foram reforçados (estado visual do botão; mudanças de estado com o componente já na árvore) e passaram a detectá-las.

## 8. Evidências visuais (renderização real, `docs/entregas/evidencias/`)

Ambiente: Godot 4.7.2, `gl_compatibility` / `opengl3`, Mesa llvmpipe (LLVM 20.1.2, renderização por software, Xvfb). Cada imagem traz no próprio cabeçalho o viewport lógico, a janela, o perfil, o modo, o idioma, as margens seguras e o renderizador. Para gerar: `GODOT=godot tools/capture_ui_preview.sh docs/entregas/evidencias`.

| Arquivo | Cenário | SHA-256 (16 primeiros caracteres) |
| --- | --- | --- |
| DEV-003-01-largo-normal-1600x720.png | Largo, normal, pt-BR | `d97bcca17ae5045b…` |
| DEV-003-02-compacto-normal-1280x720.png | Compacto, normal | `73c606f0f25814ac…` |
| DEV-003-03-compacto-texto-grande-1280x720.png | Compacto, texto grande | `b61e36bbd3496798…` |
| DEV-003-04-modal-foco-estados-1280x720.png | Modal aberto, foco em Cancelar, estados simulados | `aa78e8a09c2d5f37…` |
| DEV-003-05-tabela-grafico-estresse-960x540.png | Estresse 960x540: tabela com rolagem contida e barras | `ce6ab3c027668dc2…` |
| DEV-003-05b-grafico-estresse-960x540.png | Estresse 960x540: gráficos de linha e de barras com negativos | `77a4e6d09b4a376d…` |
| DEV-003-06-ingles-longo-safe-area-1600x720.png | Inglês longo + margens seguras 48/16/24/16 | `51ece2cc05166195…` |
| DEV-003-07-largo-texto-pequeno-1920x1080.png | Lógico 1920x1080, texto pequeno | `6356b9f35e64dc88…` |

As capturas desktop por software provam o layout e a renderização Compatibility. Não provam legibilidade física, densidade nem toque.

## 9. Android

- **APK interno da vitrine**, sem versionamento:
  - Gerado numa cópia temporária do projeto, fora do repositório, com a cena principal trocada pela vitrine e os presets ajustados só na cópia. O repositório foi verificado como intacto (`git status`).
  - Pacote `dev.formula1000.uipreview` (não substitui o app do DEV-001), minSdk 24 (template; **não oficial**), nenhuma permissão.
  - SHA-256 `8445725fba75a5fc27b686251495b81fce215363fc59cda025ac37efbb7891e2`, 28 MB. Entregue ao criador para teste físico opcional.
  - No Android, a vitrine usa `DisplayServer.get_display_safe_area()`, e o modo de área segura aparece no cabeçalho de ambiente.
- **Teste físico:** **não executado** até este relatório. Se o criador instalar o APK, registrar o aparelho e o resultado: legibilidade nos 3 perfis, toque (~48 dp), margens seguras, rolagem por arraste e diálogo.
- **Pendências para o DEV-010:** validação física de toque, legibilidade, densidade e margens seguras na faixa Android 10 / API 29 (P05/P06), no APK oficial com Gradle (P01).

## 10. Decisões técnicas delegadas

1. Tokens auxiliares e estados derivados (§3), com contraste verificado em cada uso.
2. Theme único por perfil, em cache e somente leitura; variações por `theme_type_variation`; perfil aplicado por root.
3. **Ícones geométricos desenhados**, porque a fonte padrão não tem ✓ ✕ ▲ (verificado no 4.7.2).
4. **Medição de largura de texto** (botão e badge) com teto: 400 e 520.
5. **Limiar do modo largo** sobre a área útil (após margens seguras e externas).
6. **Fallback de margem segura:** 24 por lado.
7. **Guarda de duplo disparo** por frame no botão.
8. **Diálogo com foco preso** e mensagem rolável acima de 40% da altura.
9. **Vitrine em `tests/fixtures/ui_preview/`**, com opção `--base` (viewport lógico) só na execução da vitrine.
10. **Runner aguardando cada teste** (§7.2).

## 11. Riscos e limitações

- A renderização das evidências é por software (llvmpipe). Cores e anti-aliasing podem diferir levemente em GPU real.
- O toque físico, a densidade e a legibilidade em aparelho não foram medidos (§9).
- A tabela não é virtualizada (R-DEV003-01).
- Desempenho (RAM/FPS) não foi medido nesta entrega; as metas 029F ficam no DEV-010. A inspeção confirmou que não há trabalho por frame (T10).
- A garantia de "teste assíncrono não fica pendurado" depende do timeout do CI.

## 12. Pendências preservadas

- DEV-001: P01–P06, com P06 (validação Android 10/API 29) no DEV-010.
- DEV-002: R01–R07, com os prazos da auditoria.
- Novas recomendações: R-DEV003-01 a 04 (§6).
- **Recomendação mantida:** definir o applicationId antes do DEV-008.

## 13. Confirmações

- Nenhum menu definitivo, dashboard, carreira, catálogo, save ou gameplay foi implementado.
- Cena principal, presets, GDD, paleta e arquitetura não foram alterados.
- O DEV-004 não foi iniciado.
- Não haverá merge antes da auditoria técnica do ChatGPT e da autorização operacional do criador.

## 14. Correções da auditoria técnica (DEV-003-C01 a C04)

Origem: parecer registrado no PR nº 6 (comentário 7477166066). Recomendações R-DEV003-01 a R-DEV003-04 **não** implementadas, conforme o parecer. Ausência de teste em Android físico: aceita provisoriamente até o DEV-010.

### 14.1 Método

1. Testes de reprodução escritos primeiro em `tests/integration/test_dev003_c01_c04.gd`, executados sobre o código de `61411a8`: **9 testes falharam**, reproduzindo os quatro defeitos.
2. Correções aplicadas; suíte completa reexecutada.
3. Mutação: cada correção revertida isoladamente (arquivos de `61411a8`) e a suíte reexecutada; o teste da correção deve falhar (§14.4).

### 14.2 Esperado × obtido

| ID | Esperado (parecer) | Obtido antes | Correção | Status |
|---|---|---|---|---|
| C01 | Gráfico e progresso sem perda de precisão; amplitude zero e estouro tratados; coordenadas finitas; comparação exata de inteiros; valores originais preservados; não representáveis rejeitados | `value_range` devolvia `Vector2` (float32): 16777217 virava 16777216; `[DBL_MAX, -DBL_MAX]` gerava amplitude infinita e coordenadas NaN; progresso comparava int via float | `ui_simple_chart.gd`: faixa e normalização em `PackedFloat64Array`; amplitude não finita ou ≤ 0 → estado INVÁLIDO ou faixa unitária; nova `static func normalized()` com coordenadas limitadas a [0,1]; o canvas desenha só valores normalizados e mantém os originais. `ui_progress.gd`: int × int comparado exatamente; int acima de 2^53 misturado com float → INVÁLIDO; floats checados com `is_finite` | CORRIGIDO |
| C02 | Indicador de ordenação com espaço reservado; títulos longos; alinhamento à esquerda e à direita; 3 perfis; as duas direções | Ícone sobreposto ao texto em cabeçalhos longos e ausente da área visível em colunas alinhadas à direita | Token `TABLE_SORT_ICON = 16`; `TableHeaderButton` reserva `pad + 16 + SPACE_XS` na margem direita; nova variação `TableHeaderButtonEnd` reserva à esquerda; o ícone é ancorado dentro dessa margem | CORRIGIDO |
| C03 | Diálogo dentro da área segura com margens assimétricas, textos longos, 960x540, perfil grande e redimensionamento com o diálogo aberto; foco preservado | Painel centralizado no viewport inteiro, ignorando as margens; texto longo empurrava as ações para fora da tela | `ui_confirm_dialog.gd` reestruturado: fundo → margem segura (insets + SPACE_L) → painel com largura ≤ 640 e ≤ área útil → mensagem com rolagem própria (≤ 40% da altura) + ações; `set_insets()`/`usable_rect()`; reajuste adiado e coalescido a cada redimensionamento. Armadilha de foco, foco inicial em Cancelar, Esc cancelando, confirmação única e restauração de foco mantidos | CORRIGIDO |
| C04 | Navegação sem reconstrução quando o modo não muda; identidade dos nós, seleção e foco preservados | Cada `resize` recriava os filhos de todos os itens | `ui_nav_rail.gd`: estrutura fixa por item criada uma vez; `set_compact` e o setter `compact` retornam cedo sem mudança de modo; a troca de modo só alterna orientação, separação, legenda, alinhamento e variação | CORRIGIDO |

### 14.3 Defeito adicional encontrado na evidência atualizada (escopo do C04 — shell)

A nova captura 08 (960x540, perfil grande, inglês, margens 48/16/24/16) mostrou "Demo A" quebrado no meio da palavra ("Dem / o A"). Causa: a navegação compacta transbordava na vertical e a barra de rolagem de 12 px reduzia a área dos itens de 80 para 68 px. Correção em `ui_responsive_shell.gd`: `nav_scroll.vertical_scroll_mode = SCROLL_MODE_RESERVE` e largura da região = token (232/80) + `SCROLLBAR_THICKNESS`, exposta em `nav_width_for(mode)`. A área dos itens fica sempre com 232/80 px. Teste novo: `test_c04_compact_nav_words_fit_when_nav_scrolls` (960x540 e 960x400 com rolagem forçada, pt e en: área estável e nenhuma palavra da legenda mais larga que o rótulo).

### 14.4 Mutação (cada correção revertida isoladamente)

| Revertido | Testes que falharam |
|---|---|
| C01 (`ui_progress.gd`, `ui_simple_chart.gd`) | 6: os 5 testes C01 de precisão, faixa, coordenadas e progresso, mais T06 (contrato antigo) |
| C02 (`ui_table.gd`, `theme_factory.gd`, `ui_tokens.gd`) | `test_c02_sort_icon_has_reserved_space` |
| C03 (`ui_confirm_dialog.gd`) | 8, entre eles os dois testes C03 |
| C04 (`ui_nav_rail.gd`) | `test_c04_nav_not_rebuilt_without_mode_change` |
| Reserva da barra (`ui_responsive_shell.gd`) | `test_c04_compact_nav_words_fit_when_nav_scrolls` |

Todos os arquivos foram restaurados e a suíte completa voltou a passar.

### 14.5 Contratos de teste alterados (justificativa)

- `test_dev003_t06_table_chart.gd`: 3 asserções passaram a comparar `PackedFloat64Array` em vez de `Vector2`. Isso é exigido pelo C01: `Vector2` é float32 e era a causa da perda de precisão. Os valores esperados não mudaram.
- `test_dev003_t07_responsive.gd`: a largura esperada da navegação passou a usar `Shell.nav_width_for(mode)` (token + barra reservada), pela correção da §14.3. A área dos itens continua sendo exatamente o token, e o teste novo verifica isso.
- `test_dev003_t10_scope.gd`: a captura 08 foi incluída na lista de evidências obrigatórias.

Nenhum dos 127 testes anteriores foi removido ou enfraquecido.

### 14.6 Resultados

```
[smoke] RESULTADO: SUCESSO (12/12)
[tests] RESUMO: 21 arquivos, 138 testes, 138 aprovados, 0 falhos, 1901 asserções, 0 erros fora de testes, 0 avisos
```

Os 138 testes são os 127 originais mais 11 novos em `test_dev003_c01_c04.gd`. O CI no SHA final está registrado no PR.

### 14.7 Evidências regeneradas (SHA-256, 16 primeiros caracteres)

| Arquivo | Hash | Observação |
|---|---|---|
| DEV-003-01-largo-normal-1600x720.png | 1791cbacad75f7b2 | navegação + reserva da barra |
| DEV-003-02-compacto-normal-1280x720.png | 2b0b0e37f3a02569 | idem |
| DEV-003-03-compacto-texto-grande-1280x720.png | 647d4537ce1843b5 | legendas "Demo A–D" quebram só entre palavras |
| DEV-003-04-modal-foco-estados-1280x720.png | 21be883818f7b81f | diálogo na nova estrutura |
| DEV-003-05-tabela-grafico-estresse-960x540.png | f6174a461d1309a2 | seta de ordenação visível ao lado de "Código" |
| DEV-003-05b-grafico-estresse-960x540.png | 2b3d4a09b214aa93 | gráfico normalizado em double |
| DEV-003-06-ingles-longo-safe-area-1600x720.png | a79e3fa07ecf9223 | — |
| DEV-003-07-largo-texto-pequeno-1920x1080.png | 7e44cd1e64a31082 | — |
| DEV-003-08-modal-estresse-safe-area-960x540.png | b4197af623172d6e | **nova**: diálogo com texto longo dentro da área segura assimétrica, perfil grande, 960x540 |

### 14.8 Recursos complementares (REF-001) nas correções

Foram usadas como referência de revisão `code-review` e `godot-gdscript-specialist`, além de `engine-reference/godot` (modos de `ScrollContainer`). A existência de `SCROLL_MODE_RESERVE` foi confirmada por sondagem no binário 4.7.2. Nada foi instalado e nenhum hook ou script foi executado.

### 14.9 Confirmações

Sem merge. DEV-004 não iniciado. O GDD, a paleta, a arquitetura, a cena principal e os requisitos Android não foram alterados. As pendências P01–P06, R01–R07 e R-DEV003-01 a 04 estão preservadas. Aguardando nova auditoria.

## 15. Parecer final e providências (07/12/2026)

- **2ª auditoria técnica do ChatGPT:** **APROVADO TECNICAMENTE** no commit `1c079aef3599d57e81ad521cd1804e36075ff32c` ([comentário 7477570412](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/6#issuecomment-7477570412)). C01–C04 aceitas. Registro completo: [DEV-003-AUDITORIA.md](DEV-003-AUDITORIA.md).
- **CI do SHA auditado:** runs 47788894097 (PR) e 47788885389 (push) verdes. Smoke 12/12, 138/138 testes, 1.901 asserções, 0 erros fora de testes, 0 avisos.
- **Observação do auditor sobre o C01:** a representação gráfica e o arredondamento textual de floats extremos continuam aproximados. A formatação se refina conforme a necessidade dos relatórios reais, sem bloquear a fundação.
- **Android:** o APK interno da vitrine (§9) foi gerado sobre `61411a8` e não representa automaticamente o código corrigido. A validação física e o APK oficial (Gradle, minSdk 29) seguem obrigatórios até o DEV-010.
- **Pendências preservadas:** P01–P06, R01–R07 e R-DEV003-01 a 04 (§12), sem implementação nesta entrega.
- **Commit documental posterior ao auditado:** altera somente `docs/` (este relatório, `DEV-003-AUDITORIA.md` e o registro de uso em `REFERENCIAS-EXTERNAS.md`). Código, testes, cenas e configuração estão idênticos aos de `1c079ae`.
- **Revisão complementar (REF-001) do commit documental:** não se aplica revisão de código, porque não há GDScript alterado. Recursos usados no DEV-003: §6 e §14.8.
- **Integração:** por *merge commit*, após CI aprovado no commit documental e autorização operacional do criador (07/12/2026). O SHA do merge e o CI na `main` ficam registrados no PR nº 6.
- O DEV-004 não foi iniciado e aguarda a especificação técnica do ChatGPT.
