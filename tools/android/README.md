# tools/android/ — exportação Android oficial (TEC-001)

Ferramentas de infraestrutura para gerar e verificar o APK de teste com o preset **`Android Debug (Gradle, API 29)`**. O preset e o projeto não são alterados.

Os scripts ficam fora do APK, porque o preset exclui `tools/*`, e nada do runtime os referencia. Manual completo: [`docs/tech/ANDROID-BUILD-MANUAL.md`](../../docs/tech/ANDROID-BUILD-MANUAL.md). Relatório: [`docs/tech/TEC-001-RELATORIO.md`](../../docs/tech/TEC-001-RELATORIO.md).

| Script | Função | Saída |
| --- | --- | --- |
| `android_doctor.sh` | Diagnóstico somente leitura. Verifica Godot 4.7.2, templates com versões e wrapper do Gradle, OpenJDK 17, SDK, preset e projeto, disco, rede e KVM | 0 pronto · 1 há FALTA · 2 uso |
| `android_setup.sh` | Preparação reproduzível fora do repositório: templates oficiais (SHA-512), cmdline-tools (SHA-256 e SHA-1) e pacotes do SDK. Os pacotes só são instalados com `--accept-android-sdk-licenses` | 0 · 1 · 2 |
| `build_android_apk.sh` | Diagnóstico, cópia temporária do projeto, editor isolado, exportação Gradle, conferência da distribuição do Gradle e verificação do APK. Gera APK, SHA-256, `build-info.txt` e logs completos | 0 · 2 uso · 3 ambiente/config · 4 compilação · 5 APK não conforme · 6 repositório alterado · 7 integridade do Gradle |
| `verify_android_apk.sh` | Verifica um APK: assinatura, pacote, minSdk 29, só arm64-v8a, nenhuma permissão, paisagem, GLES 3 com `gl_compatibility`, ≤ 250 MB, SHA-256, páginas de 16 KB (aviso), catálogos idênticos ao repositório e leitura dos 92 registros pelo leitor de produção | 0 conforme · 1 · 2 |
| `device_smoke_test.sh` | Instala e abre o APK num aparelho conectado por adb. Registra modelo, Android, API, ABIs e build, exige API ≥ 29 e arm64-v8a, confirma o processo vivo e a ausência de erro fatal, e captura tela e logcat | 0 abertura OK · 1 falha · 2 uso · 3 sem adb ou aparelho |
| `android_common.sh` | Versões fixadas (template 4.7.2), requisitos e funções comuns | carregado com `source` |
| `tests/test_android_tools.sh` | Testes das ferramentas: parte simulada sem rede e sem SDK; parte de integração com `F1000_ANDROID_INTEGRATION=1` | 0 · 1 |

Uso rápido (Linux):

```bash
export GODOT=/caminho/Godot_v4.7.2-stable_linux.x86_64
export JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
export ANDROID_SDK_ROOT=$HOME/.cache/f1000-android/sdk
tools/android/android_setup.sh --accept-android-sdk-licenses   # uma vez; aceita as licenças do SDK
tools/android/android_doctor.sh
tools/android/build_android_apk.sh                             # APK em ~/.cache/f1000-android/out/<data>/
tools/android/tests/test_android_tools.sh
tools/android/device_smoke_test.sh ~/.cache/f1000-android/out/<data>/formula1000-dev-debug-gradle.apk   # aparelho via USB
```

**Atenção (proposta TEC-001-PROP-01).** O `.gitignore` da raiz tem a linha `android/`, que também casa com `tools/android/`. Os arquivos desta pasta foram adicionados com `git add -f`. Um arquivo **novo** aqui precisa do mesmo `git add -f` enquanto a proposta de ancorar a regra em `/android/` não for aprovada.

**Segurança:**
- `verify_android_apk.sh` monta os `assets/` do APK num projeto vazio e executa os scripts do leitor **que estão no APK**. É isso que prova o pacote. Use-o só com APKs produzidos por `build_android_apk.sh`.
- Nenhum script grava SDK, cache, keystore, APK ou credencial no repositório. O build recusa diretórios de trabalho e de saída dentro dele.
