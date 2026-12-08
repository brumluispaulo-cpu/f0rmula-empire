# DEV-008 — Parecer de auditoria técnica

Resultado final: **APROVADO TECNICAMENTE no escopo DEV-008** | Auditor: ChatGPT | Data: 08/12/2026
PR: [#36](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/36) | Branch: `dev/008-local-saves` | Base: `main` @ `92af482` (mesclada com `8fb8409`, TEC-003)
**Commit auditado (final): `9031bfd`** (`9031bfd97ffb5d815b38be5695dfbe84b26b4ccd`)
Especificação: PR nº 35, integrado em `92af482` com autorização do criador.

O commit de providências documentais posterior ao auditado altera só `docs/`.

## Histórico das auditorias

| Rodada | Commit | Resultado | Registro |
| --- | --- | --- | --- |
| 1ª | `5b6ecdc` | **Correções dirigidas C01–C04:** incompatibilidade em qualquer cópia e colisões, ordem incerta e `commit_unverified`, identidade e confirmação tardia, limites simétricos, retenção e DEFLATE | [Comentário 7519714117](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/36#issuecomment-7519714117) |
| 2ª | `a3695ab` | **C01–C04 atendidas.** Resíduos C05 (DTO compacto, falha entre varredura e releitura) e C06 (incerteza persistente, erros na tela de slots) | [Comentário 7521618602](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/36#issuecomment-7521618602) |
| 3ª (final) | `9031bfd` | **Aprovado tecnicamente para integração**, mediante autorização do criador. CI 48098999715 success; 424 testes e 8.551 asserções relatados; 10 mutações dirigidas | [Comentário 7526262993](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/36#issuecomment-7526262993) |

Detalhes, testes e mutações: [DEV-008-RELATORIO.md](DEV-008-RELATORIO.md) §12 e §13.

## Ressalvas e pendências preservadas

| ID | Pendência | Prazo |
| --- | --- | --- |
| R-DEV008-01 | Durabilidade no Android físico: rename em armazenamento interno, perda de energia sem fsync, nenhuma gravação ao ir para segundo plano ou fechar | DEV-010 |
| R-DEV008-02 | Saída e troca de carreira devem pedir confirmação enquanto houver estado indeterminado, mesmo que o snapshot pendente coincida com a referência anterior (`is_dirty` hoje compara snapshots); o estado indeterminado deve continuar visível | DEV-010 |
| R-DEV008-03 | Migração v1 reconciliada e comportamento no Android | DEV-010 |
| R-DEV008-04 | Desempenho real da listagem de slots no Android | DEV-010 |
| R-DEV008-05 | Único escritor e namespace privado: a releitura da candidata verifica a ordem, mas não prova a identidade dos bytes contra escrita externa concorrente; não se afirma robustez a alterações simultâneas | Premissa registrada |
| R-DEV006-02 | Integridade não autentica contra adulteração deliberada com hashes refeitos; DEFLATE aceita bytes inertes nesse caso (documentado) | Premissa registrada |
| applicationId | Compatibilidade e identidade comercial definitiva | Decisão do criador, antes da publicação |
| — | Preservar cópias de backup e incompatíveis; sem APK intermediário | Permanente |

**Limitação declarada pelo auditor:** revisão estática seletiva, sem reexecução independente e sem inspeção física.

## Autorização

Merge do PR nº 36 autorizado pelo criador em 08/12/2026, após CI aprovado. Branches experimentais (TEC e LAB) não foram misturadas.
