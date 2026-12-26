# PROC-APK-01 — Chave de assinatura estável do APK

**Revisão 1.0 · 26/12/2026 · FEM-CCD · documental** · Cumpre a D-12 do [LEV-026](analises/LEV-026.md), aprovada pelo criador em 25/12/2026. Não altera código, preset nem workflow, e não autoriza gerar APK. Os nomes entre `< >` são marcadores: **nenhum valor real entra neste documento, no GitHub ou no chat**.

## 1. Resumo

- **Uma única chave de release**, gerada pelo criador no computador dele, assina todos os APKs a partir da 0.2.0. Com ela, uma versão nova instala por cima da anterior e os saves ficam.
- **Compilar e assinar são separados.** O CI ou uma sessão do Claude Code compila um APK **sem assinatura**; o criador assina no computador dele. Quem compila nunca recebe a chave.
- **Sem a chave ou a senha, nenhuma versão futura atualiza o jogo instalado.** O backup é a parte mais importante deste procedimento.
- **A ida para a chave estável exige uma última desinstalação**, porque as versões até a 0.1.2 usaram chaves descartadas.
- **Falta código para a 0.2.0:** hoje o projeto só gera APK de depuração. A mudança é uma entrega própria (§7, passo 3).

**Decidir primeiro:** P1 (em que computador a chave fica) e P2 (assinar no computador ou no CI), na §8.

## 2. Regras

| Pode ser público | Nunca sai da guarda do criador |
| --- | --- |
| Impressão SHA-256 do certificado | Arquivo da chave (keystore), mesmo protegido por senha |
| Apelido da chave (alias) e nome no certificado | Senha, inteira ou em parte |
| SHA-256 do APK | Local do arquivo, das cópias e da senha |

1. A chave e a senha não vão para repositório, issue, PR, log, captura, chat ou nuvem de sessão do Claude. Se isso acontecer, mesmo por engano, vale a §5.3.
2. Nenhum executor pede, recebe ou gera a chave de release.
3. A chave de release **não assina APK de depuração**. Um APK depurável permite ler os saves pelo cabo USB; assinado com esta chave, instalaria por cima do jogo do criador.
4. APK só de medição, como o da D-04, usa chave descartável.
5. O nome do certificado fica visível em todo APK. Não usar nome pessoal, e-mail ou endereço.

O `.gitignore` já recusa `*.keystore`, `*.jks`, `*.p12` e `export_credentials.cfg`. É a segunda barreira; a primeira é o arquivo nunca entrar na pasta do projeto.

## 3. Gerar e guardar (criador, uma única vez)

**Onde:** computador de confiança, com JDK 17, em pasta privada que não seja repositório nem sincronizada com nuvem. Não usar computador compartilhado nem sessão remota.

1. Criar a senha num gerenciador de senhas: longa, aleatória, única, só com letras e números, para evitar erro de digitação e de escape.
2. Gerar a chave:

   ```
   keytool -genkeypair -storetype PKCS12 -keystore <ARQUIVO_DA_CHAVE> -alias <ALIAS> -keyalg RSA -keysize 4096 -validity 10000 -dname "CN=<NOME_PUBLICO>"
   ```

   O `keytool` pede a senha na tela. **Nunca** acrescentar `-storepass` ou `-keypass`: a senha ficaria no histórico. O formato PKCS12 usa uma senha só para o arquivo e a chave. A validade é de cerca de 27 anos.
3. Ler a impressão do certificado:

   ```
   keytool -list -v -keystore <ARQUIVO_DA_CHAVE> -alias <ALIAS>
   ```

4. Fazer o backup da §5.1 e **testar a restauração** antes de assinar qualquer APK.
5. Registrar no PR da 0.2.0 **só** o alias e a linha `SHA256:`. Essa impressão passa a ser a referência de todos os APKs seguintes.

## 4. Usar a chave sem expô-la

### 4.1 Build local ou em sessão do Claude Code

