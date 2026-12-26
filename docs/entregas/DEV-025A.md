# DEV-025A — Mundo das 41 equipes rivais: geração e estado

**Revisão 1.0 · 26/12/2026 · Claude Code (FEM-CCD) · Motorsport Empire · Fórmula Empire (en: Formula Empire)**

**Especificado, não implementado.** Segue as decisões D01 a D21 do LEV-025, aprovadas pelo criador em 25/12/2026. Ordem aprovada: CONT-003 → DEV-026A → **DEV-025A** → DEV-025B → DEV-026B. A implementação depende da DEV-026A integrada, da auditoria desta especificação, das decisões da §10.2 e de nova autorização.

**Em uma frase:** ao criar a equipe, nascem as 41 rivais com dinheiro, instalações, patrocínios, funcionários e pilotos; elas recebem e pagam pelas mesmas regras do jogador, mas ainda não decidem nada.

## 0. Fontes

| Fonte | Uso |
| --- | --- |
| [`LEV-025.md`](../analises/LEV-025.md) §§3 a 10 | D01 a D21, quadro por perfil, contas de dinheiro e de tamanho, testes exigidos |
| [`CONT-003.md`](CONT-003.md) | `catalog:rival_teams` (41) e `catalog:management_profiles` (6), aprovados em 25/12/2026 22:34; invariantes |
| [`PERF-025-RELATORIO.md`](PERF-025-RELATORIO.md) | Folha agregada, conferência só do que mudou, PEND-PERF025-05 e PEND-PERF025-08 |
| [`DEV-026A.md`](DEV-026A.md) | Formato 2, índice, snapshot v6, `validateRestored`, correções da §4.9 |
| IA-001 (Q01) | Mesmas regras para jogador e rivais; perfis. O comportamento é da DEV-025B |
| [`DEV-011.md`](DEV-011.md) §4 | Módulo `rivals`, texto a ajustar (D02) |
| [`DEV-014.md`](DEV-014.md), [`DEV-015.md`](DEV-015.md), [`DEV-016-017.md`](DEV-016-017.md), [`DEV-018.md`](DEV-018.md), [`DEV-021-022.md`](DEV-021-022.md) | Regras puras reutilizadas: economia, comercial, crédito, instalações, contratos e pilotos |
| [`DEV-023-024.md`](DEV-023-024.md) | Seções `people` e `market` v3, a coordenar (§4.3) |
| V020-PLAN (PR nº 60), D-03 e F-01 | Faixas das pessoas iniciais (D13), marcadas [E] |
| Código da `main` em `deb60c9` | Contratos atuais; ensaio da §4.10 |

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
| `core/domain/people/people_section.gd`, `people_slice.gd`, `team_people.gd`; `modules/people/people_module.gd`, `people_queries.gd` | `teamId` no contrato, migração, conferência por equipe, consultas só da equipe do jogador |
| `core/domain/economy/delinquency.gd` | A conferência aceita equipe cuja insolvência não encerra a carreira (§4.6) |
| `core/domain/career/snapshot_limits.gd` | Teto por seção (§4.8) |
| `core/application/career/career_session.gd` | Só a lista `INTERNAL_EVENTS` ganha `rivals.people_generated` |
| `core/domain/career/career_creation.gd` | Nome de rival recusado na criação, se aprovada a E-05 |
| `modules/calendar/calendar_module.gd`, `ui/composition/production_modules.gd` | `rivals` antes de `calendar`, com `next_due` |
| `localization/pt_br.gd`, `en.gd` | Perfis, situações e recusas |
| `tests/…/test_dev025a_*`, `tests/fixtures/modules/rivals_lab.gd` | Testes e laboratório |
| `docs/entregas/DEV-011.md` §4, `CONTRATOS-TECNICOS.md`, `SALVAMENTOS.md`, `CATALOGOS.md`, `ESTADO-DA-CARREIRA.md`, `REFERENCIAS-EXTERNAS.md` | Contratos; texto do `rivals` conforme a D02 |

**Proibido:** `simulation/`; `application_session.gd`; `module_transaction.gd`; `LEDGER_KEYS`; os valores da CONT-003; alterar os sorteios existentes do mercado e do comercial; copiar uma regra econômica para dentro de `rivals` em vez de chamar a existente.

**Texto da DEV-011 §4 (D02).** Onde está "o `rivals` decide, mas executa pelos comandos dos demais", passa a: "as pessoas e as propostas das rivais ficam em `people` e `market`; dinheiro, obrigações, patrocínios, crédito e instalações ficam na seção `rivals` e usam as mesmas regras puras e os mesmos catálogos do jogador".

## 4. Projeto

