# DEV-010 — Etapa preparatória do ambiente de compilação Android

Revisão 1.0 | 08/12/2026 | Base: `main` `1cff3aa` | Status: **preparação e verificação do ambiente, sem compilação.** Complementa o relatório de prontidão do PR nº 45 (`docs/tech/DEV-010-PRONTIDAO.md`, itens R01–R20). Não repete aquele conteúdo; quando um ponto já está lá, só remete ao item.

O que esta etapa não fez:
- não alterou código, presets, `project.godot` nem a `main`;
- não tocou no DEV-009 (PR nº 43) nem no diagnóstico TEC-002.1;
- não aceitou as licenças do Android SDK (decisão do criador, R02);
- não gerou APK nem executou exportação do Godot;
- não fez merge.

Evidências desta sessão: [`evidencias/DEV-010-ambiente/`](evidencias/DEV-010-ambiente/).

## 1. Resultado

| Área | Situação nesta sessão | Evidência |
| --- | --- | --- |
| Godot 4.7.2 | ✅ Instalado e conferido: SHA-512 do zip oficial (o mesmo do CI) e SHA-256 do binário igual ao fixado (`8d106cbe…`) | `01-doctor-inicial.log` |
| Templates de exportação 4.7.2 | ✅ Instalados pelo `android_setup.sh --templates-only`, com SHA-512 do `.tpz` e SHA-256 de cada arquivo iguais aos fixados | `02-setup-templates.log`, `03-doctor-pos-templates.log` |
| JDK | ✅ OpenJDK 17.0.21.1 (pacote Ubuntu `openjdk-17-jdk-headless` 17.0.21.1+2-1~24.04.1). A imagem vinha só com o JDK 21 | `03-doctor-pos-templates.log` |
| Distribuição do Gradle 8.11.1 | ⛔ Não baixada: `services.gradle.org` bloqueado pela política de rede da sessão (A01) | `08-setup-sem-aceite.log` |
| Android SDK (cmdline-tools, platform-tools, build-tools 36.1.0, android-36) e NDK 29 | ⛔ Não instalados: `dl.google.com` bloqueado (A01) e licenças não aceitas (R02) | `03-doctor-pos-templates.log` |
| Preset 0 e `project.godot` | ✅ arm64-v8a só, `min_sdk=29`, três permissões de rede desligadas, orientação 0, `gl_compatibility` | `04-config-leitura.txt` |
| Testes do projeto no Godot 4.7.2 | ✅ `tools/run_tests.sh`: 72 arquivos, 424 testes, 8551 asserções, 0 falhas; smoke, catálogos e PCK em SUCESSO | `06-run-tests-resumo.log` |
| Testes das ferramentas Android (parte simulada) | ✅ 35 casos, 348 verificações, 0 falhas com shellcheck 0.11.0. ⚠️ Com o shellcheck 0.9.0 do Ubuntu 24.04, 1 falha (A02) | `05b-…`, `05c-…` |
| `android_doctor.sh` final | INCOMPLETO: **9 itens em FALTA** (Gradle e SDK) e 5 avisos de rede. Os 7 itens de templates foram resolvidos | `03-doctor-pos-templates.log` |

**Conclusão:** o ambiente ficou pronto até onde a rede desta sessão permite: Godot, templates e JDK. O restante (Gradle, SDK, NDK e cache Maven) exige uma sessão com acesso aos hosts da §3 **e** o aceite das licenças do Android SDK pelo criador.

## 2. Achados novos (não constam do PR nº 45)

