# DEV-006 — Parecer de auditoria técnica

Resultado final: **APROVADO TECNICAMENTE no escopo DEV-006** | Auditor: ChatGPT | Data: 07/12/2026
PR: [#19](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/19) | Branch: `dev/006-team-creation` | Base: `main` @ `f4955ad`, atualizada com `688f55b` (TEC-001)
**Commit auditado (final): `1e43f21`** (`1e43f210d8aaa5ed846d4c1f3d6942bfc51417e5`, "DEV-006: resíduo de C03 — bloqueio da tela durante falha de atualização")

O commit de providências documentais posterior ao auditado altera só documentação (`docs/`). Não muda código, testes, catálogos, cenas, configuração, presets, workflow, GDD, arquitetura, TEC-001 nem LABs.

## Histórico das auditorias

| Rodada | Commit | Resultado | Registro |
| --- | --- | --- | --- |
| 1ª | `2406cc8` | **Correções solicitadas antes da aprovação.** Construção atômica, cotação, ordem de IDs, custos, saldo, reconstrução e RNG coerentes. Apontadas C01 (política de nome), C02 (restauração v1 e diagnósticos) e C03 (falhas de consulta na UI) | [Comentário 7495447671](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/19#issuecomment-7495447671) |
| 2ª | `b7e1011` | **C01 e C02 aceitas; C03 substancialmente corrigida.** Restou bloquear navegação e alterações dependentes de dados durante falha de atualização | [Comentário 7496825806](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/19#issuecomment-7496825806) |
| 3ª (final) | `1e43f21` | **Aprovado tecnicamente no escopo DEV-006**, condicionado à autorização expressa do criador, ao CI verde no SHA documental final e à ausência de mudanças adicionais de código. CI do PR (run 47925882899) confirmado success; 343/343 testes e 5.865 asserções registrados pelo executor | [Comentário 7497285123](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/19#issuecomment-7497285123) |

## Correções

| ID | Correção | Situação | Observação do auditor |
| --- | --- | --- | --- |
| DEV-006-C01 | Política de nome: invisíveis e ignoráveis, conteúdo visível, contexto de marcas, seletores e tags | Aceita na 2ª rodada | Aceita no recorte documentado, sem promessa de detecção universal de spoofing |
| DEV-006-C02 | Incompatibilidade explícita de v1 e diagnósticos sem texto bruto | Aceita na 2ª rodada | — |
| DEV-006-C03 | Falha de consulta na UI sem sucesso falso nem nova constituição | Aceita na 3ª rodada | `data_ready` guarda navegação, patch, seleção, limpeza e confirmação. A falha remove controles antigos, fecha o diálogo e bloqueia a interação; o retry só relê e preserva o comando confirmado |

Detalhes, testes e mutações: [DEV-006-RELATORIO.md](DEV-006-RELATORIO.md) §12 e §13.

## Ressalvas e pendências preservadas

| ID | Pendência | Prazo |
| --- | --- | --- |
| Política Unicode | Limites declarados (homóglifos entre escritas, code points não atribuídos, uso privado, empilhamento de marcas); sem detecção universal de spoofing | Ressalva permanente; revisão se houver nova regra aprovada |
| R-DEV006-01 | Nomes do catálogo para uma carreira já criada aberta fora do fluxo (painel) | DEV-007 |
| R-DEV006-02 | Integridade do snapshot contra edição coerente de identidade | DEV-008 |
| R-DEV006-03 | Troca explícita do nome de rascunho v1 incompatível na carga física | DEV-008 |
| R-DEV005-02 | Limite de tamanho do snapshot antes da validação estrita | DEV-008 |
| R02 / R-DEV004-06 | Envelope genérico e saves | DEV-008 |
| R-DEV004-01 | Mensagens "Unexpected NUL character", sem supressão | Antes do DEV-010 |
| R-DEV004-02 a 05 | Conforme [DEV-004-AUDITORIA.md](DEV-004-AUDITORIA.md) | Conforme registrado |
| P01–P06 | Android: APK oficial e aparelho físico (infraestrutura TEC-001 integrada em `688f55b`; pendências Android conforme o relatório do TEC-001) | Até o DEV-010 |
| R06 / R07 | Conforme [DEV-002-AUDITORIA.md](DEV-002-AUDITORIA.md) | Conforme registrado |
| R-DEV003-01 a 04 | Conforme [DEV-003-AUDITORIA.md](DEV-003-AUDITORIA.md) | Conforme registrado |

Resolvidas no DEV-006: **R-DEV005-01** (regra final de nome) e **R-DEV005-03** (igualdade exata e cópia defensiva da captura de RNG).

## Limitações

- **Declaradas pelo auditor:** revisão estática seletiva de código, relatório e CI, sem execução do Godot e sem exame binário das capturas.
- **Declaradas pelo executor:**
  - build release não executado;
  - APK e Android físico pendentes até o DEV-010;
  - SHA-256 do zip CCGS não reconferido nas rodadas do DEV-006.

## Autorização

Providências autorizadas pelo criador em 07/12/2026:

1. Registrar este parecer.
2. Atualizar o relatório e a descrição do PR nº 19, preservando ressalvas e pendências.
3. Executar o CI no SHA documental final.
4. Integrar o PR nº 19 por *merge commit*, com o CI aprovado e sem alteração de código depois do SHA auditado.
5. Executar a regressão da `main` e informar os resultados.

O DEV-007 só começa depois da especificação técnica própria do ChatGPT. TEC-001 e LABs não foram tocados.
