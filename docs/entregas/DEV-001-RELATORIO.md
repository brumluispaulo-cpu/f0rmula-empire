# DEV-001 — Relatório de implementação

> [NOME-001](../NOME-001.md) · **Correspondência histórica.** O texto registra a nomenclatura da época. Hoje, o jogo é **Motorsport Empire** e a modalidade é **Fórmula Empire**. F3000 → Empire Bronze, F2000 → Empire Silver e F1000 → Empire Gold. Os nomes citados em evidências e decisões anteriores permanecem como registrados.

Status: **APROVADO COM RESSALVAS** pela auditoria técnica de 06/12/2026 (commit auditado `2377db9`, parecer em [DEV-001-AUDITORIA.md](DEV-001-AUDITORIA.md)) | Alvo: v0.1.0 | Data: 06/12/2026
Status original na entrega: IMPLEMENTADO PARCIALMENTE — aguardando auditoria técnica
Branch: `dev/001-godot-bootstrap` | Base: `main` @ `16ffd0778cb9c43befa3c294189025dd50454350`
Executor: Claude. Nenhuma alteração no GDD, no registro de decisões ou em parâmetros aprovados.

## Resumo

Base executável mínima em Godot 4.7.2-stable, GDScript e Compatibility, sem gameplay. A cena raiz (`ui/boot/boot.tscn`) exibe "Fórmula 1000 — DEV-001 / Fundação em desenvolvimento" sobre o fundo #111827 (paleta 027.03). Não há menus, simulação, persistência, rede nem conta. A entrega inclui um smoke test headless, as pastas da arquitetura aprovada (cada uma com README de responsabilidade), um `.gitignore` para cache, builds e credenciais, dois presets Android sem segredos e um workflow de CI.

## Toolchain efetivamente usada (ambiente de execução Linux x86_64)

| Item | Versão | Origem / verificação |
| --- | --- | --- |
| Godot | 4.7.2.stable.official.ed1daf0bf | GitHub release `4.7.2-stable`; SHA-512 conferido com `SHA512-SUMS.txt` (OK) |
| Export templates | 4.7.2.stable | `Godot_v4.7.2-stable_export_templates.tpz`, SHA-512 conferido (OK) |
| JDK | OpenJDK 17.0.21.1 | pacote Ubuntu 24.04 `openjdk-17-jdk-headless` |
| Android SDK oficial | **não instalado** | `dl.google.com`, `maven.google.com` e `services.gradle.org` estão bloqueados pelo proxy do ambiente (HTTP 403) |
| Substituto provisório (somente APK debug sem Gradle) | apksigner 0.9 (31.0.2), zipalign, adb 1.0.41 (platform-tools 28.0.2) | pacotes Ubuntu `apksigner`, `zipalign`, `adb` — **não é o SDK oficial**; usar o SDK do Google na máquina do criador/CI |

## Decisões técnicas delegadas

- **Viewport 1280x720** com `stretch=canvas_items` e `aspect=expand`: é a escolha técnica inicial; o layout responsivo vem depois (DEV-003).
- **Orientação paisagem**: `display/window/handheld/orientation=0` (landscape).
- **Dois presets Android.** No Godot 4.7, o `min_sdk` só pode ser alterado com Gradle Build (o editor responde: *"Min SDK" can only be overridden when "Use Gradle Build" is enabled*). Por isso:
  - `Android Debug (Gradle, API 29)` é o preset de referência: Gradle, min SDK 29, arm64-v8a, sem permissões.
  - `Android Debug (template, teste rapido)` não usa Gradle. O APK sai com o min SDK do template oficial (24). Serve apenas para teste rápido de abertura.
- **ABIs**: arm64-v8a é o alvo inicial. armeabi-v7a (aparelhos 32 bits) e x86_64 (emuladores) foram avaliados, mas ficam desativados até a decisão de compatibilidade da versão. Ativar armeabi-v7a aumenta o APK em cerca de 20 a 30 MB.
- **applicationId provisório**: `dev.formula1000.bootstrap`. É reversível e precisa ser definido e verificado antes de qualquer distribuição.
- **Versão do app**: `0.0.1-dev.1`, versionCode 1 (SemVer do app, separado do GDD).
- **Texto de estado fixo no código**: as traduções pt-BR/en chegam no DEV-009.
- **Tipografia**: fonte padrão embutida do Godot. Não há fonte nem marca de terceiros.
- Pastas `core`, `simulation`, `modules`, `data`, `assets`, `localization` e `persistence` contêm apenas um README com a responsabilidade e a entrega que vai preenchê-las. Não há código simulado.

## Testes (resultados reais)