| ID | Achado | Efeito | Encaminhamento |
| --- | --- | --- | --- |
| A01 | **Rede bloqueada nesta sessão.** O proxy de saída responde `403 (no rule or network setting allows this host)` para `services.gradle.org`, `dl.google.com`, `maven.google.com`, `repo.maven.apache.org`, `repo1.maven.org` e `plugins.gradle.org`. Só `github.com` passa. Na sessão do PR nº 45 esses hosts respondiam: a política de rede **varia entre sessões** | Sem esses hosts não há Gradle, SDK nem dependências Maven do template; a compilação é impossível | Condição C03 (§6): a sessão de build precisa ter esses hosts liberados. Verificar com o `android_doctor.sh` **antes** de qualquer outra etapa |
| A02 | **Versão do shellcheck.** O `test_android_tools.sh` falha com o shellcheck 0.9.0 (pacote do Ubuntu 24.04): avisos SC2015 e SC2317 de nível *info*. O script já suprime SC2329, o código que o shellcheck ≥ 0.10 usa no lugar do SC2317. Com o 0.11.0 oficial, 0 falhas | Falso negativo do ambiente, não defeito das ferramentas. Sem shellcheck instalado, a verificação é pulada | Usar o shellcheck 0.11.0 (binário oficial do GitHub, SHA-256 do `.tar.xz` `8c3be12b…7198`). Ajustar o teste ou fixar a versão no manual é proposta para decisão (P01), não feita aqui |
| A03 | **16 KB (R20), antecipação.** As bibliotecas arm64 do template 4.7.2 (`libgodot_android.so` e `libc++_shared.so`, dentro de `godot-lib.template_debug.aar`) têm segmentos `LOAD` alinhados em `0x4000` (16 KB). Com `minSdk` ≤ 29 e sem a opção `compress_native_libraries` no preset, o `config.gradle` do template liga o empacotamento legado (`useLegacyPackaging`): as `.so` vão comprimidas e são extraídas na instalação, e o alinhamento do zip não se aplica | O alinhamento que importa (o do ELF) está correto no template. A consequência para o APK final só se prova no `verify_android_apk.sh` e no aparelho | Manter a conferência de R20 no relatório do DEV-010 |
| A04 | **Manifesto do template.** O `AndroidManifest.xml` principal do template 4.7.2 não declara `uses-permission`, fixa `screenOrientation="landscape"` e exige GLES 3.0 | As permissões do APK vêm só do preset (três desligadas). Coerente com o resultado do TEC-001 (nenhuma `uses-permission`) | A prova final continua sendo o `verify_android_apk.sh` |
| A05 | **Imagem base.** A imagem da sessão não traz o Godot nem o JDK 17 (só o 21). As duas instalações são reproduzíveis com os comandos da §4 | Cada sessão efêmera precisa refazer a preparação (já previsto em R02) | Passo 1 do checklist |
| A06 | **Proxy e JVM.** A sessão define `JAVA_TOOL_OPTIONS` com o truststore e o proxy de saída. O Gradle herda essa configuração | Não muda nada no build, mas o `build-info.txt` e os logs vão registrar a linha `Picked up JAVA_TOOL_OPTIONS` | Registrar no relatório do DEV-010; não remover nem desligar a verificação TLS |

## 3. Requisitos conferidos (somente leitura)

| Requisito | Valor | Fonte | Prova final |
| --- | --- | --- | --- |
| Arquitetura | só `arm64-v8a` (as outras três `false`) | preset 0 | `verify_android_apk.sh` |
| minSdk | `gradle_build/min_sdk="29"`; o template usa 24 se o preset não definir (por isso só o preset 0 serve, R04) | preset 0, `config.gradle` | `verify_android_apk.sh` |
| targetSdk/compileSdk | 36 (padrão do template; `target_sdk` vazio no preset) | `config.gradle` | `verify_android_apk.sh` |
| Orientação | `window/handheld/orientation=0` (paisagem); manifesto do template em `landscape` | `project.godot`, template | `verify_android_apk.sh` e aparelho |
| Permissões | `internet`, `access_network_state` e `access_wifi_state` em `false` nos dois presets; nenhuma outra chave `permissions/*` ativa; manifesto do template sem `uses-permission` | preset, template | `verify_android_apk.sh` |
| Renderizador | `gl_compatibility` (desktop e mobile), ETC2/ASTC | `project.godot` | `verify_android_apk.sh` |
| Versões do template | AGP 8.6.1, Gradle 8.11.1, build-tools 36.1.0, NDK 29.0.14206865, Kotlin 2.1.21, Java 17 | `config.gradle`, `gradle-wrapper.properties` | `android_doctor.sh` |

