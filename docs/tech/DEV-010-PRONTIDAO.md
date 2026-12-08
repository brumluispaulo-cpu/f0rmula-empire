# DEV-010 — Verificação de prontidão para o primeiro APK consolidado v0.1.0

Revisão 1.0 | 08/12/2026 | Base: `main` `1cff3aa` (DEV-008 e especificação do DEV-009 integrados; CI `smoke` aprovado) | Status: **verificação documental e de ambiente, sem compilação**. Aguarda a autorização formal do DEV-010.

O que esta verificação não fez:
- não alterou a `main`, presets, `project.godot`, código nem o DEV-009 (PR nº 43);
- não implementou o diagnóstico;
- não compilou APK;
- não instalou o SDK, porque isso exige aceitar as licenças do Android SDK (§2).

**Legenda:** ✅ pronto · ⚠️ requisito pendente (resolvível na própria entrega DEV-010) · ⛔ impedimento (depende de decisão ou de entrega anterior).

## 1. Resumo

| Área | Situação | Itens |
| --- | --- | --- |
| Godot e templates | ✅ | R01 |
| SDK, JDK, Gradle | ⚠️ SDK e Gradle ausentes nesta sessão efêmera; JDK 17 presente | R02, R03 |
| Android 10+ | ✅ no preset Gradle; ⚠️ falta aparelho | R04, R05 |
| ARM64 | ✅ | — |
| Assinatura | ⚠️ só debug; keystore efêmero | R06, R07 |
| Versionamento | ⛔ ainda `0.0.1-dev.1` / versionCode 1; falta decisão | R08 |
| Orientação paisagem | ✅ fixa; ⚠️ decisão sobre paisagem invertida | R09 |
| Recursos gráficos e identidade | ⛔ sem ícone, splash nem artes; identidade pendente | R10–R13 |
| Diagnóstico local | ⛔ fora da `main`, plano sem decisões | R14–R16 |
| Entregas anteriores | ⛔ DEV-009 em auditoria (PR nº 43), DEV-010 sem especificação | R17, R18 |
| Testes físicos | ⛔ nenhum aparelho disponível no ambiente | R19 |

## 2. Ambiente (verificado nesta sessão)

`tools/android/android_doctor.sh` foi executado (somente leitura), com `GODOT=/root/godot/Godot_v4.7.2-stable_linux.x86_64` e `JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64`. Resultado: **INCOMPLETO, 9 itens em FALTA**.

| Item | Resultado |
| --- | --- |
| Godot | OK. `4.7.2.stable.official.ed1daf0bf`, SHA-256 do binário igual ao fixado (`8d106cbe…`), executado a partir da cópia conferida |
| Templates de exportação 4.7.2 | OK. `android_source.zip`, `android_debug.apk`, `android_release.apk` e `version.txt` com os SHA-256 fixados em `android_common.sh` |
| Template Gradle (`config.gradle`) | compileSdk 36, targetSdk 36, minSdk padrão 24 (o preset 0 força 29), build-tools 36.1.0, NDK 29.0.14206865 |
| JDK | OK. OpenJDK 17 (`keytool` presente) |
| Distribuição do Gradle 8.11.1 | FALTA. Sem `gradle-8.11.1-bin.zip` em `~/.cache/f1000-android/downloads/` |
| Android SDK | FALTA: `cmdline-tools`, `platform-tools`, `build-tools 36.1.0` (aapt2, apksigner, zipalign), `platforms/android-36` e a licença |
| NDK 29 | AVISO. Sem ele o APK é gerado, mas os símbolos nativos não são removidos |
| Rede para o setup | OK: `services.gradle.org`, `github.com`, `dl.google.com`, `maven.google.com`, `repo.maven.apache.org`, `plugins.gradle.org` |
| Disco | OK. 41 GiB livres |
| KVM / emulador | Indisponível (sem `/dev/kvm`); o emulador ARM64 é inviável em host x86_64 (TEC-001 §6) |

## 3. Configuração do projeto (`main` `1cff3aa`)

| Verificação | Valor | Situação |
| --- | --- | --- |
| Cena principal | `res://ui/composition/app_root.tscn` (DEV-007) | ✅ |
| Renderizador | `gl_compatibility` (desktop e mobile); ETC2/ASTC ativo | ✅ |
| Resolução base | 1280×720, `canvas_items`, `expand` | ✅ |
| Orientação | `window/handheld/orientation=0` (paisagem) | ✅ (R09) |
| Preset 0 "Android Debug (Gradle, API 29)" | Gradle, `min_sdk=29`, só `arm64-v8a`, três permissões de rede desligadas, filtro exclui `docs/*`, `tests/*`, `tools/*` e `.github/*`, `package/signed=true` | ✅ |
| Preset 1 (template, teste rápido) | Sem Gradle; `min_sdk` vazio (o APK pré-compilado do template define o mínimo) | ⚠️ Não usar no DEV-010 (R04) |
| Pacote | `dev.formula1000.bootstrap` (provisório; ART-001-D02, DEV-008 §0) | ⚠️ (R08) |
| Nome exibido | `Fórmula 1000 DEV` | ⛔ (R12) |
| Versão | `config/version` e `version/name` iguais a `0.0.1-dev.1`; `version/code=1` | ⛔ (R08) |
| Ícone do projeto | `application/config/icon` ausente (TEC-001-PROP-02) | ⛔ (R10) |
| Tela de abertura | Nenhuma chave `application/boot_splash/*`: vale o padrão do motor | ⛔ (R11) |
| `assets/` | Só `README.md`. O validador do TEC-003 responde "nenhuma arte final", saída 0 | ⛔ (R10–R13) |