### 4.1 Catálogos

- `rival_teams` e `management_profiles` seguem os campos e as invariantes da CONT-003. Os parâmetros de decisão da IA-001 (A10) **não** entram: são da DEV-025B.
- O ID `rival_team:<slug>` é **permanente**: aparece em saves. Rival retirada de um catálogo futuro continua registrada, com `status` próprio.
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

- As três subseções têm a **mesma forma** das seções do jogador. É isso que permite chamar as mesmas regras puras sem adaptação.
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
| `people:staff`, `drivers`, `payroll`, `capacity`, `hiring` | todos os contratados e livres | só a equipe do jogador e os livres. Pessoa de rival não aparece como livre, e proposta a ela é recusada até a DEV-025B |

- **Versão.** A próxima da seção: 3, ou 4 se a DEV-023+024 já tiver usado a 3.
- **Migração.** Acrescenta `teamId` a cada contrato, copiado da última entrada `hired` do histórico da pessoa, porque o migrador não recebe o estado da carreira. Dado malformado segue adiante e é recusado na validação, como na migração da DEV-019.
- **Entrada das pessoas.** `people` assina `rivals.people_generated` e guarda pessoas, papéis e contratos de uma vez. Uma segunda geração é recusada. O evento leva atributos internos, então entra em `INTERNAL_EVENTS` e nunca sai da sessão.
- As listas continuam em ordem de ID: as pessoas das rivais são criadas depois das do mercado.

### 4.4 Geração

**Quando.** Em `career.team_created`, na ordem dos módulos `… people → market → (academy) → rivals → calendar`: o mercado livre é gerado antes e não muda.

**Sorteio próprio.** `market_stream.gd` com o propósito `rivals`, guardado na seção. Mesma semente, mesmo mundo; os sorteios do mercado e do comercial ficam idênticos aos de hoje.

**Para cada equipe, na ordem do catálogo:**
1. **Capital.** Valor do perfil do investidor na categoria, como linha `investor_capital`.
2. **Instalações.** As quatro obrigatórias, os dois centros e, na formadora, o centro de treinamento, no nível mínimo da categoria. O custo é a soma das obras de cada nível, lançada como `facility_purchase` e guardada nível a nível em `levelCosts`, para a venda valer o mesmo que valeria para o jogador.
3. **Transmissão e patrocínios.** As ofertas de abertura saem de `team_commercial.open`; a rival assina a primeira de cada um dos sete espaços por `accept` (E-01) e recebe a assinatura e a parcela do mês. Os 60 patrocinadores se repetem entre equipes: a exclusividade da regra atual é dentro de cada equipe.
4. **Funcionários.** Vagas de cada instalação × ocupação do perfil, **arredondadas para cima por instalação**. Entre as funções que dividem as vagas, repartição igual, com a sobra para a primeira na ordem do catálogo. Faixa sorteada pelos pesos da categoria. Pessoa por `market_generation.person`, idade de 22 a 60; salário de referência da faixa.
5. **Pilotos.** Dois titulares e dois reservas. Atributos, potencial, desvios e idade pelas funções já usadas no mercado; salário da faixa, com 40% para o reserva.
6. **Contratos de trabalho.** Início no dia do nascimento; fim conforme a E-02.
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

**Tudo ou nada.** Qualquer falha desfaz a criação inteira. Capital insuficiente é defeito de conteúdo, barrado por invariante do catálogo e por teste.

### 4.5 Carreiras já salvas (D15)

- `initialSection`: equipe já criada e carreira em andamento → `bornsAt` = 0h do dia seguinte; em 31/12, carreira encerrada ou equipe ainda não criada → nulo.
- `rivals:next_due` devolve `bornsAt` na fase `income`, a primeira do dia. Assim, um nascimento no dia 1 ainda registra a manutenção daquele dia, como faz a DEV-018.
- O nascimento é o da §4.4, com a data do dia. Folha e manutenção começam nessa data; patrocínios valem pelos meses que faltam, pela regra da oferta. Capital e transmissão: E-04.
- **A transmissão é recebida dentro do próprio nascimento.** Agendá-la para o mesmo instante e a mesma fase faria o calendário recusar o turno (`due_in_past`).
- O nascimento não para o turno e nada muda no dinheiro, nas pessoas ou nos sorteios do jogador.

### 4.6 Vencimentos

