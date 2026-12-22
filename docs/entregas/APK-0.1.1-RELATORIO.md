# APK 0.1.1 — relatório de compilação (DEV-010 §18)

Revisão 1.0 | 21/12/2026 | Executor: FEM-CCD | Autorização C09 do criador (21/12/2026): compilar o APK 0.1.1 no SHA da `main` resultante do PR nº 123, conforme a DEV-010 §18 (rev. 1.5). Chave de teste nova, mesmo recorte do K5, Maven com até 3 tentativas e 15 min de intervalo, entrega na conversa.

## 1. Resultado

| Item | Valor |
| --- | --- |
| Resultado | **SUCESSO na tentativa 1** (sem nova tentativa; sem erro do Maven) |
| Commit | `e1863c4d5c83b39467ec5b7d5a0862bee0d40cfd` (merge do #123, árvore limpa). CI da `main` [50793428962](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/actions/runs/50793428962) **success** |
| APK | `formula1000-dev-debug-gradle.apk`, 84.129.583 bytes |
| **SHA-256 do APK** | `90e47bebfdc76b5abde30d744d092826ea18b5f173dc9863aebaebc1fbd855a3` |
| Pacote / versão | `com.motorsportempire.manager`, versionName `0.1.1`, versionCode `2` |
| Rótulo | Motorsport Empire |
| SDK / ABI | minSdk 33, targetSdk 36, só `arm64-v8a`, nenhuma permissão |
| Assinatura | Esquema v2 verificado (`apksigner` saída 0), 1 signatário |
| **Certificado (SHA-256)** | `C2:28:63:0C:A5:7D:8F:43:DB:0C:D6:9A:B1:D3:C1:E3:90:9F:D9:37:1C:15:62:12:69:42:34:63:AB:70:8D:1C`; DN `CN=Motorsport Empire Teste`; alias `motorsportempire-teste-011` |
| Manifesto de fontes | `9f76cef03f3ac8629c1ec5a4087936a3cdc0a397ef65e251bff255e9ca84dead` |
| Ambiente | Godot 4.7.2-stable (`8d106cbe…f71e`), OpenJDK 17.0.21.1, build-tools 36.1.0, platform android-36, NDK 29.0.14206865, AGP 8.6.1, Gradle 8.11.1 (63 s) |

**Instalação no aparelho.** A chave de teste é nova e diferente da 0.1.0 (`E5:6E:30:…:60:8E:35`). O Android recusa atualizar um aplicativo assinado com outro certificado, então é preciso **desinstalar a 0.1.0 antes** de instalar a 0.1.1. A desinstalação apaga os saves e preferências locais da 0.1.0. É o caminho previsto na §18 para a fase sem saves a preservar.

## 2. Conteúdo da 0.1.1 em relação à 0.1.0

| PR | Itens |
| --- | --- |
| #119 | BUG-COR-01 e UX-COR-01: a cor é gravada ao sair do campo e ao confirmar; a entrada é normalizada (#, maiúsculas, sem espaços); teclado sem sugestões; exemplo distinto de valor |
| #121 | UX-INV-01: Ambicioso e Elite exigem reputação 30/50, com a regra no domínio e o requisito visível. UX-UI-01: "Sem alterações." numa linha. UX-UI-02: "Remover" sem marca de seleção |
| #112 | P1-2: CI com checkout esparso (sem efeito no APK) |
| #123 | Versão 0.1.1 / version/code 2 |

## 3. Critérios (DEV-010 §18, AC-01 a AC-14)

Todos aprovados no roteiro (`FALHAS=0`):

| Critério | Verificação |
| --- | --- |
| AC-01 | Commit autorizado e árvore limpa no `build-info.txt` |
| AC-02 | Pacote, minSdk 33, targetSdk 36, só arm64-v8a, nenhuma permissão |
| AC-03 | versionName 0.1.1 e versionCode 2 |
| AC-04 | Rótulo "Motorsport Empire" |
| AC-05 | `apksigner` saída 0, v2 validado, impressão do APK igual à do K2 |
| AC-06 | Aviso de ícone do motor registrado (padrão, como na 0.1.0) |
| AC-07 | `sha256sum --strict -c SHA256SUMS` e conciliação em `.sha256`, `build-info`, `RESULTADO.txt`, `SHA256SUMS` e verificação |
| AC-10 | `test_android_tools.sh` com integração: 38 casos, 366/366 |
| AC-11 | Informativo: bibliotecas nativas alinhadas em 16 KB |
| AC-12 | NDK 29.0.14206865; log sem "Unable to strip" |
| AC-13 | `git status` limpo; nenhum keystore no Git |
| AC-14 | Sem `tests/experiments` nem diagnóstico TEC-002.1 no manifesto; cena principal `app_root` |
| §10.5 | `verify_android_apk.sh` saída 0, CONFORME |

**Suíte antes do build.** `tools/run_tests.sh` passou em todas as etapas, com 486/486, no commit `d0e587e`. A árvore desse commit é idêntica à de `e1863c4` (`git ls-tree`). Log em `run-tests-d0e587e.log`.

## 4. Chave e segredo (K1–K7, recorte do K5 da §18.2)

- A senha nasceu numa variável (`openssl rand -hex 24`, 48 caracteres). Nunca foi impressa, foi passada ao `keytool` só por `-storepass:env` e ao build pelo ambiente.
- Chave PKCS12, RSA 2048, validade de 10.000 dias, num diretório temporário com permissão 700.
- **K6:**
  - nenhum keystore, credencial ou configuração do editor na saída, na cópia de entrega ou nas evidências;
  - a busca literal da senha nesses três lugares terminou sem ocorrência (saída 0);
  - o subprocesso de testes rodou sem as variáveis da chave.
- **Limpeza:** a senha saiu do ambiente e o keystore e os temporários foram removidos (`LIMPEZA` no fim do log). Depois do build, uma busca por `*.keystore`, `*.jks` e `*.p12` no repositório, no diretório de trabalho Android e na área temporária da sessão deu zero.
  - Antes dessa busca, removi da área temporária uma `debug.keystore` gerada automaticamente pelo editor às 01:56 numa pasta `user://` isolada de uma verificação anterior da DEV-010-M. Ela não tem relação com este build.
- Não usei `--accept-android-sdk-licenses` e não contornei a rede. O SDK, o NDK e o cache Gradle são os da preparação C05/C06/C08.

## 5. Roteiro

O roteiro `roteiro-build_f5.sh.txt` é o mesmo da 0.1.0 (`build_f4.sh`, publicado no #117), com cinco mudanças:

- o alias da chave nova;
- as pastas de evidência e de entrega;
- AC-03 para 0.1.1 / 2;
- a lista de campos impressos;
- **a correção da PEND-DEV010-F4-01:** a verificação de minSdk passa a aceitar `minSdkVersion:'33'`, que é o que o `aapt2` 36.1.0 imprime. Na 0.1.0, essa conferência falhou só pelo padrão.

## 6. Evidências

`docs/entregas/evidencias/APK-0.1.1/`:
- `tentativa-1/`: K2, build, verificação, ferramentas Android, badging, xmltree, apksigner, conciliação, K6, `build-info.txt`, `RESULTADO.txt`, `SHA256SUMS`, os logs do build e `saida-roteiro.log`, que é a saída completa;
- `roteiro-build_f5.sh.txt`;
- `run-tests-d0e587e.log`.

O APK foi entregue na conversa com o criador. Não está no Git.

## 7. Revisão complementar

O zip do CCGS 1.3.0 não estava disponível nesta sessão, então nenhum arquivo do pacote foi lido (limitação registrada). Revisão nos eixos:

- **`security-audit`:** segredo, K6, limpeza e licenças;
- **`code-review`:** diferenças do roteiro em relação ao da 0.1.0 e `shellcheck` 0.11.0, com um só aviso informativo (SC2329, `cleanup` chamado pelo `trap`).

Sem alteração de código de jogo nesta etapa.
