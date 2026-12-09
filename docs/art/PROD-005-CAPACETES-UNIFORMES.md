# PROD-005: capacetes e uniformes (produção técnica preliminar)

Revisão 1.0 | 09/12/2026 | Executor: FEM-CCH (Claude Chat) | Status: **rascunho para auditoria**.

## 1. Escopo e verificação prévia

Antes de produzir, verifiquei se existiam malhas 3D e mapeamentos UV aprovados para capacetes e vestimentas.

- **Repositório:** nenhuma malha ou UV de capacete ou de personagem. A PROD-004 (PR nº 67) já tinha buscado nas 91 branches remotas sem achar `.glb`, `.gltf`, `.blend`, `.obj`, `.fbx` ou `.dae`. As branches criadas depois (`art/prod-004-pinturas`, `lab/vis-001-customizacao`) também não trazem malhas.
- **Drive:** a pasta do projeto foi pesquisada por `.glb`, `.gltf`, `.blend`, `.fbx`, `.obj` e "UV". Nada encontrado. A pasta `01 - MASTER/05 - Capacetes e uniformes/` estava vazia.
- **Documentação:**
  - o `ART-005A` registra "malha, UV, máscaras e validação de desempenho e originalidade pendentes";
  - o `ART-005B` registra "imagens binárias, malhas, máscaras e validação Android pendentes".

**Conclusão:** como manda o comando, esta entrega traz **apenas padrões e máscaras bidimensionais preliminares**. Compatibilidade 3D **não** foi validada nem é declarada.

Documentos consultados:

- `CLAUDE.md`;
- `AGENTS.md` (só nas branches `docs/design-consolidacao-2026-12-08` e `docs/instrucoes-chatgpt-codex`, PRs nº 44 e 46; não está na `main`);
- `ART-005A` e `ART-005B` (branch `art/005-capacetes-uniformes`, commit `7f730a7`);
- `ART-010` (branch `art/010-padronizacao-ativos`, commit `cf2c073`);
- PR nº 67 (PROD-004, `0c3c14b`): convenção do atlas, formato das máscaras, manifesto e pendências;
- PR nº 68 (VIS-LAB-001, `4fa8505`): shader de três máscaras, troca por uniforms e achados de contraste dos decalques.

Do ART-010 valem para esta entrega:

- texturas de capacetes com MASTER em 2048 e Android em 512;
- texturas de uniformes com MASTER em 4096 e Android em 1024;
- máscaras sem perdas, IDs estáveis, nomes ASCII em `snake_case`;
- MASTER separado do runtime e fora do APK;
- SHA-256 e origem de cada arquivo.

Nada foi integrado ao jogo. Nenhum outro ativo foi alterado. A branch parte da `main` (`1cff3aa`).

## 2. Referências aprovadas

| Referência | Drive | SHA-256 | Uso |
| --- | --- | --- | --- |
| `ART-005A-capacetes.png` (painel `b46a04c4-…`) | `1OiAOoDqOp9wsfgXnSvZFxo6HEcZWEr3V` | `86c648f694ad1c87ad1be10f8c0ad795077d8bee13d0508cb03d22756aab6a93` | Nomes, ordem e caráter dos 10 padrões; três cores; independência da equipe; três categorias |
| `ART-005B-uniformes.png` (painel `6daf5d16-…`) | `1D9q_v5goqYi9Gsl4hexemsivZVU2qAZ1` | `db0260d207d1260fae11242dfcbd776037b4a5e83feb8839178781237e4d5c10` | Cinco famílias de vestimenta, distribuição das cores, áreas de símbolo e patrocínio |
| `team_symbol_13_hex_c_256.png` (PROD-003) | branch `art/prod-003-simbolos-equipes` | `552e4e230fd518948248d61921583b6729fd24ec736e3271648a38e4fdc86cda` | Só nas pranchas, como exemplo de símbolo aplicado |

Como na PROD-004, os padrões foram **redesenhados** como geometria vetorial original, a partir da ideia de cada item do painel. Os painéis não foram copiados nem decalcados: são renderizações geradas por IA e não servem de máscara. Os painéis não entraram no GitHub (o ART-005A pede isso).

## 3. Capacetes

### 3.1 Atlas conceitual (2048 × 2048 MASTER; 512 × 512 Android)