- `rivals:next_due` devolve a menor posição pendente entre as 41, com uma chave só e `mandatory` sempre falso: **rival nunca para o turno do jogador**.
- Em `calendar.due`, o módulo processa numa única transação todas as rivais com vencimento naquele instante e fase, em ordem de catálogo: `team_commercial.collect` na fase `income`; `team_economy.process_due` nas demais. Um evento por equipe esbarraria no limite de 1.024 por comando; nenhum é publicado.
- Equipe sem vencimento mantém a mesma referência, para valer a conferência incremental da PERF-025. Escrever sempre por troca de campo, nunca dentro do que já está selado.
- **Folha em bloco (D06).** Cada classe é paga inteira ou fica vencida inteira. A parcela vencida não é recalculada quando alguém sai.
- **Atraso.** Vale a mesma regra: vencida, crise aos 90 dias, insolvência aos 120. Na rival, a insolvência **não encerra a carreira do jogador**: o efeito `endsCareer` é ignorado e a equipe continua em crise até a reestruturação da D11, na DEV-025B. Hoje `Delinquency.check` recusaria uma rival da Bronze vencida há mais de 120 dias; ela passa a receber a informação de que aquela equipe não encerra a carreira. Para o jogador, nada muda.
- **Na prática, nenhuma rival atrasa nesta entrega.** No ensaio, mesmo sem nenhum patrocínio, a mais pobre termina a temporada com cerca de US$ 7 milhões na Bronze, 19 na Silver e 55 na Gold. O atraso é testado com equipe sintética.

### 4.7 Troca da folha no dia 1 (PEND-PERF025-08)

O risco: a folha agregada só gera parcelas **depois** do instante atual. Refeita às 0h do dia 1, antes da fase `payroll`, a parcela daquele dia sumiria sem ser paga.

`rival_payroll.replace(team, contracts, now)` segue a solução já usada na manutenção (`Upkeep.change`):
1. se a posição atual é dia 1, 0h, antes da fase `payroll`, a parcela de hoje é **mantida com o valor registrado**;
2. as parcelas futuras são recalculadas pelos contratos vigentes;
3. classe que ficou sem contrato: só a parcela de hoje, se houver; senão, cancela o compromisso;
4. vencidas não mudam (D06).

A parte imediata de quem entra é cobrada uma vez, na contratação. Nesta entrega a função não tem chamador em produção, porque o elenco das rivais não muda; fica pronta e testada para a DEV-025B.

### 4.8 Tetos e conferência ao abrir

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

A conta inclui os campos novos de piloto da DEV-023+024 e não inclui histórico nem jovens. Daí a E-07.

**Conferência da seção `rivals`:**
- 41 equipes do catálogo, sem repetição e na ordem, ou nenhuma; `bornAt` e `bornsAt` coerentes com isso;
- subseções aprovadas pelos validadores que já existem, chamados com os dados da equipe;
- caixa não negativo e igual à soma do razão; `investor_capital` única e igual ao capital gravado; `facility_purchase` igual à soma de `levelCosts` e obras; `broadcast_income` no máximo uma por temporada; `sponsor_income` da temporada igual à assinatura mais as parcelas já pagas dos contratos. Essas somas fazem, no razão resumido, o papel das referências por lançamento da DEV-026A §4.9;
- IDs únicos na seção e em relação às instalações do jogador.

**`validateRestored` de `rivals`**, que consulta `people`: funcionários de cada rival dentro das vagas; elenco dentro do limite; folha futura de cada classe igual à soma dos contratos. Contrato em `people` de rival que ainda não nasceu é recusado.

Cada recusa tem motivo próprio e classifica o save como corrompido. Save de versão futura continua incompatível, pelo índice da DEV-026A. O snapshot fica no v6 e o formato, no 2: mudam só as seções.

### 4.9 Consultas públicas

| Consulta | Devolve |
| --- | --- |
| `rivals:teams {categoryId}` | ID, nome, país, cores, símbolo, pintura, perfil de administração e reputação |
| `rivals:team {teamId}` | O mesmo, histórico curto, os quatro pilotos (nome, idade, papel e atributos com desvio de até 5 pontos) e `financialStatus` |

- `financialStatus` (saudável, atenção ou crise) só existe para a categoria do jogador; nas outras vem nulo (D20). Definição na E-06.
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

## 5. Aceite

