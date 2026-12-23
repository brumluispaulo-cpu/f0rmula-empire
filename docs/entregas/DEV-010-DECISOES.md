# DEV-010 — decisões aprovadas pelo criador

> [NOME-001](../NOME-001.md) · **Correspondência histórica.** O texto registra a nomenclatura da época. Hoje, o jogo é **Motorsport Empire** e a modalidade é **Fórmula Empire**. F3000 → Empire Bronze, F2000 → Empire Silver e F1000 → Empire Gold. Os nomes citados em evidências e decisões anteriores permanecem como registrados.

08/12/2026 — registro de aprovação expressa na conversa de coordenação.

| ID | Parâmetro | Decisão aprovada |
| --- | --- | --- |
| D01 | Versão do APK | 0.1.0; versionCode 1 |
| D02 | Nome exibido | Formula Empire Manager |
| D03 | Orientação | Horizontal fixa |
| D04 | Android mínimo | Android 10 / API 29 |
| D05 | Arquitetura | ARM64 (arm64-v8a) |
| D06 | Assinatura | Keystore de teste estável, fora do GitHub |
| D07 | Ícone e splash | Identidade aprovada, se os recursos estiverem disponíveis |
| D08 | Diagnóstico TEC-002.1 | Adiar integração |
| D09 | Teste físico | Obrigatório no aparelho do criador |

## Limites e pendências

Este registro não substitui a especificação DEV-010 nem autoriza por si só compilação, implementação ou merge. Decisões não abrangidas permanecem pendentes, inclusive applicationId definitivo, aceite das licenças do SDK quando necessário e tratamento de ausência dos recursos visuais. Não versionar keystore, senhas ou outros segredos. Preservar a identidade visual já aprovada; não inventar substitutos definitivos.

Consultar o relatório de prontidão do PR #45 e a auditoria do DEV-009 (PR #43). Antes do build, concluir a aprovação e integração do DEV-009, conferir CI na main, elaborar especificação DEV-010 e obter autorização operacional. O APK v0.1.0 é a fundação, não inclui corrida jogável. Manter os LABs e TEC-002.1 fora da integração desta entrega.

O teste físico e a verificação do APK devem ter evidências no relatório da entrega. Seguir docs/PROCEDIMENTO-PROTECAO-MAIN.md.
