# DEV-025A — Mundo das 41 equipes rivais: geração e estado

**Revisão 1.1 · 26/12/2026 · Claude Code (FEM-CCD) · Motorsport Empire · Fórmula Empire (en: Formula Empire)** — aplica o parecer do Code 4 no PR nº 189 (B1 a B4 e C1 a C12) e as decisões E-01 a E-09 do criador (26/12/2026).

**Especificado, não implementado.** Segue as decisões D01 a D21 do LEV-025, aprovadas pelo criador em 25/12/2026. Ordem aprovada: CONT-003 → DEV-026A → **DEV-025A** → DEV-025B → DEV-026B. A implementação depende da DEV-026A integrada, da conferência desta revisão e de nova autorização.

**Em uma frase:** ao criar a equipe, nascem as 41 rivais com dinheiro, instalações, patrocínios, funcionários e pilotos; elas recebem e pagam pelas mesmas regras do jogador, mas ainda não decidem nada.

## 0. Fontes

| Fonte | Uso |
| --- | --- |
| [`LEV-025.md`](../analises/LEV-025.md) §§3 a 10 | D01 a D21, quadro por perfil, contas de dinheiro e de tamanho, testes exigidos |
| [`CONT-003.md`](CONT-003.md) | `catalog:rival_teams` (41) e `catalog:management_profiles` (6), aprovados em 25/12/2026 22:34; invariantes |
| [`PERF-025-RELATORIO.md`](PERF-025-RELATORIO.md) | Folha agregada, conferência só do que mudou, PEND-PERF025-05 e PEND-PERF025-08 |
| [`DEV-026A.md`](DEV-026A.md) | Formato 2, índice, snapshot v6, `validateRestored`, correções da §4.9 |
| [`DEV-021C.md`](DEV-021C.md) §4.7 | Rescisão com conta vencida: o que a rival herda (§4.7) |
| [`DEV-027A.md`](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/185) (PR nº 185) | Fragmentos de texto e consulta de nomes, conforme a ordem de integração (§4.11) |
| IA-001 (Q01) | Mesmas regras para jogador e rivais; perfis. O comportamento é da DEV-025B |
| [`DEV-011.md`](DEV-011.md) §4 | Módulo `rivals`, texto a ajustar (D02) |
| [`DEV-014.md`](DEV-014.md), [`DEV-015.md`](DEV-015.md), [`DEV-016-017.md`](DEV-016-017.md), [`DEV-018.md`](DEV-018.md), [`DEV-021-022.md`](DEV-021-022.md) | Regras puras reutilizadas: economia, comercial, crédito, instalações, contratos e pilotos |
| [`DEV-023-024.md`](DEV-023-024.md) | Seções `people` e `market` v3, a coordenar (§4.3) |
| V020-PLAN (PR nº 60), D-03 e F-01 | Faixas das pessoas iniciais (D13), marcadas [E] |
| Código da `main` em `deb60c9`; reconferido em `23fff47` | Contratos atuais; ensaio da §4.10 |

## 1. Objetivo

Dar à carreira o mundo completo de 42 equipes: 15 rivais na Empire Bronze, 14 na Empire Silver e 12 na Empire Gold, todas administradas pelas mesmas regras do jogador (D01). Ao fim da entrega, o mundo nasce, atravessa a temporada, é salvo e reabre idêntico, dentro dos tetos e com cada centavo explicado.

## 2. Escopo

**Inclui**
- incorporação da CONT-003 ao catálogo e parâmetros da geração (§4.1);
- módulo `rivals` e sua seção no save, com caixa, razão resumido, instalações, patrocínios e obrigações das 41 (§4.2);
- pessoas das rivais na seção `people`, com a equipe gravada no contrato (§4.3);
- geração do mundo, reproduzível pela semente, na carreira nova e na já salva (§4.4 e §4.5);
- recebimentos e pagamentos no vencimento, com folha agregada e razão resumido (§4.6);
- troca segura da folha no dia 1 (PEND-PERF025-08), como regra pura testada (§4.7);
- tetos por seção (D04, PEND-PERF025-05), conferências ao abrir e consultas públicas (§4.8 e §4.9);
- medição de tempo e tamanho (§4.10).

**Exclui**
- toda decisão das rivais: revisão mensal, contratação, proposta, venda, obra, crédito, renovação, reestruturação, fator de imperfeição e academia (DEV-025B: D05, D11, D16 a D19, D21);
- reposição mensal do mercado livre (D17, DEV-025B);
- ofertas mensais de patrocínio para as rivais (§4.6; DEV-025B);
- telas: a consulta existe aqui, e a tela vem nas DEV-028 e DEV-029 (T-17);
- corrida, viagem, peças, projetos, marketing, resultado, promoção e virada de temporada (Q02);
- bônus de US$ 5 milhões (D12; PEND-LEV025-01).

## 3. Arquivos

