# 0.1.1 — UX-INV-01, UX-UI-01 e UX-UI-02 — relatório

Revisão 1.0 | 21/12/2026 | Executor: FEM-CCD | Branch `dev/0.1.1-ux-inv-ui`, a partir da `main` em `1a504fb`

Pedido do criador: corrigir os itens restantes da 0.1.1 encontrados no teste físico do APK 0.1.0 (PR nº 117), em PR próprio sobre a `main`, com testes e regressão. Sem merge e sem APK.

| Item | Pedido |
| --- | --- |
| UX-INV-01 | Ambicioso e Elite bloqueados, com o requisito de reputação 30/50 visível (GDD 1.4.0 §12.1, PR nº 118) |
| UX-UI-01 | Texto "Sem alterações" sob Aplicar sem quebra solta |
| UX-UI-02 | Botão de remover centro sem marca de seleção |

Decisão do criador nesta entrega (21/12/2026): a regra de reputação fica **no domínio**, com os limiares como constante, **sem alterar o catálogo nem o `catalogVersion`**. Assim os saves da 0.1.0 continuam abrindo. As outras opções apresentadas eram o campo novo no catálogo, que muda o `catalogVersion` e invalida os saves, e a regra só na interface, que deixaria o domínio aceitando esses investidores.

## 1. Reprodução (código da `main`, antes da correção)

| Item | Evidência na `main` |
| --- | --- |
| UX-INV-01 | O domínio aceita os cinco investidores. A cotação de Ambicioso e de Elite com reputação 10 tem `canConfirm = true`, e a confirmação cria a equipe. É o que o teste físico mostrou: Elite, 30 mi − 3,9 mi = 26,1 mi |
| UX-UI-01 | Teste temporário na tela real de Configurações: o motivo "Sem alterações." ocupou **3 linhas** nos cinco tamanhos medidos (960×540 grande e normal, 1280×720, 1920×864 grande, 1600×720). A largura do rótulo era de 82 a 100 px, limitada pela do botão "Aplicar". A quebra `WORD_SMART` partia a última palavra e deixava o ponto sozinho |
| UX-UI-02 | `_render_infrastructure` chamava `_choice(..., on, ...)`, e o botão do centro escolhido virava "✓ Remover", com a marca de seleção numa ação |

## 2. Correção

### UX-INV-01 — regra no domínio

- **Novo `core/domain/career/investor_access.gd`** (puro). Define:
  - `REQUIRED_REPUTATION`: `investor_profile:ambitious` 30 e `investor_profile:elite` 50;
  - `required_reputation`, `requirements` e `locked_ids`.
