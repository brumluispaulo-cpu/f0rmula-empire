# PROD-003 R1: revisão visual e técnica dos símbolos das equipes

Revisão 1.0 | 09/12/2026 | Executor: FEM-CCH (Claude Chat) | Status: **propostas para aprovação do criador**.

Os 30 símbolos oficiais da PROD-003 e o `manifest.json` oficial não foram alterados. Nada foi integrado ao jogo. Todas as propostas ficam separadas, em `artwork/prod_003_team_symbols/propostas_r1/` e na pasta própria do Drive.

No PR nº 63 ainda não havia parecer de auditoria registrado quando esta rodada começou; havia só o comentário de entrega do executor. Esta rodada segue o comando do criador.

## 1. Resumo

| Item do comando | Resultado |
| --- | --- |
| 1. Simplificar 03, 04, 20 e 21 | 4 versões redesenhadas em geometria limpa. Todas passam em 24, 32, 48 e 64 px na medida corrigida (§3) |
| 2. Três alternativas para 16 e 18 | 6 desenhos originais, sem a letra A e sem barras horizontais em "F". Passam em todos os tamanhos |
| 3. Famílias | Proposta de 5 famílias (§5). IDs internos mantidos |
| 4. Contraste | Fundos escuros do tema: 30 de 30 aprovados em `BACKGROUND` e `SURFACE`. Em `SURFACE_ELEVATED`, o vermelho puro fica em 2,8–2,97:1. Em fundo claro, 28 de 30 falham. Contorno de contraste proposto (§6) |
| 5. Máscaras | Formato correto nos 40 arquivos (30 oficiais e 10 propostas). Recoloração reproduzida no Godot 4.7.2 por shader, com erro médio ≤ 0,02/255. Achados de uso em §7 |
| 6. Pranchas | 7 pranchas (§8) |
| 7. Drive | Pasta nova `PROD-003-R1 propostas`. Nenhum arquivo anterior foi alterado |

## 2. Propostas

IDs de proposta: `team_symbol:NN_chave@r1s` (versão simplificada) e `@r1a`, `@r1b` e `@r1c` (alternativas). O ID oficial não muda. Se aprovada, a proposta substitui o arquivo e mantém o ID.

Construção:

- Desenhos feitos em código com geometria explícita (`pipeline/p5_r1_designs.py`, com shapely): polígonos, estrela, hexágono e folhas em arco.
- Normalização igual à oficial: `viewBox` 1024 e maior lado de 860.
- Mesmas cores de origem e mesmos canais de máscara dos oficiais.
- Saídas: SVG, PNG 256, 512 e 2048 e máscaras nos mesmos tamanhos.

| Proposta | O que muda | O que se preserva |
| --- | --- | --- |
| 03@r1s Lobo | Linhas de pelo viram silhueta cheia com três pontas largas de crina. Olho, boca e orelha passam a vãos largos | Perfil à direita, orelha pontuda, focinho, crina em pontas, cor |
| 04@r1s Pantera | Traço vira silhueta cheia; boca aberta com presa em recorte. Olho e orelha em vãos largos | Perfil rugindo, crista longa para a esquerda, ponta da bochecha, cor |
| 20@r1s Escudo alado | Duas penas por asa, em vez de três. Contorno do escudo e estrela mais grossos | Escudo com estrela, asas em barras com ponta chanfrada, simetria, cor |
| 21@r1s Louros | Cinco folhas maiores por ramo, unidas por um caule; estrela maior | Coroa de louros aberta em cima, estrela central, simetria, cor |
| 16@r1a Barras em ascensão | Três barras inclinadas de alturas crescentes; a maior em vermelho | Tema de barras inclinadas, branco e vermelho |
| 16@r1b Rastro em degraus | Três barras inclinadas em diagonal descendente; a da frente em vermelho | Idem |
| 16@r1c Chevron duplo | Dois chevrons espessos para a direita; o da frente em vermelho | Ideia de avanço; branco e vermelho |
| 18@r1a Asa delta | Planta de jato em delta com fuselagem azul | Delta apontando para cima; branco e azul |
| 18@r1b Delta em camadas | Triângulo em três faixas, com a ponta azul | Delta e ponta destacada; branco e azul |
| 18@r1c Hexágono com seta | Anel hexagonal branco com seta azul para cima | Ideia de subida; branco e azul |

