# BUG-REFAC011-01 (PEND-REFAC011-01) — Relatório de entrega: fase de tipo inválido no save

Status: **aguardando auditoria (FEM-CCH)** | Alvo: v0.2.0 | Data: 24/12/2026
Branch: `dev/pend-refac011-01` | Base: `main` @ `e8abbfb` (iniciada em `1a3b666` e atualizada por merge) | Executor: FEM-CCD (Claude Code)
Autorização: criador, 24/12/2026 13:50, depois da integração da REFAC-011 (PR nº 140) | Origem: [REFAC-011-RELATORIO §7](REFAC-011-RELATORIO.md)

## 1. Resultado

Um save com `phase` que não é texto (por exemplo, `1`) agora é recusado com motivo. Antes, causava erro de script, e a restauração devolvia `null`. **O defeito também atingia o slot:** a leitura quebrava e a cópia anterior, válida, não era oferecida. Agora ela é.

Saves válidos, formato do save e demais recusas não mudam.

| Onde está a `phase` inválida | Resposta agora |
| --- | --- |
| Estado, v3 ou v2 | `INVALID_STATE` `wrong_type`, `state.phase` |
| Prova da criação | `INVALID_STATE` `creation_invalid`, `creation` |
| Estado v1 | `INVALID_STATE` `unsupported_phase`, `state.phase`, como já era com `null` ou outro texto |
| Save da 1.0.0, com catálogo reassociado | `NOT_IMPLEMENTED` `catalog_rebind_mismatch`, como toda divergência nesse caso |

No slot, valem as regras existentes de `SALVAMENTOS.md`: os dois primeiros casos são cópia corrompida, e os dois últimos, incompatível e preservada.

## 2. O que mudou

Função nova `is_phase(valor, fase)` em `career_state_shape.gd`: confere o tipo antes de comparar. Substitui a comparação direta nos sete pontos em que `phase` ainda não tinha o tipo conferido:

| Arquivo em `core/domain/career/` | Pontos |
| --- | ---: |
| `career_current.gd` | 3 |
| `career_opening.gd`, `career_state_v1.gd`, `career_snapshot.gd`, `snapshot_migrations.gd` | 1 cada |

As demais comparações ficaram como estão, porque não recebem dado de save sem validar. Uma delas, em `career_handlers.gd`, lê o estado devolvido por um comando do próprio jogo antes da validação: só um defeito de código poria ali outro tipo.

## 3. Provas

`test_refac011_t02_phase_type` (novo, 3 testes, 144 asserções), com oito valores que não são texto:

1. **Restauração** em sete situações: v3 rascunho, equipe e prova; v2 rascunho e equipe; v1; e save gravado pela 1.0.0. Confere código, motivo, campo e que o snapshot recebido não muda.
2. **Slot real:** a cópia mais recente é a defeituosa e a anterior continua recuperável.
3. **Validação incremental e integral** chamadas direto.

- **Sem a correção**, os três testes falham com o erro de script.
- **Mutações:** desfazer a correção em cada um dos sete pontos, um por vez. As sete são detectadas.
- **Varredura dos demais campos:** restauração com cada campo trocado por outros valores, 2.315 trocas em saves v3 (equipe e rascunho), v2 e v1, em script descartável. Nenhuma devolve `null` nem causa erro de script: não achei outro campo com o mesmo defeito.

| Verificação | `main` @ `1a3b666` | Com a correção |
| --- | --- | --- |
| Arquivos de teste | 112 | 113 |
| Testes | 677 | 680, todos aprovados |
| Asserções | 19.091 | 19.235 |
| Erros fora de testes / avisos | 0 / 0 | 0 / 0 |

Localmente, a suíte rodou em três partes paralelas; importação, smoke, catálogos e PCK também passaram. Junto com a PERF-014 (`e8abbfb`), o CI aprovou 114 arquivos, 684 testes e 19.278 asserções, sem erros nem avisos.

Um teste existente mudou só no comentário: `test_refac011_t01` continua sem testar `phase` de outro tipo, porque a cópia congelada com que ele compara ainda tem o defeito.

## 4. Revisão complementar

CCGS 1.3.0: nenhum arquivo do pacote lido nesta sessão (limitação registrada). Revisão própria nos eixos do CLAUDE.md:

| Eixo | Resultado |
| --- | --- |
| `code-review` | Uma só função para os sete pontos; motivos e códigos já existentes, nenhum novo |
| `security-audit` | Entrada de save não confiável: varredura da §3 e snapshot recebido intacto |
| `godot-gdscript-specialist`, `engine-reference/godot` | Função pura e tipada. Provado na 4.7.2: `==` entre texto e número, lista ou dicionário é erro de execução, e não `false` |

## 5. Pendências

Nenhuma nova. A PEND-REFAC011-01 fica **tratada** com a integração desta entrega.