Hosts necessários na sessão de build: `github.com` (e os domínios de download de releases do GitHub), `services.gradle.org`, `dl.google.com`, `maven.google.com`, `repo.maven.apache.org` e `plugins.gradle.org`.

## 4. Checklist reproduzível para o APK v0.1.0

Cada passo tem o resultado esperado. Um passo que falha interrompe a sequência.

**Antes da sessão (decisões e entregas):**
1. As decisões e entregas de R06–R18 estão registradas (§6, C01 e C02).
2. A especificação `docs/entregas/DEV-010.md` está aprovada e traz o aceite das licenças do Android SDK.

**Preparação da sessão (Linux x86_64, fora do repositório):**

```bash
# 1. Repositório na main integrada, árvore limpa
git -C <repo> status --porcelain            # esperado: saída vazia
git -C <repo> rev-parse HEAD                # registrar o SHA (CI verde nesse SHA)

# 2. JDK 17
apt-get install -y openjdk-17-jdk-headless
export JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64

# 3. Godot 4.7.2 (SHA-512 oficial, o mesmo do .github/workflows/smoke.yml)
curl -fsSL -o Godot_v4.7.2-stable_linux.x86_64.zip \
  https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_linux.x86_64.zip
echo "9aa00f7a…ed54c65  Godot_v4.7.2-stable_linux.x86_64.zip" | sha512sum -c -   # valor completo no smoke.yml
unzip -q Godot_v4.7.2-stable_linux.x86_64.zip -d /root/godot
export GODOT=/root/godot/Godot_v4.7.2-stable_linux.x86_64

# 4. Shellcheck 0.11.0 (A02), para a suíte das ferramentas
curl -fsSL -o sc.tar.xz https://github.com/koalaman/shellcheck/releases/download/v0.11.0/shellcheck-v0.11.0.linux.x86_64.tar.xz
sha256sum sc.tar.xz   # esperado 8c3be12b05d5c177a04c29e3c78ce89ac86f1595681cab149b65b97c4e227198

# 5. Rede (A01): sem FALTA nem AVISO de rede antes de seguir
tools/android/android_doctor.sh | grep ' rede '

# 6. Dependências (somente com o aceite registrado na autorização)
tools/android/android_setup.sh --accept-android-sdk-licenses   # esperado: RESULTADO: SUCESSO

# 7. Diagnóstico completo
tools/android/android_doctor.sh   # esperado: saída 0, nenhuma FALTA; NDK presente

# 8. Regressão
tools/run_tests.sh                          # esperado: SUCESSO, contagem igual à do CI da main
tools/android/tests/test_android_tools.sh   # esperado: 0 falhas
```

**Ajustes autorizados (commit próprio na branch do DEV-010, antes do build):** versão (R08), ícone e splash (R10, R11), nome exibido (R12), orientação (R09) e keystore (R07), cada um só se decidido.

**Compilação e verificação:**

```bash
# 9. Keystore debug estável, se a opção (b) do R07 for escolhida (fora do repositório)
export F1000_DEBUG_KEYSTORE=/caminho/fora/do/repo/debug.keystore

# 10. Build pelo preset 0
tools/android/build_android_apk.sh          # esperado: saída 0, diretório novo em ~/.cache/f1000-android/out/

# 11. Verificação independente do APK
tools/android/verify_android_apk.sh <apk>   # esperado: saída 0; minSdk 29, arm64-v8a, nenhuma permissão,
                                            # paisagem, GLES 3, ≤ 250 MB, 92 registros; registrar o aviso de 16 KB

# 12. Integração das ferramentas com o SDK real
F1000_ANDROID_INTEGRATION=1 tools/android/tests/test_android_tools.sh   # esperado: 0 falhas
```

**Entrega e aparelho:**
13. O APK sai fora do repositório, com o `.sha256`, o `build-info.txt` (commit, árvore limpa, checksums sobrescritos: nenhum) e o `SHA256SUMS`.
14. O criador roda `tools/android/device_smoke_test.sh <apk>` num aparelho arm64 com Android ≥ 10 (esperado: saída 0) e depois os testes físicos de R19 e da §5.
15. O relatório do DEV-010 registra as versões, os comandos, os SHA, os avisos (16 KB, NDK, `JAVA_TOOL_OPTIONS`) e os resultados físicos.

