# modules/

Módulos de jogo (empresa, pessoas, engenharia, garagem, mercado, competição, análises) sobre o núcleo.

| Módulo | Conteúdo |
| --- | --- |
| `commercial/` (DEV-015) | dono da reputação, das ofertas e contratos de patrocínio e da transmissão |
| `economy/` (DEV-014) | dono do caixa e do razão; cobranças, receitas, obrigações e teto de gastos |
| `facilities/` (DEV-018) | dono das instalações: obras, venda, cancelamento, manutenção e vagas por nível |
| `people/` (DEV-019 e DEV-021 a DEV-024) | dono das pessoas, livres e contratadas, dos funcionários, pilotos, jovens e sua evolução, contratos, folha, rescisões e vagas ocupadas |
| `market/` (DEV-020, DEV-022 e DEV-023) | geração de profissionais, pilotos e jovens, mercado, propostas e respostas |
| `academy/` (DEV-023) | financiamento e prioritários dos jovens, pedido mensal de treino, filtro e lista de observação |
| `rivals/` (DEV-025A) | dono do dinheiro, das obrigações, dos patrocínios e das instalações das 41 equipes rivais, com as mesmas regras puras do jogador |
| `calendar/` (DEV-013) | hora e fase atuais; avanço de vencimento em vencimento |

Os identificadores e as fronteiras de cada módulo administrativo estão na [DEV-011 §3](../docs/entregas/DEV-011.md); os contratos, em [CONTRATOS-TECNICOS.md §12](../docs/CONTRATOS-TECNICOS.md).

## Regras (verificadas)

- Um módulo importa só `core.result`, `core.domain`, `core.contracts` e os próprios arquivos. Nunca `core/application`, `simulation/`, `persistence/`, `ui/` nem outro módulo.
- Valem as proibições das camadas puras (cena, IO, tempo real, rede, renderização, aleatoriedade global, threads) e as de plataforma.
- O módulo escreve só a própria seção. Mudança no estado-base é um pedido em `baseOps`, aceito só do responsável pelo campo; efeito em outro módulo passa por evento.
- Leitura de outro módulo só por `ask`, com o módulo declarado em `dependsOn`.
- `validateSection` é pura e só lê: o resultado depende só da seção e do estado-base recebidos. `view.approved` pode poupar conferência, nunca mudar o resultado (PERF-025). O núcleo não a chama de novo enquanto os dois não mudarem (PERF-011).
- Os lançamentos de `career.finance.ledger` chegam somente leitura (PERF-014). A lista é cópia; para alterar um lançamento em cálculo próprio, `duplicate()` antes.
- Na consulta, `view.section` é a própria seção, somente leitura (PERF-019): escrever nela é erro. Para ordenar ou montar uma lista, `duplicate()` antes. Em comando e assinante, os campos do primeiro nível são do módulo e o conteúdo deles é somente leitura: trocar (`section["items"] += [x]`), nunca escrever dentro (PERF-025, [§12.2](../docs/CONTRATOS-TECNICOS.md)).
- Sorteio só por `ctx.random`, salvo os fluxos próprios do `market` e do `rivals` (abaixo); data e hora só por `ctx.time` (a data também por `ctx.career`).

## Agendamento (DEV-013)

- Vencimentos são expostos em `<id>:next_due` e tratados em `calendar.due`; o módulo entra em `DEPENDS_ON` do `calendar`. Contrato completo em [CONTRATOS-TECNICOS.md §13.2](../docs/CONTRATOS-TECNICOS.md).
- Um item só pode ser agendado em posição posterior à atual. Conferir com `SimInstant.check_schedule` antes de guardar, em comando, assinante ou cascata.
- Guardar na seção pouco e em ordem de posição. O núcleo confere e copia só o que não é o mesmo objeto de antes (PERF-025), mas percorre a lista devolvida, e `validateSection` roda também quando o estado-base muda. Lista grande e contador que muda sempre ficam melhor em campos separados do primeiro nível. Preferir derivar o vencimento de uma regra a guardar uma lista de itens futuros, e não acumular os já processados.