## 4. Requisitos e impedimentos

| ID | Tipo | Descrição | Encaminhamento |
| --- | --- | --- | --- |
| R01 | ✅ | Godot 4.7.2 e templates conferidos por hash | Reconferir no início da sessão de build (o `android_doctor.sh` já faz isso) |
| R02 | ⚠️ | SDK, Gradle 8.11.1 e NDK ausentes. O ambiente na nuvem é efêmero, e o TEC-001 instalou tudo em `~/.cache`, que não persiste | Na sessão do DEV-010, rodar `tools/android/android_setup.sh --accept-android-sdk-licenses`. **Requer o aceite das licenças do Android SDK pelo criador**, explícito na autorização do DEV-010. Depois, o `android_doctor.sh` deve sair com o código 0 |
| R03 | ⚠️ | O cache Maven do Gradle não é conferido (TEC-001-PROP-06) | Limitação declarada; registrar no relatório do DEV-010 |
| R04 | ⚠️ | Só o preset 0 garante `minSdk 29`. O preset 1 herda o mínimo do template | O DEV-010 compila pelo preset 0 (`build_android_apk.sh` já o usa), e o `verify_android_apk.sh` confere minSdk 29, targetSdk, arm64 e nenhuma permissão |
| R05 | ⚠️ | Android 10 não foi testado (DEV-001-P06) | Aparelho físico com Android 10 numa das faixas (R19) |
| R06 | ⚠️ | Só existe assinatura **debug**. A de produção (keystore de release, guarda e senha) não existe nem foi decidida. Para APK de teste, a debug basta | Decisão do criador antes de qualquer distribuição pública. Nunca versionar keystore nem senha |
| R07 | ⚠️ | **Keystore debug efêmero.** O build cria `~/.cache/f1000-android/keystore/debug.keystore` na sessão, e o certificado do TEC-001/TEC-002 (`57d76e65…a8af22`) não está mais disponível. Um APK novo **não instala por cima** de um APK anterior do mesmo pacote assinado com outra chave | O criador escolhe:<br>(a) desinstalar a versão anterior antes de instalar (perde os dados de teste anteriores);<br>(b) guardar fora do repositório um keystore debug estável e fornecê-lo por `F1000_DEBUG_KEYSTORE`.<br>Para testar atualização entre builds do DEV-010, (b) é necessário |
| R08 | ⛔ | **Versionamento da v0.1.0 indefinido**: `version/name`, `version/code` e `config/version`. O applicationId definitivo segue pendente (ART-001-D02; o DEV-008 avisa que trocar o applicationId não migra saves) | Decisão do criador. Proposta: `version/name="0.1.0"` (ou `0.1.0-rc.N` nos builds de teste), versionCode crescente a cada APK entregue, `config/version` igual ao `version/name`, pacote provisório mantido até a decisão de marca. Alteração nos presets 0 e 1 e no `project.godot`, só no DEV-010 |
| R09 | ⚠️ | Orientação fixa em paisagem (0). Não há `sensor_landscape` (valor 4, conferido no Godot 4.7.2), que permitiria girar 180° | Decisão do criador. Manter 0 atende a 027.09; `sensor_landscape` (4) melhora o uso com carregador e exige teste dos insets nos dois lados |
| R10 | ⛔ | Sem ícone de projeto nem de launcher. A exportação registra `No project icon specified` e usa o ícone do Godot (TEC-001-PROP-02) | Precisa das artes do ícone, conforme ART-001 §6 (192 principal; 432 adaptativos fg, bg e monocromático), validadas pelo `tools/art/validate_art.py`, e da decisão ART-001-D05 (campos dos presets) |
| R11 | ⛔ | Sem splash configurado: aparece o padrão do motor | Imagem do splash (ART-001 §7.1) e chaves `application/boot_splash/*` no DEV-010. Alternativa provisória, a decidir: `show_image=false` com `bg_color` da paleta |
| R12 | ⛔ | Identidade visual e nome: ART-001 (PR nº 20) e D01–D06 não aprovados. DESIGN-001 (PR nº 44) em revisão. O nome comercial está escolhido para a direção visual, mas não registrado no `REGISTRO-DE-DECISOES` (030.01 vigente). O DEV-009 manda não alterar applicationId nem nome interno | Decidir o nome exibido no APK de teste (proposta: manter "Fórmula 1000 DEV" até a decisão de marca) e se a v0.1.0 de teste leva identidade nova |
| R13 | ⚠️ | Nenhuma arte final, nem `assets/MANIFEST.csv` | Se houver artes no DEV-010, validar com `python3 -B tools/art/validate_art.py` (saída 0) e registrar a evidência |
| R14 | ⛔ | O diagnóstico TEC-002.1 está só na branch `tech/002.1-diagnostico` (não integrável). O plano do PR nº 39 aguarda as decisões PI-D01 a PI-D06 | Sem decisão e especificação, o primeiro APK do DEV-010 sai **sem** diagnóstico, ou o diagnóstico vira etapa posterior do próprio DEV-010 |
| R15 | ⛔ | O diagnóstico exige, conforme o plano:<br>• camada `diagnostics/` e regra de mão única no `dependency_checker.gd`;<br>• feature e entrada de teste (`run/main_scene.<feature>`);<br>• exclusão no preset de distribuição;<br>• ponto de injeção no `AppRoot` (código do DEV-007, Claude Chat);<br>• decorador do serviço de saves (DEV-008);<br>• listas fechadas e esquema 3 para DEV-008/009 | Especificação de integração com identificador do criador, depois do DEV-009 aprovado |
| R16 | ⚠️ | As ressalvas da rodada 3 do TEC-002.1 (limite de ZIPs, `clear` após a reabertura, `LEIAME` sobre adulteração) precisam ser tratadas antes de qualquer APK com diagnóstico | Na especificação de integração |
| R17 | ⛔ | DEV-009 (configurações e localização, PR nº 43) ainda em auditoria. O DEV-010 depende de DEV-001 a DEV-009 (Plano de desenvolvimento) | Aprovar e integrar o DEV-009 e confirmar o CI da `main` antes de compilar |
| R18 | ⛔ | Não há especificação `docs/entregas/DEV-010.md` | O ChatGPT especifica e o criador autoriza. Deve consolidar este documento, o plano do diagnóstico e as pendências físicas |
| R19 | ⛔ | Testes físicos impossíveis neste ambiente: sem aparelho, sem KVM e sem emulador ARM64 | O criador executa num aparelho. Pendências acumuladas para o DEV-010:<br>• DEV-001-P05 (três faixas) e P06 (Android 10);<br>• DEV-006 P01–P06;<br>• R-DEV007-01 (voltar, IME, colagem, cursor);<br>• R-DEV008-01 (durabilidade, rename, sem gravação em segundo plano ou ao fechar);<br>• R-DEV008-03 (migração v1 no Android);<br>• R-DEV008-04 (desempenho da lista de slots);<br>• 029F.04/05/06/20/21;<br>• TEC-002.1-P01/P02 (se houver diagnóstico).<br>O roteiro F01–F13 do PR nº 39 pode servir de base |
| R20 | ⚠️ | Páginas de 16 KB (Android 15+): o `verify_android_apk.sh` só avisa | Registrar o resultado do aviso no relatório do DEV-010. Sem NDK, conferir também a remoção de símbolos |

