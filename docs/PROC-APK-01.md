# PROC-APK-01 — Chave de assinatura estável do APK

**Revisão 1.1 · 26/12/2026 · FEM-CCD · documental** · Cumpre a D-12 do [LEV-026](analises/LEV-026.md). Não altera código, preset nem workflow, e não autoriza gerar APK. Os nomes entre `< >` são marcadores: **nenhum valor real entra neste documento, no GitHub ou no chat**.

**O que mudou da 1.0:** o criador informou que **não tem computador, só um celular Android** (P1), e aprovou P2 a P5. A geração, a guarda e a assinatura foram reescritas com três alternativas. A OPS-APK-01 virou entrega registrada da 0.2.0 (§9).

## 1. Resumo e recomendação

**Recomendo a alternativa (a): gerar a chave e assinar no próprio celular, com o Termux.** Dispensa computador, não tem custo, mantém a chave fora do alcance das sessões do Claude e cumpre a P2 (o criador assina). Os comandos foram provados num Termux oficial, ainda que não num celular.

| | (a) Termux no celular | (b) GitHub Actions | (c) Google Play |
| --- | --- | --- | --- |
| Quem guarda a chave do jogo | Criador | GitHub, com cópia do criador | Google |
| Viável hoje? | **Sim** | **Não como pedido:** exige repositório público ou plano Enterprise | Sim, com conta, custo e trabalho extra |
| Sessões do Claude alcançam a chave? | Não | **Só a aprovação e a `main` protegida impedem** | Não |
| Perda da chave | Sem volta | Sem volta, se não houver cópia | A do jogo fica com o Google; a de envio pode ser trocada |
| Precisa de computador? | Não para assinar | Não para assinar | Não identificado; falta provar no celular |

- **O ponto fraco da (a) é o backup:** se o celular sumir sem cópia fora dele, nenhuma versão futura atualiza o jogo instalado.
- **A (a) não fecha a porta para a (c).** O Google aceita receber uma chave já existente. Entrando na Play com **a mesma chave**, os saves continuam.
- **Assunto novo, válido para qualquer APK:** o Android passou a exigir registro de quem distribui aplicativos (§7).

## 2. Regras comuns

| Pode ser público | Nunca sai da guarda do criador |
| --- | --- |
| Impressão SHA-256 do certificado | Arquivo da chave, mesmo protegido por senha |
| Apelido da chave (alias) e nome no certificado | Senha, inteira ou em parte |
| SHA-256 do APK | Local do arquivo, das cópias e da senha |

1. Compilar e assinar são separados. Quem compila entrega um APK **sem assinatura** e nunca recebe a chave.
2. Nenhuma sessão do Claude pede, recebe ou gera a chave. Senha ou arquivo enviado no chat conta como vazamento (§6.2).
3. A chave **não assina APK de depuração**, que permite ler os saves pelo cabo USB. O APK de medição da D-04 usa chave descartável.
4. O nome no certificado fica visível em todo APK: não usar nome pessoal, e-mail ou endereço.
5. Só é publicado o APK cuja impressão seja **igual à registrada** na criação da chave.

## 3. Alternativa (a): Termux no celular

### 3.1 Preparar

1. Instalar o Termux **pela F-Droid**. Não usar o APK do GitHub: ele é assinado com uma chave de teste **pública**, e qualquer pessoa pode criar uma "atualização" falsa que leria a chave do jogo. A versão da Play é experimental.
2. No Termux:

   ```
   pkg update
   pkg install openjdk-21 apksigner
   termux-setup-storage
   ```

   Ocupa cerca de 330 MB. O último comando dá acesso à pasta de downloads.

### 3.2 Gerar a chave, uma única vez