### 2.1 Originalidade das alternativas (avaliação visual, sem busca em bases de marcas)

- **16@r1a:** lembra o ícone genérico de intensidade de sinal.
- **16@r1c:** lembra o ícone de avanço rápido de players.
- **18@r1c:** lembra ícones genéricos de "atualizar" e tem parentesco de forma com o 17 (anel hexagonal) do próprio conjunto.
- **16@r1b:** tem parentesco de tema com o 11 (linhas de velocidade).
- **18@r1a e 18@r1b:** não identifiquei semelhança marcante.

Todas as seis foram desenhadas para evitar o que motivou a pendência: no 16, barras horizontais em "F" com traço vermelho, como no logotipo da Fórmula 1 de 2018; no 18, a letra A sobre chevron, como no logotipo da Alpine.

Uma ideia inicial para o 18, um dardo diagonal, foi descartada por lembrar o avião de papel do Telegram. Esta análise não é parecer jurídico.

## 3. Legibilidade em 24, 32, 48 e 64 px

**Correção de método.** A medida da entrega original contava como "fina" a faixa de borda de qualquer traço, inclusive de traços grossos, e por isso exagerava o risco. A nova medida usa abertura e fechamento morfológicos na renderização de 1024 px e mede duas coisas no tamanho alvo:

- **traço fino:** parte da tinta mais estreita que 1 px, que some;
- **vão que fecha:** espaço entre partes mais estreito que 1 px, que empasta.

O veredito usa o maior dos dois: ok até 15%, atenção até 30%, risco acima de 30%. O critério é proposto pelo executor e não é normativo. Os números da tabela 5 do relatório PROD-003 continuam no `manifest.json` oficial, que não foi alterado nesta rodada (pendência R1-P07).

Resultado com a medida corrigida (traço fino / vão que fecha, em %):

| Símbolo | 24 px | 32 px | 48 px | 64 px |
| --- | --- | --- | --- | --- |
| 03 oficial | 20,7 / 10,7 atenção | 7,9 / 5,8 ok | ok | ok |
| **03@r1s** | 2,3 / 3,9 ok | 1,0 / 1,9 ok | ok | ok |
| 04 oficial | 38,4 / 7,8 **risco** | 18,1 / 3,2 atenção | ok | ok |
| **04@r1s** | 2,3 / 2,1 ok | 1,0 / 0,7 ok | ok | ok |
| 20 oficial | 47,5 / 19,9 **risco** | 5,2 / 19,1 atenção | ok | ok |
| **20@r1s** | 5,5 / 10,2 ok | 3,2 / 5,7 ok | ok | ok |
| 21 oficial | 17,0 / 27,0 atenção | 9,4 / 16,9 atenção | ok | ok |
| **21@r1s** | 4,6 / 3,3 ok | 2,3 / 1,8 ok | ok | ok |
| 16 oficial e 16@r1a/b/c | ok | ok | ok | ok |
| 18 oficial | 5,4 / 0,4 ok | ok | ok | ok |
| 18@r1a/b/c | ok | ok | ok | ok |

A versão 18@r1a abria vãos de 34 unidades entre fuselagem e asas, que fechavam a 24 px. Os vãos foram alargados para 52 antes da entrega e agora passam.

Com a medida corrigida, outros oficiais ficam em "atenção" só em 24 px: 01, 02, 06 e 08. Todos passam a partir de 32 px. Se o jogo usar 24 px, esses entram numa próxima rodada (pendência R1-P06).

## 4. Testes técnicos

| Verificação | Resultado |
| --- | --- |
| Validador TEC-003 nos 30 arquivos das 10 propostas (layout `assets/team_symbols_r1/` com `MANIFEST.csv`) | `SEM_IMPEDIMENTOS`: 0 erro, 0 aviso |
| Importação no Godot 4.7.2, projeto temporário fora do repositório | 30 de 30 carregados, dimensões corretas, cantos transparentes, 0 erro no log |
| Recoloração por shader no Godot 4.7.2 (Compatibility, Xvfb, 7 máscaras) | Igual à referência numérica: erro médio de cor ≤ 0,02/255 e de alfa 0 |
| Revisão das 40 máscaras (§7) | Nenhum defeito de formato |
| Oficiais | Desenhos, SVG e `manifest.json` sem alteração. Correção de empacotamento: os 60 PNG de 256 px, que não tinham sido versionados por causa da regra `android/` do `.gitignore`, foram para `png_256/`, e o `MANIFEST.csv` passou a apontar para esses caminhos (errata no relatório PROD-003) |