## 5. Sequência mínima até o primeiro APK v0.1.0

1. Decisões do criador:
   - R06/R07: assinatura e keystore debug estável;
   - R08: versão;
   - R09: orientação;
   - R10–R12: ícone, splash, nome e identidade;
   - PI-D01–D06: diagnóstico.
2. DEV-009 aprovado e integrado, com o CI da `main` verde (R17).
3. Especificação do DEV-010 (R18), com a especificação de integração do diagnóstico ou com o adiamento expresso dele (R14–R16).
4. Na sessão autorizada:
   - `android_setup.sh` com aceite de licenças (R02);
   - `android_doctor.sh` com saída 0;
   - ajustes autorizados de versão, ícone e splash;
   - `build_android_apk.sh` (preset 0);
   - `verify_android_apk.sh`;
   - entrega do APK fora do repositório, com SHA-256.
5. Testes físicos pelo criador (R19), com o resultado registrado no relatório do DEV-010.

## 6. Revisão complementar

**Mudança exclusivamente documental**, sem código, preset ou configuração. O `code-review` não se aplica.

Revisão documental contra:
- Plano de desenvolvimento (0.1.0, DEV-010);
- 027.09, 028, 029F;
- ART-001 e TEC-001;
- relatórios e pareceres do DEV-006, DEV-007 e DEV-008;
- especificação do DEV-009;
- plano do diagnóstico (PR nº 39);
- estado real da `main` `1cff3aa` e do ambiente (`android_doctor.sh`, `config.gradle` do template, `validate_art.py`).

Recursos REF-001 consultados como texto:
- `security-audit` (cadeia de suprimentos e exposição de dados): R03, R06, R07;
- `perf-profile` (metas): R19.
