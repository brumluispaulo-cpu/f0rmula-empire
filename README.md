# Motorsport Empire

Manager de automobilismo estratégico para Android. A primeira modalidade é **Fórmula Empire**, com **Empire Bronze**, **Empire Silver** e **Empire Gold**. Consulte a [correspondência de nomes e o requisito da DEV-012](docs/NOME-001.md). Design, decisões e plano em [`docs/`](docs/).

Estado atual: **DEV-004 — catálogos mínimos e validação** (sem gameplay), sobre DEV-001/002/003. Catálogos: [`docs/CATALOGOS.md`](docs/CATALOGOS.md). Sistema visual: [`docs/SISTEMA-VISUAL.md`](docs/SISTEMA-VISUAL.md). Entregas em [`docs/entregas/`](docs/entregas/). Arquitetura e contratos: [`docs/CONTRATOS-TECNICOS.md`](docs/CONTRATOS-TECNICOS.md). Convenções: [`docs/PADROES-DE-CODIGO.md`](docs/PADROES-DE-CODIGO.md).

## Camadas

`core/` (contratos, valores, aplicação) ← `simulation/` (RNG determinístico, relógio lógico de 500 ms). `ui/` (tema, componentes e layout responsivo) usa apenas contratos e aplicação. `data/catalogs/v2/` guarda os 30 catálogos JSON vigentes (DEV-004, DEV-012 e CONT-001), lidos por `persistence/catalogs/` (adaptador somente leitura, sem saves); `data/catalogs/v1/` é só histórico, fora do pacote. `modules/`, `localization/`, `assets/` e o restante de `persistence/` estão reservados para entregas futuras. As dependências são verificadas automaticamente (`tools/dependency_checker.gd`).

## Toolchain

| Item | Versão | Fonte |
| --- | --- | --- |
| Godot Engine | 4.7.2-stable, edição padrão (GDScript) | https://godotengine.org/download/archive/4.7.2-stable/ — verificar SHA-512 em `SHA512-SUMS.txt` da release |
| Export templates | 4.7.2-stable (mesma release) | `Godot_v4.7.2-stable_export_templates.tpz` |
| JDK | OpenJDK 17 | https://adoptium.net/ ou pacote da distribuição |
| Android SDK | platform-tools, build-tools e plataforma conforme a documentação 4.7 | https://docs.godotengine.org/en/4.7/tutorials/export/exporting_for_android.html |

Renderizador: Compatibility (desktop e mobile). Orientação: paisagem. Viewport base: 1280x720.

## Executar no desktop

```bash
godot --path .                 # abre o jogo (cena ui/boot/boot.tscn)
godot --path . --editor        # abre o editor
```

## Testes headless

```bash
GODOT=/caminho/do/binario tools/run_tests.sh      # importação + smoke + testes + catálogos + PCK
# ou etapa por etapa:
godot --headless --path . --editor --import --quit
godot --headless --path . --script res://tests/smoke/bootstrap_test.gd   # exit 0 = sucesso
godot --headless --path . --script res://tests/run_tests.gd              # exit 0 = sucesso
```

O workflow `.github/workflows/smoke.yml` (job `smoke`) executa no GitHub Actions o `tools/run_tests.sh`, os testes das ferramentas Android (parte simulada, com shellcheck) e os testes do validador de arte. Ele roda uma vez por commit: no PR aberto e na `main`; em branch sem PR, só pelo disparo manual (`workflow_dispatch`). Os testes das ferramentas Android e os de arte não precisam do Godot nem do SDK:

```bash
tools/android/tests/test_android_tools.sh
python3 -B -m unittest discover -s tools/art/tests -v
```

## Vitrine de componentes (DEV-003, somente teste)

```bash
godot --path . --resolution 1600x720 res://tests/fixtures/ui_preview/ui_preview.tscn
GODOT=godot tools/capture_ui_preview.sh docs/entregas/evidencias   # capturas reais
```

## Exportar APK Android (debug)

1. Instalar os export templates 4.7.2 (Editor → Manage Export Templates).
2. Em Editor Settings → Export → Android, informar o caminho do JDK 17 e do Android SDK. O keystore de debug fica fora do repositório (configuração do editor ou variáveis `GODOT_ANDROID_KEYSTORE_DEBUG_*`).
3. Presets em `export_presets.cfg` (sem segredos):
   - **Android Debug (Gradle, API 29)** — preset de referência: Gradle Build, `min_sdk` 29 (Android 10), arm64-v8a, sem permissões. Exige *Project → Install Android Build Template* e SDK completo com acesso à internet para o Gradle.
   - **Android Debug (template, teste rapido)** — sem Gradle, usa o APK-template oficial; serve para testar a abertura rapidamente. O Godot não permite alterar o `min_sdk` sem Gradle, então este APK fica com o mínimo do template (API 24).

```bash
godot --headless --path . --install-android-build-template \
  --export-debug "Android Debug (Gradle, API 29)" build/android/formula1000-dev-debug-gradle.apk
godot --headless --path . \
  --export-debug "Android Debug (template, teste rapido)" build/android/formula1000-dev-debug-template.apk
```

`applicationId`: `com.motorsportempire.manager` (DEV-010, decisão D1-b do criador de 20/12/2026; substitui o provisório `dev.formula1000.bootstrap`, que vira outro aplicativo e não migra dados). Nenhuma assinatura de produção é configurada.