1. Criar a senha no gerenciador de senhas: longa, aleatória, só com letras e números.
2. Gerar, na área privada do Termux:

   ```
   umask 077
   mkdir -p <PASTA_PRIVADA>
   keytool -genkeypair -storetype PKCS12 -keystore <PASTA_PRIVADA>/<ARQUIVO_DA_CHAVE> -alias <ALIAS> -keyalg RSA -keysize 4096 -validity 10000 -dname "CN=<NOME_PUBLICO>"
   ```

   A senha é pedida na tela e não aparece. **Nunca** acrescentar `-storepass` ou `-keypass`: ela ficaria no histórico.
3. Ler a impressão:

   ```
   keytool -list -v -keystore <PASTA_PRIVADA>/<ARQUIVO_DA_CHAVE> -alias <ALIAS>
   ```

4. Fazer o backup da §3.4 e testá-lo **antes** de assinar qualquer APK. Só então publicar no PR o alias e a linha `SHA256:`.

### 3.3 Assinar cada APK

1. Baixar o APK sem assinatura e conferir o SHA-256 contra o publicado: `sha256sum <APK_SEM_ASSINATURA>`.
2. Assinar e conferir:

   ```
   apksigner sign --ks <PASTA_PRIVADA>/<ARQUIVO_DA_CHAVE> --ks-key-alias <ALIAS> --out <APK_FINAL> <APK_SEM_ASSINATURA>
   apksigner verify --verbose --print-certs <APK_FINAL>
   ```

3. Comparar a impressão com a registrada. O `keytool` mostra maiúsculas com dois-pontos; o `apksigner`, minúsculas sem. O valor é o mesmo.
4. Copiar o APK final para os downloads, instalar e publicar os dois SHA-256. O arquivo `.idsig` que o `apksigner` cria pode ser apagado.

### 3.4 Backup e recuperação

| Item | Onde | Quantas |
| --- | --- | --- |
| Arquivo da chave | Área privada do Termux, mais **dois** dispositivos fora do celular, em lugares diferentes (pendrive USB-C, cartão, outro aparelho) | 3 |
| Senha | Gerenciador de senhas, mais papel guardado longe das cópias | 2 |

- **Para copiar:** passar o arquivo pela pasta de downloads, mover para o dispositivo e apagar de lá.
- **Para testar cada cópia:** trazê-la de volta, rodar o `keytool -list` com a senha lida do **papel** e comparar a impressão. Repetir a cada seis meses e antes de APK público. Cópia que falhar é refeita no mesmo dia.
- **Não usar Google Drive ou outro serviço ligado ao Claude.** As sessões podem ter conector para o Drive. Nuvem, se usada, só em conta separada e sem a senha na mesma conta.
- **Recuperar** é instalar o Termux em outro celular e copiar o arquivo de volta. Foi provado que a cópia abre com a mesma impressão.
- **Desinstalar o Termux ou limpar os dados dele apaga a chave local.**

### 3.5 Riscos, saves e computador

| Ponto | Situação |
| --- | --- |
| **Sessões do Claude** | Não têm acesso ao celular nem à área privada do Termux. Isso deixa de valer se o Claude Code for instalado **no mesmo Termux**: não fazer |
| Celular perdido ou roubado | Recuperável pelas cópias. A senha forte protege o arquivo; usar bloqueio de tela |
| Aplicativo malicioso no celular | Não lê a área privada do Termux, mas pode ler a pasta de downloads durante a cópia |
| Erro de digitação | Senha errada só é recusada. APK errado é barrado pelo SHA-256 e pela impressão |
| Android encerrar o Termux | Possível no Android 12 ou superior. Basta repetir: assinar leva segundos |
| **Saves** | Mantidos em toda atualização com a mesma chave |
| **Ainda precisa de computador** | Nada para gerar, assinar ou instalar. Continuam sem execução os testes que usam `adb` (PEND-DEV010-F4-ADB) |

## 4. Alternativa (b): chave no GitHub Actions

### 4.1 Por que não funciona hoje como pedido

O pedido junta três proteções: ambiente (*environment*), aprovação obrigatória do criador e limite à `main`. Pela documentação do GitHub, em **repositório privado**:

