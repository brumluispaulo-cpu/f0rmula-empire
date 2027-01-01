# Sistema visual — Motorsport Empire

Revisão 1.1 | 27/12/2026 (1.1: selo da categoria, região fixa e menu bloqueado que responde, DEV-030A) | Origem: DEV-003 | Normas: 027.01–09, 027.20/26–28, 028.17–22, 028.25, 032A.17/18. Código: `ui/theme/`, `ui/components/`, `ui/layout/`.
Este documento descreve a implementação técnica. Não cria regra de jogo nem cor normativa nova.

## 1. Tokens

Todos os valores ficam em `ui/theme/ui_tokens.gd`. O Theme é gerado uma única vez por perfil em `ui/theme/theme_factory.gd`. Componentes não usam cor, fonte ou espaçamento literal.

### Paleta normativa (027.03)

| Token | Cor | Uso |
| --- | --- | --- |
| `BACKGROUND` | #111827 | Fundo de tela, campos, badges, área de gráfico |
| `SURFACE` | #1F2937 | Cards, diálogo, tabela |
| `ACCENT` | #2563EB | Ação principal, progresso, série de gráfico, seleção |
| `TEXT` | #E2E8F0 | Texto principal |
| `POSITIVE` | #16A34A | Marcador/borda de estado positivo |
| `CRITICAL` | #DC2626 | Ação crítica, marcador/borda de estado crítico |

### Auxiliares (decisão técnica de apresentação, DEV-003 §3)

| Token | Cor | Uso |
| --- | --- | --- |
| `SURFACE_ELEVATED` | #273449 | Botão secundário, cabeçalho de tabela |
| `BORDER` | #64748B | Limites de controles |
| `MUTED_TEXT` | #94A3B8 | Texto auxiliar e desabilitado |
| `ON_ACCENT` | #FFFFFF | Texto sobre `ACCENT`/`CRITICAL` |
| `POSITIVE_TEXT` | #86EFAC | Texto positivo |
| `CRITICAL_TEXT` | #FCA5A5 | Texto de erro/crítico |
| `WARNING` | #FBBF24 | Atenção |
| `FOCUS` | #93C5FD | Anel de foco |

**Selo da categoria (V-08, DEV-030A),** `CATEGORY_COLORS`, só no cabeçalho gerencial e sempre com o nome escrito: Bronze #B68A5F, Silver #B8C5D8, Gold #D6B75B.