1. **Compilar sem assinatura**, no commit autorizado: exportação de release com `package/signed=false`. O resultado é `<APK_SEM_ASSINATURA>` e o SHA-256 dele.
2. **Assinar no computador do criador.** Basta o JDK e o `apksigner` do Android SDK oficial, em Windows, macOS ou Linux.
   - Conferir o SHA-256 do arquivo recebido contra o publicado.
   - Assinar. O `apksigner` pede a senha na tela:

     ```
     apksigner sign --ks <ARQUIVO_DA_CHAVE> --ks-key-alias <ALIAS> --out <APK_FINAL> <APK_SEM_ASSINATURA>
     ```

   - Conferir:

     ```
     apksigner verify --verbose --print-certs <APK_FINAL>
     ```

3. **Só publicar se** a verificação passar com esquema v2 ou superior, um signatário e **impressão igual à registrada na §3**. O `apksigner` mostra a impressão em minúsculas e sem dois-pontos; o `keytool`, em maiúsculas e com dois-pontos. O valor é o mesmo.
4. Publicar os SHA-256 do APK sem assinatura e do final. Eles são diferentes, e isso é esperado.

**Por que não deixar o Godot assinar:** o Godot 4.7.2 passa a senha na linha de comando do Gradle, visível a outros processos do computador durante o build. O roteiro atual também a grava num arquivo temporário. Separar as etapas elimina os dois casos.

### 4.2 CI manual, modo A: CI sem a chave (recomendado)

O workflow manual roda a suíte, compila o APK **sem assinatura** e o entrega como artefato, com o SHA-256 e retenção curta. O criador baixa e assina como na §4.1. Nenhum segredo é cadastrado no GitHub, então não há o que vazar nos logs.

### 4.3 CI manual, modo B: CI com a chave (alternativa)

Só faz sentido se o criador não puder assinar num computador. **Hoje não é seguro:**

- No GitHub, quem tem permissão de escrita consegue ler os segredos do repositório: basta enviar um workflow que os use. Isso inclui as sessões do Claude Code.
- Um segredo restrito a um ambiente (*environment*) resolveria em parte, mas não existe em repositório privado no plano gratuito, que era o deste projeto na última verificação registrada (06/12/2026).
- No plano Pro, o ambiente pode ser limitado à `main`, mas a aprovação manual antes de usar a chave continua só para repositórios públicos.
- As decisões da DEV-010 (§9) proíbem a chave em Secrets. O modo B exige revogá-las expressamente.

Se o criador o escolher mesmo assim, as condições mínimas são:

1. Plano Pro, `main` protegida contra envio direto e ambiente limitado à `main`.
2. Dois segredos **do ambiente**, cadastrados pelo próprio criador na página do GitHub: a chave em Base64 e a senha. Base64 não é proteção, só formato.
3. Disparo só manual, com um trabalho separado para assinar: recebe o APK pronto e não roda código do projeto, Gradle nem ações de terceiros.
4. Chave gravada em pasta temporária privada; senha entregue por `--ks-pass env:<VARIAVEL>`, nunca por `pass:`; sem `set -x`; chave apagada no fim, mesmo com falha.
5. Impressão conferida contra a registrada. Se diferir, nada é publicado.
6. O backup da §5 continua obrigatório: o GitHub não devolve um segredo cadastrado.

### 4.4 Depois de cada assinatura

- `git status` limpo e nenhum arquivo de chave no projeto ou na pasta de entrega.
- Nenhuma senha em log, relatório ou captura. Quem confere é o criador; **não digitar a senha numa busca**.
- Relatório do APK com: commit, versão, SHA-256 dos dois arquivos, impressão e resultado da verificação.

## 5. Backup e recuperação

### 5.1 Cópias

| Item | Onde | Quantas |
| --- | --- | --- |
| Arquivo da chave | Computador do criador, mais dois dispositivos desligados da rede, **em lugares físicos diferentes** | 3 |
| Senha | Gerenciador de senhas, mais uma cópia em papel guardada **longe das cópias da chave** | 2 |
| Alias e impressão | Relatório do APK no repositório | Público |