| Plano | Ambiente com segredo | Limite à `main` | Aprovação obrigatória |
| --- | --- | --- | --- |
| Gratuito, o que o projeto tem | Não | Não | Não |
| Pro | Sim | Sim | **Não** |
| Enterprise | Sim | Sim | Sim |

Em 26/12/2026 o GitHub respondeu ao projeto que regras de branch exigem "Upgrade to GitHub Pro or make this repository public". **Em repositório público as três existem de graça**, mas o código e toda a documentação do jogo ficariam abertos.

### 4.2 Passos, se o criador mudar o plano ou a visibilidade

1. Gerar a chave no Termux (§3.1 e §3.2) e fazer o backup da §3.4. **O GitHub não devolve um segredo cadastrado.**
2. Proteger a `main` contra envio direto, com PR obrigatório.
3. Criar o ambiente limitado à `main`, com o criador como **único** revisor, usando a conta dona do repositório.
4. O próprio criador cadastra, pelo navegador, dois segredos **do ambiente**: a chave em Base64 e a senha. Base64 é só formato, não proteção.
5. Executor entrega o workflow, com o trabalho de assinar separado do de compilar. O de assinar não roda código do projeto nem ação de terceiros, recebe a senha por variável, grava numa pasta temporária, confere a impressão, só então publica, e apaga tudo no fim, mesmo com falha.
6. Em cada APK: alguém dispara, o criador confere commit e SHA-256, aprova e baixa.

### 4.3 Riscos, saves, backup e computador

| Ponto | Situação |
| --- | --- |
| **Sessões do Claude** | **É o maior risco.** Elas têm permissão de escrita e podem enviar workflows. Num segredo comum do repositório, qualquer uma conseguiria lê-lo. Com ambiente, a barreira é a `main` protegida mais a aprovação |
| Quem aprova | As sessões agem com uma conta do GitHub que tem escrita. **Se essa conta for a revisora, a aprovação não protege.** O revisor tem de ser outra conta, que nenhuma sessão use |
| Aprovar sem olhar | Um workflow alterado pode exportar a chave. Antes de aprovar, conferir se o arquivo do workflow mudou |
| Plano Pro, sem aprovação | Quem conseguir integrar algo à `main` alcança a chave |
| Vazamento em log | O GitHub oculta o valor exato, mas não garante valores transformados |
| **Backup e recuperação** | Os da §3.4. Perdeu o acesso ao GitHub: a cópia do criador continua valendo |
| **Saves** | Mantidos, com a mesma chave |
| **Ainda precisa de computador** | Não para gerar, cadastrar ou aprovar. O cadastro pelo navegador do celular não foi testado |

- **Contradiz a P2 e a P5:** o CI assinaria, e a chave entraria no GitHub. Adotá-la exige revogar as duas.
- **Variante mais segura:** um segundo repositório privado, só para assinar, ao qual **nenhuma sessão tenha acesso**. O criador envia o APK pelo celular e dispara. Funciona no plano gratuito e troca a aprovação por isolamento, mas ainda deixa uma cópia da chave no GitHub.

## 5. Alternativa (c): Google Play App Signing

São duas chaves: a **do jogo**, que assina o que o jogador instala e fica com o Google, e a **de envio** (*upload*), que fica com o criador e só prova quem enviou.

### 5.1 Passos

1. Criar a conta de desenvolvedor: taxa única de US$ 25 e verificação de identidade, que pode exigir documento e cartão no nome legal. Contas pessoais também confirmam acesso a um aparelho Android pelo aplicativo Play Console.
2. Gerar a chave de envio no Termux, com os comandos da §3.2.
3. Escolher a chave do jogo ao configurar a assinatura:
   - **enviar a chave estável já usada**, com a ferramenta PEPK do Google: as instalações da (a) continuam atualizáveis;
   - deixar o Google gerar uma nova: só serve se ninguém tiver o jogo instalado por fora.
