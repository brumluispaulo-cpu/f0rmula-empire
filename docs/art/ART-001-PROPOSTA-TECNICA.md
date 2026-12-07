# ART-001 — Proposta técnica de organização dos recursos gráficos (Godot 4.7)

Revisão 1.0 | 07/12/2026 | Origem: preparação do ART-001, após o criador aprovar o conceito visual do nome **Formula Empire Manager**.
**Status:** PROPOSTA, para auditoria do ChatGPT e decisão do criador. Não é normativa até ser aprovada.
**Base:** `main` @ `688f55b`.

Este documento é só técnico:
- não cria artes;
- não altera a identidade existente, o código de produção, o preset nem o `project.godot`;
- não renomeia o repositório.

A produção artística fica com o ChatGPT. Aqui se define **como** os arquivos entregues serão recebidos, organizados, importados e versionados no projeto Godot.

Em divergência, prevalecem o [`REGISTRO-DE-DECISOES.md`](../REGISTRO-DE-DECISOES.md), o [`GDD-CONSOLIDADO.md`](../GDD-CONSOLIDADO.md), a [`ARQUITETURA-TECNICA.md`](../ARQUITETURA-TECNICA.md) e o [`SISTEMA-VISUAL.md`](../SISTEMA-VISUAL.md).

## 1. Decisões pendentes que esta proposta não resolve

| ID | Ponto | Situação | Proposta |
| --- | --- | --- | --- |
| ART-001-D01 | **Nome do jogo** | O registro vigente diz "030.01: manter Fórmula 1000 como nome do projeto, sujeito a verificação antes de publicação". A aprovação do conceito "Formula Empire Manager" ainda **não** consta do registro de decisões | Registrar a decisão do criador no `REGISTRO-DE-DECISOES.md` numa entrega documental própria, com a verificação de nome e marca prevista em 030.01 |
| ART-001-D02 | Identificadores técnicos | Seguem inalterados:<br>• `config/name="Fórmula 1000"` no `project.godot`;<br>• pacote Android provisório `dev.formula1000.bootstrap`;<br>• nome do repositório;<br>• textos de tela | Trocá-los só numa entrega de integração autorizada. O identificador do pacote Android é definitivo depois de publicado, por isso só deve mudar uma vez, antes da primeira publicação |
| ART-001-D03 | Fonte da marca e da interface | O `SISTEMA-VISUAL.md` §2 fixa uma fonte única: a padrão embutida do Godot | Adotar uma fonte própria (§8) exige decisão e revisão do sistema visual |
| ART-001-D04 | Armazenamento de binários | Não há Git LFS no repositório | §11.3 |
| ART-001-D05 | Ícones e tela de abertura no preset | O `export_presets.cfg` está protegido (TEC-001) | Configurar ícones e splash exige uma entrega de integração autorizada (§13) |
| ART-001-D06 | Orçamentos de tamanho e memória | Os valores do §9 são propostas | Validar em aparelho no DEV-010 (P05) |

**Nomes de arquivo neutros.** A organização proposta usa nomes que não carregam a marca (`brand_logo_…`, e não `formula_empire_logo_…`). Assim, a resolução do D01 não obriga a mover ou renomear arquivos.

## 2. Situação atual (levantada em `688f55b`)

- **Arquivos:**
  - `assets/` existe e está vazio, com só um `README.md` ("ativos próprios ou licenciados… com origem/licença registradas").
  - Não há PNG, SVG, fonte ou textura de jogo no repositório. As únicas imagens são capturas de evidência em `docs/entregas/evidencias/`, excluídas da exportação.
- **Interface e projeto:**
  - Ícones desenhados por código (`ui/components/ui_icon.gd`).
  - Tema gerado por código (`ui/theme/theme_factory.gd`, `ui_tokens.gd`), com a paleta 027.03 e a fonte padrão embutida.
  - Cena inicial `res://ui/boot/boot.tscn`.
  - Sem `application/config/icon`: proposta TEC-001-PROP-02. A exportação Android registra `No project icon specified` e usa o ícone padrão.