Chave e senha nunca ficam juntas. Uma sem a outra não assina nada.

### 5.2 Teste de restauração

Fazer ao criar a chave, a cada seis meses e antes de um APK público. A partir de **cada cópia**, e com a senha lida do **backup**, rodar o `keytool -list` da §3 e comparar a impressão. Registrar só data e resultado. Cópia que falhar é substituída no mesmo dia.

### 5.3 Incidentes

| Situação | O que fazer | Saves |
| --- | --- | --- |
| Computador perdido, com cópia boa | Restaurar da cópia. Se o arquivo ficou exposto, tratar também como vazamento | Mantidos |
| Uma cópia perdida ou ilegível | Refazer a partir de outra e testar | Mantidos |
| **Todas as cópias ou a senha perdidas** | Não há recuperação. Chave nova, com aviso antes da próxima versão | **Perdidos** ao trocar de versão |
| **Chave ou senha vazada**, ainda em posse do criador | Parar builds. Gerar outra chave e fazer a **rotação** (§5.4). Senha digitada no chat conta como vazamento | Mantidos, se a rotação funcionar no aparelho |

Trocar só a senha não resolve um vazamento em que o arquivo também saiu: a cópia vazada continua abrindo com a senha antiga.

### 5.4 Rotação

O Android aceita trocar de chave quando a **antiga autoriza a nova**, num registro que acompanha o APK (`apksigner rotate` e assinatura com `--lineage`). O jogo exige Android 13, que oferece esse recurso. Três limites:

- só funciona com a chave antiga em mãos: serve para vazamento, **não para perda**;
- aparelhos que ainda não receberam a versão nova continuam aceitando a chave antiga;
- o comando foi provado aqui, mas a instalação por cima **não foi testada em aparelho**. Testar antes de depender dela.

O arquivo do registro de rotação entra no backup da §5.1.

## 6. O que acontece com os saves

O Android guarda os saves na área privada do jogo e só deixa instalar por cima um APK com o mesmo pacote e uma assinatura aceita.

| Caso | Instalação | Saves |
| --- | --- | --- |
| **Mesma chave**, `versionCode` maior | Atualiza por cima | **Mantidos**; o jogo converte os antigos ao abrir |
| Mesma chave, `versionCode` menor | Recusada | Mantidos na versão instalada |
| **Chave diferente**, sem rotação | Recusada: o jogo atual segue funcionando | Mantidos **até desinstalar** |
| Chave diferente, depois de desinstalar | Instala como jogo novo | **Apagados, sem volta** |
| Chave nova com rotação | Deve atualizar por cima (§5.4) | Mantidos, a confirmar no aparelho |
| Desinstalar ou limpar os dados, com qualquer chave | — | **Apagados, sem volta** |

- **Não há rede de segurança.** O jogo não exporta saves, e o APK 0.1.2 declara `allowBackup=false`, que o exclui do backup do Android.
- **Mudar o nome do pacote** cria outro aplicativo, sem acesso aos saves do primeiro.
- **Da 0.1.x para a 0.2.0:** desinstalar é inevitável, e as carreiras de teste se perdem. É a última vez, se a chave for mantida.
- **A chave não garante a conversão.** Ela só permite instalar por cima; ler o save antigo é trabalho da migração da DEV-026.

## 7. Ordem de execução antes do APK da 0.2.0