4. Gerar o jogo em **App Bundle (`.aab`)**, exigido para aplicativos novos, e assiná-lo com `jarsigner`, também disponível no Termux. **O projeto só gera APK**, então seria mais uma entrega de código.
5. Publicar no **teste interno**, com até 100 testadores, disponível antes de completar o cadastro do aplicativo.
6. Para publicar ao público com conta pessoal nova: teste fechado com pelo menos **12 testadores por 14 dias seguidos**.

### 5.2 Riscos, saves, backup e computador

| Ponto | Situação |
| --- | --- |
| **Sessões do Claude** | Sem acesso à chave do jogo. Ganhariam poder de publicar se recebessem a senha da conta ou uma credencial da API da Play: não fornecer |
| Chave de envio perdida ou vazada | O dono da conta pede a troca na Play Console, com um certificado novo. Jogadores e saves não são afetados |
| **Conta Google perdida, invadida ou suspensa** | É o ponto único de falha. Usar verificação em duas etapas e códigos de recuperação guardados fora do celular |
| Saída da Play | **O Google não devolve a chave.** Se ele a gerou, o criador depende da conta para continuar atualizando. Se o criador enviou a dele, a cópia continua valendo: manter o backup da §3.4 |
| Exposição | Nome legal e dados cadastrais ficam com o Google; as regras da loja passam a valer |
| **Saves** | Mantidos nas atualizações pela Play. Passar da (a) para a Play **só os mantém se a chave do jogo for a mesma** |
| APK fora da Play | A Play Console oferece um APK universal com a mesma assinatura, que instala por cima |
| **Ainda precisa de computador** | Nada identificado como obrigatório. Usar a Play Console no navegador do celular e a PEPK no Termux **não foi testado** |

## 6. Regras de recuperação para as três

### 6.1 O que acontece com os saves

| Caso | Instalação | Saves |
| --- | --- | --- |
| **Mesma chave**, `versionCode` maior | Atualiza por cima | **Mantidos** |
| Mesma chave, `versionCode` menor | Recusada | Mantidos na versão instalada |
| **Chave diferente**, sem rotação | Recusada: o jogo atual segue funcionando | Mantidos **até desinstalar** |
| Chave nova com rotação (§6.2) | Deve atualizar por cima | Mantidos, a confirmar no aparelho |
| Desinstalar ou limpar os dados, com qualquer chave | — | **Apagados, sem volta** |

- O jogo não exporta saves, e o APK 0.1.2 declara `allowBackup=false`, que o exclui do backup do Android.
- **Da 0.1.x para a 0.2.0,** desinstalar é inevitável, porque as chaves antigas foram descartadas. É a última vez, se a chave for mantida.
- A chave só permite instalar por cima. Ler o save antigo é trabalho da migração da DEV-026.

### 6.2 Incidentes, em (a) e (b)

| Situação | O que fazer |
| --- | --- |
| Celular perdido, com cópia boa | Restaurar em outro aparelho. Se o arquivo ficou exposto, tratar também como vazamento |
| **Todas as cópias ou a senha perdidas** | Não há recuperação: chave nova, e os saves se perdem ao trocar de versão |
| **Chave ou senha vazada**, ainda em posse do criador | Parar os builds, gerar outra chave e fazer a **rotação**: a antiga autoriza a nova (`apksigner rotate` e assinatura com `--lineage`). O registro gerado entra no backup |

A rotação serve para vazamento, **não para perda**. Aparelhos ainda não atualizados continuam aceitando a chave antiga. Trocar só a senha não resolve: a cópia vazada segue abrindo com a senha antiga, o que foi provado.

## 7. Verificação de desenvolvedores do Android

Desde 30/09/2026, no Brasil e em mais três países, aplicativos instalados por **lojas participantes** precisam ter o pacote registrado por um desenvolvedor. A documentação oficial prevê a extensão a **todos os aplicativos, no mundo, em 2027**.