| Arquivo | Mudança |
| --- | --- |
| `data/catalogs/v2/rival_teams.json`, `management_profiles.json` (novos) | Conteúdo da CONT-003, sem alteração de valor |
| `data/catalogs/v2/rival_world_rules.json` (novo) | Parâmetros da geração (§4.1) |
| `manifest.json`, `catalog_schema.gd`, `catalog_content_rules.gd`, ferramentas que fixam a versão | Três catálogos novos, invariantes, versão nova do conjunto |
| `core/domain/rivals/rival_slice.gd` (novo) | Recorte imutável dos catálogos |
| `core/domain/rivals/rival_generation.gd` (novo) | Geração pura das 41 equipes e das pessoas |
| `core/domain/rivals/rivals_section.gd` (novo) | Forma e coerência da seção |
| `core/domain/rivals/rival_team.gd` (novo) | Liga uma rival às regras puras `team_economy`, `team_commercial` e `team_facilities`, e aplica o efeito |
| `core/domain/rivals/rival_ledger.gd` (novo) | Razão resumido (D07) |
| `core/domain/rivals/rival_payroll.gd` (novo) | Folha agregada da equipe e troca segura (§4.7) |
| `modules/rivals/rivals_module.gd`, `rivals_queries.gd` (novos) | Descritor, assinaturas e consultas |
| `core/domain/people/people_section.gd`, `people_slice.gd`, `team_people.gd`; `modules/people/people_module.gd`, `people_queries.gd` | `teamId` no contrato, migração, conferência por equipe, consultas e rescisão só da equipe do jogador, `people:team_rosters`, e a regra de salário da DEV-026A só para o jogador (§4.3) |
| `core/domain/commercial/commercial_section.gd` | Separar forma e conciliação com o razão (§4.8) |
| `core/domain/facilities/facilities_section.gd`, `team_facilities.gd` | O mesmo, e abertura com vários níveis (§4.4 e §4.8) |
| `core/domain/economy/delinquency.gd` | A conferência aceita equipe cuja insolvência não encerra a carreira (§4.6) |
| `core/domain/career/snapshot_limits.gd` | Teto por seção (§4.8) |
| `core/application/career/career_session.gd` | `INTERNAL_EVENTS` ganha `rivals.people_generated`; lista nova `INTERNAL_QUERIES`, recusada por `query` (§4.9) |
| `core/domain/career/career_creation.gd`, `career_catalog.gd` | Nome de rival recusado **só na criação** (E-05, §4.4); os nomes vêm do índice do catálogo |
| `modules/calendar/calendar_module.gd`, `ui/composition/production_modules.gd` | `rivals` antes de `calendar`, com `next_due` |
| Textos (§4.11) | Situações e recusas, em fragmento próprio ou em `pt_br.gd` e `en.gd`; a recusa de nome fica na seção `CREATION` |
| `tests/…/test_dev025a_*`, `tests/fixtures/modules/rivals_lab.gd` | Testes e laboratório; adaptações da §6.1 |
| `docs/entregas/DEV-011.md` §4, `CONTRATOS-TECNICOS.md`, `SALVAMENTOS.md`, `CATALOGOS.md`, `ESTADO-DA-CARREIRA.md`, `REFERENCIAS-EXTERNAS.md` | Contratos; texto do `rivals` conforme a D02 |

**Proibido:** `simulation/`; `application_session.gd`; `module_transaction.gd`; `LEDGER_KEYS`; os valores da CONT-003; alterar os sorteios existentes do mercado e do comercial; mudar motivo ou ordem das recusas do jogador em `commercial` e `facilities`; copiar uma regra econômica para dentro de `rivals` em vez de chamar a existente.

**Texto da DEV-011 §4 (D02).** Onde está "o `rivals` decide, mas executa pelos comandos dos demais", passa a: "as pessoas e as propostas das rivais ficam em `people` e `market`; dinheiro, obrigações, patrocínios, crédito e instalações ficam na seção `rivals` e usam as mesmas regras puras e os mesmos catálogos do jogador".

## 4. Projeto

### 4.1 Catálogos

- `rival_teams` e `management_profiles` seguem os campos e as invariantes da CONT-003. Os parâmetros de decisão da IA-001 (A10) **não** entram: são da DEV-025B.
- O ID `rival_team:<slug>` é **permanente**: aparece em saves. Rival retirada de um catálogo futuro continua registrada, com `status` próprio. `StableId` só aceita ASCII; o slug é a primeira palavra do nome, em minúsculas e sem acento, e **não muda** se o nome mudar. Os 41, pelo número da CONT-003:

| Categoria | IDs, com o prefixo `rival_team:` |
| --- | --- |
| Bronze (1 a 15) | `arrecife`, `kolvanen`, `tamborine`, `velaroux`, `cerravento`, `skarnvik`, `ventochal`, `maplecrest`, `kawasemi`, `sorrelstone`, `brnovka`, `kalinda`, `zuidwind`, `cardenal`, `karoo` |
| Silver (16 a 29) | `grauwacke`, `alcantil`, `valdorne`, `hollystone`, `saguelac`, `baramsan`, `cordalmar`, `fjallmyra`, `alpenwerk`, `scheldeport`, `helvara`, `tarnmere`, `rimal`, `jadeharbor` |
| Gold (30 a 41) | `montebriso`, `ashcombe`, `valmirande`, `kronfeld`, `kirigasawa`, `flintmesa`, `guadarra`, `buritizal`, `warrabrine`, `vardholm`, `sokolnik`, `torreblanca` |

- `rival_world_rules:standard`, tudo marcado [E]:

| Parâmetro | Valor | Origem |
| --- | --- | --- |
| Ocupação das vagas por perfil | conservadora 5.000 bp; equilibrada, comercial e formadora 7.000; inovadora 8.000; agressiva 10.000 | D03 |
| Centros iniciais | `facility:research_aero` e `facility:research_power` | D03 |
| Centro de treinamento | só formadora | D03 |
| Faixas dos funcionários, F1 a F5 | Bronze 40/30/20/8/2; Silver 15/30/30/18/7; Gold 5/15/35/30/15 (%) | D13 |
| Faixas dos titulares | Bronze iniciante 40, promessa 40, experiente 20; Silver promessa 30, experiente 50, elite 20; Gold experiente 40, elite 45, excepcional 15 (%) | D13 |
| Reserva | Uma faixa abaixo do titular do mesmo par, com piso em iniciante | D13 |

- Nível das instalações: `minimumCoreFacilityLevel` da categoria, já no catálogo (1, 3 e 5). Vagas: `facility_capacities`. Nada disso é repetido.
- **Versão do conjunto.** A 2.5.0 é a atual, e a DEV-023+024 reservou a 2.6.0. Vale a próxima livre na hora de integrar: 2.6.0 se esta vier antes, 2.7.0 se vier depois. O mesmo critério vale para as versões de `people` (§4.3).

### 4.2 Seção `rivals`, `sectionVersion` 1

