# BUG-COR-01 + UX-COR-01 (0.1.1) — relatório

Revisão 1.0 | 21/12/2026 | Executor: FEM-CCD | Branch `dev/0.1.1-bug-cor-01`, a partir da `main` em `1a504fb`

Pedido do criador: corrigir, em `ui/components/ui_field.gd` e na criação de equipe, a cor que não chegava ao rascunho no teste físico do APK 0.1.0 (PR nº 117). O pedido tem quatro partes:

- gravar a cor também ao sair do campo e ao confirmar;
- normalizar a entrada antes de validar (acrescentar `#`, passar a maiúsculas, tirar espaços);
- desativar as sugestões do teclado nesse campo;
- deixar o placeholder visualmente distinto.

O save fica inalterado (`#RRGGBB`). A entrega tem testes de regressão e não tem merge nem APK.

## 1. Reprodução (código da `main`, antes da correção)

Usei o teste temporário `test_bug_cor_01_repro.gd`, com a tela real, eventos de tecla reais pelo `ui_harness` e a sessão de carreira das fixtures. Ele foi apagado depois. Resultado com o código da `main` sem alteração: 80 arquivos, 473 testes, **4 falhas**.

| Caso | Na `main` |
| --- | --- |
| Digitar `#1a2b3c` (minúsculas, como o teclado do celular) | Rascunho `null` e erro "Use o formato #RRGGBB com letras maiúsculas." |
| Digitar `ff0000` (sem `#`, como o criador fez) | Rascunho `null` e o mesmo erro |
| Texto no campo sem `text_changed`, depois sair do campo | Rascunho `null` (não gravou) |
| O mesmo caso, depois Enter | Rascunho `null` |
| O mesmo caso, depois "Próximo" | Rascunho `[null, null]`, e "Criar equipe" continua bloqueado pelas cores |

Causas, comprovadas no código:

1. **Formato.** O domínio (`core/domain/career/career_state.gd:57`, `\A#[0-9A-F]{6}\z`) só aceita maiúsculas com `#`. O teclado Android digita minúsculas, então o valor era recusado. Esta é a causa principal.
2. **Gravação só em `text_changed`.** O campo gravava apenas quando o LineEdit avisava uma alteração. O Godot 4.7.2 envia um evento de tecla a cada mudança do IME (`GodotTextInputWrapper`), então normalmente o aviso chega. Mesmo assim, o texto que estivesse no campo sem aviso se perdia ao sair, no Enter, ao navegar e ao confirmar. A gravação nesses pontos foi acrescentada como o criador pediu.
3. **Exemplo confundível com valor.** O placeholder era `#1A2B3C`, um valor válido, o que leva a crer que o campo já está preenchido.

## 2. Correção

**`ui/components/ui_field.gd`.** O componente continua sem regra de domínio.

- Novo sinal `committed(text)`. Ele é emitido ao sair do campo (`focus_exited`), no Enter ou Concluir do teclado (`text_submitted`) e no novo método `commit()`.
- Nova propriedade `suggestions_off`. Ela pede `virtual_keyboard_type = KEYBOARD_TYPE_PASSWORD` com `secret` falso, e é aplicada em `_refresh()` só quando o valor muda (TEC-002-P05).
- O caminho de digitação não muda: nada atribui texto, limite ou cursor durante a digitação.

**`ui/screens/team_creation/team_creation_screen.gd`.**

- `normalize_color()` (estática e pura) tira os espaços (`\s`), passa a maiúsculas e acrescenta `#` se faltar. Ela não valida: o domínio continua sendo o único juiz do formato, e o que não virar `#RRGGBB` segue recusado e mostra o erro.
- `_on_color_edited` aplica a normalização antes de mandar o valor ao domínio. O campo não é reescrito durante a digitação, então o cursor fica intacto.
- `_on_color_committed` age quando o texto do campo mudou desde a última sincronização com o rascunho (`_color_synced`). Ele grava esse texto e mostra a forma canônica no campo.
  - A guarda evita sobrescrever com texto antigo um rascunho alterado por outro caminho.
  - Essa guarda foi necessária: sem ela, `test_dev008_t04_ui::test_save_and_load_failures_keep_session` falhou ("sessão intacta"), porque o "Salvar" regravava o texto antigo do campo.
- `_commit_text_fields()` é chamado nestes pontos:
  - em `go_to_step`, antes de trocar de passo, com uma nova verificação de `data_ready()` (C03);
  - em `_on_confirm_pressed`, antes de abrir a confirmação;
  - no botão "Salvar", antes de `save_requested`.
- `_clear_step` limpa as referências antes de remover os nós. Ao sair da árvore, o campo com foco emite `focus_exited`, e o `committed` não pode regravar um valor da tela antiga, por exemplo logo depois de "Limpar".
- O limite do campo passa de 7 para `COLOR_INPUT_MAX = 9`, para admitir espaços que a normalização remove. O valor gravado continua com 7 caracteres.
- Placeholder: `team_creation.color_placeholder`, com "Ex.: #1A2B3C" em pt-BR e "E.g.: #1A2B3C" em en.
- Texto de ajuda `team_creation.color_help`: "Formato #RRGGBB (ex.: #1A2B3C). Minúsculas, # ausente e espaços são corrigidos." Em en: "Format #RRGGBB (e.g.: #1A2B3C). Lowercase, a missing # and spaces are fixed."

**Fora do escopo, sem alteração:**

- `core/`, `simulation/`, `persistence/` e `data/`;
- a regra do domínio e a mensagem `invalid_color`;
- o formato do save;
- o campo de nome, que mantém o teclado padrão.

### Placeholder: "visualmente distinto"

