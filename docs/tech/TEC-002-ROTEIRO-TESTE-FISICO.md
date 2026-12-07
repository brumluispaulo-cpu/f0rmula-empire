# TEC-002 — Roteiro de teste físico da prévia do DEV-006

07/12/2026 | APK `formula1000-tec002-preview-debug.apk` | SHA-256 `2d2beda055e92eab455bac27a8af213caf2892299605ab014f01f7867e84fe72` | 84.023.429 bytes | fonte: commit `7d58bf6`

Este roteiro é para o criador executar no próprio celular. O APK é uma **prévia experimental**: só testa a criação da equipe (DEV-006). Ele não salva nada e não tem menus. As telas seguintes do jogo também não existem nele.

## 0. Antes de começar

- **Aparelho:** Android 10 ou mais recente, com processador de 64 bits (ARM64). Quase todos os celulares de 2019 em diante atendem.
- **Pacote próprio:** o app de teste usa o pacote `dev.formula1000.tec002preview`, com o nome **"F1000 TESTE DEV-006"**. Se o "Fórmula 1000 DEV" do TEC-001 (`dev.formula1000.bootstrap`) estiver instalado, ele **continua instalado e intacto**: a prévia não o substitui nem apaga os dados dele.
- **Assinatura:** o APK usa a assinatura de depuração (debug), a mesma do TEC-001. Não é a assinatura de produção.
- **Instalação:** o Android pede autorização para instalar apps de fora da loja ("fontes desconhecidas"). Autorize só para o app usado na instalação, como o gerenciador de arquivos ou o navegador.
- **Conferir o arquivo (opcional):** num computador, `sha256sum formula1000-tec002-preview-debug.apk` deve mostrar o hash do cabeçalho. Via adb, use `adb install formula1000-tec002-preview-debug.apk`.
- **Privacidade:** anote só o modelo do aparelho e a versão do Android. Não informe número de série, IMEI, conta Google nem outros identificadores pessoais.

## 1. Registro do teste

| Campo | Preencher |
| --- | --- |
| Modelo do aparelho | |
| Versão do Android | |
| Data | |
| Instalou sem erro? (sim/não) | |
| Abriu sem erro? (sim/não) | |

## 2. Passos

Marque **OK** ou **FALHA** em cada passo. Em caso de falha, descreva o que apareceu na tela e, se possível, envie uma captura.