- **Fonte dos limiares.** DESIGN-001 (#44) e DECISOES-VIGENTES rev. 1.2 (#78), consolidados no GDD 1.4.0 §12.1 (#118). Conservador e Moderado não têm limiar aprovado. Seguem acessíveis na criação, como a UX-INV-01 do registro contínuo pressupõe ao bloquear "só Ambicioso e Elite"; é o ponto B1 do parecer do #118.
- **`CareerCreation.quote(draft, index, reputation)`.** A reputação passa a ser parâmetro obrigatório. A cotação informa `reputation`, `investorRequirements` e `lockedInvestorIds`. Um investidor bloqueado gera o problema `investor_reputation_required` (com `requiredReputation`), que deixa `canConfirm = false`.
- **`build_team_state`.** Recusa com `INVALID_STATE` e o motivo `investor_reputation_required`. A sessão desfaz a tentativa: estado, sequência e RNG ficam intactos.
- **Compatibilidade com a 0.1.0.**
  - A revalidação por reconstrução de um estado já criado (`CareerState._check_team_created`) chama `build_team_state(..., false)`. A exigência vale no momento da criação, então carreiras criadas na 0.1.0 com Ambicioso ou Elite continuam válidas.
  - O rascunho continua aceitando qualquer oferta inicial, então rascunhos salvos na 0.1.0 com Elite abrem. A confirmação fica bloqueada, com o motivo.
- **Handler.** `_get_creation_quote` passa `state["reputation"]`.
- **Mesma regra para jogador e IA.** A regra está no domínio, não na tela.

### UX-INV-01 — tela

- Cada card com requisito mostra o selo "Exige reputação N": indisponível quando bloqueado, positivo quando liberado.
- O botão do card bloqueado fica desabilitado com o motivo visível "Bloqueado: exige reputação N (atual: 10)."
- No resumo, um rascunho com investidor bloqueado mostra o motivo traduzido sob "Criar equipe": "O investidor escolhido exige reputação maior que a atual. Escolha outro."
- Chaves novas em pt-BR e en: `team_creation.investor_requirement`, `team_creation.investor_locked` e `reason.investor_reputation_required`.

### UX-UI-01 — `ui/components/ui_button.gd`

O rótulo do motivo ganha largura mínima própria, seguindo a regra de largura do texto do botão (`TextFit`):
- **Motivo curto** (largura natural até `REASON_ONE_LINE_MAX` = 200 px): largura natural, numa linha só.
- **Motivo longo:** a largura da palavra mais larga. A quebra cai só entre palavras, sem pedaço de palavra ou pontuação solta, e o rodapé não alarga.

A primeira versão usava o teto de 400 px para qualquer motivo e fez a suíte acusar o rodapé fora da área em 960×540 (`test_dev006_t07_ui::test_preview_and_layouts`). Daí a regra das duas faixas.

### UX-UI-02 — `team_creation_screen.gd`

"Adicionar" e "Remover" são ações: sem "✓" e no estilo secundário. O estado escolhido continua indicado pelo selo "Escolhido" da linha, que não depende só da cor.

**Fora do escopo, sem alteração:**
- catálogo (`data/`) e `catalogVersion`;
- formato do save;
- `simulation/` e `persistence/`;
- reputação inicial (10) e demais regras de criação.

## 3. Testes

Arquivo novo `tests/integration/test_ux_011_inv_ui.gd`, com 8 testes:

| Teste | Cobre |
| --- | --- |
| `test_quote_thresholds_and_boundaries` | Requisitos {Ambicioso 30, Elite 50}; limites 0/29/30/49/50/100; cinco ofertas com reputação 10; problema explícito; liberação com 30 e 50 |
| `test_session_confirm_refused_and_rolled_back` | O rascunho aceita Elite; a cotação bloqueia; a confirmação é recusada com motivo; rollback exato; Competitivo confirma |
| `test_pending_draft_from_010_restores_and_stays_blocked` | Save em rascunho com Ambicioso abre e continua sem confirmar |
| `test_team_created_in_010_with_elite_still_valid` | Estado criado com Elite e reputação 10 (como a 0.1.0) passa na revalidação; criação nova recusa |
| `test_investor_cards_show_requirement_and_lock` | pt-BR e en: selo, botão desabilitado com requisito e reputação atual, toque real (`pressed`) sem efeito, demais cards acessíveis |
| `test_summary_blocks_elite_draft_with_reason` | "Criar equipe" desabilitado com o motivo traduzido |
| `test_remove_center_button_has_no_selection_mark` | Nenhuma ação de centro com "✓"; "Remover" secundário; selo "Escolhido" na linha; Remover tira o centro |
| `test_settings_apply_reason_on_one_line` | pt-BR e en, cinco tamanhos e perfis (960×540 grande e normal, 1280×720 pequeno, 1600×720, 1920×1080 grande): motivo visível, **uma linha**, dentro da tela |

**Testes existentes ajustados à regra nova.** A intenção de cada um foi preservada:

| Teste | Ajuste |
| --- | --- |
| `test_dev006_t04_quote` (unitário) | Passa reputação 100 na cotação pura: o objeto é a aritmética das cinco ofertas × 128 combinações |
| `test_dev006_t05_confirm::test_each_offer_creates_exact_team` e `test_dev007_t05_overview::test_all_investors_min_and_max_selection` | Sessão com reputação 50, que libera as cinco ofertas. Nova fixture `F.reader_with_reputation`/`session_with_reputation`, com o catálogo em memória e o arquivo real intacto. A asserção "reputação inalterada" passa a esperar 50 |
| `test_dev006_t06_state_snapshot`, `test_dev007_t04_t06_flow_shell`, `test_dev008_t05_t07_policy_determinism` e `test_dev007_t05_overview::test_dashboard…` | Investidor Ambicioso ou Elite trocado por Competitivo. Nenhum deles dependia do perfil escolhido |

**Mutação dirigida.** Todas foram detectadas e revertidas.

| Mutação | Falhas |
| --- | --- |
| M1: cotação sem o problema de reputação | 5 testes |
| M2: revalidação com a exigência | 1 (carreira da 0.1.0 com Elite) |
| M3: sem a largura do motivo | 1 (UX-UI-01) |
| M4: "✓ Remover" de volta | 1 (UX-UI-02) |

**Execução rápida:** 477/477 (os 469 anteriores mais 8 novos).

## 4. Revisão complementar

O zip do CCGS 1.3.0 não estava disponível nesta sessão, então nenhum arquivo do pacote foi lido (limitação registrada). A revisão foi feita nestes eixos:

- **`code-review`.** Encontrou três pontos, todos tratados:
  - a regra só na tela deixaria o domínio aceitar Elite (resolvido no domínio, por decisão do criador);
  - a revalidação de carreiras da 0.1.0 quebraria (parâmetro `check_reputation`, coberto por teste e por mutação);
  - o rodapé estourou em 960×540 com motivo longo (regra das duas faixas).
- **`godot-gdscript-specialist`.**
  - Tipagem estática mantida.
  - `UiButton` mede com a fonte efetiva (`theme_changed` do rótulo reagenda a medição).
  - O toque em botão desabilitado foi verificado pelo caminho real (`Button.pressed`).
- **`ux-review`.**
  - O requisito aparece antes do toque (selo) e no motivo (com a reputação atual).
  - O estado não depende só da cor.
  - Ação e estado ficam separados em UX-UI-02.
  - Motivos curtos ocupam uma linha nos cinco tamanhos.
- **`localize`.** Três chaves novas em pt-BR e en; a paridade de chaves está coberta por `test_dev009_t04`.

**Pendências para o criador (fora do escopo, não corrigidas):**

- **PEND-INV-01.** Limiares de Conservador e Moderado fora da criação. Hoje ficam sem requisito, conforme a UX-INV-01. Depende do B1 do parecer do #118.
- **PEND-INV-02.** Quando houver variação de reputação, decidir se os limiares migram para o catálogo, o que exige um novo `catalogVersion` e um plano de saves.

## 5. Resultado

- `tools/run_tests.sh` local (Godot 4.7.2-stable): SUCESSO nas cinco etapas, 477/477 testes. O "FALHA" do pck no log é o controle negativo esperado.
- SHA do commit e CI do GitHub: registrados no PR.