| # | Passo | Quem | Pronto quando |
| ---: | --- | --- | --- |
| 1 | Responder à §8 e integrar este documento | Criador | Decisões no registro contínuo |
| 2 | Gerar a chave, fazer as cópias e testar a restauração (§3, §5) | Criador | Alias e impressão publicados; três cópias conferidas |
| 3 | **OPS-APK-01**, entrega de código: preset de release sem assinatura; exportação de release no roteiro, que hoje só exporta depuração; conferência de APK não depurável e da impressão; no modo A, compilação no CI manual | Executor | PR auditado e integrado |
| 4 | Ensaio com **chave descartável** e pacote de teste separado: compilar, assinar, instalar, salvar, instalar uma segunda versão por cima e reabrir a carreira. Testar também a recusa com outra chave e a rotação | Executor e criador | Saves mantidos no aparelho; resultados no relatório |
| 5 | Fechar a 0.2.0 na `main`: DEV-026B, demais entregas, `versionName` 0.2.0 e `versionCode` **4** (a 0.1.2 usou 3) | Executor | Suíte completa local no commit final |
| 6 | Rodar o CI manual nesse commit (OPS-CI-02) | Criador ou executor autorizado | Verde no mesmo SHA |
| 7 | Autorizar o build, citando o SHA | Criador | Comentário no PR |
| 8 | Compilar sem assinatura e publicar o SHA-256 | Executor ou CI | Arquivo entregue |
| 9 | Assinar e conferir a impressão (§4.1) | Criador | Impressão igual à do passo 2 |
| 10 | Desinstalar a 0.1.x, instalar a 0.2.0 e testar | Criador | Roteiro de aparelho aprovado, inclusive a PEND-PERF025-09 |
| 11 | Guardar o APK final e o relatório | Criador e executor | SHA-256 registrado |

- Os passos 2 e 3 podem andar juntos. **Nenhum passo depois do 7 começa sem os anteriores.**
- O APK de medição da D-04 acontece antes, com chave descartável, e não depende deste procedimento. Se usar o mesmo pacote do jogo, terá de ser desinstalado antes da 0.2.0.
- **A primeira prova real** da chave é a versão seguinte: ela deve instalar por cima da 0.2.0 e abrir a mesma carreira. Incluir esse teste no aceite da próxima versão.

## 8. Decisões para o criador

| ID | Pergunta | Recomendação |
| --- | --- | --- |
| **P1** | Em que computador a chave é gerada e usada? | Num computador **seu**. A DEV-010 registrou que não havia computador com `adb`; para assinar, `adb` não é necessário. Sem nenhum computador, este procedimento não pode ser cumprido como está |
| **P2** | Quem assina? | **Modo A:** o CI ou o executor compila, você assina |
| **P3** | O APK da 0.2.0 deixa de ser de depuração? | **Sim**, release desde a 0.2.0 |
| **P4** | Alias e nome público do certificado? | Você escolhe, sem dado pessoal. Os dois acompanham a chave por toda a vida dela |
| **P5** | Este documento substitui a §9 da DEV-010 (keystore de teste, K1 a K7) para o APK de release? | **Sim.** A proibição de chave no GitHub e no chat continua |

## 9. Fontes, provas e limites

- **Repositório:** DEV-010 §§8, 9 e 18, relatórios dos APKs 0.1.0 a 0.1.2, `export_presets.cfg` e `tools/android/`.
- **Godot 4.7.2-stable,** `platform/android/export/export_plugin.cpp`: senha na linha de comando do Gradle e `package/signed` como chave da assinatura.
- **GitHub,** documentação oficial (`github/docs`): ambientes, revisores por plano e acesso aos segredos por quem tem escrita.
- **Provado neste trabalho,** com chaves descartáveis já apagadas e um pacote de sistema como APK de prova: geração, leitura da impressão, assinatura com a senha pedida na hora e por variável, recusa com senha errada, mesma impressão a partir da cópia, e rotação. O `apksigner` usado foi o 31.0.2 do Ubuntu, não o do SDK do projeto.
- **Não provado:** build de release do jogo, instalação por cima em aparelho e plano atual da conta no GitHub. As regras de instalação do Android vêm de conhecimento da plataforma, coerente com os relatórios da 0.1.1 e da 0.1.2; o passo 4 as confirma.
- **Revisão complementar:** nenhum arquivo do CCGS 1.3.0 lido, porque o zip está indisponível nesta sessão (limitação registrada). `code-review` não aplicado: mudança exclusivamente documental. Revisão própria no eixo `security-audit`.
