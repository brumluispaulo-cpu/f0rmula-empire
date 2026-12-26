# tools/android/ — exportação Android oficial (TEC-001)

Ferramentas de infraestrutura para gerar e verificar o APK de teste com o preset **`Android Debug (Gradle, API 29)`**. O preset e o projeto não são alterados.

Os scripts ficam fora do APK, porque o preset exclui `tools/*`, e nada do runtime os referencia. Manual completo: [`docs/tech/ANDROID-BUILD-MANUAL.md`](../../docs/tech/ANDROID-BUILD-MANUAL.md). Relatório: [`docs/tech/TEC-001-RELATORIO.md`](../../docs/tech/TEC-001-RELATORIO.md).

| Script | Função | Saída |
| --- | --- | --- |
| `android_doctor.sh` | Diagnóstico somente leitura. Verifica Godot 4.7.2, templates com versões e wrapper do Gradle, SHA-256 fixado do binário do Godot, dos templates e da distribuição do Gradle, `GRADLE_USER_HOME` sem init scripts nem `gradle.properties`, OpenJDK 17, SDK, preset e projeto, disco, rede e KVM | 0 pronto · 1 há FALTA · 2 uso |
| `android_setup.sh` | Preparação reproduzível fora do repositório: templates oficiais (SHA-512 do `.tpz` e SHA-256 de cada arquivo), distribuição do Gradle (SHA-256 oficial), cmdline-tools (SHA-256 e SHA-1) e pacotes do SDK. Os pacotes só são instalados com `--accept-android-sdk-licenses` | 0 · 1 · 2 |
| `build_android_apk.sh` | Caminhos validados antes de escrever; integridade das entradas em cópias privadas **antes** de executar; template instalado na cópia com o wrapper apontando para a distribuição local conferida (`distributionSha256Sum`); exportação com editor isolado; verificação; staging privado e publicação atômica num diretório **novo** (APK, `.sha256`, `build-info.txt` com commit e árvore limpa/suja, manifesto da fonte, `SHA256SUMS`, logs). Falha publica só logs e `RESULTADO.txt` | 0 · 2 uso/saída existente · 3 ambiente/config/caminho · 4 compilação · 5 APK não conforme · 6 repositório alterado · 7 integridade |
| `verify_android_apk.sh` | Verifica um APK: assinatura, pacote, minSdk 29, só arm64-v8a, nenhuma permissão, paisagem, GLES 3 com `gl_compatibility`, ≤ 250 MB, SHA-256, páginas de 16 KB (aviso), catálogos idênticos ao repositório e leitura dos 306 registros da v2 pelo leitor de produção | 0 conforme · 1 · 2 |
| `device_smoke_test.sh` | Instala e abre o APK num aparelho conectado por adb, em fases separadas. Limite de tempo e código conferido em cada chamada; exige API ≥ 29 e arm64-v8a; confere o SHA-256 do APK instalado; encerra o processo antigo, espera um PID novo e estável; lê o logcat só da janela desde a abertura (sem apagá-lo), recortado pelo PID e pelo pacote. Evidência anonimizada em `evidencia/`; dados brutos em `privado/` | 0 abertura OK · 1 falha (instalação ou abertura) · 2 uso · 3 sem adb, aparelho ou resposta |
| `android_common.sh` | Versões fixadas (template 4.7.2), requisitos e funções comuns | carregado com `source` |
| `tests/test_android_tools.sh` | Testes das ferramentas: parte simulada sem rede e sem SDK; parte de integração com `F1000_ANDROID_INTEGRATION=1` | 0 · 1 |

Uso rápido (Linux):

```bash
export GODOT=/caminho/Godot_v4.7.2-stable_linux.x86_64
export JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
export ANDROID_SDK_ROOT=$HOME/.cache/f1000-android/sdk
tools/android/android_setup.sh --accept-android-sdk-licenses   # uma vez; aceita as licenças do SDK
tools/android/android_doctor.sh
tools/android/build_android_apk.sh                             # APK em ~/.cache/f1000-android/out/<data>-<pid>/ (sempre nova)
tools/android/tests/test_android_tools.sh
tools/android/device_smoke_test.sh ~/.cache/f1000-android/out/<data>/formula1000-dev-debug-gradle.apk   # aparelho via USB
```

**Atenção (proposta TEC-001-PROP-01).** O `.gitignore` da raiz tem a linha `android/`, que também casa com `tools/android/`. Os arquivos desta pasta foram adicionados com `git add -f`. Um arquivo **novo** aqui precisa do mesmo `git add -f` enquanto a proposta de ancorar a regra em `/android/` não for aprovada.

**Segurança:**
- `verify_android_apk.sh` monta os `assets/` do APK num projeto vazio e executa os scripts do leitor **que estão no APK**. É isso que prova o pacote. Use-o só com APKs produzidos por `build_android_apk.sh`.
- Nenhum script grava SDK, cache, keystore, APK ou credencial no repositório. O build recusa diretórios de trabalho, saída, `GRADLE_USER_HOME` e keystore dentro dele, inclusive por symlink ou caminho ainda inexistente.
- Os checksums fixados ficam em `android_common.sh`. As variáveis `F1000_*_SHA256` que os sobrescrevem existem só para os testes; o diagnóstico emite AVISO e o `build-info.txt` registra quais foram sobrescritas.
- `device_smoke_test.sh` nunca deve ter a pasta `privado/` versionada: ela tem o serial do aparelho e linhas de logcat de outros apps.