- **Renderização:**
  - `gl_compatibility` em todas as plataformas.
  - Base 1280×720, `stretch/mode="canvas_items"` e `aspect="expand"`, em paisagem (027.09).
  - Compressão de VRAM `import_etc2_astc=true`.
- **Exportação:** os presets excluem `docs/*`, `tests/*`, `tools/*` e `.github/*`. O APK atual tem cerca de 84 MB, com meta de no máximo 250 MB, e quase todo esse tamanho é do motor.
- **`.gitignore`:**
  - ignora `.godot/`, `.import/` (diretório), `build/`, `*.zip` e `android/`;
  - **não** ignora os arquivos `*.import` ao lado de cada recurso, que precisam ser versionados (§11.1).
- **Decisões aplicáveis:**
  - 027.01/02: interface estilizada, tema escuro;
  - 027.10–12: low-poly, câmera fixa;
  - 027.13–15: personalização de logotipo e pintura por biblioteca de símbolos, sem importar imagens;
  - 027.16: retratos estilizados;
  - 027.17/18: mapa 2D e carros identificados por cor e número;
  - 027.20: animações mínimas;
  - 028.21: pt-BR e en;
  - 030.06: desenhos próprios, sem reproduzir marcas.

## 3. Estrutura de pastas proposta

```
assets/
├── README.md                    regras resumidas e link para este documento
├── MANIFEST.csv                 inventário e proveniência de cada recurso (§11.2)
├── LICENSES/                    licenças de terceiros (fontes etc.), uma por recurso
├── brand/                       marca do jogo
│   ├── logo/                    logotipos: SVG mestre + PNG derivados
│   ├── android/                 ícones do launcher (§6)
│   └── splash/                  imagem da tela de abertura (§7)
├── ui/
│   ├── backgrounds/             fundos de menus e telas (§7.3)
│   ├── icons/                   ícones vetoriais de interface (se substituírem os desenhados)
│   └── illustrations/           ilustrações de menus, estados vazios, tutorial
├── fonts/                       fontes licenciadas (§8)
├── symbols/                     biblioteca de símbolos para logotipos de equipes (027.15)
├── portraits/                   retratos estilizados de pilotos e funcionários (027.16)
├── track/                       mapas 2D, carros e marcadores do mapa de corrida (027.17/18)
├── models/                      modelos low-poly (GLB/glTF) dos componentes e carros (027.10/11)
└── textures/                    texturas dos modelos 3D e materiais compartilhados
```

**Regras:**
- **Só arquivos finais** consumidos pelo jogo ficam em `assets/`. Os fontes de edição pesados (`.psd`, `.kra`, `.afdesign`, `.blend`, `.fig`) ficam fora do repositório (§11.3).
- O `.svg` mestre é a exceção: é texto, pequeno e versionável. Fica ao lado dos PNG derivados.
- Cenas e scripts continuam em `ui/`, `modules/` etc. `assets/` guarda só dados gráficos, fontes e modelos, como determina a arquitetura.
- Material de apresentação que não entra no APK (pranchas, provas de conceito, capturas) fica em `docs/art/` (excluído da exportação pelo filtro `docs/*`), com o mínimo necessário e sem arquivos grandes.
- Pastas de categoria só são criadas quando o primeiro arquivo chegar (sem pastas vazias com `.gitkeep`).

## 4. Convenções de nomes

**Formato:** `<grupo>_<objeto>[_<variante>][_<estado>][_<tamanho>].<ext>`

- Só ASCII minúsculo, dígitos e `_`. Sem espaços, acentos, hífens nem maiúsculas.
- O Godot em Android é sensível a maiúsculas e minúsculas, e um nome com acento pode quebrar em sistemas de arquivos e ferramentas diferentes.
- `<tamanho>`: largura em pixels (`_512`), ou `LxA` quando a proporção importa (`_1920x1080`). É omitido no SVG.
- Variantes de cor: `color`, `mono_light` (para fundo escuro), `mono_dark` (para fundo claro), `white` (para tingir).
- **A versão não entra no nome.** Quem controla a versão é o Git e o `MANIFEST.csv` (§11). `logo_v2_final_final.png` é proibido.
- Idioma: nomes em inglês técnico, como no código (`background`, `icon`). Textos visíveis nunca ficam dentro da imagem (§7.3).