O exemplo deixa de ser um valor válido e ganha o prefixo "Ex.:", no estilo que o placeholder do nome já usa. A cor é a do tema para placeholder (`MUTED_TEXT` #94A3B8, contraste 6,92:1 sobre #111827), que já é diferente do texto digitado (#E2E8F0, 14,39:1).

Escurecer mais o placeholder (por exemplo #64748B, 3,73:1) ficaria abaixo de 4,5:1, por isso não foi feito. O LineEdit do Godot 4.7.2 não tem fonte própria para o placeholder (itálico), e não criei estilo novo fora do tema.

### Teclado sem sugestões: limite do Godot 4.7.2

Em `GodotEditText.java` (4.7.2-stable), só `KEYBOARD_TYPE_PASSWORD` gera um tipo de entrada Android sem sugestões (`TYPE_TEXT_VARIATION_PASSWORD`). Nenhum tipo acrescenta `TYPE_TEXT_FLAG_NO_SUGGESTIONS`.

O LineEdit continua mostrando o texto (`secret = false`). O efeito real depende do teclado instalado no aparelho e **só pode ser conferido no celular** (C10). Riscos a observar no aparelho:

- alguns teclados mostram o layout de senha com aparência diferente;
- o gerenciador de senhas do sistema pode oferecer preenchimento.

Se o resultado no aparelho não for aceitável, a alternativa é voltar ao teclado padrão. Isso se faz com uma linha (`suggestions_off = false`). A normalização e a gravação ao sair continuam corrigindo a causa principal.

## 3. Testes

Arquivo novo `tests/integration/test_bug_cor_01.gd`, com 9 testes:

| Teste | Cobre |
| --- | --- |
| `test_normalize_color_pure` | Casos de normalização, incluindo tabulação e quebra de linha, vazio, só espaços, `#` sozinho, `##`, texto inválido |
| `test_lowercase_and_missing_hash_typed_reach_draft` | `#1a2b3c` e `ff0000` digitados chegam como `#1A2B3C` e `#FF0000`, sem erro, com texto e cursor intactos durante a digitação; forma canônica ao sair |
| `test_spaces_are_removed` | ` #00ff7f` vira `#00FF7F` |
| `test_uncommitted_text_saved_on_focus_exit` | Texto sem `text_changed` gravado ao sair do campo |
| `test_uncommitted_text_saved_on_submit` | O mesmo caso, gravado no Enter |
| `test_uncommitted_text_saved_before_step_change_and_confirm_enabled` | O mesmo caso, gravado antes de "Próximo"; as cores saem da lista "Falta escolher" |
| `test_invalid_stays_out_and_save_format_unchanged` | `#12345g` não entra no rascunho, o erro fica visível, e ao sair o campo mostra `#12345G` com o rascunho ainda `null` |
| `test_keyboard_without_suggestions_and_distinct_placeholder` | Teclado sem sugestões nos dois campos, texto visível, exemplo localizado que não é valor válido, limite ≥ 9; o nome mantém o teclado padrão |
| `test_ui_field_committed_signal` | `committed` ao sair, no Enter e em `commit()` |

- **Mutação dirigida.** Retirei a gravação em `go_to_step` e o teste de troca de passo falhou nas 3 asserções: o rascunho e as duas linhas de "Falta escolher". Revertido.
  - Numa versão anterior do teste, as asserções de "Falta escolher" usavam o catálogo de texto errado (`app_text.gd` em vez de `team_creation_text.gd`) e não detectavam nada. O ajuste foi feito antes desta mutação.
- **Regressões existentes.** `test_dev007_p05_text_entry` (digitação de `#1A2B3C` com cursor em 7) e `test_dev006_t07_ui` continuam passando.
- **Execução rápida** (`tests/run_tests.gd`): 478/478, ou seja, os 469 anteriores mais os 9 novos.
- **Suíte completa** (`tools/run_tests.sh`): resultado no §5.

## 4. Revisão complementar

O zip do CCGS 1.3.0 não estava disponível nesta sessão, então nenhum arquivo do pacote foi lido (limitação registrada). A revisão foi feita nestes eixos:

- **`code-review`.** Encontrou três problemas, todos corrigidos:
  - sobrescrita do rascunho com texto antigo ao salvar (achada pela suíte e corrigida com `_color_synced`);
  - regravação depois de "Limpar" por `focus_exited` durante a remoção (corrigida com a ordem em `_clear_step`);
  - nova verificação de `data_ready()` depois da gravação em `go_to_step`.
- **`godot-gdscript-specialist` / `engine-reference/godot`.**
  - Sinais e propriedades do LineEdit (`text_submitted`, `focus_exited`, `virtual_keyboard_type`) conferidos na referência de classes do Godot 4.7.2.
  - O mapeamento para Android foi conferido no fonte `GodotEditText.java` da tag 4.7.2-stable.
  - Tipagem estática mantida.
  - TEC-002-P05 respeitado: nenhuma atribuição de texto, limite ou cursor durante a digitação.
- **`ux-review`.** Exemplo não confundível com valor, contraste medido (§2), mensagem de ajuda que avisa o que é corrigido, erro ainda visível para entrada inválida.
- **`localize`.** Chave nova nos dois idiomas, ajuda atualizada em pt-BR e en, paridade de chaves coberta por `test_dev009_t04`.

**Pendência para o criador (fora do escopo, não corrigida):**

- **PEND-COR-01-01.** Conferir no aparelho (C10) o teclado de senha nos campos de cor: aparência e oferta de preenchimento de senha. Decidir se fica assim ou se volta ao teclado padrão.

## 5. Resultado

- `tools/run_tests.sh` local (Godot 4.7.2-stable, SHA-256 `8d106cbe…f71e`): SUCESSO nas cinco etapas, 478/478 testes (o "FALHA" do pck no log é o controle negativo esperado).
- SHA do commit e CI do GitHub: registrados no PR.