Mesma convenção de faixas da PROD-004, para que pinturas e capacetes sigam a mesma lógica:

| Faixa | Conteúdo | u | v |
| --- | --- | --- | --- |
| 0 (topo) | lateral esquerda | 0 frente (viseira) → 1 nuca | 0 topo → 1 borda inferior |
| 1 (meio) | vista superior | 0 frente → 1 nuca | 0 lado esquerdo → 1 lado direito |
| 2 (base) | lateral direita | 0 frente → 1 nuca | 0 topo → 1 borda inferior |

- **Abertura da viseira:** polígono `visorOpening` nas laterais, registrado no manifesto. Não é pintada.
- **Fora do atlas:** viseira, borracha inferior, forro, aerofólio e saídas de ar.
- **Quando houver UV aprovado:** a geometria de `pipeline/p1_helmets.py` está em coordenadas normalizadas e pode ser reamostrada no UV real. Isso **não** foi feito nem testado.

### 3.2 Os dez padrões

As cores de prévia são próximas às do painel. As três cores continuam livres para o jogador.

| ID | Padrão | Construção | Prévia (P / S / T) | Cobertura P / S / T (%) |
| --- | --- | --- | --- | --- |
| `helmet:01_classic` | Clássico | Coroa na terciária, faixa inferior na secundária, filete secundário | branco / vermelho / preto | 34,4 / 26,3 / 39,3 |
| `helmet:02_center_stripe` | Faixa Central | Faixa larga no topo, da frente à nuca, com filetes; varredura lateral traseira | azul / branco / vermelho | 76,6 / 20,2 / 3,3 |
| `helmet:03_double_stripe` | Dupla Faixa | Duas faixas paralelas no topo; duas faixas inclinadas na nuca | preto / amarelo / branco | 76,7 / 22,0 / 1,3 |
| `helmet:04_diagonal` | Diagonal | Frente na base, faixa diagonal, traseira na terciária | branco / laranja / preto | 36,4 / 22,0 / 41,7 |
| `helmet:05_arrow` | Flecha | Chevrons apontando para a frente; acento na queixeira | preto / neon / branco | 85,1 / 11,3 / 3,6 |
| `helmet:06_geometric` | Geométrico | Triângulos, quadriláteros e losango | preto / azul / azul-claro | 68,6 / 24,5 / 6,9 |
| `helmet:07_waves` | Ondas | Três ondas senoidais; base inferior na terciária | branco / vermelho / preto | 62,5 / 25,7 / 11,9 |
| `helmet:08_asymmetric` | Assimétrico | Lateral esquerda com frente cheia; lateral direita com traseira cheia; topo dividido | preto / roxo / branco | 49,0 / 43,0 / 8,0 |
| `helmet:09_digital` | Digital | Quadrados (48 px em 2048, 12 px em 512) que se adensam para a nuca; área livre sob as zonas | preto / ciano / branco | 85,9 / 13,6 / 0,5 |
| `helmet:10_minimal` | Minimalista | Dois filetes finos e queixeira em tom próximo da base | preto / dourado / grafite | 90,6 / 3,3 / 6,0 |

No painel, o Geométrico usa quatro tons (preto, azul, azul-claro e branco). Com três cores, o branco ficou de fora. O Minimalista usa a terciária num grafite discreto, para manter o caráter do painel.

### 3.3 Zonas de aplicação (preliminares)

| Zona | Onde | Observação |
| --- | --- | --- |
| `symbol` | laterais (atrás da viseira) e topo | Símbolo da equipe **ou** pessoal do piloto: decisão pendente (P05) |
| `sponsor_side` | laterais, atrás do pivô da viseira | Patrocinador principal do capacete |
| `sponsor_chin` | queixeira, nas duas laterais | Patrocinador secundário |
| `sponsor_top` | topo traseiro | Patrocinador do topo |

A faixa superior da viseira, local comum de patrocínio, depende do modelo da viseira e ficou fora do atlas.

## 4. Uniformes

### 4.1 Atlas conceitual (4096 × 4096 MASTER; 1024 × 1024 Android)

Desenho técnico plano, com duas vistas:

| Metade | Vista | u | v |
| --- | --- | --- | --- |
| esquerda (x 0–½) | frente | 0 lado direito do usuário (esquerda da imagem) → 1 | 0 topo → 1 pés |
| direita (x ½–1) | costas | 0 lado esquerdo do usuário (esquerda da imagem) → 1 | 0 topo → 1 pés |

- **Silhueta:** `mask_shape` (e o alfa da `mask_rgb`) marca onde há tecido. Fora dela, as máscaras de cor valem primária = 255 e não têm efeito.
- **Fora do atlas:** botas, luvas, cinto e fivela, zíper e botões, crachá, fones e boné. São acessórios do modelo 3D.
- **Costuras e caimento** não foram modelados. Quando houver malha e UV, as peças de `pipeline/p1_uniforms.py` precisam ser reamostradas e provavelmente reajustadas.

### 4.2 Os cinco tipos

As cores são **da equipe**. Azul, preto e branco são só demonstrativos, como no ART-005B.

| ID | Tipo | Peças | Distribuição das cores | Cobertura na peça P / S / T (%) |
| --- | --- | --- | --- | --- |
| `uniform:01_driver` | Piloto | Macacão de competição, gola alta | Base primária; painéis laterais, ombros, gola, faixa externa das mangas e pernas na secundária; filete da perna, punhos e tornozelos na terciária | 67,3 / 27,9 / 4,8 |
| `uniform:02_mechanic` | Mecânico | Macacão operacional, gola de camisa | Base primária; painéis laterais, ombros, costura externa e punhos na secundária; carcela e duas faixas nos joelhos na terciária | 80,1 / 17,4 / 2,5 |
| `uniform:03_engineer` | Engenheiro | Camisa técnica de manga curta e calça | Camisa na terciária; ombros, laterais, barra das mangas, gola e bolso da calça na secundária; calça na primária | 48,8 / 14,8 / 36,4 |
| `uniform:04_director` | Diretor | Polo institucional e calça | Base primária; vivo dos ombros, laterais, barra das mangas e pontas da gola na secundária; carcela na terciária | 93,5 / 6,4 / 0,1 |
| `uniform:05_support` | Equipe de apoio | Jaqueta leve e calça | Base primária; ombros, laterais, faixa das mangas e bolso da calça na secundária; zíper frontal na terciária | 82,2 / 17,2 / 0,6 |

As famílias de vestimenta não criam cargos no GDD (ART-005B). Os capacetes são independentes dos uniformes.

### 4.3 Zonas de aplicação (preliminares)

| Zona | Piloto | Mecânico | Engenheiro | Diretor | Apoio |
| --- | --- | --- | --- | --- | --- |
| `team_symbol` (peito, lado esquerdo do usuário) | ✓ | ✓ | ✓ | ✓ | ✓ |
| `sponsor_chest` (peito, lado direito) | ✓ | ✓ | ✓ | ✓ (menor) | ✓ |
| `sponsor_sleeve_r` / `_l` | ✓ | ✓ | ✓ | — | ✓ |
| `sponsor_belt` | ✓ | — | — | — | — |
| `sponsor_leg_r` / `_l` | ✓ | — | — | — | — |
| `sponsor_back` (costas) | ✓ | ✓ | ✓ | ✓ (menor) | ✓ |
| `sponsor_back_lower` | ✓ | ✓ | — | — | — |

As coordenadas estão em `items[].decalZones` do manifesto. As regras de contratos e patrocínios continuam com o GDD.

## 5. Máscaras

Valem para capacetes e uniformes:

- **Independentes:** uma máscara cinza de 8 bits por cor (`mask_primary`, `mask_secondary`, `mask_tertiary`). As três somam 255 em cada pixel.
- **Compactada:** `mask_rgb`, com R = primária, G = secundária e B = terciária. Nos uniformes é RGBA, com a silhueta no alfa.
- **Fórmula:** cor = (P·primária + S·secundária + T·terciária) / 255.
- **Composição:** a primária é a base. Cada camada do SVG é pintada por cima, na ordem, com a cobertura antisserrilhada do `rsvg-convert`. Os pesos são quantizados de modo que a soma dê exatamente 255.
- **Derivação Android:** média de blocos do MASTER (4 × 4), arredondada; a primária fecha a soma em 255.

Nomes:

- `helmet_NN_chave_mask_{primary|secondary|tertiary|rgb}_{2048|512}.png`;
- `uniform_NN_chave_mask_{primary|secondary|tertiary|rgb|shape}_{4096|1024}.png`.