| ID | Critério |
| --- | --- |
| A01 | Catálogos iguais à CONT-003, com invariantes; contagem de testes e adaptações listadas |
| A02 | 41 rivais (15/14/12), 2.072 funcionários e 164 pilotos, com a tabela da §4.4 exata |
| A03 | Mesma semente, mesmo mundo; mercado livre, ofertas e dinheiro do jogador idênticos aos de uma carreira sem rivais |
| A04 | Todo centavo tem origem: caixa igual à soma do razão em cada equipe, em todos os meses |
| A05 | Rival e jogador na mesma situação terminam cada mês com os mesmos totais por tipo, em centavos |
| A06 | Um ano com 42 equipes, reproduzível, sem rival parar o turno e sem atraso |
| A07 | Folha paga ou vencida em bloco; troca no dia 1 não perde nem repete parcela |
| A08 | Vagas, elenco e contrato único conferidos por equipe; consultas do jogador inalteradas |
| A09 | Save antigo abre e as rivais nascem às 0h do dia seguinte; em 31/12, não nascem; salvar e reabrir em cada mês dá o mesmo estado |
| A10 | Tetos de 300 mil só em `people` e `rivals`; as duas condições da D04 cumpridas |
| A11 | Adulterações da §4.8 recusadas como corrompidas, com motivo próprio |
| A12 | Nenhuma informação oculta em consulta, evento público ou mensagem |
| A13 | Metas da §4.10 medidas e registradas; suíte completa local (OPS-CI-02) |

## 6. Testes

| ID | Tipo | Conteúdo |
| --- | --- | --- |
| T01 | Unidade | Catálogos: contagens, perfis, investidores, cores, nomes, pesos somando 100%, capital cobrindo a abertura |
| T02 | Unidade | Geração: quadro por perfil, arredondamento por instalação, repartição entre funções, faixas nos limites do sorteio, reserva com piso |
| T03 | Unidade | Razão resumido: soma por mês e tipo, fechamento anual, teto de gastos igual ao do razão completo |
| T04 | Unidade | Folha: soma por classe; pagamento e atraso em bloco; troca no dia 1 antes e depois de `payroll`, em outro dia, em 31/12, com classe esvaziada e com vencida |
| T05 | Unidade | `people`: migração do contrato, vagas e elenco por equipe, histórico, contrato duplo entre equipes, segunda geração |
| T06 | Integração | **Equivalência:** mesma equipe pelos módulos do jogador e como rival; mesmos totais mensais por tipo e mesmo caixa |
| T07 | Integração | Um ano com 41 rivais, duas vezes: mesmo hash; turnos parados iguais aos da carreira sem rivais |
| T08 | Integração | Insolvência de rival sintética com vencimento anterior a 2/9: chega aos 120 dias, a carreira continua e o save abre |
| T09 | Integração | Saves de cada versão admitida: nascimento no dia seguinte, no meio do mês, no dia 1 e em dezembro; 31/12; carreira encerrada; rascunho sem equipe |
| T10 | Integração | Salvar e reabrir nos 12 meses; adulterações, uma por regra da §4.8 |
| T11 | Integração | Varredura das consultas, eventos e mensagens atrás de valor interno; categoria alheia sem situação financeira |
| T12 | Integração | Tetos: no limite, um acima, seção desconhecida; save adulterado em até 5 s; mundo no máximo da política |
| T13 | Desempenho | Metas da §4.10, com a composição de produção |

**Mutações**, todas devem ser detectadas: M1 ocupação arredondada sobre o total, e não por instalação; M2 reserva na mesma faixa do titular; M3 sorteio do mercado usado pelas rivais; M4 folha paga em parte; M5 parcela do dia 1 perdida na troca; M6 parcela do dia 1 repetida; M7 rival parando o turno; M8 insolvência de rival encerrando a carreira; M9 elenco somado entre equipes; M10 pessoa de rival listada como livre; M11 folha da rival cobrada do jogador; M12 capital sem lançamento; M13 transmissão recebida duas vezes no nascimento; M14 nascimento em 31/12; M15 situação financeira visível em outra categoria; M16 valor interno no lugar da estimativa; M17 teto de 300 mil em todas as seções; M18 conferência de vagas das rivais desligada; M19 migração com a equipe errada; M20 evento da geração fora de `INTERNAL_EVENTS`.

## 7. Riscos

| Risco | Mitigação |
| --- | --- |
| Rivais paradas até a DEV-025B: pagam, mas não reagem | E-08: sem APK entre as duas |
| Caixa das rivais cresce sem corrida nem logística (LEV §5.3) | Declarado; não prova equilíbrio, que só se avalia na 0.4.0 |
| Regra do jogador copiada e divergente | Chamar as mesmas funções; T06 compara centavo a centavo |
| `people` passa a ter duas naturezas de equipe | Consulta por equipe em um só lugar; M9 a M11 |
| Tempo da criação da equipe | Meta e medição; pedido de ID em bloco só com autorização |
| Conflito com a DEV-023+024 em `people`, catálogo e composição | Quem integrar depois sobe a versão e adapta a migração (§4.1 e §4.3) |
| Suíte perto do limite de tempo | Mundo gerado uma vez por arquivo de teste |

## 8. Pendências

