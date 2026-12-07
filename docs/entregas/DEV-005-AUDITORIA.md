# DEV-005 — Parecer de auditoria técnica

Resultado final: **APROVADO TECNICAMENTE no escopo DEV-005** | Auditor: ChatGPT | Data: 07/12/2026
PR: [#14](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/14) | Branch: `dev/005-career-state` | Base: `main` @ `9d0a78a`
**Commit auditado (final): `e70a683`** (`e70a683115c4b4e6fdadfb9559b2f22b661dd19e`, DEV-005: correções C01–C03 da auditoria técnica (rodada 1))

O commit de providências documentais posterior ao auditado altera apenas documentação (`docs/`). Não muda código, testes, catálogos, cenas, configuração, presets, workflow, GDD nem arquitetura.

## Histórico das auditorias

| Rodada | Commit | Resultado | Registro |
| --- | --- | --- | --- |
| 1ª | `816368e` | **Correções solicitadas antes do merge.** Entrega consistente com o escopo; CI reportado verde (284/284, 4.707 asserções, smoke, catálogos, PCKs). Apontados C01–C03 e restrição da exceção do DEV-003-T10 | [Comentário 7487899511](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/14#issuecomment-7487899511) |
| 2ª | `e70a683` | **Aprovado tecnicamente no escopo DEV-005**, condicionado à integração autorizada pelo criador após o CI do SHA documental final. CI do PR (run 47864356360) confirmado success; 298/298, 4.801 asserções e 11 mutações registradas pelo executor | [Comentário 7489030033](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/14#issuecomment-7489030033) |

## Correções da 1ª rodada (aceitas na 2ª)

| ID | Correção | Situação | Observação do auditor |
| --- | --- | --- | --- |
| DEV-005-C01 | Atomicidade e reentrância | Aceita | A guarda abrange captura, manipulador, validador e rollback |
| DEV-005-C02 | RNG, snapshots e rollback | Aceita | Faixa do RNG, revalidação do snapshot, confronto pós-rollback e sorteio dentro do intervalo |
| DEV-005-C03 | Robustez do runner | Aceita | Status do `tee`, modo, timeout e evidência |
| DEV-003-T10 | Exceção da composição | Aceita | Restrita ao caminho exato `ui/composition/career_composition.gd` |

Detalhes, reprodução, mutações e testes: [DEV-005-RELATORIO.md](DEV-005-RELATORIO.md) §13.

## Ressalvas e recomendações

- **R-DEV005-03** (nova, registrada no parecer final; **não implementar agora**): numa etapa futura, fortalecer a igualdade estrutural da captura de RNG com **tipos exatos** e fazer **cópia defensiva da captura anterior**, para o caso de portas defeituosas. Hoje a comparação pós-rollback usa a igualdade de `Dictionary` do Godot, e a captura anterior é a devolvida pela porta, já validada como dado simples. Prazo: próxima entrega que tocar a sessão ou a porta RNG.
- **Proteção contra acidentes não é sandbox.** As garantias da API (DrawScope, fachada, reentrância) evitam vazamento e uso acidental. Elas não isolam código interno malicioso. Não confundir as duas coisas.

## Pendências preservadas

| ID | Pendência | Prazo |
| --- | --- | --- |
| R-DEV005-01 | Nome do rascunho aceita caracteres Unicode de formatação/bidi | DEV-006 (regra final de nome) |
| R-DEV005-02 | Limite de tamanho do snapshot antes da validação estrita | DEV-008 |
| R-DEV005-03 | Igualdade estrutural com tipos exatos e cópia defensiva da captura de RNG | Próxima entrega que tocar a sessão ou a porta RNG |
| R02 / R-DEV004-06 | Envelope genérico e saves | DEV-008 |
| R-DEV004-01 | Mensagens "Unexpected NUL character", sem supressão | Antes do DEV-010 |
| R-DEV004-02 a 05 | Conforme [DEV-004-AUDITORIA.md](DEV-004-AUDITORIA.md) | Conforme registrado |
| P01–P06 | Android: APK oficial (Gradle, API 29) e aparelho físico; TEC-001 independente | Até o DEV-010 |
| R06 / R07 | Conforme [DEV-002-AUDITORIA.md](DEV-002-AUDITORIA.md) | Conforme registrado |
| R-DEV003-01 a 04 | Conforme [DEV-003-AUDITORIA.md](DEV-003-AUDITORIA.md) | Conforme registrado |

Do DEV-002, R01, R03, R04 e R05 foram resolvidas nesta entrega, assim como a R-DEV004-07.

## Limitações

- **Declaradas pelo auditor:** revisão estática seletiva dos arquivos corrigidos, sem execução independente do Godot ou de build release, e sem merge ou alteração de código.
- **Declaradas pelo executor:**
  - build release não executado;
  - APK e Android físico pendentes até o DEV-010;
  - SHA-256 do zip CCGS não reconferido nas rodadas do DEV-005.

## Autorização

Providências autorizadas pelo criador em 07/12/2026:

1. Registrar este parecer.
2. Atualizar o relatório e a descrição do PR nº 14, preservando pendências e ressalvas.
3. Executar o CI no SHA documental final.
4. Integrar o PR nº 14 por *merge commit*, com o CI aprovado e sem alteração de código depois do SHA auditado.
5. Executar a regressão da `main` e informar os resultados.

O DEV-006 só começa depois da especificação técnica própria do ChatGPT, integrada, e com a `main` verde. TEC-001 e LABs não foram tocados.
