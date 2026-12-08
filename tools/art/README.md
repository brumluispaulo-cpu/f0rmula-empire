# tools/art/ — validação dos recursos gráficos (TEC-003)

A ferramenta é manual, local e offline. Ela **só lê** os arquivos e nunca grava, move, corrige ou apaga nada. Não faz parte do APK (o filtro `tools/*` dos presets a exclui) nem do CI. Usa só a biblioteca padrão do Python 3 (testado no 3.13), sem dependências e sem rede.

```sh
python3 -B tools/art/validate_art.py                     # raiz padrão: este repositório
python3 -B tools/art/validate_art.py --raiz /outro/lote --json
python3 -B tools/art/validate_art.py --orcamento-total-bytes 41943040 --orcamento-maior-lado 2048
python3 -B -m unittest discover -s tools/art/tests -v    # testes T01–T04
```

**Opções:**
- `--raiz DIR`: raiz do projeto ou lote. A pasta validada é `DIR/assets/`.
- `--perfil art001-preliminar`: o único perfil disponível. Reflete a proposta ART-001 (PR nº 20, `576e907`), que **ainda não é normativa**: D01 a D06 continuam pendentes.
- `--json`: relatório JSON estável, com chaves ordenadas. Não inclui o caminho absoluto, a data nem a hora.
- `--orcamento-*`: limites opcionais.
  - Os quatro são `total-bytes`, `arquivo-bytes`, `maior-lado` e `rgba-total-bytes`, todos inteiros positivos.
  - Sem eles, nenhum limite de tamanho é imposto. A ferramenta não traz valores de orçamento.

**Saída:**

| Código | Situação |
| --- | --- |
| `0` | Sem erro |
| `1` | Há achados impeditivos |
| `2` | Erro operacional ou de configuração: raiz inválida, argumento inválido, arquivo ou pasta ilegível, limite de arquivos atingido |

- Cada achado tem severidade `erro`, `aviso` ou `info`.
- O relatório separa o que **não foi verificado** automaticamente e lista as **verificações manuais pendentes**.
- A ordenação é determinística: severidade, caminho, código, mensagem.

## Regras do perfil `art001-preliminar`