## 5. Dependências do DEV-009 e outras pendências

O DEV-009 (PR nº 43, SHA `6d5720e`) foi **aprovado tecnicamente** na rodada 2 do ChatGPT e aguarda a autorização do criador para integrar (R17).

**Efeito no ambiente.** O DEV-009 não altera `project.godot` nem `export_presets.cfg`: a localização é feita em GDScript (`ui/screens/ui_locale.gd`), sem arquivos de tradução importados. Por isso não muda nada no preset. Ele altera `tools/pck_catalog_check.gd`, usado na cadeia de verificação de catálogos. Depois da integração, os passos 8 e 11 do checklist precisam ser executados de novo sobre a `main` nova, e a contagem de testes esperada passa a ser a do CI da `main` (o PR registra 461 testes e 10.044 asserções).

**Pendências do DEV-009 para o DEV-010**, a somar às listadas em R19:

| ID | Teste no aparelho |
| --- | --- |
| R-DEV009-01 | 30 e 60 FPS, consumo, volumes e tamanhos de texto medidos (nenhuma meta de FPS ou RAM afirmada até lá) |
| R-DEV009-02 | Durabilidade do arquivo de preferências sem fsync (mesma classe de R-DEV008-01) |
| R-DEV009-03 | Cursor, IME e colagem com troca de idioma |
| R-DEV009-04 | Identidade "Fórmula Empire Manager" (nome, ícone, splash e `applicationId`) a partir dos textos centralizados. Depende de registro normativo do criador e se liga a R08 e R10–R12 |
| Parecer rodada 2 | Validar o rename (cópia anterior e atual) e a UI, o IME e o desempenho no Android |

R-DEV009-05 e R-DEV009-06 são decisões de conteúdo e não afetam a compilação.

**Proposta registrada nesta etapa (não aplicada):**
- **P01**, ligada a A02: fixar a versão mínima do shellcheck (≥ 0.10) no manual Android ou tornar o teste tolerante a avisos *info* de versões antigas. Exige decisão do criador e alteração de ferramenta, fora do escopo desta etapa.

## 6. Condições para autorizar a compilação definitiva

| ID | Condição | Estado em 08/12/2026 |
| --- | --- | --- |
| C01 | DEV-009 integrado e CI da `main` verde no SHA usado no build (R17) | Aprovado tecnicamente; falta a autorização e o merge |
| C02 | Especificação `docs/entregas/DEV-010.md` aprovada, com as decisões R06–R12 e o diagnóstico incluído ou adiado de forma expressa (R14–R16, R18) | Pendente |
| C03 | Sessão de build com acesso aos hosts da §3 (A01) | **Não atendida nesta sessão** |
| C04 | Aceite das licenças do Android SDK pelo criador, explícito na autorização (R02) | Pendente |
| C05 | `android_doctor.sh` com saída 0 na sessão de build | Pendente (9 FALTA hoje) |
| C06 | Escolha do keystore debug (R07) | Pendente |
| C07 | Aparelho arm64 com Android ≥ 10 disponível para o criador (R19) | Fora do ambiente |

## 7. Revisão complementar (REF-001)

**Mudança exclusivamente documental** (este documento, evidências e uma linha no registro de uso). O `code-review` não se aplica: não há alteração de código, script, preset nem configuração.

O zip CCGS 1.3.0 não estava disponível nesta sessão efêmera, e nenhum arquivo do pacote foi lido (limitação registrada, conforme o CLAUDE.md). A revisão foi feita pelo executor:
- eixo `security-audit` (cadeia de suprimentos): todos os downloads conferidos por hash fixado, nenhum host contornado, verificação TLS mantida;
- eixo `perf-profile`: as metas de desempenho continuam dependendo do aparelho (R19 e R-DEV009-01).

Os valores do motor (versões do template, manifesto, alinhamento das `.so`) foram lidos diretamente dos arquivos oficiais do 4.7.2.
