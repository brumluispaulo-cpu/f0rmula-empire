# DEV-028B — Relatório: Pilotos

Status: **em andamento, parcial** | Alvo: v0.2.0 | Data: 30/12/2026
Branch: `dev/028b-pilotos` | Base: `main` @ `4397127` | Executor: FEM-CCD (Claude Code)
Autorização: criador, 30/12/2026 18:02 | Especificação: [`DEV-028B.md`](DEV-028B.md) rev. 1.2

## 1. Situação

Está pronta a parte que não depende da DEV-028A: consultas e componentes. **As telas não foram feitas**: elas alteram arquivos que a DEV-028A cria (`ui/screens/people/`, `ui/screens/market/`, `topMonthlyCents`), e ela está no PR nº 205, fora da `main` (PEND-028B-01).

| Parte | Situação |
| --- | --- |
| `people:roster`, `people:driver_bands` e `gain` (§4.8) | Feito |
| `ui_attributes.gd` e `ui_comparison.gd`, na vitrine (§§4.3 e 4.6) | Feito |
| `topMonthlyCents` do reserva em 150% do pedido de reserva (D-03) | Depende da DEV-028A |
| Pessoas / Pilotos, detalhe, contratação, proposta, comparação e rescisão (§§4.2 a 4.6) | Depende da DEV-028A |
| Pilotos das rivais (§4.7) | Fora: a DEV-025A não está na `main` (PEND-028B-03) |

## 2. O que mudou

- `DriverEstimate.gains`: quanto a **estimativa** do valor subiu na temporada. `DriverEstimate.of` não mudou, e os jovens não recebem o campo.
- `people:drivers` e `market:list {kind: "driver"}` trazem `gain` em cada atributo. Exceção escrita em `modules/README.md`; contratos em `CONTRATOS-TECNICOS.md` §18.4.
- `ui_attributes.gd` mede os textos: dois blocos de oito em 772 com texto normal, nos dois idiomas; um bloco quando não cabe.
- `ui_comparison.gd`: três colunas, títulos repetidos nas posições pedidas, sem coluna de diferença. O leitor de tela diz de quem é cada dado.
- O teste T11 da DEV-023 comparava as colunas do jovem com as do piloto. Agora compara com a lista escrita, porque só o piloto ganhou o campo.

## 3. Testes

Novos: `test_dev028b_t02_gain.gd`, `test_dev028b_t01_queries.gd` (T01 a T03) e `test_dev028b_t06_components.gd`. A suíte completa é a do CI (OPS-CI-03); link e SHA no PR.

**Mutações desta parte: 8 de 8 detectadas.** Da especificação: M1 (valor interno na linha), M2 (ganho bruto), M3 (`gain` em `of`), M7 (dono trocado, na descrição do leitor de tela) e M27 (nomes só no topo). M6 foi testada na comparação, com cor diferente para o valor 100. Extras: vagas sem contar contratos e ordem das faixas errada. As demais são das telas.

Capturas da vitrine em [`evidencias/DEV-028B/`](evidencias/DEV-028B/). Texto e valores de demonstração.

## 4. Revisão complementar

Pacote CCGS 1.3.0 indisponível nesta sessão (limitação registrada): nenhum arquivo dele foi lido. Revisão própria nos eixos `code-review`, `ux-review` e `godot-gdscript-specialist`. Achado e corrigido: a vitrine usava nomes de atributo mais longos que os do catálogo e escondia os dois blocos; vitrine e teste usam agora os nomes reais.