## 5. Proposta de famílias (IDs mantidos)

| Família (chave) | Símbolos | Muda em relação ao painel |
| --- | --- | --- |
| Animais (`animals`) | 01, 02, 03, 04, 05, 06, 24 | 06 (era speed), 24 (era technological) |
| Velocidade (`speed`) | 07, 08, 09, 10, 11, 12, 16 | 11 e 12 (eram geometric), 16 (era heraldic) |
| Heráldicos (`heraldic`) | 19, 20, 21, 22, 23, 30 | 21, 22 e 23 (eram technological), 30 (era abstract) |
| Geométricos (`geometric`) | 13, 14, 15, 17, 18, 28 | 17 e 18 (eram heraldic), 28 (era abstract) |
| Tecnológicos (`technological`) | 25, 26, 27, 29 | 26, 27 e 29 (eram abstract) |

Notas:

- A família "abstract" deixa de existir: todos os seus símbolos têm lugar temático.
- Mudam 15 dos 30 símbolos.
- As famílias não ficam com 5 símbolos cada; um equilíbrio forçado colocaria símbolos em família que não descreve o desenho.
- Esta proposta substitui a coluna `familySuggested` do manifesto oficial: 29 e 30 deixam de ser "abstract", e 11 e 12 passam a "speed".
- A família do 16 e do 18 não depende da alternativa escolhida.

## 6. Contraste

Fórmula WCAG de `SISTEMA-VISUAL.md` §3, com mínimo de 3:1 para elementos não textuais. Cada camada foi medida contra cada fundo. O veredito é "falha" quando a camada de maior área fica abaixo de 3:1 e "parcial" quando só a outra fica.

| Fundo | ok | parcial | falha |
| --- | --- | --- | --- |
| `BACKGROUND` #111827 | 30 | 0 | 0 |
| `SURFACE` #1F2937 | 30 | 0 | 0 |
| `SURFACE_ELEVATED` #273449 | 24 | 4 (02, 08, 13, 16) | 2 (19, 24) |
| Branco #FFFFFF (e #F1F5F9) | 1 (04) | 3 (12, 19, 24) | 26 |

As propostas seguem as cores dos oficiais e têm o mesmo comportamento. Exceção: 16@r1a falha em `SURFACE_ELEVATED`, porque nela o vermelho é a camada maior.

Leitura dos resultados:

