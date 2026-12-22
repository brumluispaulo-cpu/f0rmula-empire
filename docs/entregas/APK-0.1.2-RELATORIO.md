# APK 0.1.2 — relatório de compilação (DEV-010 §18)

Revisão 1.0 | 21/12/2026 | Executor: FEM-CCD | Autorização C10 do criador (21/12/2026): compilar o APK 0.1.2 no SHA da `main` resultante do PR nº 126, conforme a DEV-010 §18. Condições: chave de teste nova, mesmo recorte do K5 e Maven com até 3 tentativas, com 15 min de intervalo. Entrega na conversa e cópia na pasta oficial do projeto no Drive.

## 1. Resultado

| Item | Valor |
| --- | --- |
| Resultado | **SUCESSO na tentativa 1**, sem nova tentativa e sem erro do Maven |
| Commit | `fd3ac44252aa59acfe26e3466e07b58fd88cbb1f`, merge do #126, árvore limpa. CI da `main` [50920130677](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/actions/runs/50920130677): **success** |
| APK | `formula1000-dev-debug-gradle.apk`, 84.138.609 bytes |
| **SHA-256 do APK** | `afd3c745c062867f6ed2f81af1c74e3def9c3e8eb33e247c25fdce2f1bb50d1e` |
| Pacote e versão | `com.motorsportempire.manager`, versionName `0.1.2`, versionCode `3` |
| Rótulo | Motorsport Empire |
| SDK e ABI | minSdk 33, targetSdk 36, só `arm64-v8a`, nenhuma permissão |
| Assinatura | Esquema v2 verificado (`apksigner` com saída 0), 1 signatário |
| **Certificado (SHA-256)** | `82:A1:CC:FE:63:56:C9:7F:BB:AA:8D:C4:BB:FE:99:73:25:5C:7B:52:47:84:35:1B:B4:10:DD:57:5A:1E:84:C1`; DN `CN=Motorsport Empire Teste`; alias `motorsportempire-teste-012` |
| Manifesto de fontes | `78e4c958ac1332e1ce56b9b363a333555539ce1658e510c78b87c5cfa744eeaf` |
| Ambiente | Godot 4.7.2-stable (`8d106cbe…f71e`), OpenJDK 17.0.21.1, build-tools 36.1.0, platform android-36, NDK 29.0.14206865, AGP 8.6.1, Gradle 8.11.1 (52 s) |

**Instalação no aparelho.** A chave de teste é nova e diferente da chave da 0.1.1 (`C2:28:63:…:70:8D:1C`). O Android recusa atualizar um aplicativo assinado com outro certificado. Por isso é preciso **desinstalar a 0.1.1 antes** de instalar a 0.1.2. A desinstalação apaga os saves e as preferências locais, como previsto na §18 para a fase sem saves a preservar.

## 2. Conteúdo da 0.1.2 em relação à 0.1.1

| PR | Itens |
| --- | --- |
| #125 | BUG-COR-02 e UX-COR-01: grade de 24 amostras tocáveis por cor; o campo #RRGGBB passa a ser opção avançada; limite de 7 caracteres depois de normalizar, com erro próprio de tamanho; correção B1, que normaliza a entrada completa, sem corte |
| #118 | CONS-001: GDD 1.4.0, só documentação, sem efeito no APK |
| #126 | Versão 0.1.2, version/code 3 |

## 3. Critérios (DEV-010 §18, AC-01 a AC-14)

O roteiro terminou com `FALHAS=0`, e todos os critérios foram aprovados:

| Critério | Verificação |
| --- | --- |
| AC-01 | Commit autorizado e árvore limpa no `build-info.txt` |
| AC-02 | Pacote, minSdk 33, targetSdk 36, só arm64-v8a, nenhuma permissão |
| AC-03 | versionName 0.1.2 e versionCode 3 |
| AC-04 | Rótulo "Motorsport Empire" |
| AC-05 | `apksigner` com saída 0, v2 validado, impressão do APK igual à do K2 |
| AC-06 | Aviso de ícone do motor registrado (padrão, como nas versões anteriores) |
| AC-07 | `sha256sum --strict -c SHA256SUMS` e conciliação em `.sha256`, `build-info`, `RESULTADO.txt`, `SHA256SUMS` e verificação |
| AC-10 | `test_android_tools.sh` com integração: 38 casos, 366/366 |
| AC-11 | Informativo: bibliotecas nativas alinhadas em 16 KB |
| AC-12 | NDK 29.0.14206865; log sem "Unable to strip" |
| AC-13 | `git status` limpo; nenhum keystore no Git |
| AC-14 | Sem `tests/experiments` nem diagnóstico TEC-002.1 no manifesto; cena principal `app_root` |
| §10.5 | `verify_android_apk.sh` com saída 0, CONFORME |

