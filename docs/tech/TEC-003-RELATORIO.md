# TEC-003 — Relatório: ferramenta de validação dos recursos gráficos

Revisão 1.0 | 08/12/2026 | Especificação: [`TEC-003.md`](TEC-003.md) (branch `docs/tec-003-spec`, `6dc3e64`) | Branch `tech/003-art-validator`, criada a partir da especificação | Status: **para auditoria do ChatGPT**. Sem merge, sem APK, sem TEC-004.

Referência técnica não normativa: ART-001 (PR nº 20, `576e907`). A ferramenta segue as regras da proposta sem aprová-las. Marca, fonte, IDs, orçamento, LFS, ícones e presets (D01–D06) continuam pendentes. Por isso o perfil se chama `art001-preliminar`, e o relatório declara `perfil_normativo: false`.

## 1. O que foi feito

Foi criada a ferramenta `tools/art/validate_art.py`.
- É local e offline, usa só a biblioteca padrão do Python 3 e **somente lê** os arquivos.
- O uso e as regras estão em `tools/art/README.md`, e há uma linha nova em `tools/README.md`.
- Os testes dirigidos ficam em `tools/art/tests/test_validate_art.py`, com lotes sintéticos em diretórios temporários.

Não foram alterados: artes, `assets/`, interfaces, DEV-007, diagnóstico, LABs, cenas, `project.godot`, presets, CI e build Android. Não há dependência nova nem acesso à rede.

| Requisito | Atendimento |
| --- | --- |
| R1 CLI | `--raiz` (padrão: raiz do repositório), `--perfil art001-preliminar`, `--json` e `--orcamento-*`, todos opcionais e sem valor padrão.<br>Saída 0 sem erro, 1 com achados impeditivos e 2 com erro operacional ou de configuração.<br>Severidades erro, aviso e info, mais "não verificado" e "pendências manuais".<br>Ordenação determinística. O JSON não leva caminho absoluto nem data |
| R2 Manifesto | Valida:<br>• o cabeçalho exato do §11.2;<br>• `path` e `id` únicos;<br>• `versao` positiva e `status` conhecido;<br>• `sha256` real comparado com o arquivo;<br>• `origem` e `licenca` preenchidas;<br>• `aprovacao` quando o status é aprovado;<br>• os hashes opcionais.<br>Relata:<br>• arquivo ausente;<br>• arte não inventariada;<br>• linha que aponta para um arquivo auxiliar.<br>README, manifesto, `LICENSES/` e `.import` não contam como arte. Sem artes, informa "nenhuma arte final" com saída 0. A licença **não** é verificada juridicamente |
| R3 Caminhos e nomes | Uma convenção só: `assets/...` relativo. `res://` é recusado, sem normalização.<br>Recusados antes de abrir ou calcular hash:<br>• caminho absoluto;<br>• `..`, `.` e segmento vazio;<br>• `\`, `:` e não ASCII.<br>Os caminhos do manifesto nunca são abertos.<br>Links não são seguidos (`O_NOFOLLOW` e checagem de cada componente), e arquivos especiais não são abertos.<br>Nomes: ASCII minúsculo, dígitos e `_`. Exceções documentadas para fontes e licenças.<br>Duplicidade só por maiúsculas é detectada. Extensões de edição são proibidas |
| R4 PNG | Confere:<br>• assinatura, IHDR, profundidade e tipo de cor;<br>• ordem dos chunks e CRC de todos eles;<br>• PLTE e IDAT;<br>• dados depois do IEND;<br>• limites de leitura.<br>Dimensões:<br>• tamanho declarado no nome;<br>• ícones 192 e 432;<br>• fundos 1920×1080 e 2400×1080 (aviso) e múltiplos de 4 (erro).<br>Alfa no formato por categoria, distinguindo canal de `tRNS`. **O IDAT não é descomprimido**: transparência real, opacidade, margem, zona segura e halo ficam como não verificados |
| R5 SVG | Leitura limitada, só UTF-8. DTD e entidades são recusados antes da interpretação.<br>São erro:<br>• script e atributos `on*`;<br>• `foreignObject`;<br>• texto vivo;<br>• imagem e `data:`;<br>• `href` e `url()` externos;<br>• `@import`;<br>• instruções de processamento;<br>• `viewBox` inválido.<br>Filtros, máscaras e padrões geram aviso. A renderização no Godot fica como não verificada.<br>WebP, GLB/glTF e fontes: só nome, hash e manifesto. Inspeção estrutural marcada como não realizada |
| R6 Inventário | Bytes por arquivo e no total.<br>Estimativa `L×A×4` identificada como bruta, não VRAM.<br>Orçamento só com configuração explícita.<br>Seis pendências manuais fixas: margem e zona segura, contraste, 16:9 e 20:9, alfa real, importação no Godot, licenciamento |
| R7 Segurança | Limites:<br>• manifesto: 1 MiB, 10 000 linhas e 4096 caracteres por campo;<br>• SVG: 2 MiB e 50 000 nós;<br>• PNG: 64 MiB por arquivo, 1 MiB por chunk de metadados e 16384 px por lado;<br>• varredura: 20 000 arquivos e 16 níveis de pasta.<br>Arquivo ilegível gera erro claro (saída 2). Nenhum conteúdo é executado, e nada é gravado no lote. Manual, fora do CI |

## 2. Comandos e resultados

```sh
python3 -B -m unittest discover -s tools/art/tests -v      # 22 testes: OK (1 ignorado: ver §4)
python3 -B tools/art/validate_art.py                       # assets/ atual: saída 0, "nenhuma arte final"
python3 -B tools/art/validate_art.py --json
```

| Aceite | Testes |
| --- | --- |
| T01 | Lote sintético válido com 11 artes (saída 0). Ausência de `assets/` e de artes. JSON e texto idênticos em duas execuções, ordenados e sem caminho absoluto. Código de saída 1 |
| T02 | Nomes: maiúsculas, acento, versão, pasta, fonte, extensões de edição e não suportadas.<br>Dimensões: ícones, nome e fundos.<br>Alfa: ausente, `tRNS` e ícone principal opaco.<br>PNG: assinatura, truncado, CRC, IHDR, chunk crítico, limite, dados extras e sem IDAT.<br>SVG: texto, DTD/XXE, script, `foreignObject`, imagem `data:`, `href` externo, `viewBox` (zero, NaN, inf, incompleto, negativo), mal formado, `xml-stylesheet`, filtros, UTF-16, `@import`/`url()`, `onload`, e referências internas válidas.<br>**Nenhum acesso externo**: `socket.connect` interceptado, zero tentativas.<br>Nomes hostis (ESC, BEL, byte inválido) não chegam ao terminal nem ao JSON |
| T03 | Manifesto:<br>• hash divergente;<br>• `id` e `path` duplicados, inclusive só por maiúsculas;<br>• versão, status, origem, licença e aprovação;<br>• hashes opcionais;<br>• linha auxiliar e arquivo ausente;<br>• arte não inventariada;<br>• cabeçalho, colunas, tamanho, UTF-8 e campo longo;<br>• licença de terceiros sem arquivo.<br>Caminhos inseguros (12 formas) recusados **sem abertura** (espião em `abrir_regular`). Links de arquivo e de pasta não seguidos, FIFO não aberto. Orçamento ausente, excedido e folgado. Limites de leitura |
| T04 | Somente leitura: hash e `mtime` de todo o lote antes e depois das três execuções.<br>Erros operacionais: raiz inexistente, perfil e argumento inválidos, leitura negada simulada, permissão real.<br>Formatos não inspecionados e as seis pendências manuais.<br>Execução sobre o `assets/` atual sem alterá-lo |

**Mutações dirigidas:** 21, todas detectadas. Três sobreviveram à primeira passada e foram detectadas depois que os testes foram reforçados:
- M02, `res://`;
- M04, link num componente intermediário;
- M14, duplicidade só por maiúsculas.

