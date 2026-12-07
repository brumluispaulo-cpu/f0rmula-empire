# DEV-001 — Parecer de auditoria técnica

Resultado: **APROVADO COM RESSALVAS** | Auditor: ChatGPT | Data: 06/12/2026
PR: [#1](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/1) | Branch: `dev/001-godot-bootstrap` | Base: `16ffd0778cb9c43befa3c294189025dd50454350`
**Commit auditado: `2377db9`** (`2377db9` docs(dev-001): registrar teste em Android real (realme 14 5G) e CI)

O commit de providências (documental) posterior ao auditado não altera código, configuração, GDD nem arquitetura.

## Escopo confirmado pela auditoria

Diff, configurações, conformidade com o escopo do DEV-001 e resultado do GitHub Actions no commit final, incluindo as 12 verificações do smoke test.

## Decisões autorizadas

1. A01, A02, A03, A04, A06 e A07 aceitos, observados os ajustes documentais abaixo.
2. A05 aceito **parcialmente**. O requisito de Android mínimo API 29 (029F.01) não foi alterado.
3. Registrada a dívida técnica **DEV-001-P01 — Exportação Android Gradle API 29**, de prioridade alta.
4. O APK sem Gradle (minSdk 24) fica autorizado **exclusivamente para testes internos**. Ele não é o APK oficial da fundação.
5. Ficam mantidos Godot 4.7.2-stable, GDScript, Compatibility e as demais decisões aprovadas.

## Pendências registradas

| ID | Descrição | Prioridade | Critério de resolução | Prazo |
| --- | --- | --- | --- | --- |
| DEV-001-P01 | Exportação Android com Gradle e minSdk 29 | Alta | Preset `Android Debug (Gradle, API 29)` exportado com o SDK Android oficial e a versão do Gradle exigida pelo template 4.7.2. O APK gerado precisa declarar minSdk 29, apenas arm64-v8a e nenhuma permissão. Instalar e abrir em Android real. Registrar versões de SDK/build-tools/Gradle, SHA-256 do APK e resultado | Obrigatório até DEV-010; preferencialmente antes |
| DEV-001-P02 | Proteção da `main` | Média | Enquanto a proteção automática estiver indisponível, seguir [PROCEDIMENTO-PROTECAO-MAIN.md](../PROCEDIMENTO-PROTECAO-MAIN.md) a cada integração. Ativar a proteção automática se o plano do repositório passar a permitir | Contínuo; reavaliar até DEV-010 |
| DEV-001-P03 | targetSdk 36 herdado do template 4.7.2 | Baixa | Confirmar contra os requisitos de distribuição vigentes | Antes de qualquer distribuição (1.0.0) |
| DEV-001-P04 | applicationId provisório `dev.formula1000.bootstrap` | Baixa | Definir e verificar o identificador definitivo, com aprovação do criador | Antes de qualquer distribuição (1.0.0) |
| DEV-001-P05 | Testes nas três faixas Android do 029F.20 | Média | Repetir abertura com o APK minSdk 29 em aparelhos básico, intermediário e avançado | Até DEV-010 (APK da fundação) |
| DEV-001-P06 | Validação específica em Android 10 (API 29) | Alta | O APK oficial (minSdk 29, item P01) precisa ser instalado e aberto em um aparelho ou emulador com **Android 10 / API 29**, o mínimo aprovado. Registrar aparelho, build do sistema e resultado. Este item deve constar da especificação e do aceite do DEV-010 | DEV-010 (determinação do criador, 06/12/2026) |

## Providências antes do merge

| Providência | Situação |
| --- | --- |
| Criar este parecer (`DEV-001-AUDITORIA.md`) | Feito |
| Atualizar o relatório para APROVADO COM RESSALVAS, preservando os resultados originais | Feito |
| Registrar pendências, critérios e prazos | Feito (tabela acima) |
| Atualizar a descrição do PR com o teste no realme 14 5G | Feito |
| Registrar o SHA auditado | Feito (`2377db9`) |
| Formalizar o procedimento manual de proteção da `main` | Feito ([PROCEDIMENTO-PROTECAO-MAIN.md](../PROCEDIMENTO-PROTECAO-MAIN.md)) |
| Não alterar parâmetros aprovados, GDD ou arquitetura | Cumprido |
| Executar novamente o CI após o commit documental | Ver o PR |

## Autorização de merge

Autorização operacional do criador (06/12/2026): merge do PR nº 1 na `main` com *merge commit*, conforme o procedimento de proteção. Pendências preservadas. A validação em Android 10 (API 29) entra no DEV-010 (P06).


O merge está tecnicamente autorizado, condicionado a três pontos: providências concluídas, CI aprovado no novo commit e autorização operacional do criador. Depois do merge, verificar a `main` e informar SHA do merge, resultado final do CI, documentos atualizados, pendências registradas e estado do repositório.

Não iniciar a programação do DEV-002 até que sua especificação técnica seja elaborada, registrada e encaminhada pelo ChatGPT. Não ampliar o escopo do DEV-001.
