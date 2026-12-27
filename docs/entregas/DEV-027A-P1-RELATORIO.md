# DEV-027A, parte 1 — Relatório: nomes do catálogo, componentes e ícones

Status: **aguarda nova auditoria**, com a correção da contagem de nomes (§8) | Alvo: v0.2.0 | Data: 26/12/2026
Branch: `dev/027a-parte1` | Base: `main` @ `8b3ac1d`, por mesclagem | Executor: FEM-CCD (Claude Code)
Autorização: criador, 26/12/2026 16:28 | Especificação: [`DEV-027A.md`](DEV-027A.md) rev. 1.1, §§4.4, 4.5 e 4.9

## 1. Resultado

A consulta de nomes, a fachada que as telas vão usar, os cinco componentes e os oito ícones de menu estão prontos e testados. **O jogo não usa nenhum deles ainda**, e nada muda para o jogador. Nenhum arquivo da §3 da DEV-026A foi tocado. Saves, sequência, RNG e catálogos não mudam.

| Critério | Situação | Prova |
| --- | --- | --- |
| A07 nomes | Atendido: todo item nomeado do catálogo; no 2.6.0, 217 (157 com nome nos dois idiomas e 60 patrocinadores) | `t08_names`: compara códigos, textos e quantidade com os arquivos JSON, lidos à parte |
| A08 componentes e ícones | Atendido na vitrine, por toque e teclado, nos dois idiomas, com texto normal e grande; `ui_table.gd` sem diferença | `t09_components`, `t09_preview`, `p1_scope`, capturas (§6) |
| A10 importações | Atendido | `p1_scope` e o verificador de dependências |
| A11 saves e arquivos proibidos | Atendido | Diferença desta branch; suíte |
| A12 suíte local | SHA e RESUMO no PR | OPS-CI-02 |

## 2. Contrato da consulta (vai para `CONTRATOS-TECNICOS.md` na parte 2)

**`career:get_catalog_names`**, sem parâmetros, só leitura, em qualquer fase:

```
{"names": {"<código>": {"namePtBr": "…", "nameEn": "…"}, …}}
```

- Montada uma vez, em `career_catalog.gd`, quando a sessão abre os catálogos. A consulta devolve cópia e leva cerca de 1 ms.
- Patrocinador tem um só nome no catálogo, repetido nos dois idiomas.
- Não traz pessoas, equipes nem os prenomes e sobrenomes de `person_names`.
- Parâmetro enviado: `INVALID_ARGUMENT`.
- Código repetido: vale o primeiro na ordem dos catálogos, com `push_error` (§5, PEND-027A1-01).

**Fachada `ui/screens/catalog_names.gd`:** `use(session)` consulta só quando a sessão muda; `name_of(código)` devolve o nome no idioma atual, ou "—"; `missing()` lista os códigos que ficaram sem nome. Se a consulta falhar, nenhum nome da sessão anterior continua valendo.

## 3. Componentes: o que as próximas telas precisam saber

| Componente | Escolhas dentro da especificação |
| --- | --- |
| `ui_tabs.gd` | As abas dividem a largura na proporção do texto. Se faltar espaço, o texto quebra entre palavras, e a linha continua uma só. O motivo da aba bloqueada aparece abaixo da linha e some na próxima troca |
| `ui_touch_list.gd` | **Não rola sozinha:** usa o `ScrollContainer` da tela. Garante nele uma folga de 12 antes de o arraste começar; a do Godot é zero, e um dedo que treme 1 px perderia o toque |
| `ui_section_picker.gd` | Opções do tamanho do texto, que passam para a linha de baixo; a escolhida leva um "visto" |
| `ui_stepper.gd` | O **passo vale para os botões; o número digitado vale exato**, ajustado só aos limites. A tela fornece as funções que escrevem e leem o valor, e por isso os centavos nunca aparecem. Com lista fixa, não há digitação |
| `ui_loading.gd` | Uso: `open()`, esperar o sinal `shown`, fazer a operação, `close()`. Voltar e Escape nunca saem da tela: com "Parar", pedem a parada; sem ele, não fazem nada |
| `ui_icon.gd` | `HOME`, `COMPANY`, `PEOPLE`, `ENGINEERING`, `GARAGE`, `MARKET`, `COMPETITION`, `ANALYSIS`, no fim da lista. Os números dos ícones antigos não mudam |

Nos três componentes de escolha, o sinal só sai de ação do jogador; `select()` e `configure()` não emitem.

## 4. Medidas

| Medida | Resultado |
| --- | --- |
| Lista de 105 itens, até o layout assentar (meta de 500 ms) | cerca de 215 a 240 ms |
| Conteúdo com abas fixas em 960 × 540, texto normal | **297** (a VISUAL-020 calculava 299) |
| O mesmo, com texto grande | **281** (a VISUAL-020 calculava 288) |
| O mesmo, texto grande, com o motivo de uma aba bloqueada à vista | 250 |

O cabeçalho da vitrine segue o desenho em duas linhas da VISUAL-020 §5.2. O teste exige só que o conteúdo fique com pelo menos metade da altura.

## 5. Divergências e pendências