| # | Ação | Resultado esperado | OK/FALHA |
| --- | --- | --- | --- |
| 1 | Instalar o APK | Instalação concluída; aparece o ícone "F1000 TESTE DEV-006" (o ícone padrão do Godot) | |
| 2 | Abrir o app | Abre direto na tela "Criar equipe", com a faixa laranja **"TESTE DEV-006 — sem salvamento"** no topo. Sem menu inicial | |
| 3 | Girar o aparelho | A tela fica sempre na horizontal | |
| 4 | Área segura | Nenhum texto ou botão fica escondido sob a câmera frontal (notch ou furo), os cantos arredondados ou a barra de gestos. A faixa e os botões do rodapé ficam inteiros | |
| 5 | Toque | Todos os botões respondem ao primeiro toque, sem precisar de zoom | |
| 6 | **Nome inválido:** tocar no campo "Nome da equipe" e digitar um espaço antes do nome (" Equipe"); depois apagar tudo | Aparece um aviso de erro no campo (por exemplo, sobre espaços ou "Digite um nome."); o nome não é aceito | |
| 7 | **Nome válido:** digitar um nome (acentos são aceitos, até 160 caracteres) | O aviso some e o nome aparece na prévia da identidade | |
| 8 | Teclado | O teclado do Android abre ao tocar no campo e fecha com o botão de confirmar ou voltar do teclado, sem travar a tela | |
| 9 | **País:** tocar num país (por exemplo, Brasil) | O país fica marcado como escolhido | |
| 10 | **Cores:** digitar a cor principal e a secundária no formato `#RRGGBB` (por exemplo, `#0E7490` e `#FDE68A`). Testar também um valor inválido, como `#12` | Valores válidos atualizam a prévia; o valor inválido mostra erro | |
| 11 | **Símbolo e pintura:** escolher um símbolo e um modelo de pintura | A prévia simbólica (círculo e faixa) muda de acordo | |
| 12 | Tocar em **Avançar** (ou "Invest." na barra lateral) | Aparece a etapa Investidor | |
| 13 | **5 investidores:** rolar a lista | Há exatamente 5 investidores (Arvenor, Velmora, Torvian, Naverix e Orvantis), com capital de US$ 10 a 30 milhões, perfil e meta | |
| 14 | Tocar em "Escolher" num investidor | O investidor fica marcado | |
| 15 | Avançar para **Infraestrutura** | Quatro instalações obrigatórias já incluídas: Sede administrativa, Fábrica, Garagem e Almoxarifado (US$ 1.400.000 no total) | |
| 16 | **Centros de pesquisa:** adicionar e remover alguns dos 7 centros opcionais | O custo total muda; com todos os centros, o total chega a US$ 3.900.000. O mínimo, só com as obrigatórias, é US$ 1.400.000 | |
| 17 | Avançar para **Resumo** | Mostra identidade, investidor, instalações, custo total e o **caixa** (capital do investidor menos o custo) | |
| 18 | Voltar a uma etapa anterior (botão Voltar ou barra lateral) e conferir os dados | Nada do que foi escolhido se perde | |
| 19 | Pendências: limpar um campo obrigatório (por exemplo, o país) e ir ao Resumo | "Criar equipe" fica bloqueado e um texto explica o motivo | |
| 20 | **Limpar rascunho** → Cancelar; depois Limpar rascunho → confirmar | Cancelar mantém tudo; confirmar apaga o rascunho, mas a tela continua aberta | |
| 21 | Preencher tudo de novo e, no Resumo, tocar em **Criar equipe** | Abre um diálogo de confirmação | |
| 22 | **Confirmação única:** confirmar tocando várias vezes seguidas, bem rápido | A equipe é criada **uma única vez**. Aparece "Equipe criada" com nome, sede, investidor, caixa e instalações | |
| 23 | Depois de criada | Não há botões para continuar o jogo. Isso é esperado: as próximas telas são do DEV-007 em diante | |
| 24 | **Reiniciar prévia** (botão na faixa) → Cancelar | O diálogo avisa que tudo será perdido; cancelar mantém a equipe criada | |
| 25 | Reiniciar prévia → **Descartar e reiniciar** | Volta para a identidade vazia; a faixa mostra "sessão nº 2" | |
| 26 | **Não há salvamento:** fechar o app (botão Voltar do Android ou removê-lo dos recentes) e abrir de novo | Volta sempre vazio, na "sessão nº 1". Não existe salvar nem carregar | |
| 27 | Segundo plano: no meio do preenchimento, ir à tela inicial e voltar ao app depois de alguns segundos | O app volta no mesmo ponto (se o Android não o tiver encerrado para liberar memória) | |
| 28 | Estabilidade: usar por uns 5 minutos, alternando etapas | Sem travamentos, fechamentos inesperados nem lentidão perceptível | |

## 3. Falhas e travamentos

Registre cada ocorrência:

| Passo | O que aconteceu | Quantas vezes | Captura? |
| --- | --- | --- | --- |
| | | | |

Se o app fechar sozinho e houver um computador com adb, é possível coletar o log com `adb logcat -d > log.txt` logo depois da falha. Antes de enviar o log, apague qualquer dado pessoal. O procedimento automatizado do TEC-001 também funciona com a prévia: `F1000_BUILD_PROFILE=tec002-preview tools/android/device_smoke_test.sh formula1000-tec002-preview-debug.apk` (veja `docs/tech/ANDROID-BUILD-MANUAL.md`). Nesse perfil o script só trata o pacote da prévia; o bootstrap não é tocado (sem `--uninstall`, nada é desinstalado).

## 4. O que não está na prévia (não é defeito)

- Salvar, carregar ou continuar uma carreira (DEV-008).
- Menus, navegação entre telas e qualquer tela depois de "Equipe criada" (DEV-007).
- Ícone e identidade visual definitivos (ART-001 em diante).
- Configurações, idiomas e áudio.