- **PEND-025A-01:** ordem entre a DEV-025A e a DEV-023+024. A ordem aprovada não diz qual vem primeiro; muda só números de versão e a migração.
- **PEND-025A-02:** na DEV-025B, chamar `rival_payroll.replace` em toda entrada e saída, ligar crédito e D11, e revalidar `loans`.
- **PEND-025A-03:** transferência entre equipes usa `TRANSFERRED`, ainda fora do save (DEV-025B).
- **PEND-025A-04:** fechamento anual do razão e renovação dos contratos na virada (Q02).
- **PEND-CONT003-01** e **PEND-LEV025-01** continuam como estão.
- Esta entrega resolve a **PEND-PERF025-05** e prepara a solução da **PEND-PERF025-08**, que se encerra na DEV-025B.

## 9. Revisão complementar

Revisão documental por FEM-CCD, contra o código da `main` em `deb60c9`. Sem alteração de código: `code-review` não se aplica, e a suíte não foi executada. Pacote CCGS 1.3.0 não lido (zip indisponível nesta sessão; limitação registrada). Quadro de funcionários, dinheiro, IDs e valores conferidos por ensaio descartável com as regras puras reais, com contratos de 1 a 3 temporadas; o fim do contrato não altera nenhum desses números. A tabela de crescimento da §4.8 é cálculo, não medição.

A auditoria deve ser feita por outra pessoa que não o FEM-CCD, autor deste texto.

## 10. Decisões do criador

### 10.1 Já aprovadas

LEV-025, 25/12/2026 21:14 e 21:18: D01 a D21. Aplicam-se aqui D01 a D04, D06 a D10, D12, D13, D15 e D20. Ficam para a DEV-025B a D05, a D11, a D16 a D19 e a D21. CONT-003, 25/12/2026 22:34: catálogo inteiro.

### 10.2 As que faltam

| ID | Pergunta | Recomendação | Alternativa |
| --- | --- | --- | --- |
| **E-01** | Com quantos patrocínios a rival nasce? | **Os sete espaços assinados**, com ofertas da mesma regra do jogador. É a conta que a LEV-025 §5.3 usou, e as equipes já têm história | Nenhum: a rival assina na primeira decisão da DEV-025B. Também cabe no caixa |
| **E-02** | Quando acabam os contratos iniciais? | **Sorteio igual entre 1 e 5 temporadas**, os limites já aprovados. Cerca de um quinto vence por ano, sem esvaziar as equipes de uma vez | Todos com a mesma duração |
| **E-03** | Quem faz nascer as rivais nas carreiras antigas? A **D15** põe o nascimento na regra das rivais; a **DEV-026A §2** o deixou para a DEV-026B. São textos divergentes | **DEV-025A faz nascer**, porque o módulo novo já precisa dizer o que fazer com um save antigo; a DEV-026B fica com amostras reais e a medição final. Ajustar uma linha da DEV-026A | Só a DEV-026B; até lá, carreira antiga fica sem rivais |
| **E-04** | Rival que nasce no meio do ano, em carreira antiga, recebe o quê? | **Capital e transmissão inteiros**; patrocínio, folha e manutenção só dos meses que faltam. Mundo equivalente, não idêntico (D15) | Descontar os meses passados do capital e da transmissão |
| **E-05** | O jogador pode dar à equipe o nome de uma rival? | **Não, em carreira nova**: recusa clara na criação, sem diferenciar maiúsculas. Carreira já salva com nome igual continua abrindo | Permitir |
| **E-06** | O que é saudável, atenção e crise (D20)? | **Crise:** dívida vencida há 90 dias ou mais, o limite já aprovado. **Atenção:** qualquer dívida vencida, ou caixa menor que as obrigações até 31/12. **Saudável:** o resto | Outro limite, com número novo |
| **E-07** | Quantos centros de pesquisa uma rival pode ter na 0.2.0? Sem limite, o mundo pode passar dos 300 mil valores e **não salvar mais** (§4.8) | **No máximo quatro**, somado ao limite de dois níveis da D05. Chega a 239 mil e deixa folga. Aplicado na DEV-025B e testado aqui | Cinco (269 mil, pouca folga), ou teto técnico maior |
| **E-08** | Pode sair APK com a DEV-025A e sem a DEV-025B? | **Não.** Integra na `main`, mas a versão para jogar espera a DEV-025B | APK só de medição, sem distribuição |
| **E-09** | As faixas iniciais são cota exata ou sorteio? | **Sorteio com os pesos da D13**: com 4 pilotos e 13 funcionários, cota exata não fecha, e cada carreira fica diferente | Cota por categoria, igual em toda carreira |