- **PEND-027A1-01 — a regra do nome repetido não chega a valer no jogo.** A §4.4 manda abrir a carreira mesmo com um código repetido entre catálogos. Mas a validação do conjunto (`catalog_set_validator.gd`, da DEV-004) já recusa antes, com `duplicate_id_in_set`, e a carreira não abre. A montagem dos nomes cumpre a regra e está provada; o validador está fora da lista desta parte e não foi mexido. Hoje não há repetido, e os prefixos dos códigos são diferentes em cada catálogo. **Recomendo manter como está:** um catálogo com código repetido está errado e já é barrado pelos testes. Decisão do criador.
- **PEND-027A1-02 — abas fixas dentro da estrutura das telas.** `ui_responsive_shell.gd` rola o conteúdo inteiro. A vitrine parou essa rolagem e pôs outra abaixo das abas, sem a largura de toque calculada pela densidade do aparelho (UX-UI-04). Quem ligar as abas (parte 2 ou DEV-030A) precisa resolver isso na estrutura, que está fora desta lista.
- **Registro de uso em `REFERENCIAS-EXTERNAS.md`: não feito.** A §4.9 permite a linha, mas a ordem do criador para esta parte proíbe tocar em arquivo da §3 da DEV-026A, e esse documento está nela. Prevalece a ordem; o registro está na §7, e a linha entra na parte 2.

## 6. Testes

29 testes novos, em cinco arquivos `test_dev027a_*`, e uma verificação a mais em `test_dev007_t09_architecture.gd` (a lista de consultas conhecidas). Nenhum teste existente foi afrouxado.

**Mutações, em cópias descartáveis: 49, todas detectadas** na versão final. Cobrem M12 a M18 e M25 da §6 da especificação, e mais: símbolo, foco, palavra partida, tremor do dedo, toque longo ao sair do aplicativo, parada pedida duas vezes. Seis não foram apanhadas na primeira rodada: cinco levaram a testes mais fortes, e uma mostrou uma chamada sem efeito no seletor de valor, que saiu.

**Limites:**
- sem tela, o teste não compara pixels: o desenho dos ícones é conferido só nas capturas;
- o arraste usa toque emulado pelo mouse, e o teclado numérico do Android não foi exercitado. O conforto no aparelho se confirma no APK do fim da versão (T-18).

**Capturas** da vitrine (`tests/fixtures/ui_preview/base_preview.tscn`):

| Arquivo | O que mostra | SHA-256 (16) |
| --- | --- | --- |
| [`01-area-pt-normal-960x540.png`](evidencias/DEV-027A-P1/01-area-pt-normal-960x540.png) | pt-BR, texto normal | `55741d201af08775` |
| [`02-bloqueada-en-grande-960x540.png`](evidencias/DEV-027A-P1/02-bloqueada-en-grande-960x540.png) | inglês, texto grande, motivo da aba bloqueada, foco numa linha | `2f8bba06135003d1` |
| [`03-valores-lista-icones-pt-1280x720.png`](evidencias/DEV-027A-P1/03-valores-lista-icones-pt-1280x720.png) | pt-BR, seletores de valor, lista e os oito ícones | `055f6b4106da117e` |
| [`04-carregamento-en-grande-1280x720.png`](evidencias/DEV-027A-P1/04-carregamento-en-grande-1280x720.png) | inglês, texto grande, painel de carregamento | `162d4f3c0bdc5621` |
| [`05-area-pt-1600x720-margens.png`](evidencias/DEV-027A-P1/05-area-pt-1600x720-margens.png) | pt-BR, menu largo, margens seguras desiguais | `54358bd935fba5d7` |

## 7. Revisão complementar

CCGS 1.3.0: nenhum arquivo do pacote lido, porque o zip está indisponível nesta sessão (limitação registrada). Revisão própria nos eixos do CLAUDE.md:

| Eixo | Resultado |
| --- | --- |
| `code-review` | Diferença relida contra as §§4.4, 4.5 e 4.9. Corrigidos: a seta para baixo parava na última linha à vista; depois do Enter, digitar de novo não substituía o valor |
| `godot-gdscript-specialist` | Tipos explícitos, sem trabalho por quadro, temporizador parado ao sair da árvore ou do aplicativo |
| `ux-review` | Alvos de 48 e 64, símbolo além da cor, foco visível, nenhum texto cortado nos cinco tamanhos da VISUAL-020 §8 |
| `perf-profile` | §4 |
| `engine-reference/godot` | Comportamento de foco, arraste e edição conferido por teste no 4.7.2-stable |

## 8. Correção depois da auditoria (26/12/2026)

A auditoria mesclou a `main` com a DEV-023+024 (catálogo 2.6.0) e dois testes de nomes falharam: esperavam 216 itens, e o catálogo tem 217. O item novo é `cost_cap_class:driver_development_fees` (mensalidades da academia). **A consulta já o trazia;** o erro era o número fixo no teste.

- O teste agora conta os itens nos próprios arquivos do catálogo, sem passar pelo código testado. Um item novo não o quebra; um item fora da consulta ou um código repetido continua reprovando.
- Para a leitura não passar vazia, o teste exige um item conhecido de cada forma de nome.
- A §4.4 e o critério A07 da especificação deixam de fixar o total.
- Nenhum código do jogo mudou nesta correção.