| Recurso | Exemplo |
| --- | --- |
| Logotipo horizontal, colorido, mestre | `assets/brand/logo/brand_logo_horizontal_color.svg` |
| Mesmo logotipo rasterizado | `assets/brand/logo/brand_logo_horizontal_color_1024.png` |
| Símbolo (só o emblema) monocromático claro | `assets/brand/logo/brand_symbol_mono_light.svg` |
| Ícone Android principal | `assets/brand/android/android_icon_main_192.png` |
| Ícone adaptativo, frente / fundo / monocromático | `android_icon_adaptive_fg_432.png`, `android_icon_adaptive_bg_432.png`, `android_icon_monochrome_432.png` |
| Imagem da tela de abertura | `assets/brand/splash/splash_logo_1024.png` |
| Fundo do menu Empresa | `assets/ui/backgrounds/bg_menu_empresa_1920x1080.png` |
| Ícone de interface | `assets/ui/icons/icon_finance.svg` |
| Símbolo para logotipo de equipe | `assets/symbols/symbol_shield_01.svg` |
| Retrato | `assets/portraits/portrait_driver_base_03.png` |
| Carro no mapa (para tingir) | `assets/track/track_car_white_64.png` |
| Fonte | `assets/fonts/<familia>-<peso>.woff2` (nome original da família, para casar com a licença) |

Os nomes de menu em `bg_menu_*` seguem os oito menus de 027.04 em português sem acento (`inicio`, `empresa`, `pessoas`, `engenharia`, `garagem`, `mercado`, `competicao`, `analises`). A UI atual ainda não tem identificadores de navegação para esses menus (verificado em `688f55b`). A entrega que criar a navegação deve usar os mesmos identificadores.

## 5. Logotipos (PNG e SVG) e fundos transparentes

**Conjunto mínimo pedido à produção artística:**

| Peça | Formato mestre | Derivados PNG | Uso |
| --- | --- | --- | --- |
| Logotipo horizontal colorido | SVG | 512, 1024, 2048 de largura | Menu inicial, splash, material de loja |
| Logotipo empilhado ou vertical colorido | SVG | 512, 1024 | Telas estreitas, splash alternativo |
| Símbolo isolado (emblema) | SVG | 192, 432, 512, 1024 quadrados | Ícones Android, favicon, marca d'água |
| Versões monocromáticas clara e escura | SVG | conforme uso | Fundos escuros (027.02) e documentos |

**Requisitos do SVG** (ThorVG, o rasterizador do Godot, tem suporte limitado; documentação oficial 4.7, *Importing images*):
- Textos convertidos em curvas. Texto em SVG não aparece no Godot.
- Sem filtros, máscaras complexas, padrões, imagens embutidas, `foreignObject` nem fontes externas.
- Gradientes lineares e radiais simples são aceitáveis, desde que testados no Godot.
- `viewBox` definido, sem `width`/`height` absolutos conflitantes, e origem em 0,0.
- Cores em sRGB hexadecimal. As cores da marca devem constar do manifesto.
- Arquivo "limpo", sem metadados de editor. Recomendado otimizar com SVGO, conferindo depois a aparência.

**Requisitos do PNG:**
- RGBA de 8 bits, perfil sRGB e sem perfil ICC exótico.
- **Fundo transparente real**, com canal alfa e sem "falso xadrez" desenhado. A transparência é **não pré-multiplicada** (padrão do PNG).
- Bordas antialiasadas sem halo: os pixels totalmente transparentes ao redor do desenho devem ter a cor da borda (ou o Godot corrige com **Fix Alpha Border**, ativo por padrão no import 2D).
- Margem de segurança de pelo menos 4 % da largura em cada lado. O logotipo não encosta na borda do arquivo.
- Sem compressão com perdas antes da entrega: nada de PNG "quantizado" com bandas visíveis.

