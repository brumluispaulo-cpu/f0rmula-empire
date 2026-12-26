# AUD-VIS-001 — Parecer independente de personalização gráfica

09/12/2026 · FEM-CDX · Fórmula Empire Manager

**Parecer** — VIS-LAB-001 demonstrou a viabilidade técnica da recoloração 2D e a distinção dos três acabamentos em condições controladas de desktop. O conjunto segue experimental. A liberação para produção está bloqueada pela perda de legibilidade em combinações permitidas, pela ausência de prova com a malha e o UV de carro e pela falta de medição em Android físico de 4 GB. O isolamento foi confirmado nos PCKs dos dois presets existentes. Não houve merge, alteração das branches auditadas, geração de APK ou integração de funcionalidades.

## Escopo e referências congeladas

| Fonte | Revisão |
| --- | --- |
| [PR #63 · PROD-003, inclusive propostas R1](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/63) | `6eccee6142e2a29b85b55f9c8b991be574e6e1bd` |
| [PR #67 · PROD-004](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/67) | `0c3c14b1913f07c14964a21a8b992cc3b38aef07` |
| [PR #68 · VIS-LAB-001](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/68) | `4fa850527a64b7513859f68bdcd6d3b94ac846bb` |
| Base comum e base da branch `audit/aud-vis-001` | `1cff3aa8c739a1915582a625268d15b18a5e3f9a` |
| Instruções | `CLAUDE.md` da base. `AGENTS.md` ausente desses snapshots, consultado na proposta Codex `41af7c3` e na proposta compartilhada `f1cb925`. |
| Arte | [ART-003](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/435f693df1c8855b15ce13845c7e3ff8fd14ef4f/docs/ART-003-SIMBOLOS-EQUIPES.md), [ART-004B](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/debf2d1f80a5343f94f30cb220c246cee9ad7316/docs/ART-004B-PINTURAS.md), [ART-010](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/cf2c073d41c78a22ed94d7435f6a38e003e737b8/docs/ART-010-PADRONIZACAO-ATIVOS.md). |
| Drive | [PROD-003 MASTER](https://drive.google.com/drive/folders/1sSIbtpSQ3jJkFtpVmFdSEe1jrMsxVm4k), [propostas R1](https://drive.google.com/drive/folders/1VfG0uX3QnJOjegIvWG2CsvMAO7dBNvrj), [PROD-004 MASTER](https://drive.google.com/drive/folders/1GWRKCTLXiuASp9oCDw56NRq_PD7zDV0K). |

Os três PRs e seus comentários foram consultados. A auditoria usou cópias locais dos três heads, sem depender do avanço das branches. Nenhum trabalho foi aberto em VIS-LAB-002 ou PROD-005. O PR de auditoria leva somente este parecer, verificadores avulsos e evidências sob `docs/`.

## Integridade, alfa e canais

| Pacote | Registros de arquivo do JSON conferidos no ZIP | Cópias Git conferidas também no ZIP | Linhas CSV verificadas no Git |
| --- | ---: | ---: | ---: |
| PROD-003 oficial | 210 | 90 | 90 |
| PROD-003 R1, propostas sem substituição dos oficiais | 70 | 30 | 30 |
| PROD-004 | 100 | 50 | 52 |

- Os três ZIPs passaram em CRC. Os 380 registros listados no JSON passaram em SHA-256, tamanho e, quando declarados, dimensões e modo de pixel. As 170 cópias Git conferidas passaram nos mesmos hashes. Os 15 arquivos de origem copiados para o laboratório coincidem byte a byte com os respectivos PRs e com os CSVs de proveniência. Os metadados SHA-256 fornecidos pelo Drive para os dois conceitos ART-003 e ART-004B coincidem com os manifestos. [Verificação](evidencias/ativos.log)
- O validador TEC-003 do commit `8b90fcc` retornou `sem_impedimentos`, zero erro e zero aviso ao testar os dois manifestos principais em layouts temporários de `assets/`. Esse teste usa o perfil preliminar e tem as limitações registradas no JSON. Os painéis e demais anexos sem hash declarado tiveram a integridade de arquivo verificada pelo CRC de seus ZIPs. [PROD-003](evidencias/tec-pr63.json) · [PROD-004](evidencias/tec-pr67.json)
- Em todos os símbolos oficiais e propostas R1 nas três resoluções, máscara e PNG colorido têm alfa idêntico. O canal B é zero, os texels sem cobertura têm pesos zero, e o G só é usado em símbolos de duas cores. No oficial 256², a recoloração sRGB com a paleta de origem difere até **1/255** em alfa cheio e até **3/255** com alfa ≥128/255. O pior RGB de **126/255** ocorre em alfa 1/255. Ponderando o erro pelo alfa, o máximo fica em **1,98/255**. O resultado é consistente com RGB de 8 bits em bordas de cobertura baixa. Convém testar a composição e a minificação sobre fundos reais. [Verificação por resolução](evidencias/ativos.log)
- Nos dez padrões PROD-004, as três máscaras em cinza são idênticas aos canais da máscara RGB. Em 4096², todos os 167.772.160 texels têm soma 255. Em 1024², 2.146 de 10.485.760 texels somam 256 e os demais somam 255. O atlas RGB é opaco. A transparência e o carbono pertencem às fixtures 2D do laboratório. A normalização de pesos preserva a combinação nas duas resoluções. [Verificação](evidencias/ativos.log)

## Testes reproduzidos em computador

Godot **4.7.2-stable** (`ed1daf0bf`), Linux x86-64 Cloud, AMD EPYC 9V45, Xorg virtual, OpenGL Compatibility em Mesa 25.0.7 com **llvmpipe**. Os testes do shader usam o pipeline gráfico em rasterização de software. As medições em Android físico e em GPU móvel estão pendentes.

| Teste no head #68 | Resultado independente |
| --- | --- |
| [CPU](evidencias/cpu.log) | 12 testes, 160 asserções, 0 falhas. Alfa byte a byte em 6 símbolos × 4 paletas. |
| [OpenGL × CPU](evidencias/gpu-dummy.log) | 23 verificações aprovadas. Símbolos com erro máximo cor 1,91/255 e alfa 1/255. Fixtures sem decalques com cor até 1,62/255 e alfa até 1/255. As três máscaras PROD-004 tiveram cor até 1/255 e alfa exato. |
| Decalques e recoloração em tempo real | Nas fixtures 2D, alfa até 1/255 com decalques. O teste compara cor com filtros diferentes, linear no shader e nearest no oráculo, e relata até 1,51% de texels acima de 4/255 e pico de 86/255. A igualdade de cor dos decalques continua sem asserção. A troca de uniform chegou no quadro seguinte em 5/5 trocas. |
| [Capturas](evidencias/capturas/) | Sete PNGs gerados na reprodução. Inspeção visual do atlas e das provas de forma 3D. O primeiro passe de OpenGL caiu para áudio Dummy por falta de dispositivo ALSA. A repetição selecionou Dummy de forma explícita. |
| [Regressão oficial](evidencias/regressao.log) | 424/424 testes, 8.551 asserções, smoke e catálogos aprovados. Controle negativo do PCK detectado. O motor registrou erros de socket do editor no sandbox e, ao encerrar a suíte, 21 instâncias ObjectDB e 11 recursos em uso. Os diagnósticos de encerramento já constam do log original do LAB. |

### Contraste e acabamentos

- **Símbolos.** Reproduzidos 12 adequados, 20 com ao menos uma camada abaixo de 3:1 e 4 sem nenhuma camada acima do limiar, em 36 combinações. Exemplos de perda completa incluem branco sobre `#F2F2F2` e primária preta sobre `#0E1726`. Essa verificação usa a luminância nominal das cores em fundos uniformes. A legibilidade de bordas, detalhes de 24–64 px, camadas uma contra a outra e transformação em decalque são critérios complementares. [Captura](evidencias/capturas/01_simbolos_contraste.png)
- **Números.** Em varredura independente das dez pinturas, quatro paletas e três zonas do manifesto, **74/120** combinações tiveram parte da zona abaixo de 3:1 e **16/120** tiveram 100% da zona abaixo desse limiar. A lateral esquerda de Diagonal falhou por completo nas quatro paletas. Mesmo escolhendo a melhor cor única entre preto e branco, **38/120** zonas mantêm algum fundo abaixo de 3:1, o que sustenta testar placa ou contorno. A métrica mede o fundo da zona retangular antes do decalque. O protótipo desenha os números no topo na prancha do atlas e mede também as zonas laterais. Nas fixtures, dois casos Tricolor tiveram 100% de falha na área ponderada do próprio glifo. [Dados por zona](evidencias/contraste-numeros.csv) · [Atlas](evidencias/capturas/07_prod004_atlas.png) · [Fixtures](evidencias/capturas/02_pinturas_2d.png)
- **Acabamentos.** Na esfera cinza uniforme, com a mesma câmera e luz, pico p99,5 e média de luminância foram **0,588 / 0,448** (fosco), **0,764 / 0,464** (brilhante) e **1,000 / 0,281** (metálico). O reflexo mais forte no brilhante e o difuso mais escuro com pico saturado no metálico ficam visíveis nas provas de forma. O teste distingue os presets nessa iluminação, com valores experimentais de roughness 0,90 / 0,12 / 0,30 e metallic 0 / 0 / 0,85. Acabamento, orientação dos decalques e aparência em jogo dependem do carro real, das luzes e do aparelho. [Captura](evidencias/capturas/03_acabamentos_3d.png) · [Log](evidencias/gpu-dummy.log)

## Memória e desempenho

Três processos separados, cada um com 30 quadros de aquecimento e 300 medidos por cenário no viewport lógico de 1280×720. V-Sync foi solicitado desligado e o driver GLX informou que não suporta configurar esse modo. A tabela usa a mediana das três execuções. Coluna de p95 mostra a mediana dos p95 individuais. [CSVs e logs](evidencias/bench/)

| Cenário | Média (faixa), ms | p95, ms | Primeiro quadro, ms | Monitor de textura, MiB |
| --- | ---: | ---: | ---: | ---: |
| Vazio | 2,28 (2,15–2,42) | 2,91 | 7,10 | 48,83 |
| 2D · shader estático | 8,24 (6,63–8,76) | 29,67 | 11,80 | 48,83 |
| 2D · uniforms por quadro | 7,07 (6,79–13,15) | 27,69 | 19,50 | 48,83 |
| 2D · pré-assado | 7,67 (7,37–14,18) | 30,91 | 14,90 | 54,16 |
| 3D · shader estático | 35,66 (34,47–47,73) | 44,52 | 210,80 | 49,66 |
| 3D · uniforms por quadro | 32,95 (32,37–33,01) | 41,33 | 31,60 | 49,66 |
| 3D · albedo pré-assado com StandardMaterial3D | 34,82 (33,50–37,92) | 42,80 | 135,90 | 70,99 |

- **Método e comparabilidade.** O cenário 2D instancia 32 ícones, e o monitor registra 26 objetos e chamadas. A grade excede a largura do viewport lógico. Em 3D, o shader aplica decalques e a variante `StandardMaterial3D` usa albedo sem decalques. Além disso, a primeira configuração de shader é fria, e o caso com uniforms reutiliza os materiais. As variações de quadro e de primeiro uso não isolam um ganho de velocidade. O primeiro quadro do shader 3D ficou em 207,5–245,5 ms.
- **Desktop, memória do motor e do SO.** O pré-assado somou **5,33 MiB** no cenário 2D e **21,33 MiB** no 3D sobre os respectivos shaders. Uma máscara 1024² convertida para RGBA8 registrou **5,33 MiB** a mais por textura, com ou sem mipmaps, no contador do Compatibility. O pico RSS do processo Godot inteiro foi **345,2–379,5 MiB**, medido por `wait4`. RSS, contadores do motor e alocação do driver medem grandezas diferentes e não devem ser somados.
- **Desktop, custo de pré-assar.** Ícone 128×256 com decalques 12,4–12,5 ms, símbolo 256² 10,1–10,3 ms, corpo 512×256 32,4–33,3 ms. Pré-assar e montar 32 ícones, 403–418 ms. Esse volume na thread de quadro pode causar congelamento perceptível.
- **Estimativa para Android, sem medição física.** Em RGBA8 1024² com mipmaps completos, dez máscaras compartilhadas ocupam em teoria **53,3 MiB** e 32 albedos dedicados **170,7 MiB**, antes de malhas, outros mapas, buffers, UI, corridas e cópias transitórias. O pico de upload, CPU e GPU com memória compartilhada, pressão de memória do sistema, compilação fria e throttling são riscos nos aparelhos de 4 GB. O projeto tem metas F1000-029F de Android 10+, 600 MB de RAM em uso normal, estabilidade em 30 FPS (33,3 ms por quadro), até 5 s de inicialização e até 250 MB de APK. Nenhuma dessas metas foi medida fisicamente neste trabalho. [Decisões F1000-029F](../../REGISTRO-DE-DECISOES.md)

## Isolamento de produção

Os presets `Android Debug (Gradle, API 29)` e `Android Debug (template, teste rapido)` excluem `tests/*`, `docs/*`, `tools/*` e `.github/*`. As duas árvores de arte sob `artwork/` têm `.gdignore`. Os subdiretórios com cópias PNG e evidências do laboratório têm seu próprio `.gdignore`. O t11 da suíte dirigida confirmou a ausência de referências nos diretórios de produção examinados.

Usei `--export-pack` em duas árvores temporárias por preset. Uma árvore contém a `main`. A outra reúne o snapshot do #68 com os dois diretórios de arte do #63 e #67, copiados só para o teste. Cada PCK tem **325.572 bytes e 162 caminhos** por inventário, com a mesma lista de caminhos e a cena de produção `ui/composition`. Os hashes globais diferem, com divergências em recursos gerados de cena e cache de UID. Não apareceu caminho de `tests/`, `artwork/` ou de ativo do laboratório, inclusive na busca por strings nesses PCKs. Ao retirar `tests/*` da exclusão em uma cópia temporária, o controle detectou 16 entradas com caminhos do laboratório e o PCK subiu para 889.584 bytes. Esse resultado confirma a seleção de recursos dos presets examinados. Um APK de produção efetivamente assinado precisaria de conferência própria sob autorização independente. [Inventários e controle](evidencias/pck.txt)

## Achados e proposta para P01–P07

Gravidade **alta** bloqueia o aceite para produção. **Média** pede resolução antes de adotar a técnica definitiva. **Baixa** pede ajuste de contrato ou documentação e tem efeito visual limitado no experimento atual.

| ID | Gravidade | Evidência e solução proposta |
| --- | --- | --- |
| **P01** | Baixa | Nos 30 símbolos oficiais, R+G = 256 em 14 texels a 256², 5 a 512² e 1 a 2048². A 256² ocorreram no dragão (10), átomo (2), velocímetro (1) e escudo quadriculado (1). As propostas R1 somam 255 em todos os texels cobertos. Manter o leitor tolerante e normalizar pela soma, para compatibilidade com os arquivos atuais. Nas próximas derivações, atribuir a diferença de arredondamento ao maior peso com desempate determinístico e testar soma exata. |
| **P02** | Alta | Quatro símbolos desaparecem na matriz nominal; 20 combinações perdem ao menos uma camada. Preservar a cor escolhida e aplicar placa de contraste ou contorno calculado da silhueta quando preciso. Testar estas opções nos fundos efetivos, em 24–64 px e sobre pinturas. Incluir contraste entre camadas e padrões de deficiência de visão de cor. |
| **P03** | Alta | Houve 16 zonas totalmente abaixo de 3:1 e 38 zonas com trechos insuficientes mesmo escolhendo a melhor cor única entre preto e branco. Usar par placa/glifo com contraste garantido, ou contorno de espessura validada no tamanho final. Avaliar pixels do glifo, ambas as laterais, ângulos de câmera e a passagem por highlights. Validar junto da numeração aprovada quando disponível. |
| **P04** | Alta para 3D | Os decalques foram vistos em esfera, cápsula e atlas, com alongamento e rotação das primitivas. Aprovar UV e regiões para símbolos, números e patrocinadores nas três categorias. Testar orientação e escala nas duas laterais, alto, costuras e bleed em mipmaps. Considerar UV2 só se o layout final exigir independência do UV das pinturas. |
| **P05** | Alta | A execução local usa llvmpipe. Em uma futura prova autorizada em Android 10+ físico com 4 GB, rodar paridade de pixel em GLES, varredura de paletas e UV e capturas 16:9 e 20:9. Registrar modelo/GPU/SO, frame times p50/p95/p99 e quadros >33,3 ms, abertura fria e quente, Android PSS e memória gráfica disponível, retomada e pressão de memória. Testar uso continuado com uma cena representativa, 32 carros visíveis quando aplicável, e luz/câmera comparáveis. Confrontar com as metas F1000-029F. |
| **P06** | Média | Compartilhar e carregar máscaras sob demanda, limitar residência e uploads simultâneos e medir o conjunto real do jogo. Testar RG8 em conjunto com máscara de cobertura/material se o formato precisar representar transparência ou carbono. Reconstruir B com clamp só após quantização coerente: os 2.146 texels de soma 256 em 1024² e a convenção RGB zero para carbono exigem teste de ida e volta. Medir importação, mipmaps e alocação da GPU móvel antes de assumir redução. RGBA8 → RG8 reduz o tamanho bruto de uma máscara 1024² com mipmaps de 5,33 para 2,67 MiB se o driver mantiver o formato. |
| **P07** | Média | Pré-assar e montar 32 ícones levou 403–418 ms no desktop. Preferir shader compartilhado no uso interativo. Se miniaturas precisarem de cache, testar render-to-texture com fila limitada, resolução de miniatura, reaproveitamento e invalidação por máscara/paleta. Comparar GPU e CPU com conteúdo visual equivalente. Evitar readback síncrono no quadro interativo e medir o impacto em aparelhos reais. |
| **AUD-VIS-001-A01** | Média | O CSV dentro do ZIP oficial PROD-003 ainda usa `assets/team_symbols/android/` em 60 entradas que no Git apontam para `png_256/`. Os binários e seus hashes estão íntegros. O layout legado pode introduzir omissão por `.gitignore` ao restaurar ou integrar. Atualizar o arquivo de recuperação no fluxo autorizado, versionar o ZIP e repetir restauração em diretório vazio para atestar o layout. |
| **AUD-VIS-001-A02** | Média | Benchmark 2D vê 26 dos 32 objetos; em 3D o pré-assado omite decalques. O teste de decalques compara filtros desiguais e só exige paridade de alfa. Padronizar cena e viewport, validar contagens, comparar a mesma filtragem (com amostragem bilinear no oráculo), repetir frio/quente e inverter ordem para estimar custo antes de escolher implementação. |
| **AUD-VIS-001-A03** | Baixa | Os picos de RGB em alfa muito baixo se concentram nas bordas. O maior erro ponderado é ≤1,98/255, e a suíte t02 restringe a comparação de RGB a alfa ≥128/255. Documentar o limiar e testar cores compostas e minificação sobre fundos claros e escuros antes de validar exportações para runtime. |

A análise das alternativas de marca em R1 permanece sujeita à decisão do criador. A auditoria verificou máscaras e proveniência desse material. A semelhança indicada nos símbolos 16 e 18 permanece pendente para fins de distribuição.

## Reproduzir

1. Materializar os três SHAs em diretórios separados. Baixar os ZIPs completos nas três pastas Drive acima e conferir os SHA-256 em [ativos.log](evidencias/ativos.log). Chamar o verificador abaixo com o diretório de arte de cada PR e o diretório do experimento do #68. Dependências do verificador nesta reprodução, Pillow 13.0.0 e NumPy 2.3.5.

   ```sh
   python docs/auditorias/AUD-VIS-001/verificar_ativos.py \
     PR63/artwork/prod_003_team_symbols PR67/artwork/prod_004_liveries \
     PR68/tests/experiments/vis_customization \
     zip-prod003.zip zip-r1.zip zip-prod004.zip contraste-numeros.csv
   ```

2. Na cópia do #68, importar com Godot 4.7.2-stable e rodar os comandos abaixo. Os comandos com janela requerem display X local ou virtual, como o display virtual Xorg desta auditoria. Usar `-- --capture=<dir>` para capturas e `-- --bench=<dir>` para as três rodadas. Manter diretórios distintos por rodada.

   ```sh
   GODOT=godot bash tools/run_tests.sh
   godot --headless --path . --script res://tests/experiments/vis_customization/run_lab.gd
   godot --audio-driver Dummy --path . --rendering-driver opengl3 --resolution 1600x900 \
     res://tests/experiments/vis_customization/proto.tscn -- --gpu-check
   ```

3. Para os PCKs, importar as duas árvores temporárias e executar `godot --headless --path <arvore> --export-pack "<preset>" <pck-absoluto>`. Usar um projeto vazio com `config_version=5` e copiar [listar_pck.gd.txt](listar_pck.gd.txt) como `check.gd` para esse projeto. Executar `godot --headless --path <projeto-vazio> --script res://check.gd -- <pck-absoluto>`. Comparar a lista de caminhos e repetir o controle em cópia descartável, retirando unicamente `tests/*` da lista de exclusão. O runner oficial também executa seu controle negativo próprio para catálogos.
