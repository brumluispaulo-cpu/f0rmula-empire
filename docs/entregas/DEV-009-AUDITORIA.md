# DEV-009 — Parecer de auditoria técnica

> [NOME-001](../NOME-001.md) · **Correspondência histórica.** O texto registra a nomenclatura da época. Hoje, o jogo é **Motorsport Empire** e a modalidade é **Fórmula Empire**. F3000 → Empire Bronze, F2000 → Empire Silver e F1000 → Empire Gold. Os nomes citados em evidências e decisões anteriores permanecem como registrados.

Resultado final: **FAVORÁVEL À INTEGRAÇÃO no escopo DEV-009; autorizado e integrado em 20/12/2026 (merge `2ca301c`)** | Auditor final: FEM-CDX (Codex), AUD-DEV-009-R2 | Data: 09/12/2026
PR: [#43](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/43) | Branch: `dev/009-settings` | Base: `main` @ `1cff3aa` (`1cff3aa8c739a1915582a625268d15b18a5e3f9a`: DEV-008 em `b0bf6ae` e especificação DEV-009, PR nº 41)
**Commit auditado (final): `e1eeebf`** (`e1eeebf8c95d69f8b7dbdae32d85c7be6119b350`)
Parecer final: [PR nº 65](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/65), [`docs/auditorias/AUD-DEV-009-R2.md`](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/780deda1c96b7722db2d3086ab32b8184fae254b/docs/auditorias/AUD-DEV-009-R2.md) (SHA do documento `780deda`)

O commit posterior ao auditado que registra este parecer altera só `docs/`. Todo arquivo fora de `docs/` é idêntico ao de `e1eeebf`; a conferência está no comentário de registro do PR nº 43.

## Histórico das auditorias

| Rodada | Commit | Resultado | Registro |
| --- | --- | --- | --- |
| 1ª (ChatGPT) | `64ed51f` | **Ajustes dirigidos C01–C03:** preservação de versão desconhecida e rejeitados na gravação, resultado da tentativa atual, opção temporária após erro de IO | [Comentário 7530399496](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/43#issuecomment-7530399496) |
| 2ª (ChatGPT) | `6d5720e` | **C01–C03 atendidas**; aprovado tecnicamente, com ressalvas e pedido de registro neste documento. Revisão estática seletiva | [Comentário 7532400953](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/43#issuecomment-7532400953) |
| Final independente (FEM-CDX) | `6d5720e` | **Ajuste antes do merge, A01–A02:** apresentação do estado após falha de leitura/gravação e retomada de Aplicar. Execução independente 461/10.044 | [PR nº 59](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/59), `DEV-009-AUDITORIA-FINAL.md` |
| Final R2 (FEM-CDX) | `e1eeebf` | **Favorável à integração**, mediante autorização. A01–A02 reproduzidas no controle e corrigidas no HEAD; regressão 465/465, 10.132 asserções; T02–T07 41/41, 1.370 asserções; PCK dos dois presets e controle negativo aprovados | [PR nº 65](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/65) |

CI no SHA auditado: `smoke` success no [push 48226351462](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/actions/runs/48226351462) e no [pull_request 48226360270](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/actions/runs/48226360270).

Detalhes, testes e mutações do executor: [DEV-009-RELATORIO.md](DEV-009-RELATORIO.md) §8, §10 e §11.

## Ressalvas e pendências preservadas

| ID | Pendência | Prazo |
| --- | --- | --- |
| R-DEV009-01 | 30/60 FPS, consumo, volumes e tamanhos de texto em aparelho Android físico; nenhuma meta de FPS ou RAM afirmada | DEV-010 |
| R-DEV009-02 | Durabilidade do arquivo de preferências sem fsync e rename no armazenamento interno (mesma classe de R-DEV008-01) | DEV-010 |
| R-DEV009-03 | Cursor, IME e colagem com troca de idioma no aparelho | DEV-010 |
| R-DEV009-04 | Aplicar a identidade "Fórmula Empire Manager" (nome, ícone, splash, `applicationId`) a partir dos textos de marca centralizados, texto do relatório. A grafia do APK v0.1.0 segue o que o DEV-010 fixar (o AUD-DEV-009-R2 cita `Formula Empire Manager`) | DEV-010, com registro normativo do criador |
| R-DEV009-05 | Subtítulo da criação usa o ID provisório da categoria | Decisão do criador |
| R-DEV009-06 | Nomes próprios com `nameEn` igual ao português, por decisão dos dados oficiais | Registrado |
| Ressalva rodada 2 | Anterior incompatível fica sem backup válido; recusa conservadora com três rejeitados ou arquivo acima do limite de preservação | Premissa registrada |
| Ressalva rodada 2 | Único escritor e namespace privado, sem garantia de fsync | Premissa registrada |
| Diagnóstico R2 | 21 instâncias ObjectDB e 11 recursos em uso no encerramento da suíte completa, mesmas contagens no controle `6d5720e`; sem agravamento por A01/A02 | Registrado |
| — | Integração visual futura (VIS-001) sobre menu, criação e textos deve partir de base que inclua o DEV-009 ou declarar a dependência | Permanente até VIS-001 |
| — | Sem APK intermediário; não iniciar DEV-010 sem especificação e autorização | Permanente |

**Limitações declaradas pelos auditores:** rodadas 1 e 2 com revisão estática seletiva. As auditorias finais (#59, #65) executaram a suíte e reproduções independentes em Linux headless, com falhas injetadas, sem aparelho Android, IME, fsync, perda de energia ou uso concorrente.

## Autorização

**Autorizado pelo criador em 20/12/2026 e integrado.**

| Item | Registro |
| --- | --- |
| Autorização | Expressa do criador, 20/12/2026, para o HEAD `bdae0d77d2003b6214c789fe798d8ff81ff56750` com base em `1cff3aa`, ambos conferidos antes do merge |
| CI no HEAD antes do merge | [50630239023](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/actions/runs/50630239023) (`workflow_dispatch`, 20/12): success, 465/465 testes, 10.132 asserções |
| Merge | Merge commit (sem squash e sem rebase) [`2ca301c9b35efb929cfdec07093ff7ba5807f7fd`](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/commit/2ca301c9b35efb929cfdec07093ff7ba5807f7fd), pais `1cff3aa` e `bdae0d7` |
| CI na `main` | [50633017343](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/actions/runs/50633017343) (push em `2ca301c`): success, 465/465 testes, 10.132 asserções, smoke, 92 registros, PCK dos dois presets e controle negativo. Diagnóstico de encerramento com as contagens já registradas (21/11) |
| Registro no PR | [#issuecomment-7887829918](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/43#issuecomment-7887829918) |

As ressalvas e pendências acima continuam valendo. Não houve APK, e o DEV-010 não foi iniciado.