| # | Teste | Comando | Esperado | Obtido | Status |
| --- | --- | --- | --- | --- | --- |
| T1 | Importação headless | `godot --headless --path . --editor --import --quit` | exit 0, sem erro de parsing | exit 0, nenhum ERROR/WARNING | APROVADO |
| T2 | Smoke test | `godot --headless --path . --script res://tests/smoke/bootstrap_test.gd` | exit 0, 12 verificações OK | exit 0, 12/12 OK | APROVADO |
| T3 | Smoke negativo (texto alterado temporariamente e depois restaurado) | idem | exit ≠ 0 | exit 1, `FAIL texto de estado` | APROVADO |
| T4 | Execução da cena principal | `godot --headless --path . --quit-after 30` | exit 0, sem erros | exit 0, sem erros | APROVADO |
| T5 | Abertura desktop com renderização real | `xvfb-run godot --path . --rendering-driver opengl3` + captura de tela | Compatibility/OpenGL, texto visível | `gl_compatibility`/`opengl3` (Mesa llvmpipe), 1280x720, texto renderizado corretamente; único erro: ALSA sem dispositivo de áudio no servidor (fallback dummy) | APROVADO (GPU de software) |
| T6 | `tools/run_smoke.sh` a partir de `.godot/` limpo | `GODOT=godot tools/run_smoke.sh` | exit 0 | exit 0 | APROVADO |
| T7 | Exportação APK debug sem Gradle | `--export-debug "Android Debug (template, teste rapido)"` | APK assinado | APK de 27 MB gerado; `apksigner verify`: v2+v3 OK; pacote `dev.formula1000.bootstrap`; minSdk 24, targetSdk 36; permissões: nenhuma; `lib/arm64-v8a` apenas; atividade principal com screenOrientation 0 (paisagem); SHA-256 `c90548ea6e7f41443723f10281fc6924196801fd1098ed4176f5bec1ed7c4729` | APROVADO com ressalva (minSdk 24, não 29) |
| T8 | Exportação APK debug com Gradle (API 29) | `--install-android-build-template --export-debug "Android Debug (Gradle, API 29)"` | APK minSdk 29 | Falhou: o Gradle wrapper não baixa `gradle-8.11.1-bin.zip` (proxy 403) | FALHOU (bloqueio de ambiente) |
| T9 | Instalação/abertura em Android real | APK `formula1000-dev-debug-template.apk` instalado manualmente pelo criador | abre e exibe o status | realme 14 5G (RMX5070), realme UI 7, software RMX5070_16.0.5.1310 (Android 16, inferido pela versão da realme UI): instalou, abriu em paisagem, exibiu fundo #111827 e o texto de estado. Evidência: `evidencias/DEV-001-android-realme14.jpg` | APROVADO (1 aparelho, faixa não classificada) |
| T10 | CI GitHub Actions (`smoke.yml`) | push/PR | job verde | `smoke` com sucesso nos eventos push e pull_request (commit beec0ac) | APROVADO |

Observação: o certificado que assinou o APK de debug é a chave de debug padrão do Godot (CN=Godot). Nenhuma chave ou senha foi versionada.

## Aceite

- A01 — APROVADO (T1).
- A02 — APROVADO (T2, T3, T4).
- A03 — APROVADO: `rendering_method` e `rendering_method.mobile` = `gl_compatibility`; orientação paisagem (T2, T5).
- A04 — APROVADO: estrutura, README e `tools/run_smoke.sh` reproduzíveis; `.gitignore` exclui `.godot/`, builds, APK, keystores e `export_credentials.cfg`.
- A05 — PARCIAL: a configuração API 29 está no preset Gradle e documentada, mas a exportação Gradle falhou por bloqueio de rede (T8). O APK de teste realmente gerado tem minSdk 24. A instalação e a abertura em Android real foram aprovadas (T9), mas com o APK de minSdk 24.
- A06 — APROVADO: nenhuma funcionalidade futura apresentada; GDD e regras inalterados.
- A07 — registrado no PR (diff, commit, link). Sem merge na main.

## Pendências e riscos

A auditoria formalizou as pendências, com critérios de resolução e prazos, como DEV-001-P01 a P05 em [DEV-001-AUDITORIA.md](DEV-001-AUDITORIA.md). Correspondência: item 1 → P01 (prioridade alta, obrigatória até DEV-010); item 2 → P01/P05; item 3 → P02 ([procedimento manual](../PROCEDIMENTO-PROTECAO-MAIN.md)); item 4 → P03; item 5 → P04. O APK minSdk 24 está autorizado só para testes internos e não é o APK oficial da fundação. Lista original:


1. Exportar o preset `Android Debug (Gradle, API 29)` num ambiente com o SDK oficial e internet. Confirmar minSdk 29 e as versões de build-tools e plataforma exigidas pelo 4.7.
2. Repetir T9 com o APK do preset Gradle (minSdk 29) e, depois, nas três faixas Android do 029F.
3. Proteção da branch `main`: não verificada nem configurada por este executor.
4. O targetSdk 36 vem do template 4.7.2. Confirmar contra os requisitos de distribuição vigentes antes de publicar.
5. O applicationId e o nome do pacote são provisórios.
6. A paleta foi usada só no fundo e no texto da cena de status; o tema centralizado é do DEV-003.
