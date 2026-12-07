# DEV-004 — Parecer de auditoria técnica

Resultado final: **APROVADO TECNICAMENTE** | Auditor: ChatGPT | Data: 07/12/2026
PR: [#9](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/9) | Branch: `dev/004-catalogs-validation` | Base: `main` @ `e3b5ee0`
**Commit auditado (final): `0e3fe1d`** (`0e3fe1ddba7cfbd90a7889b9de2816d432b2b63b`, DEV-004: correções C01–C04 da auditoria técnica (rodada 1))

O commit de providências documentais posterior ao auditado altera apenas documentação (`docs/`). Não muda código, testes, dados de catálogo, cenas, configuração, presets, GDD nem arquitetura.

## Histórico das auditorias

| Rodada | Commit | Resultado | Registro |
| --- | --- | --- | --- |
| 1ª | `b0a5029` | **Correções pontuais solicitadas, merge não autorizado.** CI aprovado (run 47796176339: smoke 12/12, 198/198 testes, 3.100 asserções; nove catálogos com 92 registros; validação e PCK bem-sucedidos). Escopo, dados aprovados, arquitetura, isolamento e adoção do REF-001 considerados satisfatórios. Apontados C01–C04 | [Comentário 7478585727](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/9#issuecomment-7478585727) |
| 2ª | `0e3fe1d` | **Aprovado tecnicamente.** Runs 47799253277 (PR) e 47799246047 (push) verdes: smoke 12/12, 220/220 testes, 3.333 asserções, nove catálogos com 92 registros; PCK dos dois presets Android, valor exato `TYPE_INT` 2500000000, cinco ofertas e controle negativo detectado. 22 testes novos com 233 asserções. Nenhum JSON aprovado alterado | [Comentário 7479289703](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/9#issuecomment-7479289703) |

## Correções obrigatórias da 1ª rodada (aceitas na 2ª)

| ID | Correção | Situação | Observação do auditor |
| --- | --- | --- | --- |
| DEV-004-C01 | Limite negativo do parser | Aceita | Comparação direta de inteiros nos dois sinais, incluindo INT64_MIN, casos limite e caminho do leitor |
| DEV-004-C02 | Limite de bytes em strings escapadas | Aceita | Contagem dos bytes brutos reais dos escapes; limites de chaves e valores; aspas excluídas |
| DEV-004-C03 | Invariantes do conjunto inicial e chaves | Aceita | Invariantes por versão: contagens, quatro instalações, níveis, entrada e cinco ofertas. Rejeição de versão desconhecida e de chaves não String nas fronteiras do leitor. **R02 resolvida somente para catálogos**: envelope genérico e saves não estão resolvidos |
| DEV-004-C04 | Evidência e robustez do PCK | Aceita | PCK dos dois presets, tipo e valor, controles positivo e negativo, logs, timeout e marcador de conclusão. A correção do sucesso falso fica dentro do escopo. **APK oficial/Gradle e Android físico NÃO validados** |

Reprodução e mutações foram documentadas pelo executor, e o auditor não as reexecutou de forma independente. Detalhes, evidências e testes: [DEV-004-RELATORIO.md](DEV-004-RELATORIO.md) §15.

## Pendências

| ID | Pendência | Prazo |
| --- | --- | --- |
| R-DEV004-01 | Investigar a origem das mensagens "Unicode parsing error … Unexpected NUL character" (presentes nos logs apesar do resumo de testes sem avisos), sem suprimi-las | Antes do DEV-010 |
| R-DEV004-02 | Funções acima de 40 linhas | Melhoria contínua |
| R-DEV004-03 | Leitura dos catálogos dentro do APK em aparelho físico | DEV-010 |
| R-DEV004-04 | Revisão de originalidade dos nomes autorais | Antes da publicação comercial |
| R-DEV004-05 | Listar vários erros de validação por execução | Quando necessário |
| R-DEV004-06 | Validação de chaves String no envelope genérico (`SchemaEnvelope`) | **Postergação aprovada para o DEV-008**, junto da R02 |
| R-DEV004-07 | Proteção por timeout e por erro de execução nas etapas 2–4 do runner | **DEV-005**, junto da revisão de R03/R05, sem ampliar o escopo agora |

Mantidas também:

- DEV-001: P01–P06 ([DEV-001-AUDITORIA.md](DEV-001-AUDITORIA.md)), com P05/P06 no DEV-010.
- DEV-002: R01–R07 ([DEV-002-AUDITORIA.md](DEV-002-AUDITORIA.md)). R01, R03, R04 e R05 no DEV-005; R02 resolvida só para catálogos, com saves no DEV-008; R06 e R07.
- DEV-003: R-DEV003-01 a 04 ([DEV-003-AUDITORIA.md](DEV-003-AUDITORIA.md)).

## REF-001

O SHA-256 do zip do CCGS não foi reconferido na rodada de correções: o executor usou a cópia extraída nesta sessão. Limitação registrada. Em novas sessões, conferir o zip quando disponível, sem executar hooks.

## Android

O APK oficial (Gradle, minSdk 29) e a validação em Android físico **não foram feitos** e continuam obrigatórios até o DEV-010. O `--export-pack` do preset Gradle valida apenas o conteúdo do PCK.

## Limitações declaradas pelo auditor

Revisão estática, testes e logs do CI. O auditor não executou Godot, PCK, mutações nem APK de forma independente, e não fez merge nem alteração de código.

## Autorização

Providências definidas no parecer da 2ª rodada e autorizadas pelo criador em 07/12/2026:

1. Registrar este parecer com o SHA auditado.
2. Atualizar o relatório e a descrição do PR nº 9, preservando as pendências.
3. Fazer um commit exclusivamente documental e executar o CI final.
4. Com o CI aprovado, integrar o PR nº 9 por *merge commit*.
5. Verificar o CI na `main` e informar o SHA do merge.

O DEV-005 não será iniciado sem especificação técnica registrada e integrada. Não há alteração de GDD, arquitetura, dados ou escopo.