**Importação no Godot:**
- Logotipos usados na interface: **SVG importado como `DPITexture`**, disponível no 4.7 só para SVG. Ele é re-rasterizado conforme a escala real da tela (oversampling), o que mantém o traço nítido em 720p, 1080p e 1440p sem vários PNG. O custo de rasterização e a fidelidade no renderizador Compatibility precisam ser validados num protótipo da entrega de integração. Se o resultado for insatisfatório, usar `Texture2D` com o PNG de 1024 ou 2048.
- PNG de interface: compressão **Lossless**, sem mipmaps e com filtro linear. É o padrão 2D do Godot.

## 6. Ícones Android

Conforme a documentação oficial 4.7 (*Exporting for Android → Providing launcher icons*). O Godot gera as densidades menores a partir das de maior resolução.

| Campo do preset (Godot 4.7) | Arquivo proposto | Tamanho | Regras |
| --- | --- | --- | --- |
| `launcher_icons/main_192x192` | `android_icon_main_192.png` | 192×192 | Ícone clássico (Android < 8). Fundo pode ser opaco; cantos conforme a arte |
| `launcher_icons/adaptive_foreground_432x432` | `android_icon_adaptive_fg_432.png` | 432×432 | Transparente; o desenho essencial fica **no círculo central de 264 px** de diâmetro (zona segura de 66 dp), porque o launcher recorta e anima |
| `launcher_icons/adaptive_background_432x432` | `android_icon_adaptive_bg_432.png` | 432×432 | Opaco, sem elementos essenciais (pode ser cor sólida da paleta, ex.: fundo `#111827`) |
| `launcher_icons/adaptive_monochrome_432x432` | `android_icon_monochrome_432.png` | 432×432 | Opcional (ícones temáticos, Android 13+). Silhueta branca sobre transparente, mesma zona segura |
| `application/config/icon` (projeto) | `brand_symbol_color_512.png` ou o SVG do símbolo | 512 | Ícone do projeto e da janela; fallback do Android quando faltar o principal |

Notas:
- **Sem o ícone principal**, o Godot cai no ícone do projeto e, faltando este, no ícone padrão do Godot.
- **Sem o fundo adaptativo**, usa o fundo padrão do Godot. Fornecer os três ícones evita qualquer marca do Godot no aparelho.
- **Validação:** verificar com máscaras circular, quadrada arredondada e "squircle" (pré-visualização do Android Studio ou equivalente) e com tema claro e escuro do launcher.
- **Preenchimento dos campos:** os campos são do `export_presets.cfg`, protegido. Preenchê-los é tarefa da entrega de integração (D05), nos **dois** presets (Gradle e template), com o mesmo arquivo.

## 7. Tela de abertura, tela de carregamento e imagens de menus

### 7.1 Tela de abertura (boot splash do motor)

Mostrada pelo motor antes da primeira cena. Configuração em `project.godot`, a ser feita pela entrega de integração:

| Configuração (Godot 4.7) | Proposta |
| --- | --- |
| `application/boot_splash/bg_color` | `#111827` (fundo da paleta 027.03), igual ao fundo da primeira cena, para não piscar |
| `application/boot_splash/image` | `res://assets/brand/splash/splash_logo_1024.png`: logotipo sobre transparência, sem fundo |
| `application/boot_splash/stretch_mode` | Manter o logotipo centralizado no tamanho próprio, sem esticar. Confirmar o valor exato na referência da classe 4.7 ao integrar |
| `application/boot_splash/show_image` | `true` |
| `application/boot_splash/use_filter` | `true` (logotipo com antialiasing) |
| `application/boot_splash/minimum_display_time` | 0 ou o mínimo necessário: o splash não deve atrasar o jogo (027.20) |

- **Tamanho da imagem:** a imagem do splash é PNG, porque não usa `DPITexture`. Um logotipo de 1024 px de largura cobre até cerca de 2560×1440 com o logo ocupando cerca de 40 % da largura.
- **Comportamento no Android:** a tela inicial nativa do sistema, que aparece antes do motor, pode usar o ícone do aplicativo. A sequência real (ícone do sistema e depois o splash do Godot) precisa ser observada em aparelho na integração e registrada.

### 7.2 Tela de carregamento (do jogo)

