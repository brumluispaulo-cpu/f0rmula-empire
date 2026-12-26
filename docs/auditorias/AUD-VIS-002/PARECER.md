# AUD-VIS-002 · Parecer independente sobre modelos 3D, capacetes e uniformes

09/12/2026 · FEM-CDX · Fórmula Empire Manager · branch `docs/aud-vis-002`

**Parecer.** Os seis GLB carregam no Godot 4.7.2 e o protótipo confirma a viabilidade de carros com três materiais e máscaras compartilhadas. Capacetes e uniformes passam pelas verificações técnicas de atlas 2D. A entrega de ativos definitivos permanece bloqueada pelo UV de produção, pela cobertura e pelo contraste dos decalques, pela ausência de malha de capacete e roupa validada e pela falta de evidência em Android físico de 4 GB. A decisão visual sobre os modelos, a pintura e o halo do Bronze cabe ao criador.

## Escopo e fontes

| PR | SHA consultado | Papel |
| --- | --- | --- |
| [#67 · PROD-004](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/67) | `0c3c14b1913f07c14964a21a8b992cc3b38aef07` | Atlas preliminar das dez pinturas |
| [#68 · VIS-LAB-001](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/68) | `4fa850527a64b7513859f68bdcd6d3b94ac846bb` | Controle anterior de recoloração, contraste e acabamento |
| [#69 · AUD-VIS-001](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/69) | `b32327d87a168022f135f180b2dd7d9e60daf93b` | Achados anteriores e critérios de validação |
| [#70 · PROD-005](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/70) | `bf2107805d03250e4e386bf3bee409198cd345c0` | Capacetes e uniformes em 2D |
| [#71 · VIS-LAB-002](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/71) | `d7f0d55a69fa6c6290b1bf27bf2bbe55ae905999` | Modelos, UV, importação e laboratório 3D |

- Base comum `1cff3aa8c739a1915582a625268d15b18a5e3f9a`. Consultados `CLAUDE.md` dessa base e `AGENTS.md` nas propostas `714815d` e `41af7c3`. `AGENTS.md` está ausente na base. Consultados o registro F1000-029F, o GDD consolidado e os comentários dos cinco PRs.
- [ART-004 e ART-004B](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/tree/debf2d1f80a5343f94f30cb220c246cee9ad7316/docs), [ART-005A e ART-005B](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/tree/7f730a70d0221328c2d5c20db6bfa8d0ed2dc5c3/docs) e [ART-010](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/cf2c073d41c78a22ed94d7435f6a38e003e737b8/docs/ART-010-PADRONIZACAO-ATIVOS.md).
- Drive consultado em modo leitura. Verificados os sete painéis ART-004A/B e ART-005A/B e os arquivos da árvore MASTER PROD-005. Os conceitos são referência visual. Números técnicos impressos nas imagens e proporções medidas na perspectiva dos painéis não constituem parâmetros do GDD. As fontes `.blend` do LAB foram localizadas no Git. A busca por `VIS-LAB-002` e por `empire_*.blend` no Drive acessível não retornou cópias. [Conceitos aprovados](https://drive.google.com/drive/folders/1fT8VHdwVulI_bBcGb3jNulq18vN7S21l) · [PROD-005](https://drive.google.com/drive/folders/1AJJNiT6iyUJWKvCM8XjBlH07hwinkS3Z) · [PROD-004](https://drive.google.com/drive/folders/1GWRKCTLXiuASp9oCDw56NRq_PD7zDV0K)
- Os testes rodaram em cópias dos heads. O PR de auditoria contém somente o parecer, verificadores avulsos e evidências em `docs/`. Nenhuma correção, integração, mudança em branch auditada, aprovação estética, merge ou APK.

## Monopostos · geometria, proporções e materiais

O leitor independente do GLB 2.0 percorreu a cena, aplicou transformações dos nós e leu os índices, posições, normais e UV do BIN. Em cada categoria, as variantes têm o mesmo conjunto de triângulos por posição (quantização em passos de 10 µm) e material. Não foram encontrados triângulos 3D degenerados, valores não finitos ou índices inválidos. O Y mínimo ficou em zero. O t05 reproduzido confirma nariz em +Z e esquerda do carro em +X.

| Categoria | Compr. × larg. × alt., m | Triângulos | `livery / accent / trim` | Superfícies modular / mesclado | GLB modular / mesclado, B |
| --- | --- | ---: | ---: | ---: | ---: |
| Bronze · F3000 | 4,175 × 1,486 × 0,855 | 2.588 | 700 / 80 / 1.808 | 20 / 3 | 123.976 / 112.660 |
| Silver · F2000 | 5,022 × 1,767 × 0,976 | 3.250 | 748 / 264 / 2.238 | 21 / 3 | 151.472 / 141.040 |
| Gold · F1000 | 5,510 × 1,960 × 1,055 | 3.878 | 748 / 308 / 2.822 | 21 / 3 | 177.840 / 165.828 |

- A ordem de tamanho e a progressão aero são visíveis nas vistas comuns. Bronze usa sidepods mais simples, airbox triangular e asas convencionais. Silver acrescenta halo e aerodinâmica intermediária. Gold tem asas mais elaboradas, aletas e barbatana. Os fatores geradores 0,83/0,93/1,00 incidem sobre geometrias diferentes. Os comprimentos finais correspondem a 75,8% e 91,1% do Gold para Bronze e Silver, respectivamente. Esses números descrevem o protótipo.
- A prancha de escala mostra uma estrutura tipo halo no Bronze. A prancha individual mostra o cockpit aberto e o GLB segue essa leitura. A divergência visual exige decisão específica do criador.
- `car_livery` recebe o atlas de pintura e os decalques. `car_accent` recebe cor única em peças como asas/halo. `car_trim` usa duas texturas embutidas de 64² (cor e mapa de material), voltadas a uma paleta de células. Os três materiais e as dimensões das texturas foram confirmados nos seis GLB. As quatro máscaras, a prancha de zonas, o manifesto PROD-004 e os dois símbolos copiados coincidem com as fontes Git e os CSVs de proveniência.
- O script publicado regenerou os seis GLB e as três fontes em Blender **4.3.2**, com as mesmas dimensões e contagens de triângulos. O exportador 4.3.2 registrou avisos de seleção de sampler. Os três `.blend` publicados passaram na integridade do fluxo Zstandard, mas a abertura no 4.3.2 é incompatível com o cabeçalho Blender 5.3. Com o wheel oficial **bpy 5.3.1** para Python 3.13, conferido por SHA-256 e carregado em ambiente isolado, os três originais abriram. Cada fonte contém as duas variantes com o dobro dos triângulos de um GLB e as duas texturas da paleta empacotadas. A geração pelo script publicado com bpy 5.3.1 e as mesmas quatro máscaras reproduziu **6/6 GLB byte a byte**. Contagem, dimensões, cobertura de zonas, costura e densidade UV coincidiram nas três categorias.

[Inspeção dos GLB](evidencias/glb-oraculo.json) · [Escala](evidencias/capturas/04_comparativo_escala.png) · [Proveniência](evidencias/proveniencia-carros.log) · [Fontes em bpy 5.3.1](evidencias/blender-5.3.1-fontes.log) · [Comparação da regeneração](evidencias/blender-5.3.1-comparacao.log) · [Teste de compatibilidade 4.3.2](evidencias/blender-fontes.log)

### UV, continuidade e decalques

- O UV de pintura fica em [0,1] e nenhum triângulo atravessa as três faixas do atlas. Há **34 / 30 / 38** triângulos de carroceria com área UV nula (Bronze / Silver / Gold), apesar de terem área em 3D. O p10 em px/m das laterais é **99 / 82 / 66**, contra **252 / 203 / 182** no topo pelo leitor independente. O mapping de paleta reduz os UV de trim a pontos intencionais. Nenhum dos seis GLB possui UV2. Com UV atual, iluminação assada, AO ou `lightmap` exigiriam canal único e teste de sobreposição e padding.
- Medi nove pontos interiores por aresta geométrica de duas faces pintáveis em faixas diferentes (posições alinhadas até 10 µm), com amostra nearest nos RGB do #67 e ponderação pelo comprimento. A métrica mede divergência do slot dominante e distância dos pesos. A inspeção cobre as **dez pinturas**, com resultados de 3,83% a 54,60%. Distâncias e amostragem diferem do cálculo original por ponto médio. O achado P02 se confirma mesmo nas quatro máscaras do #71, com casos piores no catálogo completo.

| Pintura | Bronze | Silver | Gold |
| --- | ---: | ---: | ---: |
| 01 Clássico | 16,36% | 13,03% | 13,29% |
| 02 Faixas | 27,19% | 31,39% | 39,09% |
| 03 Assimétrico | 41,68% | 39,73% | 39,24% |
| 04 Geométrico | 36,69% | 38,74% | 38,55% |
| 05 Diagonal | 9,77% | 9,45% | 9,41% |
| 06 Horizonte | **54,60%** | **46,73%** | **45,12%** |
| 07 Tricolor | 4,66% | 4,13% | 3,83% |
| 08 Vetor | 19,05% | 21,27% | 21,21% |
| 09 Digital | 21,10% | 20,97% | 21,84% |
| 10 Evolução | 36,76% | 34,94% | 34,87% |

O render confirma orientação dos decalques de teste. A lateral direita é espelhada, a esquerda mantém o sentido e o topo lê a partir do nariz. Os três controles negativos, sem espelhamento, falharam como esperado. Orientação aprovada pelo teste e cobertura são propriedades separadas. A tabela abaixo usa cobertura visível ortográfica do lado esquerdo e do topo. As medições do lado direito acompanham as do esquerdo. A aproximação do retângulo projetado pode produzir valores pouco acima de 100%, como 100,3% no patrocinador principal lateral Gold e 100,8% no número superior Bronze. Arredondada a cobertura a 100% para leitura, com valor bruto preservado no JSON.

| Zona | Bronze | Silver | Gold |
| --- | ---: | ---: | ---: |
| Número lateral | 81% | 83% | 84% |
| Símbolo lateral original | **0%** | **0%** | **0%** |
| Símbolo lateral proposto pelo LAB | 92% | 94% | 95% |
| Patrocinador principal lateral | 88% | 99% | ~100% |
| Patrocinador lateral do nariz | 99% | 69% | 71% |
| Número no topo | 100% | 97% | 85% |
| Símbolo no topo | 84% | 86% | 82% |
| Patrocinador principal no topo | **44%** | **38%** | **38%** |

O laboratório evidencia o número branco do Gold visualmente interrompido pela faixa branca do Clássico em certas paletas. A proposta alternativa do símbolo lateral melhora cobertura geométrica e continua sem aprovação estética. O índice ortográfico mede a janela do decalque e não substitui a legibilidade do glifo ou do logotipo sob câmera e material reais. [Capturas de decalques](evidencias/capturas/07_decalques.png) · [Cobertura das zonas](evidencias/capturas/09_zonas_prod004.png) · [JSON OpenGL](evidencias/gpu_check.json)

### Acabamentos

No palco e iluminação do #71, o brilho tem pico p99,5 saturado (1,000) e luminância média 0,523–0,539. Fosco fica em 0,475–0,493 de média. Metálico fica em 0,286–0,298, cerca de 38–41% abaixo do fosco. A diferença dos presets é reproduzível nesse palco. A leitura visual em pista, o equilíbrio dia/noite e os possíveis reflexos dependem do material final, da câmera e do hardware. Asas e halo usam cor única e acompanham o acabamento da carroceria no shader experimental. O recorte de acabamento permanece uma decisão de arte. [Captura](evidencias/capturas/06_acabamentos.png) · [Log](evidencias/gpu.log)

## PROD-005 · dez capacetes e cinco uniformes

- **Capacetes.** Clássico, Faixa Central, Dupla Faixa, Diagonal, Flecha, Geométrico, Ondas, Assimétrico, Digital e Minimalista têm IDs distintos e três slots com pesos presentes. As matrizes são 2048² e as cópias runtime, 512². As três faixas do atlas representam esquerda, topo e direita. A pintura do piloto permanece independente da equipe. O polígono da viseira e acessórios são referências de aplicação fora do material pintável. Os PNG RGB opacos não fornecem recorte: o consumidor 3D precisa de material ou geometria separados para a viseira. Sem malha, continuidade nas costuras, espelhamento e decalques na casca ainda dependem de validação.
- **Uniformes.** Piloto, Mecânico, Engenheiro, Diretor e Apoio correspondem às famílias do ART-005B. As matrizes são 4096² e os derivados, 1024². Frente e costas são vistas planas com silhueta em canal separado e em alfa do RGBA. As três cores seguem a equipe. Falta provar costuras, posição de mangas e pernas em poses de trabalho, compatibilidade entre corpos e clipping dos decalques no 3D.
- Os pesos das três máscaras independentes coincidem exatamente com os canais RGB compactados. Soma 255 em **todos** os texels MASTER e runtime dos 15 padrões. Alfa dos uniformes idêntico à silhueta em todos os pares, com transparência total, fracionária e cobertura opaca. Derivação runtime por média de blocos 4×4 dentro de 1/255 por canal de cor e 0,5/255 no alfa. Na comparação de mapas reduzidos a 256², os pares mais próximos foram Digital e Minimalista (20,84% de diferença média de pesos), e Diretor e Apoio (5,10%). A métrica mede pesos de cor, com fundo incluído, sem certificar distinção visual em tamanho projetado. Os 36/80 retângulos de capacete e 8/28 de uniforme com mistura de slots (nenhum ≥90%) reproduzem o cálculo de ocupação diretamente nos pixels. Mistura indica risco de contraste, não perda de legibilidade por si só.
- Na pasta PROD-005 comparei **110 arquivos** do Drive (86 PNG MASTER, 21 SVG e três manifestos) e sete conceitos aprovados. Os 86 PNG conferem também com o SHA-256 do provedor; os 21 SVG e os três manifestos conferem byte a byte com o Git. Verifiquei os **175 registros** de arquivo dos JSON de itens, entre MASTER e runtime, e os **92 registros** CSV. O zip unificado PROD-005 permanece ausente; a árvore de matrizes soltas está verificável. O SHA dos dois painéis ART-004A/B declarados pelo manifesto PROD-004 também coincide com os bytes recuperados.
- A afirmação do manifesto de que todos os texels externos dos uniformes têm só peso primário tem duas exceções nas matrizes: 14 texels do Piloto e 12 do Mecânico com alfa zero e peso não primário. O runtime dos cinco uniformes respeita a afirmação. A composição direta preserva invisibilidade; ao redimensionar ou gerar mipmaps, usar alfa corretamente para impedir contaminação de bordas. As zonas de manga de Piloto, Mecânico e Apoio têm apenas 91,10% de alfa médio já no atlas plano; as do Engenheiro têm 96,77%.
- Os conceitos lidos no Drive conferem com os hashes ART-005A/B de referência. A correspondência verificada é de catálogo e organização técnica dos arquivos. A prancha lateral do #70 distingue bem Clássico, Ondas e Digital. Faixa Central e Dupla Faixa precisam ser avaliadas também de frente e de cima, onde o painel aprovado exibe suas faixas principais. Nos uniformes, o recorte plano distingue os dois macacões das composições de camisa/polo e calça. A fidelidade estética em volume e a autorização de distribuição dos ativos finais seguem com o criador. [Pranchas PROD-005](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/tree/bf2107805d03250e4e386bf3bee409198cd345c0/artwork/prod_005_helmets_uniforms/pranchas)

[Verificação de matrizes e derivados](evidencias/prod005-matrizes.json) · [Hashes dos conceitos](evidencias/conceitos-drive.sha256) · [MASTER PROD-004](evidencias/prod004-master.log) · [Render dos cinco casos](evidencias/shader-prod005.png)

## Execuções reproduzidas em computador

Ambiente Linux Cloud x86-64, Godot 4.7.2-stable `ed1daf0bf`, OpenGL Compatibility em Mesa 25.0.7 com llvmpipe, Xorg virtual. O driver não confirmou a configuração de V-Sync. O ambiente não tinha Android físico conectado. As conclusões de aparência, desempenho e memória correspondem ao computador com rasterização por software.

| Verificação | Resultado |
| --- | --- |
| #71 · CPU e leitura direta de GLB | **11 testes, 251 asserções, 0 falhas.** [Log](evidencias/cpu.log) |
| #71 · Editor Godot × GLTFDocument | **6/6 GLB** com mesma contagem de triângulos, superfícies e nomes de material. O importador gerou LOD. O log inclui diagnóstico de socket do editor no sandbox, sem falha de recurso. [Log](evidencias/importacao-glb.log) · [Dados](evidencias/importacao-glb.json) |
| #71 · OpenGL | **22 verificações, 0 falhas, 0 erros do motor capturados.** 12 de orientação (inclui controle negativo), três modular × mesclado, três acabamentos, três de zonas e uma do renderizador. [Log](evidencias/gpu.log) |
| #70 · TEC-003 | **92 arquivos**, zero erro, zero aviso, 21 SVG com renderização fora do escopo do validador. Os 92 hashes CSV conferiram com o Git. [JSON](evidencias/tec-prod005.json) |
| #70 · PNG Godot | **71/71** PNG Android importados e carregados com dimensões corretas, incluindo as seis pranchas de zonas além das 65 máscaras. [Log](evidencias/importacao-prod005.log) |
| #70 · Paridade de shader | **5/5** casos do PR com shader independente e o comparador publicado. Erro médio máximo 0,014/255, máximo absoluto 0,73/255. O projeto temporário original do shader não foi publicado. O teste mede composição 2D com as três máscaras independentes, incluindo alfa do uniforme sobre fundo. [Dados](evidencias/shader-prod005.json) |
| Regressões separadas dos heads #70 e #71 | **424/424 testes e 8.551 asserções em cada**, catálogos e controle negativo do PCK aprovados. O encerramento da suíte já registra diagnósticos de ObjectDB e recursos no log do #71. [#70](evidencias/regressao-prod.log) · [#71](evidencias/regressao-lab.log) |
| Isolamento | Dois presets Android por snapshot, via `--export-pack`. Os quatro PCK têm **325.572 B e 162 caminhos** cada. Controle positivo da cena de produção presente. Os inventários excluem `tests/`, `artwork/` e os nomes dos ativos auditados. [Resumo](evidencias/pck-resumo.log) |
| CI dos heads de origem | Aprovado no [#70](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/actions/runs/48390049288) e no [#71](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/actions/runs/48393153667). |

### LOD em execução no computador

O importador encontrou níveis mínimos teóricos de **90 / 120 / 138** triângulos no mesclado, contra **836 / 958 / 1.088** no modular. Executei uma prova separada com os três mesclados importados do editor, luz sem sombras, FOV 45°, 1280×720. Cada carro manteve três chamadas. Entre 5 e 20 m, teve contagem completa. A 80 m, caiu para **1.334 / 1.756 / 2.092** primitivas. A 320 m, para **1.102 / 1.430 / 1.746**. O ensaio confirma que a troca ocorre no Compatibility de desktop. Os menores níveis não foram atingidos nas distâncias amostradas. O teste não avalia popping, qualidade de silhueta ou números nos níveis extremos. [Log](evidencias/lod-runtime.log)

## Desempenho e memória · computador e estimativas móveis

O benchmark original roda a cena em 1280×720 com céu procedural, chão e sombra. Cada execução mede 30 quadros de aquecimento e 300 por cenário. O ensaio importa GLB em memória via `GLTFDocument` (montagem de instância), enquanto a integração proposta usaria a cena já importada pelo editor. O quadro vazio inclui chão, sombra e céu. O primeiro quadro por cenário incorpora efeitos de ordem e cache. Os tempos sustentam comparação nessa cena de software, com variabilidade do hospedeiro. [Resultados e RSS](evidencias/bench/)

| Cenário | Tempo médio, mediana (faixa), ms | p95 mediano, ms | 1º quadro mediano, ms | Montagem mediana, ms |
| --- | ---: | ---: | ---: | ---: |
| Vazio | 55,83 (54,00–70,12) | 77,89 | 250,40 | 0,00 |
| 1 Bronze, modular | 66,41 (61,86–80,01) | 84,87 | 250,40 | 5,80 |
| 1 Bronze, mesclado | 65,60 (63,58–68,02) | 85,96 | 90,00 | 4,70 |
| 1 Silver, modular | 67,70 (62,86–68,77) | 87,99 | 88,40 | 5,30 |
| 1 Silver, mesclado | 75,01 (65,30–77,95) | 107,94 | 95,00 | 4,60 |
| 1 Gold, modular | 65,65 (64,77–66,23) | 86,54 | 117,80 | 5,50 |
| 1 Gold, mesclado | 65,72 (65,02–79,20) | 85,56 | 122,20 | 4,90 |
| 8 Gold, modular | 76,44 (76,42–77,36) | 95,34 | 129,60 | 25,00 |
| 24 mistos, modular | 84,76 (81,99–86,42) | 100,32 | 176,40 | 68,20 |
| 8 Gold, mesclado | 76,14 (73,77–76,21) | 92,94 | 111,30 | 19,70 |
| 24 mistos, mesclado | 83,63 (81,52–89,19) | 100,67 | 120,40 | 51,60 |

O pico RSS do processo do benchmark, medido por `wait4`, ficou entre 335,61 e 338,11 MiB nas três rodadas. Com 24 carros, o intervalo de médias das duas variantes se sobrepõe. Os p95 medianos ficaram próximos de 100 ms nas duas. Esses tempos não estimam taxa de quadros em Android.

- **Contadores reproduzidos.** Para 24 carros mistos, o mesclado usa **185 chamadas contra 1.186** do modular, uma redução de **84,4%**. Primitivas registradas são 194.330 e 184.042, respectivamente, com passes de sombra. Ambos têm a mesma contagem de triângulos de origem. A causa da diferença observada no quadro requer medir o culling e os passes da cena com instrumentação do renderizador. Manter como hipótese de produção agrupar por material e separar só peças que precisam de pivô, animação ou substituição.
- **Memória desktop.** Vazio com 35,48 MiB no contador de textura e 6,11 MiB em buffers. Em 24 carros, 36,23 MiB e 7,89 MiB, incrementos de 0,75/1,78 MiB. Memória estática do motor vai de 34,8 para 38,4 MiB modular e 36,4 MiB mesclado. São contadores dessa cena e driver. RSS do processo, contador do motor e memória gráfica são grandezas sobrepostas e não devem ser somadas.
- **Estimativa de residência.** Com RGBA8 e cadeia completa de mipmaps, uma máscara 1024² ocupa ~5,33 MiB e uma 512² ~1,33 MiB antes de overhead. Manter dez pinturas de carro, dez capacetes e cinco uniformes distintos nessa representação ocuparia cerca de **93,3 MiB** só em máscaras compartilhadas. Pré-assar três albedos exclusivos para cada um de 32 conjuntos completos poderia ocupar cerca de **384 MiB**, se todos residentes. Modelo de estimativa, sem contabilizar sombras, buffers, paletas, outros mapas, UI, duplicação temporária em decodificação/upload e pressão do SO. O formato residente, mipmaps, número de personagens visíveis, reutilização e descartes alteram esses valores no dispositivo.
- **Android físico.** Sem resultados físicos de PSS, memória do driver, tempo por quadro, aquecimento ou retomada. A meta de 600 MB em uso normal inclui a aplicação e seus demais sistemas. Slots de textura compartilhados, cache limitado, carga por cena e caminhos de qualidade por câmera são hipóteses a testar, com Android 10+ de 4 GB, alternância de cenas e múltiplas equipes. [F1000-029F](../../REGISTRO-DE-DECISOES.md)

## Achados e decisões do VIS-LAB-002 · P01–P10

**Alta** bloqueia o aceite da área correspondente para produção. **Média** requer tratamento antes de consolidar o ativo ou a metodologia. **Baixa** pede ajuste documental ou de manutenção. A severidade técnica não decide as alternativas estéticas.

| ID | Gravidade | Resultado e proposta |
| --- | --- | --- |
| P01 · Símbolo lateral | Alta | 0% no retângulo oficial preliminar nas três categorias. A alternativa sobre a tampa tem 92–95% à esquerda e 91–92% à direita. Apresentar alternativa e variante por categoria ao criador. Guardar ancoragem por superfície com área segura, proporção do decalque e imagem de frente/lados. Estender revisão ao patrocinador do topo, com apenas 38–44% de cobertura, e ao do nariz. |
| P02 · Costuras das pinturas | Alta | A varredura das dez máscaras mostrou 3,83–54,60% de divergência. Definir no modelo aprovado as bordas que devem continuar e as rupturas intencionais, como entre carroceria e uma peça de destaque. Pintar sobre UV real, projetar guias atravessando bordas, dilatar margens das ilhas e testar os dez padrões em ambas as junções, com mipmaps e luz. |
| P03 · Orientação | Média | Sentido e controle negativo reproduzidos. Documentar e versionar eixos, direção nariz→traseira, lado do observador versus veículo, espelhamento da direita, rotação do topo e ponto de origem de atlas/UV. Usar texto assimétrico e número com dígito não simétrico no teste de aceitação. |
| P04 · Halo Bronze | Média · decisão do criador | Há halo aparente na prancha revisada de escala e cockpit aberto no conceito individual Bronze. Submeter vistas na mesma escala com as duas opções a decisão explícita. Manter a escolha experimental separada das regras desportivas e do padrão Silver/Gold. |
| P05 · Distorção UV | Alta | Há 34/30/38 faces pintáveis com UV degenerado e densidade lateral baixa. Desdobrar as faces críticas, distribuir densidade e criar ilhas próprias para frentes de sidepod e assoalho. Marcar material sem pintura onde couber. Exigir área UV positiva nas faces pintáveis e avaliar alongamento de grade/glyph em câmera próxima. |
| P06 · Orçamento geométrico | Média | A contagem de 2.588–3.878 triângulos atende ao teto experimental de 6.000. Definir orçamento depois de medir malhas, sombras, resolução, draw calls e LODs no dispositivo real. As rodas/trim concentram a maior contagem. Priorizar reutilizar malhas de roda e simplificar níveis distantes preservando a silhueta. |
| P07 · UV2 e bake | Média · condicional | O UV de paleta é colapsado e o UV projetado não é único. Planejar UV2 se a solução definitiva usar AO ou iluminação assada. Validar ocupação, ilhas sem sobreposição, margem por resolução e textura no Godot. Se o visual usar só iluminação dinâmica, decidir o custo de UV2 com a produção de arte. |
| P08 · Peças secundárias e metal | Média | Asas/halo recebem cor única; capacete do carro é o trim da fixture. Metálico perde 38–41% de luminância média nesse palco. Decidir quais superfícies são pintáveis e quais têm material próprio, incluindo viseira. Comparar fosco/brilhante/metálico em câmeras e luz de corrida, com reflexão ambiente estável no Compatibility e faixa de contraste para decalques. |
| P09 · LOD | Média | A troca automática foi observada em desktop em três GLB mesclados. No dispositivo, amostrar distâncias e resolução com carro em movimento e testar popping, sombra, números, rodas e silhueta. Para níveis distantes muito agressivos, comparar simplificação de autoria com o automático. Tratar o caso da câmera próxima com LOD selecionado pelo tamanho projetado. |
| P10 · Android | Alta | A auditoria mede desktop com llvmpipe. Prova autorizada em Android 10+ com 4 GB precisa cobrir GLES/Compatibility, inicialização fria/quente, carga e seleção de 24 e 32 carros quando representativos, quadro p50/p95/p99, PSS/picos e estabilidade sob pressão de memória, aquecimento e retomada. Medir separadamente cenários de paddock com capacetes/uniformes visíveis. |

### Achados adicionais

| ID | Gravidade | Resultado |
| --- | --- | --- |
| AUD-VIS-002-A01 · Malhas PROD-005 | Alta | Os dez capacetes e cinco uniformes são atlas conceituais. Falta malha e contrato UV, inclusive frente/costas, viseira, bordas, poses e versões por categoria quando justificadas. Recolorir plano com alfa prova a fórmula. O aceite 3D exige prova de casca/tecido, costura e decalques reais. |
| AUD-VIS-002-A02 · Cobertura e contraste | Alta | Posição e orientação corretas ainda permitem perder o símbolo/número no fundo ou cortar patrocinador. Os 38–44% no patrocinador superior e as mangas a 91,10% de alfa médio pedem ajuste de visualização das zonas sob projeção real. Usar placa/contorno e área segura, aplicar o limiar de contraste sobre pixels do decalque e medir com as câmeras da partida e nas paletas admissíveis. |
| AUD-VIS-002-A03 · RGB oculto em uniformes | Baixa | Há 26 texels em duas matrizes com alfa zero e peso secundário/terciário. Nenhum nos derivados publicados. Fixar convenção de tratamento do RGB oculto no manifesto e no filtro de derivação. Em teste visual, alternar fundos claro/escuro, verificar mipmaps e halos nas bordas do tecido. |
| AUD-VIS-002-A04 · Restauração e compatibilidade de fontes | Média | Os GLB originais carregaram e os `.blend` abriram com bpy 5.3.1. O Blender 4.3.2 consegue regenerar a geometria a partir do script e é incompatível com os originais 5.3. Registrar ferramenta e versão, hashes dos GLB e fontes, licenças, dependências e comando. Usar recuperação limpa do MASTER e conferência de abrir, inspecionar materiais, reexportar e comparar geometria e atributos. A árvore solta PROD-005 já pode ser identificada com hashes; um snapshot versionado verificável facilita restauração. |

## Encaminhamento dos achados do #69

| Achado anterior | Tratamento proposto a partir da auditoria atual |
| --- | --- |
| P01 · normalização | Manter leitura tolerante dos símbolos e das pinturas já publicadas. Na próxima derivação, quantizar deterministicamente com soma exata e amostragem sem sRGB nas máscaras. PROD-005 prova que soma exata pode ser obtida no MASTER e runtime. |
| P02 · símbolo | Aplicar opção placa/contorno de contraste e combinar com zona efetivamente coberta (P01 do #71). Medir tamanho final, contraste entre camadas, emissivo/specular e oclusões. Preservar escolha de paleta do jogador. |
| P03 · números | Preferir par placa/glifo ou contorno aprovado e validar com fundos mistos. O Gold mostra perda real mesmo com orientação correta; uma cor única escolhida pelo fundo médio ainda pode falhar. |
| P04 · 3D e UV | O #71 fornece evidência com carros preliminares e confirma a necessidade de UV próprio. Aprovar malha e convenções antes de produzir os novos atlases e validar a passagem dos três tipos de decalque. |
| P05 · Android | Unificar ensaios de paridade visual de #68 e #71, acrescentando ativos #70 e o orçamento F1000-029F no aparelho físico de referência. Registrar aparelho, GPU, cena, contadores, metodologia e dados brutos. |
| P06 · memória | Compartilhar máscaras por padrão e limitar residência/carregamento. Testar RG8 com reconstrução de B e preservação de alfa/material como opção de formato. Nunca inferir RAM pelo tamanho PNG. |
| P07 · pré-assar | Usar shader e materiais compartilhados no quadro interativo. Se houver miniaturas, testar render-to-texture assíncrono, cache limitado e sem readback síncrono. Comparar com o mesmo conteúdo e câmera em CPU e GPU. |
| A01–A03 · restauração e verificação | Tratar o CSV PROD-003 legado em fluxo próprio. Nos próximos benchmarks, igualar cena e decalques, usar contagem real de objetos e separar cold/warm, ordem e sombras. Para oráculo de cor, comparar a mesma filtragem, incluindo composição de alfa e bordas de baixa cobertura. |

## Requisitos para ativos definitivos

1. **Decisão visual registrada.** Criador valida silhueta, escala relativa e halo, partes pintáveis e zonas de aplicação nas três categorias. Preservar identidade individual dos capacetes e cores de equipe dos uniformes. Fixar fotos de aprovação, IDs, autoria, licenças e referência exata.
2. **MASTER editável e verificável.** Guardar malhas originais, proporções e unidade, pivôs das rodas e eixos, UV, materiais, máscaras, mapas de costura e derivação. Manter as referências ART e o registro de divergências. Gerar GLB e runtime em diretórios separados, com hashes e ensaio de restauração. Se rigging for necessário, validar poses, costuras e oclusões.
3. **Geometria e UV com contrato.** Testar normais, escala, nomes de peças, materiais, pivôs e ausência de faces 3D degeneradas. Limitar chamadas com grupos de material e manter as partes que precisam de animação. Validar densidade, área positiva e orientação das ilhas de pintura, bordas sem bleed nos mipmaps, continuidade dos dez padrões e UV2 se usado.
4. **Máscaras e materiais em Godot Compatibility.** Derivações alvo em 1024² para carro e uniforme e 512² para capacete, conforme ART-010. Separar pesos lineares, alfa e áreas não pintáveis. Validar transparência, paridade CPU/OpenGL com o mesmo filtro, importação GLB, compatibilidade de texturas, níveis de acabamento e LOD. Bloquear regressão de inclusão de matrizes e assets experimentais nos presets de produção.
5. **Decalques legíveis em jogo.** Testar números, símbolos e patrocinadores com paletas admissíveis nos três carros e nos ativos de capacete e roupa que exigem marcações. Cobertura 3D do conteúdo completo, leitura em ambas as laterais, topo, câmeras oblíquas e sob rotação. Usar 3:1 como critério técnico de triagem onde a identificação gráfica é essencial, junto de tamanho projetado e visibilidade em situações reais.
6. **Aceite em Android físico.** Aplicar F1000-029F como referência de 30 FPS estáveis, app até 600 MB de RAM em uso normal, inicialização até 5 s e meta de APK até 250 MB. Reportar também distribuição de frame time, quedas perceptíveis, picos e recuperação. Antes de fechar orçamento, comparar uma configuração com qualidade próxima de corrida e outra de inspeção, incluindo cenas com sombras, vários carros e equipes.

## Reprodução

- **Preparar.** Materializar os heads #70 e #71 em dois projetos temporários. Deixar #67 disponível para todas as máscaras RGB 1024. Baixar as referências e matrizes segundo [inventário](evidencias/inventario-drive.json). Para reproduzir o verificador, usar os subdiretórios `drive/0` para PNG 2048, `1` para PNG 4096, `2` e `3` para SVG, `4` e `5` para JSON de capacetes/uniformes, `6` para CSV e `7` para os conceitos. Os originais do Drive ficaram fora do PR.
- **Validação independente.** Requer Python com NumPy e Pillow. Comparar a saída com os JSON de evidência. Para o TEC-003, copiar `helmets/svg`, `helmets/png_512`, `uniforms/svg`, `uniforms/png_1024` e `MANIFEST.csv` para o layout `assets/` em projeto temporário. Usar `tools/art/validate_art.py --raiz CAMINHO --json` do commit `8b90fcc`.
- **Blender #71.** Para abrir os originais e reproduzir os GLB, usar `bpy==5.3.1` para Python 3.13, NumPy e Pillow. O SHA-256 do wheel Linux x86-64 usado foi `840909a6f9295f38a9316372300cf2c98aa27831e1a75bf9e94d41c786c01177`. Rodar `python source/build_cars.py GLB_TEMP FONTE_TEMP EVID_TEMP prod004` a partir da pasta do laboratório e comparar cada resultado com `cmp` contra o GLB publicado.
- **Godot #71.** Da cópia do #71, rodar a suíte dedicada, a importação e o render. Substituir `--check` por `--capture` ou `--bench`, cada um com o diretório de saída. Para a prova de LOD, importar os três GLB mesclados num projeto vazio com Compatibility e rodar [medir_lod.gd.txt](medir_lod.gd.txt) como `lod.gd`, em modo janela.
- **Godot #70.** Em projeto temporário Compatibility, copiar os 71 PNG para `assets/`, importar com `godot --headless --editor --import --quit`, copiar [reproduzir_prod005.gd.txt](reproduzir_prod005.gd.txt) como `test.gd` e rodar em modo janela. Passar um diretório existente de saída com `-- DIR`. Comparar com `p4_godot_compare.py DIR assets resultado.json painel.png` do #70.
- **PCK.** Rodar regressão oficial em cada head e repetir `--export-pack` com os dois presets Android. Montar cada PCK e listar caminhos com o [verificador do #69](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/b32327d87a168022f135f180b2dd7d9e60daf93b/docs/auditorias/AUD-VIS-001/listar_pck.gd.txt). Esse teste não gera APK.

```sh
python verificar_prod005.py PR70/artwork/prod_005_helmets_uniforms drive inventario-drive.json
python inspecionar_glb.py PR71/tests/experiments/vis_car_models/glb PR67/artwork/prod_004_liveries/png_1024

GODOT=godot bash tools/run_tests.sh
godot --headless --path . --script res://tests/experiments/vis_car_models/run_lab.gd
GODOT=godot bash tests/experiments/vis_car_models/import_check.sh importacao-glb.json
godot --audio-driver Dummy --path . --rendering-driver opengl3 --resolution 1280x720 \
  res://tests/experiments/vis_car_models/proto.tscn -- --check=saida
```
