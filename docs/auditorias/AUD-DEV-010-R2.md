# AUD-DEV-010-R2 — Encerramento documental para o APK v0.1.0

09/12/2026 · FEM-CDX · Fórmula Empire Manager · Branch `docs/aud-dev-010-r2`

**Parecer — A03, A05 e A06 têm critérios de verificação definidos neste adendo. O APK continua condicionado aos portões operacionais.** O DEV-009 recebeu parecer favorável no SHA vigente. C01 ainda exige integração autorizada e CI pós-merge. A aceitação da exposição transitória da senha em A05 cabe ao criador, antes da assinatura.

## 1. Base e sequência de integração

Main consultada em `1cff3aa8c739a1915582a625268d15b18a5e3f9a`.

| PR | HEAD consultado | Estado |
| --- | --- | --- |
| [#43](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/43) | `e1eeebf8c95d69f8b7dbdae32d85c7be6119b350` | Aberto |
| [#48](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/48) | `bac2fa0914c79524a27bbd84513aed3599d34a6e` | Aberto |
| [#53](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/53) | `4ba08badf0a3077bab6417ae4bf7ce82b0822d1b` | Aberto |
| [#55](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/55) | `01e0cdee6cd8cb1e3d7e98ed7a9e551970bb15dd` | Aberto |
| [#58](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/58) | `f8213d1936ff5e7a00d2b802d7517e1166a490f0` | Aberto |
| [#64](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/64) | `c9822dbd0a75a6b30be72a5b48e3cd9bdd6d093b` | Aberto |
| [#65](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/65) | `780deda1c96b7722db2d3086ab32b8184fae254b` | Aberto |

1. Usar o #65 como parecer do #43. A CI do SHA auditado passou, com 465 testes de regressão e 41 dirigidos verificados independentemente. Vincular o parecer e seu SHA no PR de implementação e registrar o parecer no fluxo documental exigido pela proteção da main. Se houver mudança de código após o SHA auditado, exigir nova auditoria. Com CI verde no HEAD final e autorização expressa, integrar #43 por merge commit e verificar o SHA e a CI da main. [CI do #43](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/actions/runs/48226360270) · [CI do #65](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/actions/runs/48277950881)
2. Na sequência da PD-16, integrar os registros #48 e #55 e depois a especificação #53, cada qual com revisão, CI no HEAD aplicável, autorização e CI pós-merge. A PD-08 está aprovada no arquivo versionado do #55. A descrição ainda diz “pendente” e deve ser alinhada sem reabrir a decisão. Preservar os registros aprovados ao resolver conflitos documentais, especialmente linhas de uso REF-001. [Proteção da main](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/1cff3aa8c739a1915582a625268d15b18a5e3f9a/docs/PROCEDIMENTO-PROTECAO-MAIN.md) · [CI #53](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/actions/runs/48191081773)
3. Incorporar os critérios deste adendo ao procedimento aplicável ao PR de implementação. #64 e #65 são pareceres, e #58 é evidência histórica com restrição de merge expressa. O vínculo a esses PRs preserva a trilha de auditoria. Qualquer integração dos relatórios segue a proteção da main e a autorização aplicável, sem transformar #58 em dependência de código.
4. Após a sequência documental e com autorização de início, abrir o PR DEV-010 sobre a main resultante, limitado à §7 do #53. Validar configuração, marca, fixtures, regressão e CI e obter parecer sobre o SHA final. Autorizar explicitamente em C09 o SHA que será compilado no host preparado. Qualquer mudança posterior que entre no APK exige nova conferência do SHA, CI e da autorização. A aprovação do build e o aceite físico são atos distintos.

## 2. Critérios de fechamento dos achados

### A03 — Paisagem fixa

A main fixa `window/handheld/orientation=0` no Godot. O verificador Android aceita quatro enums de paisagem no manifesto, inclusive as variantes de rotação por sensor e por preferência do usuário. Acoplar a evidência abaixo a AC-02, sem alterar a ferramenta.

- No SHA autorizado, confirmar a configuração do projeto. Depois do build autorizado, guardar `aapt2 dump xmltree --file AndroidManifest.xml "$APK"` com o `aapt2` de build-tools 36.1.0. Na árvore, localizar a atividade que atende `MAIN` e `LAUNCHER`. Se for um alias, seguir `targetActivity`. Exigir `android:screenOrientation` igual a `landscape`, enum `0` ou `0x0`, na própria atividade. Uma ocorrência global de `screenOrientation` ou a saída genérica “paisagem” do verificador é insuficiente.
- Em F03, registrar modelo, API, tamanho de tela e vídeo ou capturas verificáveis. Lançar em retrato, rotacionar nos dois sentidos, verificar recortes e modo imersivo e retornar do segundo plano. O app deve permanecer utilizável em paisagem fixa na matriz de aceite. Registrar separadamente limitações de plataformas e telas grandes, inclusive quando o Android 16 prevalecer sobre a orientação solicitada. Se o aparelho de aceite desrespeitar o comportamento exigido, registrar defeito e levar a divergência ao criador.
- Anexar trecho identificado da atividade e evidência de F03. A definição documental fica fechada. A comprovação depende de um APK autorizado e do aparelho. [Verificador](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/1cff3aa8c739a1915582a625268d15b18a5e3f9a/tools/android/verify_android_apk.sh) · [Projeto](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/1cff3aa8c739a1915582a625268d15b18a5e3f9a/project.godot)

### A05 — Senha transitória e AC-13

**Redação operacional para AC-13.** O comando digitado, o histórico, o Git, o laudo, os anexos, os logs e o pacote de saída ficam livres da senha e do keystore. O exportador vigente escreve a senha em configuração temporária privada e o Godot passa a senha de debug ao Gradle em argv durante a execução. O ambiente de processos filhos também pode conter dados sensíveis. Aprovar o caminho B apenas após concordância do criador com essa exposição transitória na máquina pessoal. A prova do controle é a configuração e a inspeção de saídas, sem capturar argv, ambiente ou conteúdo temporário.

- Usar conta local de confiança, diretórios privados, terminal sem gravação e tracing desabilitado. Evitar sessão compartilhada, CI, nuvem, pasta sincronizada, `--keep-work`, debug adicional e registro de comandos/processos. O script limpa na saída normal. Após interrupção, confirmar que o processo acabou e localizar diretórios privados residuais antes de continuar. Preservar a chave oficial e remover com cuidado apenas temporários daquela execução.
- Antes de compartilhar, inspecionar localmente os arquivos regulares do diretório de saída e o conjunto preparado para envio. Conferir ausência de arquivos de credenciais, de parâmetros de assinatura sensíveis e de cópias do keystore. Uma busca literal complementa, mas não substitui, a revisão de conteúdo e de possíveis representações codificadas. O exemplo entrega o padrão via stdin e retira a variável exportada no subprocesso da inspeção.

```bash
(
  set +x
  set -o pipefail
  test -d "$OUT" && test -n "$F1000_DEBUG_KEYSTORE_PASS" || exit 2
  pattern=$F1000_DEBUG_KEYSTORE_PASS
  unset F1000_DEBUG_KEYSTORE_PASS
  printf '%s\n' "$pattern" | LC_ALL=C grep -a -r -l -F -f - -- "$OUT" >/dev/null
  case $? in
    1) printf '%s\n' 'Busca literal concluída, sem ocorrência'; exit 0 ;;
    0) printf '%s\n' 'Ocorrência detectada, bloquear entrega'; exit 1 ;;
    *) printf '%s\n' 'Falha de inspeção, bloquear entrega'; exit 2 ;;
  esac
)
```

Após as verificações, executar `unset F1000_DEBUG_KEYSTORE_PASS` e fechar o terminal. Caso identifique exposição, interromper a entrega e seguir K7 sob autorização, preservando os dados de teste antes de qualquer desinstalação. Se o criador não aceitar o risco de argv ou ambiente transitório, pausar a assinatura. Uma adaptação do mecanismo requer escopo próprio e auditoria. [Exportador](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/1cff3aa8c739a1915582a625268d15b18a5e3f9a/tools/android/build_android_apk.sh) · [K1–K7 e AC-13](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/4ba08badf0a3077bab6417ae4bf7ce82b0822d1b/docs/entregas/DEV-010.md)

### A06 — Cadeia de verificação de hashes no caminho B

| Ponto de controle | Evidência necessária |
| --- | --- |
| **AC-07 no host** | Com o diretório original completo, rodar `(cd "$OUT" && sha256sum --strict -c SHA256SUMS)`. Exigir saída 0 e guardar o resultado. Calcular também o SHA-256 do APK isoladamente e conciliá-lo com `.sha256`, manifesto e `RESULTADO.txt`. Registrar esse valor e o SHA Git autorizado no PR junto à impressão SHA-256 do certificado. |
| **Revisão remota** | Enviar apenas evidências saneadas. Para o subconjunto entregue, gerar um manifesto próprio a partir dos arquivos enviados e verificar sua cobertura integral. Comparar cada arquivo original recebido com a entrada correspondente no manifesto local, quando disponível. Identificar explicitamente evidências redigidas como derivados e verificar com os hashes dos derivados. Manter o manifesto original intacto. A revisão remota sem binário registra o hash declarado pelo host. Para verificação independente do APK, o APK precisa ser recebido e hasheado conforme PD-14. |
| **AC-15/F01 no aparelho** | Confirmar alvo único ou serial escolhido localmente, instalar pelo `device_smoke_test.sh` e verificar a identidade reportada e o hash. Abertura bem-sucedida com `identidade_apk_instalado=nao_comprovada` deixa F01 em aberto. Se o cálculo no dispositivo falhar, identificar o APK base com `adb shell pm path com.formulaempire.manager` e, se acessível, copiar com `adb pull` para pasta privada e hashear localmente. Comparar com o hash de AC-07. Divergência ou impossibilidade de leitura deixa F01 pendente. |
| **Proteção dos dados** | Preservar evidências e dados do bootstrap antes da remoção prevista em F01. O pacote antigo tem sandbox próprio. A atualização da mesma aplicação deve usar a chave estável. Evitar `--uninstall` para contornar divergência de assinatura. Anonimizar o aparelho e excluir a pasta `privado/` dos anexos. |

[Exportador e manifesto](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/1cff3aa8c739a1915582a625268d15b18a5e3f9a/tools/android/build_android_apk.sh) · [Identidade instalada no smoke](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/1cff3aa8c739a1915582a625268d15b18a5e3f9a/tools/android/device_smoke_test.sh)

## 3. Preparação da máquina do criador

Roteiro para uma execução futura autorizada no caminho B, Linux Ubuntu 24.04 x86-64 ou Ubuntu 24.04 em WSL2 sobre Windows. O #58 comprovou doctor e cadeia de dependências em outro ambiente. O fluxo WSL2/USB e a máquina do criador ainda carecem de verificação.

1. No Windows, instalar Ubuntu 24.04 com `wsl --install -d Ubuntu-24.04` em PowerShell administrativo, reiniciar quando solicitado e usar `wsl -l -v` para confirmar WSL2. No Ubuntu manter checkout, SDK, cache, saída e chave no filesystem Linux, com diretórios separados e fora de sincronização. Em Linux nativo, começar pelo passo seguinte.
2. Instalar com `sudo apt-get update` e `sudo apt-get install openjdk-17-jdk-headless unzip zip curl git xz-utils python3`. Definir os caminhos e conferir `java -version`, `javac -version` e `keytool -help`. Usar shellcheck 0.11.0 quando exigido pelo teste, com fonte e checksum oficiais da versão conforme #58 §4. Clonar o repositório em `$HOME/fem`, resolver o SHA a preparar e trabalhar em checkout limpo. Repetir a validação no SHA final de C09.

```bash
umask 077
export JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
export ANDROID_WORK="$HOME/.cache/f1000-android"
export ANDROID_SDK_ROOT="$ANDROID_WORK/sdk"
export GRADLE_USER_HOME="$ANDROID_WORK/gradle"
export GODOT="$HOME/fem-toolchain/Godot_v4.7.2-stable_linux.x86_64"
install -d -m 700 "$HOME/fem-toolchain" "$ANDROID_WORK" "$HOME/fem-out"
```

3. Baixar o ZIP oficial Godot 4.7.2-stable Linux x86-64 do release e verificar SHA-512 contra `GODOT_SHA512` do workflow no SHA auditado antes de extrair para `$HOME/fem-toolchain`. Conferir SHA-256 do executável contra `F1000_PIN_GODOT_BIN` e rodar `"$GODOT" --version`. Conferir hosts oficiais do Godot/GitHub, Gradle, Google SDK, Maven Central e Plugin Portal, inclusive redirecionamentos. Conservar TLS e as regras de rede. Verificar ausência de overrides de hash e de `init.gradle`, `init.d` e `gradle.properties` globais no Gradle home dedicado.
4. Do checkout, executar `tools/android/android_setup.sh --templates-only` e depois `tools/android/android_setup.sh` sem parâmetros de licença. A ferramenta confere templates, Gradle 8.11.1 e cmdline-tools. Em SDK novo, a falha específica “licenças do Android SDK não aceitas” é esperada no segundo comando. Qualquer falha diferente precisa ser diagnosticada. Com PD-08, instalar interativamente apenas os quatro pacotes abaixo, aceitando somente `android-sdk-license`. Se aparecer outra licença, responder negativamente e pausar. Em SDK já preparado, registrar o estado e a proveniência em vez de repetir uma aceitação.

```bash
set -o pipefail
SDKMANAGER="$ANDROID_SDK_ROOT/cmdline-tools/latest/bin/sdkmanager"
"$SDKMANAGER" --sdk_root="$ANDROID_SDK_ROOT" platform-tools \
  "build-tools;36.1.0" "platforms;android-36" "ndk;29.0.14206865" \
  2>&1 | tee "$ANDROID_WORK/sdk-aceite-local.log"
"$SDKMANAGER" --sdk_root="$ANDROID_SDK_ROOT" --list_installed
ls "$ANDROID_SDK_ROOT/licenses"
export PATH="$ANDROID_SDK_ROOT/platform-tools:$JAVA_HOME/bin:$PATH"
tools/android/android_doctor.sh
```

5. Para C05–C08, guardar doctor PRONTO e status 0, inventário de JDK, Godot, templates, Gradle 8.11.1, AGP 8.6.1, cmdline-tools, build-tools 36.1.0, android-36, NDK 29.0.14206865 e platform-tools. Registrar patch do JDK e revisões variáveis. Revalidar no host o cache Maven e suas fontes antes da assinatura, no nível V0 do #58. Anotar itens sem verificação forte e divergências. A evidência remota de 548 artefatos, incluindo dois jars só com MD5 e TLS, não cobre um cache local novo. Comparar regressão com CI e rodar a parte simulada de `tools/android/tests/test_android_tools.sh`. A parte integrada exige o APK e fica para a fase autorizada.
6. Para C10 em WSL2, instalar `usbipd-win` pelo canal oficial, listar com `usbipd list`, vincular o BUSID escolhido no PowerShell administrativo com `usbipd bind --busid <BUSID>` e anexar com `usbipd attach --wsl --busid <BUSID>`. No Ubuntu, confirmar `adb devices -l`, aceitar no aparelho a chave ADB daquela máquina e conferir API ≥29 e ABI ARM64. Em Linux nativo, usar as regras USB da distribuição. Registrar a condição do aparelho sem publicar serial, BUSID ou logcat bruto.

[Hashes Godot e CI](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/1cff3aa8c739a1915582a625268d15b18a5e3f9a/.github/workflows/smoke.yml) · [Setup TEC-001](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/1cff3aa8c739a1915582a625268d15b18a5e3f9a/tools/android/android_setup.sh) · [#58, §4 e evidências 04–06 e 10–15](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/58)

## 4. Criação futura e custódia do keystore

Executar na sessão local do criador, após confirmar o perfil K-A ou uma custódia local equivalente autorizada e o alias. Reusar o keystore de teste se já houver um validado para este pacote. Para criar a primeira chave, usar pasta privada no filesystem Linux, RSA 2048 e PKCS12 conforme K1. Escolher senha longa e aleatória no gerenciador de senhas, distinta de qualquer senha padrão.

```bash
(
  set -e
  set +x
  umask 077
  KEY_DIR="$HOME/fem-keys"
  KEY_FILE="$KEY_DIR/f1000-teste.keystore"
  install -d -m 700 "$KEY_DIR"
  test ! -e "$KEY_FILE" && test ! -L "$KEY_FILE" || exit 2
  read -r -p 'Alias escolhido para a chave de teste: ' KEY_ALIAS
  test -n "$KEY_ALIAS" || exit 2
  "$JAVA_HOME/bin/keytool" -genkeypair -storetype PKCS12 \
    -keystore "$KEY_FILE" -alias "$KEY_ALIAS" -keyalg RSA -keysize 2048 \
    -validity 10000 -dname "CN=Formula Empire Manager Teste"
  chmod 600 "$KEY_FILE"
  "$JAVA_HOME/bin/keytool" -list -v -storetype PKCS12 \
    -keystore "$KEY_FILE" -alias "$KEY_ALIAS"
)
```

A senha entra apenas no prompt do keytool. Confirmar a impressão SHA-256 do certificado e testar leitura das duas cópias offline privadas, sem enviar os arquivos nem a senha. Manter a senha no gerenciador, separada das mídias de backup. Publicar somente alias e impressão, sem a saída integral do keytool.

Antes do build autorizado, conferir chave legível, alias não vazio, fingerprint igual ao publicado e caminho real privado fora do Git e da nuvem. Exportar `F1000_DEBUG_KEYSTORE` e `F1000_DEBUG_KEYSTORE_USER` com os valores confirmados. Usar `set +x` e `read -rs F1000_DEBUG_KEYSTORE_PASS`, validar leitura e senha não vazia e só então exportá-la. O script tem fallback descartável/default se faltar configuração. Verificar após assinar que `apksigner verify --verbose --print-certs "$APK"` retorna 0, mostra pelo menos um esquema v2 ou superior validado e impressão idêntica. Aplicar A05 antes de compartilhar evidências. Em perda de chave, interromper atualizações até decidir recuperação ou rotação e preservar dados antes de desinstalar. [Assinatura #53, §9](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/4ba08badf0a3077bab6417ae4bf7ce82b0822d1b/docs/entregas/DEV-010.md) · [Custódia K-A #58](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/58)

## 5. Checklist atualizado

| Portão | Estado e prova de conclusão |
| --- | --- |
| C01 | Parecer favorável no HEAD vigente. Pendente autorização e integração do #43 e CI verde na main. |
| C02–C03 | D01–D09 e PD-01–PD-16 reconciliadas. Pendente integração #48/#55/#53 segundo PD-16 e adoção dos critérios deste adendo. |
| C04 | Pendente PR de implementação autorizado, com CI, parecer e alterações restritas. Conferir versão 0.1.0, code 1, nome Formula Empire Manager, applicationId e fixtures. |
| C05–C08 | PD-08 aprovada, evidência técnica do #58 histórica. Pendente host efetivo, doctor, cache e chave estável com impressão conferida. |
| C09–C10 | Pendente autorização operacional com SHA e confirmação de aparelho/ADB. |
| AC-01–AC-14 | Pendente build autorizado. Verificar proveniência, 92 registros, offline, ABI ARM64, minSdk 29, target 36, assinatura, pacote, versão, rótulo, PCK/regressão, teste integrado das ferramentas, hash, tamanho, escopo, strip e relatório de páginas de 16 KB. Aplicar A03/A05/A06 nos critérios correspondentes. |
| AC-06, arte | PROD-002B/C localizados e verificados em #65. Ícone proposto e ausência de splash dedicado ou adaptativo. Adotar fallback PD-05 para recursos sem arte validada e registrar evidência. |
| AC-15–16 e F00–F21 | Pendente teste físico obrigatório de identidade, lançamento, orientação, offline, navegação, saves e preferências. Medir F16–F19 com metas informativas. F20/F21 quando viáveis. Registrar lacunas e submeter resultado ao criador. |

## 6. Pendência técnica e decisões do criador

**R-DEV010-GODOT-01 — Investigar diagnósticos de encerramento do Godot.** O #65 registrou 21 instâncias ObjectDB e 11 recursos em uso após a suíte completa, tanto em `6d5720e` quanto em `e1eeebf`. Os testes específicos e a reprodução A01/A02 não exibiram esse diagnóstico. Na investigação técnica, repetir com Godot 4.7.2, `--verbose` e filtros por suíte em ambiente isolado, identificar tipos, RIDs/recursos e ciclo de retenção, distinguir fixture/runner de runtime e registrar reprodução mínima e impacto. Usar diagnóstico local e evitar introduzir instrumentação no APK. A evidência atual não demonstra regressão de A01/A02. Tratar como dívida técnica até haver sinal de impacto no runtime ou no teste físico. [Evidência comparativa #65](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/780deda1c96b7722db2d3086ab32b8184fae254b/docs/auditorias/AUD-DEV-009-R2.md)

**Decisões e atos que dependem do criador para este APK**

1. Autorizar os merges da sequência, após CI e parecer, e autorizar o início da implementação DEV-010.
2. Confirmar a máquina de compilação no caminho B, a custódia local K-A ou equivalente e o alias. Registrar aceitação da exposição transitória descrita em A05. Se escolher o híbrido ou outro mecanismo, aprovar primeiro a revisão do procedimento.
3. Autorizar a compilação com identificação do SHA exato, confirmar a participação no teste físico e emitir o aceite após as evidências.

PD-08, o identificador de teste, o fallback de arte e as demais D/PD já têm decisão registrada. Disponibilidade em loja, verificação permanente Gradle V1, alterações de pinagem e destino documental do #58 podem ser avaliados em separado, sem impor condição adicional a este APK de teste.

Revisão documental. Nenhum comando de instalação, geração de chave, exportação ou merge foi executado nesta rodada.