Estados derivados: hover/pressed de `ACCENT` (#1D4ED8/#1E40AF), de `CRITICAL` (#B91C1C/#991B1B) e `SURFACE_HOVER` (#334155).

### Outros tokens

- **Espaçamento** (unidades lógicas): 4/8/12/16/24/32. **Raio** 8. **Borda** 1. **Foco** 2. **Barra de rolagem** 12 (navegação, tabelas e diálogos); a barra vertical do conteúdo das telas tem área de toque de pelo menos 48 dp reais (convertida pela densidade lógica e pela escala efetiva, com piso de 48 unidades) e visual de 16, centrado e independente da área (UX-UI-04).
- **Alvos de toque**: principal 64x64; secundário 48x48 unidades lógicas. A meta física é ~48 dp, a aferir no DEV-010.

## 2. Tipografia e perfis (028.22)

A fonte é única: a fonte padrão embutida do Godot, sem arquivo externo. Ela tem os glifos de pt-BR usados (verificado no T08). Não tem ✓ ✕ ▲, por isso os ícones são desenhados.

| Papel | Pequeno (0,9) | Normal (1,0) | Grande (1,2) |
| --- | --- | --- | --- |
| Título | 27 | 30 | 36 |
| Seção | 22 | 24 | 29 |
| Corpo | 18 | 20 | 24 |
| Auxiliar | 14 | 16 | 19 |
| Valor em destaque | 25 | 28 | 34 |

- O tamanho mínimo técnico é 14. O padding dos painéis e botões acompanha o perfil.
- **Troca de perfil:** `ThemeFactory.apply_profile(root, perfil)` troca só o Theme daquele root. Os filhos herdam; as outras telas e o estado dos componentes não mudam.
- O perfil normal é o padrão. A persistência fica para o DEV-009.

## 3. Contraste

**Fórmula WCAG:** L = 0,2126·R + 0,7152·G + 0,0722·B, com canais sRGB linearizados (c ≤ 0,03928 → c/12,92; senão ((c+0,055)/1,055)^2,4). Razão = (L1+0,05)/(L2+0,05).

**Mínimos:** 4,5:1 para texto e 3:1 para limites, indicadores e foco. Todos os pares usados são verificados automaticamente no T02 (`tests/unit/test_dev003_t02_theme.gd`).

### Texto

| Par | Razão | Uso |
| --- | --- | --- |
| TEXT / BACKGROUND | 14,39 | Texto na tela |
| TEXT / SURFACE | 11,91 | Cards, diálogo |
| TEXT / SURFACE_ELEVATED | 10,18 | Botão secundário |
| TEXT / SURFACE_HOVER | 8,40 | Secundário em hover |
| MUTED_TEXT / BACKGROUND | 6,92 | Auxiliar |
| MUTED_TEXT / SURFACE | 5,72 | Auxiliar em card; desabilitado |
| MUTED_TEXT / SURFACE_ELEVATED | 4,89 | Auxiliar em superfície elevada |
| ON_ACCENT / ACCENT, hover, pressed | 5,17 / 6,70 / 8,72 | Botão principal |
| ON_ACCENT / CRITICAL, hover, pressed | 4,83 / 6,47 / 8,31 | Botão crítico |
| POSITIVE_TEXT / BACKGROUND, SURFACE | 12,63 / 10,45 | Positivo |
| CRITICAL_TEXT / BACKGROUND, SURFACE | 9,35 / 7,73 | Erro |
| WARNING / BACKGROUND, SURFACE | 10,63 / 8,79 | Atenção |
| Bronze, Silver, Gold / BACKGROUND | 5,74 / 10,15 / 9,11 | Selo da categoria |

Não usado: TEXT / ACCENT = 4,19 (abaixo de 4,5). No botão principal, o texto é branco.

### Não texto

| Par | Razão | Uso |
| --- | --- | --- |
| FOCUS / BACKGROUND, SURFACE, SURFACE_ELEVATED | 9,84 / 8,14 / 6,96 | Anel de foco |
| BORDER / BACKGROUND, SURFACE | 3,73 / 3,08 | Limites de controles |
| POSITIVE / BACKGROUND | 5,38 | Borda de badge |
| CRITICAL / BACKGROUND, SURFACE | 3,67 / 3,04 | Badge; botão crítico |
| WARNING / BACKGROUND | 10,63 | Badge |
| ACCENT / BACKGROUND | 3,43 | Progresso, série de gráfico, seleção de navegação |
| CRITICAL_TEXT / BACKGROUND, SURFACE | 9,35 / 7,73 | Borda de campo com erro |

### Pares evitados por construção

- **ACCENT / SURFACE (2,84):** o gráfico desenha a própria área de plotagem em `BACKGROUND`.
- **BORDER / SURFACE_ELEVATED (2,64):** o diálogo usa `SURFACE`, e o cabeçalho de tabela não tem borda interna.

Esses cálculos não constituem certificação de acessibilidade.

## 4. Regras

1. **Nunca só cor (027.26).** Estado = cor + símbolo desenhado + texto. Erro de campo = ícone + texto + borda.
2. **Theme compartilhado é somente leitura.** Variação visual por `theme_type_variation`; nenhum componente altera StyleBox do Theme (verificado no T02).
3. **Sem trabalho por frame.** Redesenho e medições só quando dados, tamanho ou tema mudam, sem `_process` em `ui/` (verificado no T10). Não há animações contínuas, blur, shaders, partículas ou música (027.20/28).
4. **Texto não se corta.**
   - Rótulos usam quebra automática.
   - Botões e badges medem a largura natural do texto, com teto de 400 e 520, depois do tema efetivo (medição adiada e agrupada). Acima do teto, o texto quebra.
5. **Sem hover obrigatório.** O motivo de ação indisponível fica visível sob o botão. Na navegação compacta, o rótulo curto aparece sob o ícone; o rótulo completo é o nome acessível.
6. **Textos vêm do chamador.** Os componentes não contêm frases de negócio. Traduções oficiais: DEV-009.

## 5. Layout responsivo (027.08/09)

- **Área útil:** tamanho lógico menos as margens seguras e as margens externas (16 por lado).
- **Modo largo:** área útil ≥ 1440 de largura e ≥ 640 de altura, com área de itens de navegação de 232. **Modo compacto:** abaixo disso, com área de itens de 80 (ícone + rótulo curto). Nos dois modos há mais 12 reservados para a barra de rolagem da navegação, para que a largura dos itens não mude quando ela aparece (DEV-003-C04). Exemplo: o viewport 1440x720 é compacto (área útil 1408).
- **Regiões:** cabeçalho e rodapé (ações) fixos; conteúdo com rolagem vertical. Acima dele, a região `fixed` não rola (abas e faixa de aviso do menu gerencial); vazia, fica oculta e não ocupa lugar (DEV-030A). A tabela rola horizontal e verticalmente dentro de si.
- **Cards:** 1 a 3 colunas (`ui_card_grid.gd`, mínimo de 320 por coluna).
- **Margens seguras (`ui/layout/safe_area.gd`):**
  - Conversão: px → unidades lógicas, dividindo pela escala uniforme `min(janela/1280, janela/720)` (stretch `canvas_items` + `expand`).
  - No Android: `DisplayServer.get_display_safe_area()`. Área vazia ou fora da janela → fallback de 24 por lado.
  - No desktop/headless: zero, ou margens explícitas nos testes.
- **Escala:** com `expand`, uma janela de 1920x1080 px resulta em viewport lógico de 1280x720. Os testes medem tamanhos lógicos diretamente (SubViewport).

## 6. Padrões de componente

| Componente | Quando usar | Quando não usar | Estados | Acessibilidade |
| --- | --- | --- | --- | --- |
| UI02 `UiButton` (`ui/components/ui_button.gd`) | Ação; principal = a ação recomendada da tela; crítico = destrutiva | Navegação entre áreas (usar a região de navegação) | Normal, hover, pressionado, foco, desabilitado com motivo | Foco por teclado; Enter/Espaço; uma emissão por ativação; nome e descrição acessíveis |
| UI03 `UiCard` | Agrupar título, valor e conteúdo | Lista longa (usar tabela) | Valor/título/corpo ocultos quando vazios | Texto com quebra |
| UI04 `UiBadge` | Estado curto de um item | Mensagem longa (usar UI10) | Neutro, positivo, atenção, crítico, indisponível | Símbolo + texto |
| UI05 `UiProgress` | Valor dentro de um limite | Série temporal (usar UI11) | Válido, sem dados, inválido | Texto "valor / limite (pct)"; sem zero inventado |
| UI06 `UiField` | Entrada de texto curto | Escolha entre opções fixas | Normal, foco, erro, desabilitado | Rótulo persistente; erro com ícone e texto |
| UI07 `UiTable` | Itens × atributos | Poucos valores (usar card) | Com linhas, vazia, ordenada ↑/↓ | Cabeçalho ordenável focável; números à direita |
| UI08 `UiConfirmDialog` | Vendas, demissões, cancelamentos, exclusões (028.25) | Informação sem decisão (usar UI10) | Aberto/fechado | Foco inicial em Cancelar; foco preso no diálogo; Escape cancela; toque fora não confirma; foco restaurado |
| UI09 `UiResponsiveShell` + `UiNavRail` | Estrutura de cada tela | — | Largo/compacto; item bloqueado que responde (`"blocked"`, opcional); marca no ativo (`marks_active`) | Rótulo curto visível no compacto; nome completo acessível |
| UI10 `UiContentState` | Vazio, indisponível, erro, informação | Carregamento fictício | 4 tipos; ação opcional | Ícone + título + mensagem |
| `UiAttributes` (DEV-028B) | Atributos com estimativa e potencial, na ordem recebida | Radar, média ou nota geral | Com e sem potencial, ganho, marca (`mark`, DEV-028C) e barra; um ou dois blocos | Cada linha lida inteira; mesma aparência para todo valor |
| `UiComparison` (DEV-028B) | Dois itens lado a lado, em três colunas | Mostrar vencedor, diferença ou soma | Títulos repetidos nas posições pedidas | Cada dado lido com o nome do dono; mesma aparência para todo valor |
| UI11 `UiSimpleChart` | Uma série (linha ou barras) | Indicadores derivados (026.02–03), relatórios completos | Válido, vazio, inválido | Alternativa textual "rótulo: valor unidade" |

Fora do escopo do DEV-003, sem componente criado: slider, dropdown, abas, toast e tooltip. Animação e sons de interface ficam para entregas próprias.

## 7. Uso

```gdscript
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const Tokens := preload("res://ui/theme/ui_tokens.gd")
const Shell := preload("res://ui/layout/ui_responsive_shell.gd")
const UiButton := preload("res://ui/components/ui_button.gd")

func _ready() -> void:
	ThemeFactory.apply_profile(self, Tokens.Profile.NORMAL)
	var shell := Shell.new()
	add_child(shell)
	var b := UiButton.new()
	b.text = tr("ACTION_KEY")          # texto fornecido pelo chamador
	b.variant = UiButton.Variant.PRIMARY
	b.activated.connect(_on_action)
	shell.footer.add_child(b)
```

## 8. Vitrine técnica

Cena: `tests/fixtures/ui_preview/ui_preview.tscn`. Ela é só de teste: fica fora do runtime e do APK (presets excluem `tests/*`).

```bash
godot --path . --resolution 1600x720 res://tests/fixtures/ui_preview/ui_preview.tscn
# argumentos após "--": --profile=small|normal|large  --lang=pt|en  --insets=48,16,24,16
#                       --dialog  --scroll=table|chart  --base=960x540  --capture=/caminho.png
GODOT=godot tools/capture_ui_preview.sh docs/entregas/evidencias   # gera as capturas de evidência
```

Os botões da própria vitrine trocam o perfil de texto, o idioma demonstrativo e as margens seguras, e abrem o diálogo. Para testar a responsividade, redimensione a janela.