Em cada uma, outra regra mascarava a mutada.

**Regressão oficial:** CI normal do PR no SHA final. Os testes desta ferramenta não entram no CI, que não foi alterado (R7).

**Evidências** em `docs/tech/evidencias/TEC-003/`:
- `testes.log`;
- `mutacoes.txt`;
- `saida-assets-atual.txt` e `.json` (`assets/` atual inalterado, conferido por `git ls-files -s` e `git status`);
- `saida-lote-sintetico.txt`: exemplo de relatório com achados.

## 3. Revisão complementar (REF-001)

`code-review` e `security-audit` foram lidos como texto em `/root/ccgs-1.3.0-ref`, sem instalação e sem hooks. `godot-gdscript-specialist` e `engine-reference/godot` não se aplicam: não há GDScript nem API do motor, e a ferramenta é Python fora do Godot.

| ID | Achado | Tratamento |
| --- | --- | --- |
| R01 (`security-audit`, validação de entrada e exposição) | Nomes de arquivo com caracteres de controle (ESC) ou bytes inválidos eram impressos crus, o que permitia injetar sequências no terminal (reproduzido: `^[[31m`). Esses nomes também podiam derrubar a saída JSON num terminal UTF-8 estrito | **Corrigido.** Nomes fora de ASCII imprimível são recusados na varredura, exibidos com escape e não são lidos. Teste `test_nomes_hostis_nao_chegam_ao_terminal` e mutação M21 |
| R02 (`code-review`, métodos longos) | `inspecionar_png`, `inspecionar_svg` e `validar_manifesto` passam de 40 linhas | Registrado e **não aplicado**: dividir não muda o comportamento e ampliaria o diff. Fica para decisão do criador |
| R03 (`code-review`, testabilidade) | Os pontos de injeção dos testes (`abrir_regular`, `LIMITES`) são públicos no módulo | Mantido de propósito: os testes trocam a função e os limites e os restauram em `finally` |

## 4. Limitações

- **PNG:** o IDAT não é descomprimido. Não há prova de transparência efetiva, opacidade, margem, zona segura, halo nem integridade do fluxo zlib. Esses itens ficam listados como não verificados.
- **SVG:** a ferramenta não renderiza e não garante compatibilidade com ThorVG nem com o Godot.
- **Outros formatos:** WebP, GLB/glTF, fontes e `.bin` não têm inspeção estrutural.
- **Teste de permissão real:** no contêiner o usuário é root e lê arquivos com permissão 0. Esse trecho é ignorado ali e coberto pelo teste de leitura negada simulada. Os demais casos do mesmo teste rodam.
- **Ambiente:** testado com Python 3.13 em Linux. Em sistemas sem `O_NOFOLLOW` (Windows), a proteção depende só da checagem por componente.
- **Regras:** as regras refletem a proposta ART-001, que ainda não é normativa. A aprovação final da ferramenta e a adoção normativa são decisões separadas.

## 5. Arquivos alterados

- `tools/art/validate_art.py` (novo).
- `tools/art/README.md` (novo).
- `tools/art/tests/test_validate_art.py` (novo).
- `tools/README.md`: uma linha.
- `docs/tech/TEC-003-RELATORIO.md` (novo).
- `docs/tech/evidencias/TEC-003/` (novo).
- `docs/REFERENCIAS-EXTERNAS.md`: Registro de uso.

O commit da especificação (`6dc3e64`) vem da branch de origem.