- **Hoje:** o FAQ oficial diz que instalar um APK direto no celular ainda não é afetado. Outra página do mesmo site diz que pacotes não registrados deixam de ser instaláveis nesses países. **O ensaio da §8 confirma o que acontece no aparelho.**
- **A partir de 2027:** sem registro, só pelo "fluxo avançado" do Android, com modo de desenvolvedor, reinício e um dia de espera na primeira vez.
- **Registro sem a Play:** conta de **distribuição limitada**, gratuita, sem documento, para até 50 aparelhos. Pede conta Google com verificação em duas etapas e perfil de pagamentos com nome e endereço legais. A conta completa custa US$ 25 e exige identidade.
- **Depende da chave estável:** para um pacote já existente, o registro pede um APK assinado com ela. **Quem perde a chave não consegue registrar.**
- A alternativa (c) registra o aplicativo automaticamente.

## 8. Ordem antes do APK da 0.2.0, com a alternativa (a)

| # | Passo | Quem | Pronto quando |
| ---: | --- | --- | --- |
| 1 | Responder à §10 e integrar este documento | Criador | Decisões no registro contínuo |
| 2 | **Treinar** no celular com chave **descartável**: §3.1 a §3.4, até restaurar uma cópia | Criador | Impressão igual na cópia; chave de treino apagada |
| 3 | **OPS-APK-01** (§9) | Executor | PR auditado e integrado |
| 4 | Ensaio com chave descartável e **pacote de teste separado**: instalar, salvar, instalar outra versão por cima, reabrir a carreira. Testar também a recusa com outra chave e a rotação | Executor e criador | Saves mantidos no aparelho; build autorizado à parte |
| 5 | Gerar a **chave definitiva**, com as três cópias testadas | Criador | Alias e impressão publicados |
| 6 | Fechar a 0.2.0 na `main`: DEV-026B, demais entregas, `versionName` 0.2.0 e `versionCode` **4** (a 0.1.2 usou 3) | Executor | Suíte completa local no commit final |
| 7 | Rodar o CI manual nesse commit (OPS-CI-02) | Criador ou executor autorizado | Verde no mesmo SHA |
| 8 | Autorizar o build, citando o SHA | Criador | Comentário no PR |
| 9 | Compilar sem assinatura e publicar o SHA-256 | Executor ou CI | Arquivo entregue |
| 10 | Assinar e conferir a impressão (§3.3) | Criador | Igual à do passo 5 |
| 11 | Desinstalar a 0.1.x, instalar a 0.2.0 e testar | Criador | Roteiro de aparelho aprovado, inclusive a PEND-PERF025-09 |
| 12 | Registrar os SHA-256 e guardar o APK final | Criador e executor | Relatório do APK |

O APK de medição da D-04 vem antes, com chave descartável, e não depende deste procedimento. A versão seguinte à 0.2.0 deve incluir no aceite a instalação por cima com a mesma carreira.

## 9. OPS-APK-01 — build de release sem assinatura

**Entrega operacional da 0.2.0**, registrada em [`PLANO-DE-DESENVOLVIMENTO.md`](PLANO-DE-DESENVOLVIMENTO.md). Bloqueia o APK da 0.2.0. Vale para as três alternativas. Precisa de especificação e autorização próprias antes do código.

**Por que existe:** o roteiro atual só exporta depuração, com `debuggable=true`, e entrega a senha ao Gradle na linha de comando.

| Escopo | Aceite mínimo |
| --- | --- |
| Preset de release com `package/signed=false`, sem dado de assinatura | Exporta sem chave nem senha no ambiente |
| Roteiro de build de release em `tools/android/` | O de depuração continua passando nos testes |
| Conferência do APK sem assinatura | Pacote, versão, SDK, arquitetura e permissões corretos; **não depurável**; SHA-256 publicado |
| Conferência do APK assinado, contra uma impressão informada | Recusa impressão diferente e APK depurável; entende as duas formas em que o `apksigner` 31 e o 37 mostram a impressão |
| Variante de ensaio, com pacote separado | Não toca nos saves do jogo real |
| Nenhum segredo | Busca em logs, saída e repositório sem ocorrência |