- O tema do jogo é escuro e não define fundo claro, então hoje não há falha no uso previsto.
- O problema em `SURFACE_ELEVATED` é o vermelho puro de origem (#F10707, #F30303), que fica em 2,8–2,97:1.
- Os símbolos brancos e prateados desaparecem em fundo claro.

Propostas, sem decisão tomada:

- **C1.** Mostrar os símbolos só sobre `BACKGROUND` ou `SURFACE`, ou sobre uma placa própria.
- **C2.** Contorno de contraste gerado no jogo a partir do alfa: 2 px em 128, na cor `BACKGROUND` sobre fundos claros. Está demonstrado na prancha de contraste, sem alterar os arquivos.
- **C3.** Se houver tema claro no futuro, criar variantes de cor para fundo claro.

## 7. Máscaras

Verificado nos 40 arquivos:

- o alfa da máscara é idêntico ao do PNG colorido;
- o canal B está vazio;
- o canal G só aparece nos símbolos de duas camadas;
- não há pixel visível sem camada;
- recolorir com as cores de origem reproduz o PNG colorido, com erro médio ≤ 0,01/255.

A fórmula (R·primária + G·secundária) / (R + G) foi implementada num shader de teste e conferida no Godot (§4). O shader ficou fora do repositório.

Achados de uso, que dependem de decisão de interface e não de correção dos arquivos:

1. **Cor primária próxima do fundo faz o símbolo sumir.** Exemplo na prancha: primária #111827 sobre `BACKGROUND`. Proposta: exigir 3:1 entre a primária e o fundo de exibição, ou aplicar o contorno C2.
2. **Primária igual à secundária perde o bicolor.** Os 18 símbolos de duas camadas continuam legíveis porque as camadas têm vãos entre si. Nenhum vira mancha.
3. **Nove símbolos têm camadas de origem com contraste mútuo abaixo de 3:1:** 06, 14, 15, 18, 25, 27, 28, 29 e 30. A distinção depende da cor (matiz) e dos vãos. Em escala de cinza ou para daltônicos, ela diminui.
4. **No 19 e no 27, a segunda camada tem partes pequenas que aparecem como fios ou pontos soltos com paletas novas.** No 19, o filete interno do escudo; no 27, os fragmentos do núcleo. A correção, se desejada, é redesenho (R1-P05).
5. **Doze símbolos têm uma camada só:** 01, 03, 04, 05, 10, 11, 17, 20, 21, 22, 23 e 26. A interface precisa saber que a cor secundária não se aplica a eles. O campo `colorSlots` do manifesto já informa isso.

## 8. Pranchas

As pranchas estão no Drive em tamanho cheio e no GitHub reduzidas (`propostas_r1/pranchas/`).

| Arquivo | Conteúdo |
| --- | --- |
| `PROD-003-R1_prancha_simplificados.png` | 03, 04, 20 e 21: oficial × proposta, com 64/48/32/24 px em tamanho real em fundo escuro e claro, 24 px ampliado e métricas |
| `PROD-003-R1_prancha_16_alternativas.png` | 16 atual e as três alternativas, no mesmo formato |
| `PROD-003-R1_prancha_18_alternativas.png` | 18 atual e as três alternativas |
| `PROD-003-R1_prancha_familias.png` | 30 símbolos agrupados nas famílias propostas; * marca mudança |
| `PROD-003-R1_prancha_contraste.png` | 30 símbolos sobre #111827, sobre branco e sobre branco com contorno C2, com razões de contraste |
| `PROD-003-R1_prancha_mascaras.png` | 18 símbolos de duas camadas com cores de origem, paleta de teste e casos-limite |
| `PROD-003-R1_godot_recoloracao.png` | Saída real do shader de teste no Godot 4.7.2 |

## 9. Arquivos

| Onde | Conteúdo |
| --- | --- |
| GitHub `artwork/prod_003_team_symbols/propostas_r1/svg/` | 10 SVG |
| GitHub `.../propostas_r1/png_256/` | 10 PNG 256 e 10 máscaras 256 |
| GitHub `.../propostas_r1/` | `manifest_r1.json`, `MANIFEST_R1.csv`, `qc/` (JSON de legibilidade, contraste e máscaras), `pranchas/` (reduzidas), `pipeline/` (p5, p6, p7) |
| Drive `01 - MASTER/03 - Símbolos das equipes/PROD-003-R1 propostas/` | `svg/` (10), `png_2048/` (10), `pranchas/` (7 PNG em tamanho cheio e 4 JSON), `manifest_r1.json`, este relatório e o zip completo (todos os tamanhos e máscaras) |

## 10. Pendências para aprovação

| ID | Decisão |
| --- | --- |
| R1-P01 | Aprovar ou não as versões simplificadas 03@r1s, 04@r1s, 20@r1s e 21@r1s. Opções: substituir o oficial, ou manter os dois, com a simplificada para tamanhos até 48 px |
| R1-P02 | Escolher uma alternativa para o 16 (a, b ou c) ou manter o atual |
| R1-P03 | Escolher uma alternativa para o 18 (a, b ou c) ou manter o atual |
| R1-P04 | Adotar ou não as 5 famílias do §5 |
| R1-P05 | Contraste e personalização: escolher entre C1, C2 e C3, e decidir sobre a regra de 3:1 para a cor primária e sobre os detalhes finos do 19 e do 27 |
| R1-P06 | Se o jogo usar 24 px: simplificar também 01, 02, 06 e 08 |
| R1-P07 | Atualizar os campos de legibilidade do `manifest.json` oficial com a medida corrigida (dado técnico, sem mudança de desenho) |
| R1-P08 | Na integração em `assets/`, não usar pasta chamada `android/`, que o `.gitignore` ignora |
| PROD-003-P06 | Continua aberta: revisão complementar CCGS, porque o zip segue indisponível nesta sessão |

Se alguma proposta for aprovada, a substituição dos arquivos oficiais e a atualização do manifesto são feitas numa etapa seguinte, que exige autorização.
