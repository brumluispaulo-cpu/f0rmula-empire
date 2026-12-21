# BUG-COR-02 (0.1.1): amostras de cor e limite de 7 caracteres — relatório

Revisão 1.1 | 21/12/2026 (1.1: correção do B1 do parecer AUD-BUG-COR-02, §5) | Executor: FEM-CCD | Branch `dev/0.1.1-bug-cor-02`, criada a partir da `main` em `e1863c4`

**Pedido do criador:**

- implementar a grade de amostras tocáveis da UX-COR-01, com o campo #RRGGBB como opção avançada;
- limitar o campo a 7 caracteres depois de normalizar, com uma mensagem de erro própria para o tamanho;
- incluir teste de regressão.

A entrega tem branch e PR próprios, sem merge e sem APK.

**Origem.** A UX-COR-01, no registro contínuo de 21/12/2026, traz a decisão expressa do criador: "grade de amostras tocáveis (cerca de 24 cores) com o campo #RRGGBB mantido como opção avançada". A mesma entrada diz: "Paleta das amostras a definir na especificação".

## 1. O que mudou

### Grade de amostras

- **Paleta.** O arquivo novo `ui/screens/team_creation/color_swatches.gd` tem 24 cores, já no formato gravado (#RRGGBB maiúsculo). Cada cor tem um ID e um nome nos dois idiomas (`team_creation.swatch.<id>`).
  - A paleta é uma proposta técnica: a UX-COR-01 deixou a escolha para a especificação. O aceite fica com o criador (PEND-COR-02-01).
  - As cores da paleta são escolhas do jogador. Não são cores da interface (`ui_tokens.gd`) nem regra de jogo.
- **Componente.** O arquivo novo `ui/components/ui_color_swatch.gd` desenha um botão quadrado de 48 (o alvo de toque secundário) preenchido com a cor.
  - A seleção não depende só da cor. A amostra escolhida recebe um anel e uma marca desenhada, porque a fonte padrão não tem o glifo ✓.
  - A cor da marca (preta ou branca) segue a luminância da amostra.
  - O nome acessível e a dica dizem o nome da cor e o código, por exemplo "Vermelho #D7192D (escolhida)".
  - O foco usa o estilo do tema.
- **Tela** (`team_creation_screen.gd`):
  - A seção "Cores" tem uma grade para a cor principal e outra para a secundária.
  - Tocar numa amostra envia o mesmo comando `career:set_draft`, com o código da cor. O passo não é reconstruído, então o foco fica na amostra. O campo avançado passa a mostrar o mesmo valor, e a marca e a prévia são atualizadas.
  - Se o jogador digita no campo uma cor da paleta, a amostra correspondente fica marcada. Uma cor fora da paleta não marca nenhuma.
- **Campo #RRGGBB como opção avançada.**
  - O campo fica recolhido por padrão.
  - O botão "Digitar o código #RRGGBB (avançado)" abre o campo. Aberto, o botão passa a "Ocultar o código #RRGGBB".
  - Se o rascunho já tem uma cor fora da paleta (digitada antes, ou vinda de um save da 0.1.0), o campo abre sozinho ao montar o passo, para mostrar o valor gravado.
  - Ocultar o campo não apaga a cor.
  - Tudo da BUG-COR-01 continua valendo: normalização, gravação ao sair e ao confirmar, e teclado sem sugestões.

### Limite de 7 caracteres depois de normalizar

- O novo `color_length_error(value)` mede o valor já normalizado.
  - Com mais de 7 caracteres, o erro é sempre de tamanho.
  - Com menos de 7, o erro é de tamanho quando o que foi digitado é um começo válido de #RRGGBB (por exemplo `#1A2`).
  - Com caractere inválido, fica o erro de formato do domínio (`invalid_color`). Por exemplo, `#12345G` tem 7 caracteres e cai nesse caso.
  - Campo vazio não é erro: a cor só fica pendente.
- **Mensagem própria:** `reason.color_length`.
  - pt-BR: "O código precisa de 7 caracteres, # e 6 dígitos; tem %d."
  - en: "The code needs 7 characters, # and 6 digits; it has %d."
- Um valor com o tamanho errado não chega ao domínio e o rascunho fica vazio.
- O LineEdit não tem limite bruto (`COLOR_INPUT_MAX = 0`, desde a revisão 1.1; ver §5). A entrada completa é normalizada e só então medida. Por exemplo, `ff 00 00` vira `#FF0000`, e `#ff 00 00a` vira `#FF0000A`, com erro de tamanho.
- A ajuda do campo agora cita "# e 6 dígitos, 7 caracteres".

### Fora do escopo, sem alteração

- `core/`, `simulation/`, `persistence/` e `data/`;
- a regra do domínio, a mensagem `invalid_color` e os avisos de cor do domínio (`colors_identical`, `colors_low_contrast`, mostrados no Resumo);
- o formato do save (#RRGGBB).

## 2. Testes

O arquivo novo `tests/integration/test_bug_cor_02.gd` tem 8 testes, com a tela real, cliques reais (`ui_harness.click`) e teclas reais:

| Teste | O que prova |
| --- | --- |
| `test_palette_well_formed_and_named` | 24 amostras, IDs e cores sem repetição, todas no formato #RRGGBB maiúsculo e com nome em pt-BR e en |
| `test_grid_visible_and_advanced_collapsed_by_default` | 24 amostras visíveis por cor, cada uma com pelo menos 48 × 48; nada marcado no rascunho vazio; campo avançado recolhido |
| `test_tap_swatch_writes_draft_and_marks_selection` | O toque grava #RRGGBB no rascunho e marca só essa amostra; o nome acessível inclui "(escolhida)"; as grades são independentes; a prévia é atualizada; as cores saem do "Falta escolher"; a seleção se mantém ao trocar de passo |
| `test_every_swatch_accepted_by_domain` | As 24 cores são aceitas pelo domínio, sem mudança de regra |
| `test_advanced_field_and_swatch_stay_in_sync` | Abrir e ocultar o campo; um valor da paleta digitado marca a amostra; uma cor própria não marca nenhuma; uma cor própria no rascunho abre o campo sozinha; ocultar não apaga |
| `test_length_error_pure` | Os 11 casos de `color_length_error`, com mensagem diferente do erro de formato |
| `test_length_limit_on_typed_field` | Os casos digitados listados logo abaixo da tabela |
| `test_compact_layout_without_overflow` | Amostras dentro da largura do conteúdo em 960×540 e 1280×720, com texto normal e grande |

Casos digitados em `test_length_limit_on_typed_field`:

- `#1a2b3c4` (8): fica fora do rascunho, com erro de tamanho, e o texto e o cursor ficam intactos. Ao apagar o excesso, a cor é gravada.
- `1a2b3c4d5` (10): erro de tamanho, sem corte ao sair.
- `ff 00 00`: os espaços não contam.
- `#1a2` (4): erro de tamanho.
- `#12345g`: erro de formato.
- Tocar uma amostra corrige o campo.

**Testes anteriores ajustados.** Nenhum foi removido nem enfraquecido.

- `test_bug_cor_01.gd` (`_open`) e `test_dev007_p05_text_entry.gd` passam a abrir a opção avançada antes de digitar no campo, que agora fica recolhido por padrão.
- `test_dev006_t08_architecture.gd` passa a incluir o novo `color_swatches.gd` na lista de scripts da tela. As restrições de camada continuam iguais e valem para ele.

**Capturas.** As quatro capturas foram feitas com `tools/capture_team_creation.sh` (Xvfb, OpenGL 3) e ficam em [`evidencias/BUG-COR-02/`](evidencias/BUG-COR-02/). A cena de prévia ganhou os cenários `colors_swatches` e `colors_advanced_length` e a opção `--scroll=colors`.

| Arquivo | Conteúdo | SHA-256 (16) |
| --- | --- | --- |
| `BUG-COR-02-01-amostras-1280x720.png` | Grades com vermelho e branco escolhidos; campo avançado recolhido | `f68f7ad33b158047` |
| `BUG-COR-02-02-amostras-compacto-960x540.png` | O mesmo em 960×540 | `cfe9ef80271187c1` |
| `BUG-COR-02-03-avancado-erro-tamanho-1280x720.png` | Campo aberto com `#FFFFFF0`: "O código precisa de 7 caracteres, # e 6 dígitos; tem 8." | `df67e92a0994a6f7` |
| `BUG-COR-02-04-amostras-texto-grande-960x540.png` | Texto grande em 960×540: as grades quebram em duas linhas sem estourar a largura | `e06c92982f438690` |

## 3. Revisão complementar

O zip do CCGS 1.3.0 não estava disponível nesta sessão, então nenhum arquivo do pacote foi lido (limitação registrada). A revisão foi feita nestes eixos:

- **`code-review`.** Encontrou um problema, corrigido. A forma normalizada de 10 caracteres era cortada para 9 pelo `max_length` ao sair do campo, e o campo mostrava um valor diferente do citado no erro. Foi achado pelo teste novo e corrigido mantendo o texto digitado quando a forma normalizada não cabe. Também foram conferidos estes pontos:
  - a amostra não age com os dados desatualizados (`data_ready()`);
  - as referências são limpas em `_clear_step`;
  - o campo oculto não regrava valor antigo (`_color_synced` atualizado no toque).
- **`godot-gdscript-specialist` / `engine-reference/godot`.**
  - Tipagem estática mantida.
  - O componente desenha só em `_draw` (sem trabalho por quadro, conforme a regra do `test_dev003_t10`).
  - O TEC-002-P05 foi respeitado: nenhuma atribuição de texto ou cursor durante a digitação. O `set_text` acontece só no toque e ao sair do campo.
- **`ux-review`.**
  - O alvo de toque tem 48.
  - A seleção é indicada por anel, marca e texto acessível.
  - O erro de tamanho diz quantos caracteres há e quantos são precisos.
  - O campo avançado não some quando guarda uma cor própria.
  - O layout foi conferido em 960×540 com texto grande.
- **`localize`.**
  - Há 29 chaves novas nos dois idiomas: seção, ajuda, botão (dois estados), 24 nomes de cor e o motivo de tamanho.
  - A paridade de chaves e marcadores é coberta pelo `test_dev009_t04`.
  - A tela em en também é coberta pelo `test_real_screens_fully_translated`, que inclui os nomes acessíveis e as dicas das amostras.

**Pendências para o criador (fora do escopo, não implementadas):**

- **PEND-COR-02-01.** Aceite da paleta de 24 cores (lista em `color_swatches.gd` e nas capturas), que a UX-COR-01 deixou "a definir na especificação".
- **PEND-COR-02-02.** A UX-COR-01 também pede um aviso, sem bloqueio, para cores iguais ou próximas. Os avisos do domínio (`colors_identical`, `colors_low_contrast` < 3:1) já existem, mas só aparecem no Resumo. Falta decidir se o aviso deve aparecer também junto das amostras. Não foi feito porque não estava neste pedido.
- **PEND-COR-01-01** (mantida). Conferir no aparelho (C10) o teclado nos campos de cor, agora só na opção avançada.

## 4. Resultado

- **`tools/run_tests.sh` local** (Godot 4.7.2-stable): SUCESSO nas cinco etapas, com 494 de 494 testes aprovados.
  - O "FALHA" do pck no log é o controle negativo esperado.
  - O ShellCheck passou no script de captura alterado.
- SHA do commit e CI do GitHub: registrados no PR.
- Sem merge e sem APK.

## 5. Correção do B1 (parecer AUD-BUG-COR-02, revisão 1.1)

**Achado do FEM-CDX.** No HEAD auditado, o campo herdava da BUG-COR-01 o limite bruto de 9 (`COLOR_INPUT_MAX`, aplicado como `LineEdit.max_length`). O LineEdit descartava o resto da entrada antes de os espaços serem removidos e o código medido. Resultado:

- `#ff 00 00a` era gravado como `#FF0000`, sem erro;
- ` #ff 00 00 ` perdia um dígito e acusava tamanho 6.

**Correção.**

- O campo de cor deixou de ter limite bruto (`COLOR_INPUT_MAX = 0`), e a entrada inteira chega à normalização.
- O limite de 7 é aplicado só ao valor normalizado (`color_length_error`), como pedido.
- Ao sair do campo, ele mostra sempre a forma normalizada inteira. A exceção da revisão 1.0 para formas que não cabiam no campo deixou de ser necessária e foi retirada.
- `ui_field.gd` não mudou: com `max_length = 0`, o LineEdit não corta nada.

**Testes novos** (`test_bug_cor_02.gd`), com os casos `#ff 00 00a` (rascunho vazio, erro "tem 8", campo `#FF0000A`) e ` #ff 00 00 ` (rascunho `#FF0000`, sem erro), em 960×540:

| Teste | Como a entrada chega |
| --- | --- |
| `test_b1_full_input_typed_per_frame` | Um caractere por quadro, com teclas reais; o cursor fica no fim do texto digitado |
| `test_b1_full_input_block_insert` | Inserção em bloco de duas formas: todas as teclas no mesmo quadro, e `insert_text_at_caret` (colar) |
| `test_b1_full_input_committed_without_text_changed` | Texto atribuído sem `text_changed`, como na composição do teclado, seguido de `commit()` |

Os três testes conferem o rascunho e o erro antes e depois de confirmar (sair do campo) e no commit seguinte (o que "Próximo" faz).

O `insert_text_at_caret` não emite `text_changed` no Godot 4.7.2. Por isso, no modo colar, o rascunho continua vazio antes de confirmar, e o teste confere esse estado.

**Testes anteriores.**

- O `test_bug_cor_01` (teclado e exemplo) passou a exigir `max_length` 0 no campo e no LineEdit. Antes exigia "≥ 9". A asserção ficou mais forte, e o propósito (admitir espaços) foi mantido.
- No `test_length_limit_on_typed_field`, depois de sair do campo, o texto esperado passou a ser a forma normalizada inteira, `#1A2B3C4D5`.
- Os testes de cursor (TEC-002-P05), formato (`invalid_color`) e sincronização com as amostras continuam iguais e aprovados.

**Prova de regressão.** Voltei temporariamente o `COLOR_INPUT_MAX` para 9. Cinco testes falharam: os três do B1, o `test_length_limit_on_typed_field` e o `test_bug_cor_01` do teclado. Com a correção, todos passam.

**Resultado.** `tools/run_tests.sh` local (Godot 4.7.2-stable): SUCESSO nas cinco etapas, com 497 de 497 testes aprovados.