## Dinheiro (DEV-014)

- Módulo que cobra, recebe ou assume compromisso publica um pedido ao `economy` e acrescenta o evento em `EconomyModule.REQUESTS`, com teste. Contrato em [CONTRATOS-TECNICOS.md §14](../docs/CONTRATOS-TECNICOS.md).
- Dentro de `calendar.due`, pedido opcional leva `ifAffordable: true`.

## Instalações (DEV-018)

- Só o `facilities` as altera. Módulo que ocupa vagas lê `facilities:capacity`, assina `facilities.capacity_reduced` e recusa a venda com `capacity_occupied`, com teste.

## Pessoas e mercado (DEV-019+020 e DEV-021+022)

- Só o `people` guarda pessoas. Quem cria ou contrata alguém publica um evento que ele assina.
- O `market` sorteia num fluxo próprio, guardado na seção dele e criado pela fábrica de `production_modules.gd`. Assim, ver o mercado nunca muda as ofertas comerciais. Outro módulo que precise disso usa `market_stream.gd` com outro propósito.
- Valor, potencial e desvios de piloto nunca saem em consulta nem em evento que chegue à interface: só a estimativa de `driver_estimate.gd`. Evento que os leve entra em `CareerSession.INTERNAL_EVENTS`, com teste.

## Academia (DEV-023+024)

- A `academy` não guarda atributos: pede o treino, e o `people` o aplica com `evolution.gd`. Outra atividade que dê ganho a piloto usa o mesmo motor e a mesma trava anual.
- Valor interno, `progress`, `gainsThisSeason` e a média que define a faixa do jovem nunca saem em consulta nem em evento que chegue à interface.
- **Exceção escrita (DEV-028B, D-02):** o campo `gain` de `people:drivers`, `market:list {kind: "driver"}` e, desde a DEV-028C, `people:youths` e `academy:list` traz a **variação da estimativa** na temporada, por `DriverEstimate.gains`. O campo interno `gainsThisSeason` continua sem sair.

## Rivais (DEV-025A)

- O `rivals` não tem regra econômica própria: chama `team_economy.gd`, `team_commercial.gd` e `team_facilities.gd`. As pessoas delas são do `people`, com `teamId` no contrato; quem filtra por equipe usa `PeopleSection.contracts_of`.
- Sorteia num fluxo próprio, com outro propósito que o do `market`: o mundo das rivais não muda o mercado nem as ofertas do jogador.
- Consulta que só outro módulo pode fazer entra em `CareerSession.INTERNAL_QUERIES`, com teste. De fora, responde como tipo desconhecido.
- Caixa, razão, salários, faixa, potencial e contratos de uma rival nunca saem em consulta nem em evento que chegue à interface.
- Equipe sem vencimento continua o mesmo objeto, para não ser conferida de novo (PERF-025).

## Reputação (DEV-015)

- Só o `commercial` a altera. Módulo cujo evento deva mudá-la publica o evento e acrescenta a ligação em `CommercialModule.REPUTATION_SOURCES`, com teste.

## Para acrescentar um módulo

1. Criar `modules/<id>/` com uma função que devolve o descritor.
2. Acrescentar uma linha em `ui/composition/production_modules.gd`, depois dos módulos de que ele depende e antes do `calendar`. Se o módulo usa o catálogo, ler ali o recorte e passá-lo ao descritor.
3. Textos do módulo, inclusive os dos motivos de recusa: fragmento em `localization/modules/<id>/`, com uma linha por idioma em `ui/composition/localization_setup.gd`. Classificar cada motivo em `tests/fixtures/ui/reason_table.gd` ([PREFERENCIAS-E-LOCALIZACAO](../docs/PREFERENCIAS-E-LOCALIZACAO.md) §4).
4. Definir `initialSection` se saves anteriores ao módulo devem continuar abrindo. Sem ela, um save sem a seção é incompatível.