## 6. Arquivos

| Onde | Conteúdo |
| --- | --- |
| Drive `01 - MASTER/05 - Capacetes e uniformes/PROD-005/capacetes/` | MASTER 2048: SVG editável, máscara RGB, três máscaras e prévia de cada padrão; zonas em SVG e PNG; `manifest.json` |
| Drive `.../PROD-005/uniformes/` | MASTER 4096: SVG editável, SVG de zonas, máscara RGBA, três máscaras, silhueta, zonas e prévia de cada tipo; `manifest.json` |
| Drive `.../PROD-005/pranchas/` | 20 pranchas em tamanho cheio e os JSON de verificação |
| Drive `.../PROD-005/` | `MANIFEST.csv` e este relatório. O zip completo (9,3 MB, com o projeto Godot temporário do teste de shader) **não** foi enviado: passa do limite de 10 MB por chamada do conector do Drive. Todos os arquivos dele, exceto o projeto Godot temporário, estão soltos nas subpastas. Pendência P09 |
| GitHub `artwork/prod_005_helmets_uniforms/helmets/` | `svg/` (10 padrões e zonas), `png_512/` (40 máscaras e zonas), `manifest.json` |
| GitHub `.../uniforms/` | `svg/` (5 tipos e 5 zonas), `png_1024/` (30 PNG: máscaras, silhuetas e zonas), `manifest.json` |
| GitHub `.../` | `MANIFEST.csv` (formato TEC-003, 92 linhas), `pranchas/` (reduzidas a 1200 px), `pipeline/`, `.gdignore` |

- As pastas Android se chamam `png_512/` e `png_1024/`, e não `android/`, porque o `.gitignore` ignora qualquer pasta `android/` (problema visto na PROD-003).
- O `.gdignore` mantém a pasta fora da importação do Godot e do APK.
- Os manifestos ficam separados por parte (`helmets/manifest.json` e `uniforms/manifest.json`). IDs estáveis: `helmet:NN_chave` e `uniform:NN_chave`, com NN igual à ordem do painel aprovado.

## 7. Pranchas

As pranchas estão no Drive em tamanho cheio e no GitHub reduzidas.

- **`PROD-005_capacetes_resumo.png`:** os dez capacetes com as cores do painel.
- **`PROD-005_capacete_NN_chave.png`** (10 pranchas), cada uma com:
  - laterais e topo com símbolo e patrocínio;
  - atlas com zonas e abertura da viseira;
  - as três máscaras e a compactada;
  - quatro paletas de teste (Rubro, Real, Lima, Laranja);
  - cobertura e verificações.
- **`PROD-005_capacetes_atlas_zonas.png`:** convenção do atlas.
- **`PROD-005_uniformes_resumo.png`:** os cinco tipos, vista frontal.
- **`PROD-005_uniforme_NN_chave.png`** (5 pranchas), cada uma com:
  - frente e costas com símbolo e patrocínio;
  - silhueta e zonas;
  - máscaras;
  - quatro paletas;
  - verificações.
- **`PROD-005_godot_recoloracao.png`:** saída real do shader de teste no Godot.

A silhueta do capacete e o desenho plano dos uniformes são **ilustrações originais**, feitas só para demonstrar os padrões. Não são malhas, não validam UV e não representam dimensões físicas. A faixa lateral do atlas é esticada para caber na silhueta.

Os patrocinadores são placas genéricas ("PATROCÍNIO"), sem marcas reais. O texto da placa é branco ou preto, conforme o maior contraste com o fundo médio.

## 8. Testes e verificações