É uma **cena** do jogo (por exemplo `ui/loading/loading_screen.tscn`), não um recurso do motor. Mostra o logotipo e um indicador de progresso enquanto carrega o save ou o catálogo.

**Recursos gráficos:**
- reaproveita o logotipo (`DPITexture`);
- fundo da paleta ou um fundo dedicado `bg_loading_1920x1080`;
- indicador de progresso já existente (`ui_progress`).

**Sem texto dentro da imagem**, por causa da localização em pt-BR e en (028.21). A implementação é de uma entrega DEV autorizada e não faz parte do ART-001.

### 7.3 Imagens de menus e fundos

- **Proporção e tamanho:**
  - autoria em **1920×1080** (1,5× a base de 1280×720);
  - com `aspect="expand"`, telas mais largas que 16:9 (20:9, comuns em celulares) mostram mais área horizontal;
  - os fundos devem ter **área de sangria** e conteúdo importante no centro 16:9, com laterais que possam ser cortadas ou estendidas;
  - alternativa para fundos muito usados: 2400×1080 (20:9) com o centro 16:9 marcado.
- **Sem texto, números ou marcas reais** na imagem: o texto vem da UI, localizado.
- **Contraste:** o fundo fica atrás de painéis `#1f2937` e do texto `#e2e8f0`. Fundos devem ser escuros e de baixo contraste interno, para não comprometer o contraste já verificado no `SISTEMA-VISUAL.md` §3. Proposta: luminância média abaixo da do painel e véu escuro aplicado pelo tema se necessário.
- **Importação:** fundos grandes e opacos com **VRAM Compressed** (ETC2/ASTC no Android, já habilitado no projeto) reduzem a memória de vídeo cerca de 4×. Gradientes suaves podem mostrar blocos; nesse caso, usar Lossless para esse arquivo e registrar o motivo no manifesto.
- **Dimensões:** múltiplas de 4, exigência dos blocos 4×4 de ETC2/ASTC.

## 8. Fontes

Hoje há uma fonte única, a padrão embutida do Godot (`SISTEMA-VISUAL.md` §2). Qualquer fonte nova depende do **D03**.

Se aprovada:
- **Licença:** livre para embutir em aplicativo comercial, preferencialmente SIL OFL 1.1. O arquivo da licença vai em `assets/LICENSES/`.
- **Cobertura:** todos os glifos de pt-BR e en (acentos, cedilha, `º`, `ª`, `€`, `%`) e algarismos tabulares, para tabelas e valores (028.22).
- **Formato:** **WOFF2** (aceito pelo Godot, menor que TTF/OTF). Um peso regular e um negrito no máximo, para limitar o tamanho. Subconjuntos de glifos só depois de garantir a cobertura dos dois idiomas.
- **Renderização:** padrão do Godot (rasterização dinâmica com antialiasing em tons de cinza). **MSDF** é opção só para títulos muito grandes ou com escala animada (027.20 limita animações). Subpixel LCD não é recomendado em celular (rotação e telas OLED).
- **Fallback:** manter a fonte padrão do Godot como fallback do tema.
- **Logotipo:** a marca **não** depende de fonte instalada. O texto do logotipo vai em curvas no SVG (§5).

## 9. Resoluções, memória e orçamento para dispositivos móveis

**Escala:** a base é 1280×720 com `canvas_items` e `expand`. Proposta de autoria:

| Tipo | Autoria | Observação |
| --- | --- | --- |
| Elementos de UI rasterizados | 2× do tamanho em 1280×720 | Cobre telas 1440p. Elementos vetoriais preferem SVG/`DPITexture` |
| Fundos | 1920×1080 (ou 2400×1080) | §7.3 |
| Ícones de interface | SVG; ou PNG em 2× (ex.: 48 px para um ícone exibido a 24) | Os ícones atuais são desenhados por código e continuam válidos |
| Retratos | 256×256 (exibição até 128) | Reutilizáveis (027.16) |
| Carros e marcadores do mapa | 64×64 brancos, tingidos pela cor da equipe com `modulate` | Atende 027.18 sem uma imagem por equipe |
| Texturas low-poly | 256 a 512, atlas compartilhado por categoria | Mipmaps ativos (Detect 3D), VRAM Compressed |