**Suíte antes do build.** `tools/run_tests.sh` passou em todas as etapas, com 497/497 testes, no commit `465215d` (branch do #126). A árvore desse commit é idêntica à de `fd3ac44`, conforme `git rev-parse <commit>^{tree}`. O log está em `run-tests-465215d.log`.

## 4. Chave e segredo (K1–K7, recorte do K5 da §18.2)

- A senha nasceu numa variável (`openssl rand -hex 24`, 48 caracteres). Nunca foi impressa. Chegou ao `keytool` só por `-storepass:env` e ao build pelo ambiente.
- A chave é PKCS12, RSA 2048, com validade de 10.000 dias, guardada num diretório temporário com permissão 700.
- **K6:**
  - nenhum keystore, credencial ou configuração do editor na saída, na cópia de entrega ou nas evidências;
  - a busca literal da senha nesses três lugares terminou sem ocorrência (saída 0);
  - o subprocesso de testes rodou sem as variáveis da chave.
- **Limpeza:**
  - a senha saiu do ambiente, e o keystore e os temporários foram removidos (linha `LIMPEZA` no fim do log);
  - depois do build, uma busca por `*.keystore`, `*.jks` e `*.p12` no repositório, no diretório de trabalho Android e na área temporária da sessão não encontrou nenhum arquivo.
- Não usei `--accept-android-sdk-licenses` e não contornei a rede. O SDK, o NDK e o cache Gradle são os da preparação C05/C06/C08.

## 5. Roteiro

O roteiro `roteiro-build_f6.sh.txt` é o mesmo da 0.1.1 (`build_f5.sh`, publicado no #124). Mudaram só estes itens:

- o alias da chave nova;
- as pastas de evidência e de entrega;
- o AC-03, agora para 0.1.2 / 3.

## 6. Entrega e Drive

- **Na conversa:** foram entregues o APK e o `.sha256`.
- **No Drive (pasta oficial "FÓRMULA EMPIRE MANAGER / 02 - ANDROID"):** o APK **não pôde ser enviado**. O conector do Google Drive recusa envios acima de cerca de 7 MB, e o APK tem 84 MB. Nada foi enviado e não tentei outro caminho.
  - Na mesma pasta, gravei `MotorsportEmpire-0.1.2-code3-fd3ac44.sha256.txt`, com o commit, o tamanho, o SHA-256 e o certificado. Ele permite conferir a cópia depois de enviá-la manualmente.
  - **PEND-APK-012-01:** a cópia do APK no Drive tem de ser enviada pelo criador. Sugestão de nome: `MotorsportEmpire-0.1.2-code3-fd3ac44.apk`.

## 7. Evidências

Ficam em `docs/entregas/evidencias/APK-0.1.2/`:

- `tentativa-1/`: K2, build, verificação, ferramentas Android, badging, xmltree, apksigner, conciliação, K6, `build-info.txt`, `RESULTADO.txt`, `SHA256SUMS`, os logs do build (`logs-build/`) e `saida-roteiro.log` (saída completa);
- `roteiro-build_f6.sh.txt`;
- `run-tests-465215d.log`.

O APK não está no Git.

## 8. Revisão complementar

O zip do CCGS 1.3.0 não estava disponível nesta sessão, então nenhum arquivo do pacote foi lido (limitação registrada). A revisão foi feita nestes eixos:

- **`security-audit`:** segredo, K6, limpeza e licenças;
- **`code-review`:** diferenças do roteiro em relação ao da 0.1.1. São só três substituições de texto, sem mudança de lógica.

Não houve alteração de código de jogo nesta etapa. O PR nº 126 só mudou a versão.