```
{teams: [equipe, …] na ordem do catálogo; [] antes do nascimento,
 rng: estado do sorteio próprio,
 bornAt: instante | null,
 bornsAt: instante | null}

equipe: {teamId: "rival_team:<slug>", categoryId, managementProfileId, reputationTenths,
 investor: {investorId, profileId, capitalCents},
 cashCents, ledger: {season: [linha mensal], closed: [linha anual]},
 facilities: [{id, facilityId, level, costCents, acquiredAt}],
 facilityState: seção de team_facilities.gd  {levelCosts, works, maintenanceFrom},
 commercial:    seção de team_commercial.gd  {offers, contracts, nextBroadcastAt, nextOffersAt},
 economy:       seção de team_economy.gd     {obligations, overdueSince, noticeAt, loans, nextMilestoneAt}}

linha mensal: {season, month, kind, amountCents}     linha anual: {season, kind, amountCents}
```

- As três subseções têm a **mesma forma** das seções do jogador, e as mesmas regras puras valem sem cópia. A **conferência ao abrir** muda num ponto: o razão resumido não traz a referência de cada lançamento, e por isso a conciliação da rival é outra (§4.8).
- `facilities[].costCents` da rival é a soma de todos os níveis comprados na abertura; no jogador, só do nível 1.
- **O ID do catálogo é o `teamId`**, sem gastar ID da carreira. As demais entidades (instalações, contratos, obrigações, pessoas) usam o contador único da carreira.
- **Gravado na equipe e não lido do catálogo:** categoria, perfil, reputação, investidor e capital, porque mudam durante a carreira ou provam a origem do dinheiro. **Lido do catálogo:** nome, país, cores, símbolo, pintura e histórico.
- `reputationTenths` = reputação da CONT-003 × 10.
- `loans` fica vazio na versão 1. Rival com empréstimo é recusada até a DEV-025B.

**Razão resumido (D07).** Uma soma por mês e tipo na temporada corrente; uma por temporada e tipo nas encerradas. O fechamento anual é regra pura testada, usada só na virada (Q02). Invariante: caixa = soma de todas as linhas. O teto de gastos lê do razão só temporada, tipo e valor (`cost_cap.gd`), então funciona sobre as linhas resumidas.

### 4.3 Pessoas das rivais em `people`

Hoje a seção supõe uma única equipe. O contrato não tem `teamId`; as conferências de vagas, elenco e histórico somam **todos** os contratos contra a equipe do jogador. Mudam:

| Ponto | Hoje | Passa a ser |
| --- | --- | --- |
| Contrato | sem equipe | campo `teamId`: a equipe do jogador ou um ID de `rival_teams` |
| Histórico | `teamId` igual ao da equipe do jogador | `teamId` conhecido; a última entrada `hired` coincide com o contrato |
| Elenco 2 + 2 e vagas | sobre todos os contratos | por equipe. Elenco conferido em `people`, com a categoria do jogador ou a da rival; vagas das rivais conferidas por `rivals` ao abrir (§4.8), porque `people` não lê as instalações delas |
| Um contrato por pessoa (GP-04) | global | continua global |
| Folha, multa e obrigações pedidas ao `economy` | toda contratação | só as da equipe do jogador |
| `people:terminate` e `people:terminate_quote` | qualquer contrato da seção | só contrato da equipe do jogador. O de uma rival responde `contract_not_found`, igual a um que não existe: nem a multa nem a existência vazam |
| `people:identify` (criada pela DEV-030A, #188; N3) | — | só pessoas livres e da equipe do jogador; pessoa de rival responde como inexistente. Quem integrar depois faz o ajuste |
| `people:staff`, `drivers`, `payroll`, `capacity`, `hiring` | todos os contratados e livres | só a equipe do jogador e os livres. Pessoa de rival não aparece como livre, e proposta a ela é recusada até a DEV-025B |

- **Regra de salário da DEV-026A (§4.9, "Pessoas e mercado").** Ela exige, para cada contrato ativo, salário no razão ou obrigação **desse contrato**. As rivais pagam por classe, dentro de `rivals`, e todo save com elas seria recusado. Passa a valer só para contratos com o `teamId` do jogador; para as rivais, vale a soma por classe da §4.8. Como a DEV-026A entra antes, sem `teamId`, **o ajuste é desta entrega**, com o caso legítimo no T10.
- **Categoria no elenco.** `people` não lê `rivals`, então usa a categoria do **catálogo** para o limite de pilotos. Na 0.2.0 ela é igual à gravada, porque nenhuma equipe muda de categoria (PEND-025A-05).
- **Versão.** A próxima da seção: 3, ou 4 se a DEV-023+024 já tiver usado a 3.
- **Migração.** Acrescenta `teamId` a cada contrato, copiado da última entrada `hired` do histórico da pessoa, porque o migrador não recebe o estado da carreira. Dado malformado segue adiante e é recusado na validação, como na migração da DEV-019.
- **Entrada das pessoas.** `people` assina `rivals.people_generated` e guarda pessoas, papéis e contratos de uma vez. Uma segunda geração é recusada. O evento leva atributos internos, então entra em `INTERNAL_EVENTS` e nunca sai da sessão.
- As listas continuam em ordem de ID.
- **Os IDs mudam, o resto não.** Numa carreira nova, `rivals` aloca os seus antes de `people` receber as pessoas, livres e das rivais, e os números delas e das obrigações do jogador sobem. Nenhuma regra depende do valor, só da ordem, que se mantém entre as entidades do jogador e do mercado (A03).

### 4.4 Geração

**Quando.** Em `career.team_created`, na ordem dos módulos `… people → market → (academy) → rivals → calendar`: o mercado livre é gerado antes e não muda.

**Sorteio próprio.** `market_stream.gd` com o propósito `rivals`, guardado na seção. Mesma semente, mesmo mundo; os sorteios do mercado e do comercial ficam idênticos aos de hoje.

**Para cada equipe, na ordem do catálogo:**
1. **Capital.** Valor do perfil do investidor na categoria, como linha `investor_capital`.
2. **Instalações.** As quatro obrigatórias, os dois centros e, na formadora, o centro de treinamento, no nível mínimo da categoria. O custo é a soma das obras de cada nível, lançada como `facility_purchase` e guardada nível a nível em `levelCosts`, para a venda valer o mesmo que valeria para o jogador. `team_facilities.open` ganha um parâmetro opcional com os custos de cada nível; sem ele, usa `Section.for_opening`, como hoje, e nada muda para o jogador.
3. **Transmissão e patrocínios.** As ofertas de abertura saem de `team_commercial.open`; a rival assina a primeira de cada um dos sete espaços por `accept` (E-01) e recebe a assinatura e a parcela do mês. A transmissão entra no caixa no próprio nascimento, em carreira nova ou antiga (§4.5). Ao fim, `offers` fica vazia, e `nextBroadcastAt` e `nextOffersAt`, nulos (§4.6). Os 60 patrocinadores se repetem entre equipes: a exclusividade da regra atual é dentro de cada equipe.
4. **Funcionários.** Vagas de cada instalação × ocupação do perfil, **arredondadas para cima por instalação**. Entre as funções que dividem as vagas, repartição igual, com a sobra para a primeira na ordem do catálogo. Faixa sorteada pelos pesos da categoria. Pessoa por `market_generation.person`, idade de 22 a 60; salário de referência da faixa.
5. **Pilotos.** Dois titulares e dois reservas. Atributos, potencial, desvios e idade pelas funções já usadas no mercado; salário da faixa, com 40% para o reserva.
6. **Contratos de trabalho.** Início no dia do nascimento; fim sorteado por igual entre 1 e 5 temporadas (E-02).
7. **Folha e manutenção.** `PayrollAggregate.of` por classe: a parte imediata é paga agora, e as parcelas seguintes viram compromissos até 31/12. A manutenção vem de `team_facilities.open`.

**Resultado esperado:** 2.072 funcionários e 164 pilotos.

| Por equipe | Bronze | Silver | Gold |
| --- | ---: | ---: | ---: |
| Conservadora | 13 | 36 | 59 |
| Equilibrada e comercial | 19 | 51 | 82 |
| Formadora, com o centro de treinamento | 21 | 56 | 88 |
| Inovadora | 20 | 57 | 92 |
| Agressiva | 23 | 69 | 115 |
| **Total da categoria** | **289** | **747** | **1.036** |

**Nome igual ao de uma rival (E-05).** Recusado na criação, com `team_name_taken`, comparando os nomes sem diferenciar maiúsculas. A regra acompanha a exigência de reputação do investidor: vale na cotação e na confirmação, e **não** quando `build_team_state` refaz a prova ao abrir um save. O parâmetro `check_reputation` passa a cobrir as duas exigências que só valem no momento da criação, com nome que diga isso. Carreira já salva com nome igual continua abrindo.

**Tudo ou nada.** Qualquer falha desfaz a criação inteira. Capital insuficiente é defeito de conteúdo, barrado por invariante do catálogo e por teste.

### 4.5 Carreiras já salvas (D15)

- `initialSection`: equipe já criada e carreira em andamento → `bornsAt` = 0h do dia seguinte; em 31/12, carreira encerrada ou equipe ainda não criada → nulo.
- `rivals:next_due` devolve `bornsAt` na fase `income`, a primeira do dia. Assim, um nascimento no dia 1 ainda registra a manutenção daquele dia, como faz a DEV-018.
- O nascimento é o da §4.4, com a data do dia. Folha e manutenção começam nessa data; patrocínios valem pelos meses que faltam, pela regra da oferta. Capital e transmissão entram **inteiros** (E-04).
- **A transmissão é recebida dentro do próprio nascimento.** Agendá-la para o mesmo instante e a mesma fase faria o calendário recusar o turno (`due_in_past`).
- O nascimento não para o turno e nada muda no dinheiro, nas pessoas ou nos sorteios do jogador.

### 4.6 Vencimentos

- `rivals:next_due` devolve a menor posição pendente entre as 41, com uma chave só e `mandatory` sempre falso: **rival nunca para o turno do jogador**.
- Em `calendar.due`, o módulo processa numa única transação todas as rivais com vencimento naquele instante e fase, em ordem de catálogo: `team_commercial.collect` na fase `income`; `team_economy.process_due` nas demais. As posições vêm das próprias subseções, e nesta versão são só parcelas de patrocínio, obrigações e o que elas geram. Um evento por equipe esbarraria no limite de 1.024 por comando; nenhum é publicado.
- **Sem ofertas mensais até a DEV-025B.** `team_commercial.open` agenda a geração do mês seguinte, que ninguém processaria: o turno pararia em 1º de fevereiro com `due_in_past`. Por isso `nextOffersAt` fica **nulo** depois do nascimento. Nada se perde: com os sete espaços assinados (E-01) e contratos de ao menos uma temporada, não há espaço vago até 31/12, e a regra não sorteia para espaço ocupado. A DEV-025B religa a agenda.
- **Quem pede cada obrigação.** Valem os requisitantes do jogador: folha com `people` e chave `<teamId>:<classe>`, a de `PayrollAggregate`; manutenção com `facilities` e o ID da instalação. Os pedidos vão direto a `TeamEconomy` com os dados da rival, **nunca** por evento ao `economy` do jogador.
- Equipe sem vencimento mantém a mesma referência, para valer a conferência incremental da PERF-025. Escrever sempre por troca de campo, nunca dentro do que já está selado.
- **Folha em bloco (D06).** Cada classe é paga inteira ou fica vencida inteira. A parcela vencida não é recalculada quando alguém sai.
- **Atraso.** Vale a mesma regra: vencida, crise aos 90 dias, insolvência aos 120. Na rival, a insolvência **não encerra a carreira do jogador**: o efeito `endsCareer` é ignorado e a equipe continua em crise até a reestruturação da D11, na DEV-025B. Hoje `Delinquency.check` recusaria uma rival da Bronze vencida há mais de 120 dias; ela passa a receber a informação de que aquela equipe não encerra a carreira. Para o jogador, nada muda.
- **Na prática, nenhuma rival atrasa nesta entrega.** No ensaio, mesmo sem nenhum patrocínio, a mais pobre termina a temporada com cerca de US$ 7 milhões na Bronze, 19 na Silver e 55 na Gold. O atraso é testado com equipe sintética.

### 4.7 Troca da folha no dia 1 (PEND-PERF025-08) e rescisão

O risco: a folha agregada só gera parcelas **depois** do instante atual. Refeita às 0h do dia 1, antes da fase `payroll`, a parcela daquele dia sumiria sem ser paga.

`rival_payroll.replace(team, contracts, now)` recebe os contratos **já alterados**:
1. se a posição atual é dia 1, 0h, antes da fase `payroll`, e há parcela de hoje **pendente**, ela passa a ser a soma dos salários de quem continua e **começou antes de hoje**;
2. as parcelas futuras são recalculadas por todos os contratos vigentes;
3. classe sem nenhuma parcela restante: cancela o compromisso;
4. vencidas não mudam (D06);
5. **parte imediata (N1):** `replace` ignora `immediateCents`; quem contrata cobra só a parte imediata do **contrato novo**, uma vez, na contratação. Duas contratações no mesmo instante não cobram a primeira de novo (T04 inclui um dia que não é dia 1).

**Por que descontar quem sai no próprio dia 1.** A multa da DEV-021 já conta aquele dia, e no jogador a parcela dele é cancelada. Manter o valor cheio cobraria o dia duas vezes. Quem **entra** no dia 1 já paga o mês no ato e também não está na parcela de hoje. As duas regras saem da mesma conta: contratos vigentes que começaram antes de hoje.

**O que vale da DEV-021C (§4.7 dela):**

| Regra | Onde |
| --- | --- |
| Trocar a folha da classe **antes** de cobrar a multa | T04 confere a ordem, com e sem conta vencida (a M19 de lá) |
| Chave da multa = ID do contrato, nunca a classe; duas saídas, duas obrigações | T04 |
| Salário vencido da classe não muda com a saída | Item 4 |
| A conferência da folha por classe ignora `contract_termination`, que também é da fase `payroll` | §4.8 |
| Pedido de rival não chega ao `economy` do jogador | §4.6 e M11 |
| Multa vencida entra nas 12 parcelas da D11; **quando** rescindir | DEV-025B |

Nesta entrega a função não tem chamador em produção, porque o elenco das rivais não muda; fica pronta e testada para a DEV-025B.

### 4.8 Tetos e conferência ao abrir

**Limite aceito (N2):** a conferência das rivais é por soma; mover valor de `season1ValueCents` entre contratos da mesma rival mantém a soma e passa, o que no jogador seria recusado. Consequência do razão resumido (D07); não cria dinheiro. O T10 não promete detectar esse caso.

**Teto por seção (D04, PEND-PERF025-05).** `snapshot_limits.gd`: 300.000 valores em `people` e em `rivals`; 100.000 nas demais, inclusive desconhecidas.

| Seção, ao nascer em 1/1 | Valores | Observação |
| --- | ---: | --- |
| `people` | cerca de 109.200 | 106.973 medidos, mais o `teamId` em 2.236 contratos |
| `rivals` | cerca de 104.400 | 4.401 obrigações e 287 patrocínios |

As duas passariam dos 100.000: sem o teto novo, a carreira **não salvaria**. O LEV-025 estimava cerca de 72 mil em `rivals`; a diferença são os calendários de parcelas dos patrocínios, cerca de 30 mil valores.

**Condições da D04:**
1. Abrir save adulterado no limite das duas seções em até 5 s no contêiner.
2. Crescer o mundo até o máximo da política das rivais e ainda salvar. **Só a regra "até dois níveis acima do mínimo" não basta:**

| Todas as rivais no mínimo + 2, com centro de treinamento | Funcionários | Valores em `people` |
| --- | ---: | ---: |
| 2 centros de pesquisa | 3.640 | 178 mil |
| **4 centros** | 5.122 | **239 mil** |
| 5 centros | 5.863 | 269 mil |
| 7 centros | 7.345 | **330 mil, acima do teto** |

A conta inclui os campos novos de piloto da DEV-023+024 e não inclui histórico nem jovens. Daí o limite de **quatro centros por rival** na 0.2.0 (E-07), aplicado na DEV-025B e testado aqui.

**Como os validadores do jogador atendem a rival.** Hoje eles misturam a forma da seção com a conciliação pelo `referenceId` do razão, que a rival não tem: os sete patrocínios assinados dariam `sponsor_schedule_not_reconciled`, e as 26 rivais da Silver e da Gold, `level_cost_not_the_opening`. Cada um é separado em duas partes:

| Seção | Forma, igual para todos | Conciliação do jogador | Conciliação da rival |
| --- | --- | --- | --- |
| `commercial` | IDs, espaços, datas, valores, parcelas | A de hoje, por referência | O recebido de cada contrato é o valor da temporada menos a parte final e as parcelas em aberto, e é maior que zero. A soma dos contratos assinados na temporada é o total de `sponsor_income` dela |
| `facilities` | Um custo por nível, com o formato de hoje | A de hoje, por obra paga | Todo nível tem custo positivo e nenhum tem obra; a soma dos níveis é `costCents`; a soma da equipe é a linha `facility_purchase` |

`check` continua a entrada do jogador, com os mesmos motivos na mesma ordem. **As duas conciliações da rival não leem preço do catálogo:** um ajuste de preço futuro não pode recusar save legítimo, a mesma cautela da DEV-026A §4.9. Um ensaio descartável confirmou que o recebido fecha com o plano de cada contrato, mês a mês, nas três categorias, com nascimento em 1/1, 15/3, 1/8, 1/12 e 31/12: 87 conferências, nenhuma divergência.

**Conferência da seção `rivals`:**
- 41 equipes do catálogo, sem repetição e na ordem, ou nenhuma; `bornAt` e `bornsAt` coerentes com isso;
- subseções aprovadas pela forma comum e pela conciliação da rival;
- caixa não negativo e igual à soma do razão; `investor_capital` única e igual ao capital gravado;
- **transmissão:** soma de `broadcast_income` da temporada do nascimento igual ao **valor** da categoria no catálogo, e `nextBroadcastAt` nulo. É a forma da regra 07a da DEV-026A no razão resumido, que não permite contar lançamentos. É o único preço de catálogo conferido aqui: mudar o valor da transmissão exige conversão do save, como já acontece com o capital e os custos da abertura do jogador;
- **nada que esta versão não processa:** `works`, `offers` e `loans` vazios; `maintenanceFrom` e `nextOffersAt` nulos;
- `Delinquency.check` recebe a equipe como uma que não encerra a carreira e `endedAt` **nulo**. O fim da carreira do jogador não é da rival; repassá-lo daria `career_end_unfounded`;
- IDs únicos na seção e em relação às instalações do jogador.

**`validateRestored` de `rivals`**, que pergunta a `people:team_rosters` (§4.9):
- funcionários de cada rival dentro das vagas; elenco dentro do limite;
- folha por classe, só obrigações dos tipos de salário (`contract_termination` fica fora): cada parcela **futura** é a soma de todos os contratos da classe; a de **hoje**, se ainda pendente, é a soma dos que começaram antes de hoje; vencida não é conferida contra os contratos;
- contrato em `people` de rival que ainda não nasceu é recusado.

Cada recusa tem motivo próprio e classifica o save como corrompido. Save de versão futura continua incompatível, pelo índice da DEV-026A. O snapshot fica no v6 e o formato, no 2: mudam só as seções.

### 4.9 Consultas públicas

| Consulta | Devolve |
| --- | --- |
| `rivals:teams {categoryId}` | ID, nome, país, cores, símbolo, pintura, perfil de administração e reputação |
| `rivals:team {teamId}` | O mesmo, histórico curto, os quatro pilotos (nome, idade, papel e atributos com desvio de até 5 pontos) e `financialStatus` |

- `financialStatus` (saudável, atenção ou crise) só existe para a categoria do jogador; nas outras vem nulo (D20). Definição abaixo.
- **Situação (E-06).** Crise: dívida vencida há 90 dias ou mais. Atenção: qualquer dívida vencida, ou caixa menor que as obrigações até 31/12. Saudável: o resto.
- **Consulta interna.** `rivals` precisa dos contratos e pilotos guardados em `people`, e hoje toda consulta registrada também responde a quem está fora. Entra `people:team_rosters`, só de equipes rivais: contratos (função, papel, salário, início e fim) e as linhas de piloto com **estimativas**, sem valor interno nem potencial exato. Ela consta em **`INTERNAL_QUERIES`**, lista fechada em `career_session.gd`, irmã de `INTERNAL_EVENTS`. `CareerSession.query` a recusa como consulta desconhecida, com a mesma resposta de um tipo inexistente; entre módulos, continua valendo por `ask` e `dependsOn`. A DEV-025B reutiliza a lista.
- **Nunca saem:** caixa, razão, salários, faixa exata interna, potencial, valores internos, contratos de patrocínio e sorteio. Antes do nascimento, lista vazia, sem erro.
- As consultas do jogador continuam com o mesmo resultado que teriam sem rivais.

### 4.10 Tempo e tamanho

Ensaio em cópia descartável da `main`, com as regras puras atuais, em contêiner Linux sem tela:

| Medida | Resultado |
| --- | --- |
| Gerar pessoas, instalações, patrocínios e obrigações das 41 | 0,96 s |
| IDs usados | 9.988 |
| Conferir a seção `people` inteira | 0,15 s |
| Bytes nativos de `people` e de `rivals` | 2,8 MB cada |

O ensaio **não inclui** a transação, os 9.988 pedidos de ID, a passagem das pessoas por evento nem o salvamento.

Metas, medidas no contêiner com o mundo completo: criar a equipe em até 3 s; virar o dia 1 em até 1 s; salvar em até 2 s e carregar em até 3 s, no formato 2; memória abaixo de 600 MB. As de salvar, carregar e memória são da 029F; as outras são propostas. O aparelho real fica para a DEV-026B. Se o custo dos pedidos de ID estourar a meta, o executor registra e leva ao criador um pedido em bloco: não altera o núcleo por conta própria.

### 4.11 Textos e nomes, conforme a ordem com a DEV-027A

- **Se o fragmento de textos (parte 2 da DEV-027A) já estiver na `main`:** textos em `localization/modules/rivals/`, e recusas classificadas na tabela de motivos. Sem ele, `pt_br.gd` e `en.gd`, e a DEV-027A migra. A recusa de nome fica em `CREATION`, que não migra.
- **Consulta de nomes (`career:get_catalog_names`):** se já existir, ganha os **seis perfis** de administração. Os 41 nomes de equipe **não** entram: vêm por `rivals:teams` e são iguais nos dois idiomas. É a resposta à PEND-027A-05; a cobertura do teste de lá recebe essa exceção escrita.

## 5. Aceite

| ID | Critério |
| --- | --- |
| A01 | Catálogos iguais à CONT-003, com invariantes; contagem de testes e adaptações listadas |
| A02 | 41 rivais (15/14/12), 2.072 funcionários e 164 pilotos, com a tabela da §4.4 exata |
| A03 | Mesma semente, mesmo mundo; mercado livre, ofertas e dinheiro do jogador iguais aos de uma carreira sem rivais, **exceto os números dos IDs**, trocados por posição antes de comparar |
| A04 | Todo centavo tem origem: caixa igual à soma do razão em cada equipe, em todos os meses |
| A05 | Rival e jogador na mesma situação, **sem conta vencida**, terminam cada mês com os mesmos totais por tipo, em centavos. Com atraso, a rival deve a classe inteira (D06), e a igualdade não se aplica |
| A06 | Um ano com 42 equipes, reproduzível, sem rival parar o turno e sem atraso |
| A07 | Folha paga ou vencida em bloco; troca no dia 1 não perde nem repete parcela |
| A08 | Vagas, elenco e contrato único conferidos por equipe; consultas do jogador inalteradas; rescisão e cotação de contrato de rival recusadas |
| A09 | Save antigo abre e as rivais nascem às 0h do dia seguinte; em 31/12, não nascem; salvar e reabrir em cada mês dá o mesmo estado |
| A10 | Tetos de 300 mil só em `people` e `rivals`; as duas condições da D04 cumpridas |
| A11 | Adulterações da §4.8 recusadas como corrompidas, com motivo próprio |
| A12 | Nenhuma informação oculta em consulta, evento público ou mensagem; consulta interna recusada pela sessão |
| A13 | Metas da §4.10 medidas e registradas; suíte completa local (OPS-CI-02), com o tempo antes e depois |
| A14 | Conferências do jogador em `commercial` e `facilities` com os mesmos resultados e motivos de antes |
| A15 | Nome de rival recusado na criação; save com nome igual abre |

## 6. Testes

| ID | Tipo | Conteúdo |
| --- | --- | --- |
| T01 | Unidade | Catálogos: contagens, perfis, investidores, cores, nomes, pesos somando 100%, capital cobrindo a abertura |
| T02 | Unidade | Geração: quadro por perfil, arredondamento por instalação, repartição entre funções, faixas nos limites do sorteio, reserva com piso |
| T03 | Unidade | Razão resumido: soma por mês e tipo, fechamento anual, teto de gastos igual ao do razão completo |
| T04 | Unidade | Folha: soma por classe; pagamento e atraso em bloco; troca no dia 1 antes e depois de `payroll`, em outro dia, em 31/12, com classe esvaziada e com vencida; saída e entrada no próprio dia 1; ordem entre a troca e a multa, à vista e adiada; duas saídas |
| T05 | Unidade | `people`: migração do contrato, vagas e elenco por equipe, histórico, contrato duplo entre equipes, segunda geração; `terminate` e `terminate_quote` com contrato de rival |
| T06 | Integração | **Equivalência:** mesma equipe pelos módulos do jogador e como rival; mesmos totais mensais por tipo e mesmo caixa, sem conta vencida |
| T07 | Integração | Um ano com 41 rivais, duas vezes, **passando por todos os dias 1**, a começar por 1/2: mesmo hash; nenhuma agenda de oferta; turnos parados iguais aos da carreira sem rivais |
| T08 | Integração | Insolvência de rival sintética com vencimento anterior a 2/9: chega aos 120 dias, a carreira continua e o save abre |
| T09 | Integração | Saves de cada versão admitida: nascimento no dia seguinte, no meio do mês, no dia 1 e em dezembro; 31/12; carreira encerrada; rascunho sem equipe |
| T10 | Integração | Salvar e reabrir nos 12 meses; adulterações, uma por regra da §4.8. Casos legítimos: rival paga por classe, sem salário por contrato; rivais da Silver e da Gold com níveis 3 e 5; dia 1 salvo antes da fase `payroll`; carreira do jogador encerrada |
| T11 | Integração | Varredura das consultas, eventos e mensagens atrás de valor interno; categoria alheia sem situação financeira; `people:team_rosters` recusada pela sessão e aceita por `rivals` |
| T12 | Integração | Tetos: no limite, um acima, seção desconhecida; save adulterado em até 5 s; mundo no máximo da política |
| T13 | Desempenho | Metas da §4.10, com a composição de produção |
| T14 | Unidade | `commercial_section` e `facilities_section`: jogador com os mesmos resultados e motivos de uma cópia congelada; conciliação da rival em cada mês, com nascimento em meses diferentes e com preço de catálogo alterado depois |
| T15 | Integração | Nome de rival: maiúsculas e minúsculas, cotação, confirmação, rascunho salvo, carreira antiga com nome igual |

**Mutações**, todas devem ser detectadas: M1 ocupação arredondada sobre o total, e não por instalação; M2 reserva na mesma faixa do titular; M3 sorteio do mercado usado pelas rivais; M4 folha paga em parte; M5 parcela do dia 1 perdida na troca; M6 parcela do dia 1 repetida; M7 rival parando o turno; M8 insolvência de rival encerrando a carreira; M9 elenco somado entre equipes; M10 pessoa de rival listada como livre; M11 folha da rival cobrada do jogador; M12 capital sem lançamento; M13 transmissão recebida duas vezes no nascimento; M14 nascimento em 31/12; M15 situação financeira visível em outra categoria; M16 valor interno no lugar da estimativa; M17 teto de 300 mil em todas as seções; M18 conferência de vagas das rivais desligada; M19 migração com a equipe errada; M20 evento da geração fora de `INTERNAL_EVENTS`; M21 `nextOffersAt` preenchido no nascimento; M22 regra de salário por contrato aplicada às rivais; M23 `people:team_rosters` fora de `INTERNAL_QUERIES`; M24 rescisão de contrato de rival aceita; M25 quem saiu no dia 1 continua na parcela de hoje; M26 quem entrou no dia 1 cobrado duas vezes; M27 multa cobrada antes da troca da folha; M28 `endedAt` do jogador repassado às rivais; M29 nome de rival conferido ao abrir o save; M30 soma dos níveis diferente do razão aceita; M31 parcela de patrocínio adulterada aceita.

### 6.1 Testes existentes que mudam

Levantados na `main` em `23fff47`:

- **Ordem dos módulos:** `test_dev011_t02_registry`, `test_dev013_t02_section` e `test_dev018_t05_year` ganham `rivals` antes de `calendar`.
- **Contratos com `teamId`:** testes e laboratórios que montam contratos à mão, a começar por `people_lab.gd`.
- **Composição de produção:** 36 arquivos de teste usam a composição de produção ou os laboratórios que a montam (`app_fixture.gd`, `tampered_lab.gd`). Os que criam equipe passam a gerar 41 rivais. O relatório traz a lista final e o tempo de cada um.
- **Tempo da suíte:** medir inteira, antes e depois, no mesmo contêiner. Se passar de 1.200 s, o executor registra e propõe; não reduz verificação nem troca a composição por uma sem rivais em teste que prova o jogo real.

## 7. Riscos

| Risco | Mitigação |
| --- | --- |
| Rivais paradas até a DEV-025B: pagam, mas não reagem | E-08: sem APK entre as duas |
| Caixa das rivais cresce sem corrida nem logística (LEV §5.3) | Declarado; não prova equilíbrio, que só se avalia na 0.4.0 |
| Regra do jogador copiada e divergente | Chamar as mesmas funções; T06 compara centavo a centavo |
| `people` passa a ter duas naturezas de equipe | Consulta por equipe em um só lugar; M9 a M11 |
| Tempo da criação da equipe | Meta e medição; pedido de ID em bloco só com autorização |
| Conflito com a DEV-023+024 em `people`, catálogo e composição | Quem integrar depois sobe a versão e adapta a migração (§4.1 e §4.3) |
| Suíte perto do limite de tempo | Mundo gerado uma vez por arquivo de teste; tempo antes e depois (§6.1) |
| Separar os validadores mudar algo para o jogador | T14 contra cópia congelada, com motivo e ordem |

## 8. Pendências

- **PEND-025A-01:** ordem entre a DEV-025A e a DEV-023+024. A ordem aprovada não diz qual vem primeiro; muda só números de versão e a migração.
- **PEND-025A-02:** na DEV-025B, chamar `rival_payroll.replace` em toda entrada e saída, ligar crédito e D11, e revalidar `loans`.
- **PEND-025A-03:** transferência entre equipes usa `TRANSFERRED`, ainda fora do save (DEV-025B).
- **PEND-025A-04:** fechamento anual do razão e renovação dos contratos na virada (Q02).
- **PEND-025A-05:** quando houver promoção (Q02), `people` precisa da categoria **gravada** da rival, e não da do catálogo.
- **PEND-025A-06:** desempate no mercado (DEV-025B). `offer_resolution.gd` ordena as equipes pelo número de `team:<n>`; com `rival_team:<slug>`, todas valem 0. Usar a ordem do catálogo, com a equipe do jogador em posição fixa.
- **PEND-025A-07:** religar as ofertas mensais das rivais e aceitar `offers` e `nextOffersAt` na conferência (DEV-025B).
- **PEND-025A-08:** com obras, vendas e crédito das rivais, estender as conciliações da §4.8 (DEV-025B).
- **PEND-CONT003-01** e **PEND-LEV025-01** continuam como estão.
- Esta entrega resolve a **PEND-PERF025-05** e prepara a solução da **PEND-PERF025-08**, que se encerra na DEV-025B.

## 9. Revisão complementar

Revisão documental por FEM-CCD, contra o código da `main` em `deb60c9`. Sem alteração de código: `code-review` não se aplica, e a suíte não foi executada. Pacote CCGS 1.3.0 não lido (zip indisponível nesta sessão; limitação registrada). Quadro de funcionários, dinheiro, IDs e valores conferidos por ensaio descartável com as regras puras reais, com contratos de 1 a 3 temporadas; o fim do contrato não altera nenhum desses números. A tabela de crescimento da §4.8 é cálculo, não medição.

A auditoria deve ser feita por outra pessoa que não o FEM-CCD, autor deste texto.

**Rev. 1.1.** Os pontos do parecer foram conferidos no código da `main` em `23fff47` antes de aplicar. Um ensaio descartável confirmou a conciliação dos patrocínios e a ausência de agenda de oferta (§4.8). As demais correções são de texto e foram conferidas por leitura.

## 10. Decisões do criador

### 10.1 Já aprovadas

LEV-025, 25/12/2026 21:14 e 21:18: D01 a D21. Aplicam-se aqui D01 a D04, D06 a D10, D12, D13, D15 e D20. Ficam para a DEV-025B a D05, a D11, a D16 a D19 e a D21. CONT-003, 25/12/2026 22:34: catálogo inteiro.

### 10.2 Aprovadas em 26/12/2026 (E-01 a E-09)

Todas como recomendadas, com as observações do Code 4.

| ID | Decisão | Onde |
| --- | --- | --- |
| **E-01** | A rival nasce com os **sete patrocínios assinados** | §4.4; define a agenda nula da §4.6 |
| **E-02** | Contratos iniciais com fim sorteado por igual **entre 1 e 5 temporadas** | §4.4 |
| **E-03** | A **DEV-025A** faz nascer as rivais nas carreiras antigas; a DEV-026B fica com as amostras reais e a medição final | §4.5 e §10.3 |
| **E-04** | Nascimento no meio do ano: **capital e transmissão inteiros**; o resto só dos meses que faltam | §4.5 |
| **E-05** | Nome de rival **recusado em carreira nova**; carreira já salva com nome igual abre | §4.4, só na criação (C10) |
| **E-06** | Crise: vencida há 90 dias ou mais. Atenção: qualquer vencida, ou caixa menor que as obrigações até 31/12. Saudável: o resto | §4.9 |
| **E-07** | **No máximo quatro** centros de pesquisa por rival na 0.2.0 | §4.8; aplicado na DEV-025B |
| **E-08** | **Sem APK** com a DEV-025A e sem a DEV-025B | §7 |
| **E-09** | Faixas por **sorteio** com os pesos da D13 | §4.4 |

### 10.3 Ajuste na DEV-026A (E-03), a fazer pela FEM-CCH

Esta entrega não altera a DEV-026A. Os trechos, na `main` em `23fff47`:

| Local | Hoje | Proposta |
| --- | --- | --- |
| §2, "Exclui", linha 43 | "mundo das rivais nas carreiras antigas (D-09) e medição final: DEV-026B;" | "mundo das rivais nas carreiras antigas (D-09): **DEV-025A** (E-03, 26/12/2026); medição final: DEV-026B;" |
| §8, PEND-026B-01, linha 243 | "mundo das carreiras antigas (D-09), política da Rodada 22 (D-06, D-07), medição final." | "**amostras reais de carreiras antigas com o mundo das rivais**, política da Rodada 22 (D-06, D-07), medição final. O nascimento (D-09) é da DEV-025A." |