- **Convenção de caminho única.** O caminho é relativo à raiz, começa por `assets/` e usa `/` como separador.
  - `res://` **não** é aceito (não há normalização).
  - Também são recusados, **antes** de qualquer abertura ou hash: caminho absoluto, `..`, `.`, segmento vazio, `\`, `:`, espaço e caracteres não ASCII.
  - Os caminhos do manifesto nunca são abertos: só são comparados com a varredura.
- **Varredura.**
  - Links simbólicos (de arquivo ou de pasta) são erro e nunca são seguidos.
  - Arquivos especiais (FIFO, dispositivo) são erro e não são abertos.
  - A abertura usa `O_NOFOLLOW` e confere cada componente do caminho.
- **O que não é arte final:**
  - `README.md`;
  - `assets/MANIFEST.csv`;
  - `assets/LICENSES/**`;
  - `*.import`.
- **Nomes.**
  - A convenção é ASCII minúsculo, dígitos e `_`, nas pastas e nos arquivos.
  - Exceções documentadas:
    - fontes em `assets/fonts/` seguem `<Familia>-<Peso>.<woff2|ttf|otf>`;
    - arquivos em `assets/LICENSES/` aceitam `[A-Za-z0-9._-]`.
  - Versão no nome (`_v2`, `final`, `old`…) gera aviso.
  - Duplicidade que difere só por maiúsculas é erro.
- **Extensões.**
  - Inspecionadas: `png` e `svg`.
  - Só nome, hash e manifesto: `webp`, `glb`, `gltf`, `bin`, `woff2`, `ttf` e `otf`. Nesses formatos a inspeção estrutural fica marcada como não realizada.
  - De edição, proibidas em `assets/`: `psd`, `kra`, `afdesign`, `blend`, `fig`, `xcf`, `ai` e outras.
- **PNG.**
  - A leitura confere:
    - a assinatura;
    - a ordem e a estrutura dos chunks;
    - o CRC de cada chunk;
    - o IHDR (dimensão, profundidade e tipo de cor válidos);
    - PLTE e IDAT;
    - dados depois do IEND (aviso).
  - Limites de leitura:
    - 64 MiB por arquivo; acima disso, só o hash;
    - 1 MiB por chunk de metadados;
    - 16384 px por lado;
    - 10 000 chunks.
  - **Os dados de imagem (IDAT) não são descomprimidos.** Por isso a ferramenta não afirma transparência real, opacidade, margem, zona segura nem halo. Esses itens aparecem como não verificados.
  - Dimensões:
    - o tamanho no nome (`_192`, `_1920x1080`) precisa bater com o arquivo. Só conta como tamanho um número sem zero à esquerda e ≥ 16, para `_01` não ser lido como largura;
    - ícones em `assets/brand/android/`: `android_icon_main` 192×192; `android_icon_adaptive_fg`, `android_icon_adaptive_bg` e `android_icon_monochrome` 432×432;
    - fundos em `assets/ui/backgrounds/`: fora de 1920×1080 ou 2400×1080 gera aviso; dimensões que não são múltiplas de 4 são erro.
  - Alfa no formato:
    - é exigido em logotipos (`brand/logo/`), splash (`brand/splash/`), adaptativo `fg`, monocromático, sprites (`track/` ou `sprite_*`);
    - a ausência é erro;
    - transparência só por `tRNS`, ou um PNG fora de RGBA de 8 bits, gera aviso.
- **SVG.**
  - Limite de 2 MiB e de 50 000 nós. Só UTF-8.
  - Erro, e o arquivo **não é interpretado**:
    - DTD ou entidades.
  - Erro:
    - instruções de processamento;
    - `<script>` e atributos `on*`;
    - `<foreignObject>`;
    - texto vivo (`<text>`, `<tspan>`, `<textPath>`);
    - `<image>` e conteúdo `data:`;
    - `href` ou `url()` que não sejam internos (`#…`);
    - `@import`;
    - `viewBox` ausente, não finito ou com largura ou altura não positivas.
  - Aviso:
    - filtros, máscaras, padrões, animações e fontes;
    - metadados de editor;
    - origem do `viewBox` diferente de 0,0;
    - `width`/`height` com proporção diferente do `viewBox`.
  - Nenhum recurso externo é resolvido. A renderização no Godot fica como não verificada.
- **Manifesto `assets/MANIFEST.csv` (ART-001 §11.2).**
  - Tamanho:
    - limite de 1 MiB;
    - no máximo 10 000 linhas;
    - no máximo 4096 caracteres por campo.
  - Formato:
    - UTF-8;
    - cabeçalho exato `path,id,versao,status,origem,licenca,sha256,fonte_externa_sha256,substitui,aprovacao,observacao`.
  - Conteúdo das colunas:
    - `path` e `id` únicos (o `path`, sem diferenciar maiúsculas);
    - `versao` inteiro positivo;
    - `status` em `rascunho`, `aprovado` ou `obsoleto`;
    - `origem` e `licenca` não vazias;
    - `sha256` com 64 dígitos hexadecimais minúsculos, igual ao do arquivo;
    - `fonte_externa_sha256` e `substitui` no mesmo formato, quando presentes;
    - `aprovacao` obrigatória quando o status é `aprovado`.
  - Erros de cobertura:
    - arquivo do manifesto ausente;
    - arte sem linha no manifesto;
    - linha que aponta para um arquivo auxiliar.
  - Licença de terceiros sem nenhum arquivo em `assets/LICENSES/` gera aviso. A ferramenta **não** verifica juridicamente licença, originalidade nem propriedade intelectual.
  - Sem artes e sem manifesto, informa "nenhuma arte final" e não falha.
- **Inventário.**
  - Bytes por arquivo e no total.
  - Estimativa `largura × altura × 4` por PNG e no total, identificada como estimativa bruta. Não é a VRAM real.