**Orçamento proposto (D06, a validar no DEV-010):**

| Item | Limite proposto |
| --- | --- |
| Soma dos recursos gráficos no APK | ≤ 40 MB (o APK total fica bem abaixo de 250 MB) |
| Textura individual de UI | ≤ 2048 px no maior lado |
| Fundos | ≤ 1 MB em disco cada; até 8 (um por menu) |
| Memória de texturas em uso numa tela | ≤ 64 MB no perfil "básico" do 029F.20 |

Referência da documentação 4.7 (*Importing images*): uma textura RGBA de 2048×2048 sem compressão ocupa cerca de 16 MB de VRAM; com VRAM Compressed, cerca de 4 MB.

**Otimizações:**
- **Atlas:** sprites pequenos do mapa e ícones rasterizados num atlas (importação "Atlas" ou `AtlasTexture`) para reduzir trocas de textura.
- **Mipmaps desligados em UI 2D.** Ligados só em texturas 3D.
- **Filtro:** linear para arte suave. Nearest só para pixel art, que não está prevista.
- **Carregamento:** fundos carregados por tela, não todos no início. Os oito fundos juntos não devem ficar residentes.

## 10. Texturas e sprites

- **Texturas 3D** dos modelos low-poly (027.10): preferir **cores de vértice ou um atlas de paleta pequeno** (ex.: 256×256 com faixas de cor) a texturas fotográficas. Combina com o estilo low-poly e reduz memória.
  - A pintura personalizável (027.13/14) deve vir de **máscaras de pintura** (canais que marcam as regiões de cor primária e secundária) combinadas com cores escolhidas em tempo de execução. Não haverá uma textura por equipe.
  - Formato GLB/glTF com texturas embutidas ou ao lado em `assets/textures/`.
- **Sprites 2D:** PNG com transparência, conforme §5. Animação por quadros só se aprovada (027.20 pede animações mínimas). Folhas de quadros com grade regular e dimensões múltiplas de 4.
- **Símbolos de equipe (027.15):** SVG simples, monocromáticos, com uma ou duas regiões de cor bem definidas, para o jogador recolorir. Ficam em `assets/symbols/`.
  - Sem importar imagens do jogador.
  - Sem reproduzir marcas reais (030.06).

## 11. Controle de versões dos recursos gráficos

### 11.1 No Git

- **Versionar:**
  - os arquivos finais;
  - os `.import` ao lado de cada recurso, que guardam as opções de importação e o UID do recurso;
  - os SVG mestres;
  - o `MANIFEST.csv`;
  - as licenças.
- **Não versionar:**
  - `.godot/` (cache de importação, já ignorado);
  - fontes de edição pesados;
  - exportações temporárias.
- **Mover ou renomear** pelo editor do Godot ou levando o `.import` junto, para preservar o UID e as referências das cenas.
- **Cada atualização de arte é um PR**, numa branch `art/NNN-<assunto>`, com:
  - o diff do `MANIFEST.csv`;
  - uma prancha de pré-visualização em `docs/art/previews/` (PNG reduzido, ≤ 300 KB), quando ajudar a auditoria;
  - a confirmação de que a exportação continua conforme (`verify_android_apk.sh`, tamanho do APK).
- **Substituição de uma peça:** o arquivo novo ocupa o mesmo caminho, e a versão anterior fica no histórico do Git. O manifesto registra a nova versão e o SHA-256 anterior (`substitui`).

### 11.2 Manifesto (`assets/MANIFEST.csv`)

Uma linha por arquivo final:

| Coluna | Conteúdo |
| --- | --- |
| `path` | Caminho relativo a `res://` |
| `id` | Identificador estável, ex.: `ART-BRAND-LOGO-H-COLOR` |
| `versao` | Inteiro crescente por `id` |
| `status` | `rascunho`, `aprovado` ou `obsoleto` |
| `origem` | Quem produziu (ex.: "ChatGPT", "criador") e a ferramenta |
| `licenca` | "própria" ou a licença de terceiros, com arquivo em `assets/LICENSES/` |
| `sha256` | Do arquivo final |
| `fonte_externa_sha256` | Do arquivo de edição guardado fora do repositório, se houver |
| `substitui` | SHA-256 da versão anterior |
| `aprovacao` | Referência da aprovação (PR, parecer) |
| `observacao` | Ex.: motivo de compressão Lossless num fundo |

