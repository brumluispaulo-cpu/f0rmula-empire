# ART-010 — Padronização dos ativos gráficos [PROPOSTA]
08/12/2026. Especificação para avaliação do criador; não autoriza implementação nem altera o GDD.

## Direção
Preservar artes aprovadas ART-001 a ART-009, direção híbrida, Android paisagem prioritário. Artes conceituais não são ativos finais nem evidência de malhas prontas. Imagens binárias ainda precisam ser recuperadas e incorporadas com proveniência verificável.

| Ativo | Formato proposto | Resolução de referência |
|---|---|---|
| Logotipo | SVG/PNG transparente | 2048x2048 para matriz raster |
| Ícone Android | PNG e camadas adaptativas conforme exportação | 512x512 referência de publicação |
| Símbolos de equipe | SVG/PNG | 256x256 raster |
| Carros | GLB/glTF, low-poly | texturas 1024x1024 |
| Pinturas | Máscaras de cor sem perdas | 1024x1024 |
| Capacetes | GLB, máscaras e texturas | 512x512 |
| Uniformes | Texturas e máscaras | validar no protótipo |
| Retratos | WebP | 512x512 |
| Instalações | WebP | 1280x720 |
| Circuitos | SVG e geometria estruturada | escalável |
| Troféus | WebP/PNG transparente | 512x512 |
| Ícones de UI | SVG | escalável |

## Organização proposta
Inventário lógico: branding, categories, teams, cars, liveries, helmets, uniforms, portraits, facilities, circuits, trophies, ui. Mapear ao layout real do repositório antes de criar diretórios. IDs estáveis, nomes ASCII em snake_case, versões e manifesto de origem, licença, resolução, tamanho, status e referência aprovada. Separar matrizes de produção e ativos de runtime; não empacotar painéis conceituais no APK. Máscaras de cores sem perdas, importação apropriada no Godot, texturas compartilhadas; definir orçamento de polígonos e materiais após protótipo em aparelho real.

## Validação
Preservar metas vigentes do GDD; testar memória, tamanho APK, carregamento, legibilidade, 30 FPS e Android real. Mapas com geometria original, 49 IDs, 10 circuitos de 3 setores e 39 de 5 conforme docs/setores-configuraveis. Não utilizar texto e dados inconsistentes dos painéis como cadastro. Almoxarifado máximo nível 5. Verificar licenças, marcas e bandeiras antes de distribuição. Validar consistência visual e recoloração, acessibilidade, transparência, desempenho e referências. Nenhuma implementação, APK, merge ou alteração de regras nesta entrega.