**Fora do escopo:** gerar a chave definitiva, assinar com ela, gerar `.aab`, criar workflow de assinatura e gerar o APK da 0.2.0. Compilar no CI manual fica como opção da especificação, sem segredo.

## 10. Decisões

**Respondidas pelo criador (25/12/2026 23:16):**

| ID | Decisão |
| --- | --- |
| P1 | Não há computador, só celular Android |
| P2 | O CI ou o executor compila e o criador assina, condicionada à alternativa escolhida. Cumprida na (a) |
| P3 | A 0.2.0 deixa de ser de depuração |
| P4 | O criador escolhe alias e nome público, sem dado pessoal |
| P5 | Este documento substitui a §9 da DEV-010 (K1 a K7) para o APK de release. A proibição de chave no GitHub e no chat continua |

**Pendentes:**

| ID | Pergunta | Recomendação |
| --- | --- | --- |
| **P6** | Qual alternativa? | **(a)**, Termux no celular. Reavaliar a (c) quando o jogo for para o público, com a **mesma chave** |
| **P7** | Onde ficam as duas cópias fora do celular? | Dois pendrives USB-C em lugares diferentes. **Sem ao menos uma cópia fora do celular, não gerar a chave definitiva** |
| **P8** | Registrar o pacote no Android antes de 2027? | **Sim,** conta de distribuição limitada, depois do APK da 0.2.0, feita pelo criador |

## 11. Fontes, provas e limites

- **Repositório:** DEV-010 §§8, 9 e 18, relatórios dos APKs 0.1.0 a 0.1.2, `export_presets.cfg` e `tools/android/`.
- **Godot 4.7.2-stable,** `platform/android/export/export_plugin.cpp`: senha na linha de comando do Gradle e `package/signed`.
- **GitHub** (`github/docs`): ambientes, planos e segredos. **Termux** (`termux-app`, README): chave de teste pública e risco de encerramento. **Google** (`developer.android.com` e `support.google.com`, lidos em 26/12/2026): Play App Signing, contas novas, teste interno e verificação de desenvolvedores.

**Provado, com chaves descartáveis já apagadas e um pacote de sistema de 59 MB como APK de prova:**

| Prova | Resultado |
| --- | --- |
| **(a)** Termux oficial, com `openjdk-21` 21.0.13.1 e `apksigner` 37.0.0 do repositório dele: gerar, ler impressão, assinar, verificar, copiar, reabrir a cópia, rotação | Aprovado; a senha digitada não apareceu na tela |
| Memória e tempo para assinar, com Java 21 no Linux | Cerca de 320 MB e menos de 2 s |
| Cópia corrompida, cópia truncada, senha errada | Recusadas |
| **(b)** Trabalho de assinatura simulado fora do GitHub: chave em Base64, senha por variável, impressão certa e errada, APK ruim, senha errada | Só o caso certo publicou; chave apagada em todos; senha fora do log |
| **(c)** Assinar um pacote com `jarsigner` e a mesma chave | Aprovado; o conteúdo era fictício, não um `.aab` do jogo |

**Um defeito achado na simulação da (b):** com falha no meio, o `apksigner` deixa um arquivo de saída incompleto. O resultado só pode receber o nome final depois de conferido.

**Não provado:** nada rodou num celular. O Termux testado era a imagem oficial para x86_64, e o aparelho é arm64. Faltam a cópia para pendrive, a instalação por cima, o build de release do jogo, o GitHub com ambiente real e tudo o que exige conta na Play.

**Revisão complementar:** nenhum arquivo do CCGS 1.3.0 lido, porque o zip está indisponível nesta sessão (limitação registrada). `code-review` não aplicado: mudança exclusivamente documental. Revisão própria no eixo `security-audit`.