O manifesto cumpre o que o `assets/README.md` já exige ("origem/licença registradas") e dá rastreabilidade a material gerado com IA. Registrar a origem não substitui a verificação de originalidade e de propriedade intelectual (030.06, 030.01).

### 11.3 Arquivos grandes (D04)

- **Hoje:** os arquivos finais previstos são pequenos (PNG, WebP, SVG, WOFF2 e GLB low-poly). O Git comum basta se o orçamento do §9 for respeitado.
- **Fontes de edição pesados:** ficam num armazenamento do criador fora do repositório. O manifesto registra nome e SHA-256.
- **Git LFS:** se no futuro houver muitos binários acima de cerca de 5 MB, a adoção do LFS é uma decisão própria. Ela afeta o CI, os clones e as cotas.

## 12. Validação automática (proposta futura, não implementada)

Uma ferramenta em `tools/art/` (fora do APK) poderia:
- conferir nomes (regex do §4);
- conferir dimensões esperadas por pasta (ícones 192 e 432, múltiplos de 4);
- conferir a presença de canal alfa onde exigido;
- conferir a correspondência entre arquivos e `MANIFEST.csv`, inclusive o SHA-256;
- verificar se um SVG contém `<text>`;
- conferir o orçamento de tamanho.

Ficaria fora do CI até autorização, como na proposta TEC-001-PROP-04. Não faz parte desta entrega.

## 13. Sequência proposta

1. **ART-001 (este documento):** auditoria do ChatGPT e decisões D01 a D06 do criador.
2. **Produção artística (ChatGPT):** entrega dos arquivos conforme §4 a §8, com prancha de pré-visualização e dados para o manifesto. Sem alterações no projeto.
3. **Integração** (entrega técnica autorizada, com branch e PR próprios):
   - inclusão dos arquivos em `assets/` e do `MANIFEST.csv`;
   - preenchimento de `config/icon` e `boot_splash` no `project.godot` e dos ícones nos dois presets;
   - atualização do `SISTEMA-VISUAL.md` (fonte, se D03);
   - geração do APK, verificação e captura dos ícones e do splash em aparelho;
   - resolve a TEC-001-PROP-02 (ícone do projeto);
   - a troca de nome visível e de identificadores segue D01/D02, de preferência numa entrega separada.
4. **Telas que usam as artes** (menus, carregamento): nas entregas DEV correspondentes.

## 14. Revisão complementar e fontes consultadas

- **Mudança exclusivamente documental.** A revisão de código (`code-review`) não se aplica, porque não há código, cena, teste nem configuração executável. Foi feita revisão documental contra o registro de decisões (027, 028, 030), o `SISTEMA-VISUAL.md`, a arquitetura e o estado real do projeto em `688f55b`.
- **Referência do motor:** documentação oficial do Godot 4.7 (prevalece pela instrução 8 do `CLAUDE.md`). `docs.godotengine.org` não foi usado; o conteúdo veio de `raw.githubusercontent.com/godotengine/godot-docs/4.7/`:
  - `tutorials/export/exporting_for_android.rst`: ícones e zona segura de 264 px;
  - `tutorials/assets_pipeline/importing_images.rst`: SVG/ThorVG, `DPITexture`, modos de compressão e memória;
  - `tutorials/ui/gui_using_fonts.rst`: formatos, MSDF e antialiasing;
  - `classes/class_projectsettings.rst`: `application/boot_splash/*` e `application/config/icon`;
  - `classes/class_editorexportplatformandroid.rst`: `launcher_icons/*`.
- **Não verificado em aparelho:** comportamento do `DPITexture` no renderizador Compatibility em Android, aparência do splash nativo do Android antes do motor, orçamentos de memória. Ficam para a integração e o DEV-010.