| Verificação | Resultado |
| --- | --- |
| Soma das três máscaras = 255 | Erro máximo 0 em todos os MASTER (2048 e 4096) e em todos os runtime (512 e 1024) |
| Derivação MASTER → Android | Erro máximo ≤ 1/255 em relação à média exata dos blocos |
| `mask_rgb` = máscaras independentes | Idênticas byte a byte nos 15 itens; nos uniformes, alfa = `mask_shape` |
| Dimensões | 10 × 2048 e 10 × 512 (capacetes); 5 × 4096 e 5 × 1024 (uniformes) |
| Distinção entre padrões (diferença média das máscaras, 256 px) | Capacetes: menor par Digital × Minimalista, 20,9%. Uniformes: menor par Diretor × Apoio, 5,1% sobre o atlas inteiro (a área fora da silhueta pesa; as silhuetas também diferem) |
| Validador TEC-003 (`--raiz` numa cópia `assets/helmets/` e `assets/uniforms/` com `MANIFEST.csv`, 92 arquivos) | `SEM_IMPEDIMENTOS`: 0 erro, 0 aviso, 1 info, 21 não verificados (SVG no Godot). Saída em `docs/art/evidencias/PROD-005/tec003_saida.txt` |
| Importação no Godot 4.7.2 (projeto temporário fora do repositório) | 65 de 65 PNG Android importados e carregados com a dimensão certa; 0 erro na importação |
| Shader de recoloração com três máscaras independentes (Godot 4.7.2, Compatibility, Xvfb/llvmpipe): capacetes 01, 05 e 09; uniformes 01 e 03 com silhueta | Igual à referência numérica: erro médio ≤ 0,014/255, máximo 0,73/255 (`PROD-005_godot_shader.json`) |
| `tools/run_tests.sh` na branch | ver PR |
| Zonas sobre cores mistas | Capacetes: 36 de 80 zonas caem sobre mais de uma cor (nenhuma cor com ≥ 90%). Uniformes: 8 de 28 (mangas e coxas do piloto, mangas do engenheiro e do apoio). Detalhe em `PROD-005_verificacoes.json`. Ver P04 |

## 9. Limitações

1. **Não há malha nem UV aprovados.** Os atlas são convenções provisórias. Costuras, distorções, simetria e áreas reais só podem ser validadas com as malhas.
2. **As silhuetas e o desenho plano são ilustrativos.** Não mostram como o padrão fica no 3D.
3. **Peças fora do atlas** (viseira, acessórios, botas, luvas, cinto) não têm máscara. Nas pranchas, as cores delas são só ilustração.
4. **Redesenho, não cópia:** os padrões partem da ideia do painel e podem diferir dele em detalhes. O Geométrico perdeu o quarto tom do painel.
5. **Legibilidade:** o símbolo 13 é quase todo branco. Na camisa branca do Engenheiro ele quase some. O mesmo achado de contraste do VIS-LAB-001 (PR nº 68) vale aqui.
6. **Originalidade:** os padrões são formas genéricas (faixas, diagonais, chevrons, ondas, polígonos, pixels). A avaliação foi só visual, sem busca em bases de marcas, e não é parecer jurídico.
7. **Teste de GPU em software:** o shader rodou com llvmpipe em desktop. **Android não avaliado.**
8. **Revisão complementar CCGS não aplicada:** o zip do pacote não está disponível nesta sessão (mesma pendência da PROD-003-P06 e da PROD-004-P07). Não há GDScript no repositório. Os scripts são Python de produção, em pasta com `.gdignore`. O GDScript do teste de shader ficou fora do repositório (ver P09).

## 10. Pendências para decisão do criador

| ID | Pendência |
| --- | --- |
| PROD-005-P01 | Aprovar ou não os 10 capacetes e os 5 uniformes 2D (status: `rascunho`) |
| PROD-005-P02 | Produzir as malhas e o UV do capacete e dos personagens; reamostrar os padrões no UV real e só então validar a compatibilidade 3D |
| PROD-005-P03 | Definir máscaras de viseira, acessórios, botas, luvas e cinto, depois das malhas |
| PROD-005-P04 | Legibilidade dos decalques sobre cores mistas e sobre tecido claro: placa de fundo, contorno automático ou áreas livres (como no Digital) |
| PROD-005-P05 | Zona `symbol` do capacete: símbolo da equipe, símbolo pessoal do piloto ou os dois? O ART-005A diz que o capacete é independente da equipe |
| PROD-005-P06 | Material e acabamentos (fosco, brilhante, metálico) com teste em aparelho Android |
| PROD-005-P07 | Integração em `assets/` e catálogo, em entrega própria; não usar pasta chamada `android/` |
| PROD-005-P08 | Refazer a revisão complementar CCGS quando o zip estiver disponível |
| PROD-005-P09 | Como guardar no Drive o zip completo e o projeto Godot temporário do teste de shader (zip em partes, envio manual ou dispensa) |
