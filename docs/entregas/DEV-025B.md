# DEV-025B — Comportamento das 41 equipes rivais

**Revisão 1.2 · 27/12/2026 · Claude Code (FEM-CCD) · Motorsport Empire · Fórmula Empire (en: Formula Empire)**

**Especificado, não implementado.** Ordem aprovada: CONT-003 → DEV-026A → DEV-025A → **DEV-025B** → DEV-026B. A implementação depende da DEV-025A integrada em código, da auditoria deste texto, da R-16 e da R-17 (§10.2) e de nova autorização.

**Revisão 1.2:** aplica A1 a A3 da conferência do Code 4 (parecer favorável com ajustes): compensação conferível no save (§4.13), potencial de piloto contratado fora das telas e da decisão (§§4.4 e 4.7) e jovem contratado com pedido pendente (§§4.10 e 4.11). Registra a aprovação de R-01 a R-15.

**Revisão 1.1:** aplica o parecer do Code 4 sobre a rev. 1.0 (PR nº 196): B1 a B5 e C1 a C13, todos aceitos. Mudam a troca de eventos (§4.6), a transferência (§4.7), a saída da recuperação (§4.8), a prioridade do jovem e os avisos (§4.10 e §4.11) e o save (§4.13). O patrocínio passou à §4.12 e o desempenho à §4.14. Nenhuma decisão R foi tomada por este texto.

**Em uma frase:** no dia 1 de cada mês, cada rival olha o próprio caixa e decide se contrata, constrói, financia um jovem ou se recupera de uma dívida, pelas mesmas regras do jogador.

## 0. Fontes

| Fonte | Uso |
| --- | --- |
| [`LEV-025.md`](../analises/LEV-025.md) §§5, 8 e 10 | D05, D11, D16 a D19 e D21; testes exigidos |
| [`DEV-025A.md`](DEV-025A.md) | Seção `rivals`, folha agregada, `rival_payroll.replace`, conferências, E-01, E-06, E-07 e pendências -02, -03 e -05 a -08 |
| [`IA-001.md`](IA-001.md) §§3 a 5 | Perfis, revisão mensal, revalidação, exceções e invariantes; Q01 |
| [`DEV-021C.md`](DEV-021C.md) §4.7 | Rescisão com conta vencida |
| [`DEV-021-022.md`](DEV-021-022.md) §§4.3 a 4.5 | Proposta, multa e transferência pura (J6) |
| [`DEV-023-024.md`](DEV-023-024.md) §§4.3 a 4.7 | Academia, prioridade de sete dias e compensação |
| [`DEV-016-017.md`](DEV-016-017.md), [`DEV-018.md`](DEV-018.md), [`DEV-019-020.md`](DEV-019-020.md) | Crédito, atraso, obras, venda e disputa de propostas |
| GDD-CONSOLIDADO §13C.1; REGISTRO 025.08 a 025.17, 025.28, 029A.31, 029B.22 a 029B.25, 029D.07, 029D.08, 029D.20 e 031A.10 | Regras de jogo |
| V020-PLANO-TECNICO (PR nº 60), G-05 a G-08 | Origem da política por perfil e da imperfeição |
| Código da `main` em `2e4168a`, já com a DEV-021C | Contratos atuais |

## 1. Objetivo

Fazer as 41 rivais administrarem as equipes na 0.2.0 (Q01): disputar profissionais, crescer com limite, usar a academia e sair de crise, sem dinheiro sem origem, sem informação que o jogador não tenha e sem ajuda para aproximar ou afastar o jogador.

## 2. Escopo

**Inclui**
- revisão mensal das 41 no dia 1 (D16), com reserva de caixa, prioridade do perfil e imperfeição (D05 e D19);
- mercado disputado: propostas das rivais, reposição mensal dos livres (D17) e desempate (PEND-025A-06);
- contratação de quem já tem equipe, nos dois sentidos, com multa e limite de perdas (D18);
- obras das rivais, até dois níveis acima do mínimo e quatro centros de pesquisa (D05 e E-07);
- atraso, crédito, venda, rescisão e reestruturação (D11);
- academia das formadoras, prioridade de sete dias e compensação entre equipes (D21);
- seções estendidas, migrações e conferências ao abrir;
- comandos, consultas e avisos de que o jogador precisa para agir sobre isso, com o mecanismo que para o turno (§4.11).

**Exclui**
- telas (DEV-028, DEV-029 e DEV-030B);
- corrida, viagem, pneus, peças, projetos e marketing;
- virada de temporada, promoção, renovação de contratos e fechamento anual (Q02);
- pacote financeiro A2, A3, A7 e A10 da IA-001: o criador decidiu, em 21/12/2026, não adotá-lo como está. A reserva usada aqui é a da D05;
- competência dos profissionais na qualidade da decisão (0.3.0, D19);
- troca de uma pessoa por outra numa confirmação só (T-10).

## 3. Arquivos

| Arquivo | Mudança |
| --- | --- |
| `data/catalogs/v2/rival_decision_rules.json` (novo); `manifest.json`, `catalog_schema.gd`, `catalog_content_rules.gd` | Parâmetros da §4.1 e invariantes; próxima versão livre do conjunto |
| `core/domain/rivals/rival_review.gd` (novo) | Revisão mensal pura de uma equipe |
| `core/domain/rivals/rival_budget.gd` (novo) | Custo fixo, reserva e disponível |
| `core/domain/rivals/rival_hiring.gd`, `rival_works.gd`, `rival_academy.gd` (novos) | Opções e escolha de pessoa, obra e jovem |
| `core/domain/rivals/rival_recovery.gd` (novo) | Medidas de recuperação e reestruturação |
| `core/domain/rivals/rivals_section.gd`, `rival_team.gd`, `rival_slice.gd`, `rival_payroll.gd` | Versão 2, migração, conferências e efeitos novos; quem chama `replace` |
| `modules/rivals/rivals_module.gd`, `rivals_queries.gd` | Fases `monthly_decision` e `notice`, eventos e consultas |
| `core/domain/market/market_section.gd`, `market_slice.gd`, `team_market.gd`, `offer_resolution.gd`; `modules/market/*` | Propostas de várias equipes, contrato atual na disputa, desempate, perdas do mês e avisos |
| `core/domain/market/market_generation.gd`, `driver_generation.gd` | Gerar **por faixa** e quantidade, para a reposição |
| `core/domain/people/people_section.gd`, `transfer.gd`, `team_people.gd`; `modules/people/*` | Transferência ligada, histórico novo, financiadora do jovem e consultas |
| `core/domain/academy/*`, `modules/academy/*` | Prioridade ligada, `academy:release`, dependência do `market`, saída da lista de observação e consulta interna |
| `core/domain/economy/ledger_kinds.gd` | Tipos novos da §4.9 |
| **`modules/economy/economy_module.gd`** | Só `people.income_requested` em `REQUESTS`. Sem isso o jogador não recebe multa nem compensação |
| `core/domain/economy/ledger_references.gd` e a conferência do razão do jogador da DEV-026A §4.9 | Referências dos tipos novos e recusa do tipo só de rival (§4.13) |
| **`ui/composition/production_modules.gd`** | Recortes novos do catálogo para `rivals` e `market` |
| `core/application/career/career_session.gd` | Mais itens em `INTERNAL_EVENTS` e `INTERNAL_QUERIES` |
| Textos em `localization/modules/<id>/` (DEV-027A §4.3): propostas e avisos em `market`, academia em `academy`, lançamentos em `economy`. Se a parte 2 da DEV-027A ainda não estiver no código, em `APP`, e ela os leva depois | Motivos e avisos novos, pt-BR e en |
| `tests/…/test_dev025b_*`; `CONTRATOS-TECNICOS.md`, `SALVAMENTOS.md`, `CATALOGOS.md`, `ESTADO-DA-CARREIRA.md`, `REFERENCIAS-EXTERNAS.md` | Testes e contratos |

**Proibido:** `simulation/`; `application_session.gd`; `module_transaction.gd`; `LEDGER_KEYS`; copiar regra econômica para dentro de `rivals`; ler valor interno ou potencial exato de pessoa, proposta do jogador ou caixa de outra equipe para decidir; qualquer peso, exceção ou sorteio que dependa de a equipe ser a do jogador, salvo a posição fixa no desempate (§4.6); mudar a regra de resposta ao jogador quando nenhuma rival disputa com ele.

## 4. Projeto

### 4.1 Catálogo `rival_decision_rules:standard`

Tudo marcado [E], para ajuste depois de simulado. O que já existe noutro catálogo (multa, juros, prazos, níveis, vagas, ocupação do perfil, faixas) não se repete.

| Parâmetro | Valor | Origem |
| --- | --- | --- |
| Reserva, em meses de custo fixo | conservadora 6; equilibrada, comercial e formadora 4; inovadora 3; agressiva 2 | D05 |
| Níveis acima do mínimo da categoria | 2 | D05 |
| Centros de pesquisa por rival | 4, contando o que está em obra | E-07 |
| Propostas por mês | 1 a funcionário e 1 a piloto | D05 |
| Obras em andamento por equipe | 1 | D05 |
| Fator de imperfeição | 9.000 a 11.000 bp | D19 |
| Perdas por equipe e por mês | 1 pessoa | D18 |
| Reposição | até 15 funcionários por função e 30 pilotos **no total**, sem passar de 3 e 6 por faixa | D17 |
| Dívida reestruturada | 12 parcelas, 100 bp ao mês | D11 |
| Jovens por rival | 1, só no perfil formadora | D21 |
| Prioridade de obra; salário e duração oferecidos | §§4.4 e 4.5 | R-02 e R-04 |

### 4.2 Quando e em que ordem

**No dia 1, às 0h:**

| Fase | O que acontece |
| --- | --- |
| `income` a `installment` | Recebimentos e pagamentos das 42 equipes (DEV-025A) |
| `construction` | Obras concluídas |
| **`monthly_decision`** | **As 41 rivais decidem, em ordem de catálogo** |
| `notice` | Respostas que vencem ali, depois reposição dos livres (R-08), treino da academia, avisos e marcos de atraso |

- As propostas enviadas pelas rivais no dia 1 são respondidas à 0h do dia 2, na fase `notice`, junto com as do jogador que vencerem ali (D16). A única exceção é a do jovem financiado pelo jogador (§4.10). O mercado não tem uma vez das rivais e outra do jogador.
- Uma única transação para as 41. `rivals:next_due` ganha a posição da revisão e a do treino, com `mandatory` falso: **decisão de rival nunca para o turno**. Só param os dois avisos ao jogador da §4.11.
- **Primeira revisão:** o dia 1 seguinte ao nascimento. Numa carreira nova, 1º de fevereiro; o jogador tem janeiro inteiro sem concorrência.
- **A revisão usa uma fotografia do mercado,** a mesma para as 41, tirada antes da primeira decidir. Ser a primeira do catálogo não dá vantagem; quem disputa a mesma pessoa é resolvido pela regra comum no dia 2.
- **Revalidação (IA-001).** Antes de executar, a ordem é conferida de novo pelas regras puras. Ela pode ser executada ou cancelada, nunca trocada por outra nem ampliada. Cancelada, a equipe espera o mês seguinte.
- **Fora do dia 1** só acontece o que já está na lista fechada da IA-001: pagar o que vence e as medidas de recuperação. A reestruturação dos 120 dias (§4.8) é uma delas. Nada se acrescenta à lista.
- Cada ordem tem valor máximo e motivo, publicados no evento interno `rivals.month_decided`, para teste. Não vão para o save nem para a tela.

### 4.3 Quanto a rival pode gastar

- **Custo fixo** = folha mensal vigente + manutenção mensal + parcela mensal de empréstimo ou dívida.
- **Disponível** = caixa livre da regra comum (caixa menos tudo o que já está comprometido até 31/12) − meses de reserva do perfil × custo fixo (R-01).
- Receita de patrocínio ainda não recebida não entra (INV-02).
- **Exceção, elenco 2 + 2 (B3):** para completar o elenco, a contratação de piloto é conferida só contra o **caixa livre**, sem descontar a reserva. É a ordem da D05: elenco no primeiro lugar, reserva no segundo. Vale também em recuperação.
- O custo conferido é o total até 31/12: na contratação, folha e multa; na obra, preço, manutenção e folha das vagas que o perfil vai ocupar; no jovem, as mensalidades.
- O teto de gastos vale como para o jogador.

**Ordem da revisão (D05):** 1) havendo vencida ou recuperação em curso, só a §4.8, que inclui o elenco quando não há vencida; 2) completar o elenco 2 + 2; 3) repor funcionário que saiu ou ocupar vaga nova; 4) prioridade do perfil: obra e, na formadora, jovem **antes** da obra. Cada decisão diminui o disponível da seguinte.

**A reserva quase não limita na 0.2.0.** Conta feita com os catálogos: na Bronze, uma formadora com o menor capital de investidor teria em fevereiro cerca de US$ 8 milhões disponíveis, já descontada a reserva, e a obra mais cara permitida custa US$ 1,8 milhão. Sem corrida, viagem nem projeto, sobra dinheiro em todas as categorias. Quem segura o crescimento é a regra da §4.5, não o caixa.

### 4.4 Contratações

**Qual vaga.** Piloto: o papel que falta, titular antes de reserva. Funcionário: a função com a maior falta em relação ao quadro-alvo (vagas × ocupação do perfil, arredondada por instalação, como na DEV-025A §4.4); empate, a ordem do catálogo. No alvo, não contrata (D05).

**Quem.** Entre os que atendem à vaga e cabem no disponível, ou no caixa livre se for para completar o elenco 2 + 2, a maior avaliação:

| | Avaliação, antes do fator |
| --- | --- |
| Funcionário | Peso da faixa dele na categoria (`rival_world_rules`, D13) |
| Piloto | Peso da faixa × soma dos 16 atributos **estimados**; na formadora, soma também dos potenciais estimados, **só entre livres** |

Multiplica-se por um fator sorteado de 0,90 a 1,10 para cada opção, no RNG de `rivals`, em ordem de ID; empate, menor ID (D19). **Potencial de quem tem contrato (A2).** Nenhuma rival usa o potencial, nem estimado, de piloto contratado por outra equipe, inclusive a do jogador: ele também não o vê (§4.7). A formadora só procura contratados quando nenhum livre serve, então nunca compara uma soma com potencial e outra sem.

A rival usa as mesmas estimativas que o jogador lê, com o mesmo desvio, e o mesmo salário pedido.

**Livre primeiro (R-05).** Só procura quem tem equipe quando nenhum livre atende à vaga. A agressiva é a exceção: compara livres e contratados desde o início.

**Quanto oferece (R-04).** O salário pedido, mais 10% na agressiva. Duração em temporadas: conservadora e comercial 2; equilibrada e agressiva 3; formadora e inovadora 4.

**Elenco completo não muda (R-10).** Nenhuma rival demite piloto para trazer outro melhor.

### 4.5 Obras

- Só com o quadro-alvo completo, nenhuma obra em andamento e nenhuma vencida (R-03).
- Opções: construir instalação que não tem (nível 1) ou subir um nível, até o mínimo da categoria + 2 e o nível máximo do catálogo. Vale para instalação nova também. No máximo quatro centros de pesquisa (E-07).
- **Custo da instalação (C11):** na rival, `facilities[].costCents` é a soma dos níveis (DEV-025A §4.2), e as regras da DEV-018 devolvem zero ali. Quem aplica o efeito em `rival_team.gd` soma o custo do nível na conclusão, subtrai o do nível vendido e retira a instalação quando vende o nível 1.
- Avaliação = peso da tabela × fator da D19. Peso zero nunca é escolhido. Empate: a de menor nível, depois a ordem do catálogo.

| Peso (R-02) | Conserv. | Equilib. | Comercial | Formadora | Inovadora | Agressiva |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Sede | 0 | 3 | 6 | 2 | 1 | 1 |
| Fábrica | 0 | 3 | 2 | 2 | 2 | 4 |
| Garagem | 0 | 3 | 2 | 2 | 1 | 5 |
| Centros de pesquisa | 0 | 3 | 1 | 2 | 6 | 3 |
| Túnel e supercomputador | 0 | 1 | 1 | 0 | 4 | 2 |
| Centro de treinamento | 0 | 0 | 0 | 6 | 0 | 0 |
| Almoxarifado | 0 | 0 | 0 | 0 | 0 | 0 |

A comercial não tem espaço de patrocínio para buscar: os sete nascem vendidos (E-01). A prioridade dela vira a sede, onde trabalha a equipe comercial. O almoxarifado não dá vaga nem efeito na 0.2.0.

**Por que exigir o quadro completo.** Simulação simplificada de fevereiro a dezembro, com as 41 equipes e os catálogos reais, sem disputa por empregados, sem recusa e sem o jogador:

| | Obras no ano | Contratações | Vagas-alvo abertas em dezembro |
| --- | ---: | ---: | ---: |
| **Obra só com o quadro completo** | **cerca de 100** | **cerca de 240** | **58** |
| Sem essa condição | 308 | 263 | 686 |

Sem a condição, a rival constrói todo mês e não consegue ocupar, porque só pode fazer uma proposta por mês. Com ela, cada equipe faz de duas a quatro obras no ano, e a conservadora, nenhuma. Nos dois casos a folga do teto de `people` é grande: 240 contratações somam cerca de 10 mil valores aos 109 mil do nascimento.

### 4.6 Mercado disputado

- **Proposta com dona.** `market.offers` aceita as 42 equipes. `offer_already_pending` passa a valer por equipe. `answers` continua só com as respostas do jogador; a proposta de rival some depois de respondida.
- **O jogador não vê** quem mais disputa a pessoa, e a rival também não vê a proposta dele. `market:offers` hoje devolve a lista inteira da seção, e `market:list` marca `offerPending` por ela: as duas passam a filtrar pela equipe do jogador, sem `fromTeamId` nem `priority`. Perdendo, ele recebe `outbid`, como já previsto.
- **Disputa.** Vale a regra atual: 60% salário, 25% reputação, 15% duração, com o fator já sorteado no RNG do `market`. **Desempate (PEND-025A-06):** equipe do jogador primeiro, depois a ordem do catálogo. Essa ordem define também a sequência do sorteio. Empate exato só ocorre com pontuação final idêntica; a posição fixa existe para o resultado ser reproduzível.
- **Dependência entre módulos.** `rivals` consulta `market`, `people` e `academy`; por isso nenhum deles pode consultar `rivals`: seria um ciclo. A troca é por eventos internos, na mesma transação.

**Quando o `market` responde sozinho.** Só se **nenhuma** rival participa do instante. Rival participa como **proponente**, como **equipe atual** da pessoa ou como **financiadora** do jovem. Basta uma participação em qualquer proposta que vence ali, e o instante inteiro passa pelo caminho abaixo, porque caixa, vagas e perdas se acumulam entre as propostas.

| # | Evento interno | De → para | Conteúdo |
| --- | --- | --- | --- |
| E1 | `rivals.offers_requested` | `rivals` → `market` | Propostas do mês: equipe, pessoa, papel, salário, duração e, no jovem financiado, quem o financia e a compensação de hoje. O `market` dá os IDs, guarda e agenda o aviso ao jogador, se couber (§4.11) |
| E2 | `market.answers_due` | `market` → `rivals` | Instante; rivais proponentes, equipes atuais e jovens com financiadora |
| E3 | `rivals.offer_context` | `rivals` → `market` | Por rival proponente: caixa livre, margem do teto, reputação e vagas. Por **equipe atual rival:** reputação. Por jovem financiado: quem financia, ID do financiamento, mensalidades pagas, compensação devida e, se a financiadora é rival e o quer, os termos dela |
| E4 | `market.person_moved` | `market` → `people` e `academy` | Uma contratação em que alguma rival participa: pessoa, origem (ou nenhuma), destino, contrato encerrado, papel, salário, duração, faixa no envio, multa e compensação, com o ID do financiamento e as mensalidades pagas |
| E5 | `people.move_applied` | `people` → `rivals` | O mesmo, com o ID do contrato novo, já gravado |
| E6 | `rivals.termination_requested` | `rivals` → `people` | Equipe, contrato e multa. `people` recalcula a multa e recusa se divergir |
| E7 | `rivals.youth_funded`, `rivals.youth_released` | `rivals` → `people` | Jovem e equipe: preenche ou limpa `rivalFunderId` |
| E8 | `rivals.training_requested` | `rivals` → `people` | O de hoje, com a financiadora rival |
| E9 | `academy.youth_released` | `academy` → `market` | O jogador liberou o jovem ou encerrou o financiamento (§4.10) |

- **Como cada lado aplica.** `rivals`, ao receber E5, trata as duas pontas que forem dele: na origem, `replace` e depois a receita; no destino, multa, compensação e parte imediata, e depois `replace`. Se financiava o jovem, encerra o financiamento e recebe a compensação. A rescisão (E6) é calculada e lançada por `rivals` na própria revisão; o evento só retira o contrato de `people`.
- **Dinheiro do jogador.** Sai de `people`, por pedidos ao `economy`: `charge_requested` e `obligation_requested`, que já existem; `obligation_cancelled` da folha de quem saiu; e **`people.income_requested`**, novo, para `transfer_income` e `academy_compensation_income`. A `academy` não pede receita: ao ouvir E4, só encerra o financiamento, como hoje. Uma origem só para o dinheiro evita pagar duas vezes.
- **Contratação do jogador sem rival nenhuma** continua em `market.person_hired`, igual à de hoje. Nenhuma contratação de rival usa esse evento: ele sai da sessão com o salário, e a DEV-025A §4.9 e o A12 dela proíbem (C2). O E4 vale também quando o jogador contrata de uma rival, porque leva dados dela.
- E1 a E9 entram em `INTERNAL_EVENTS`.
- **Consultas internas novas,** em `INTERNAL_QUERIES`: `people:bidding {personIds}`, com o que o `market` precisa de cada pessoa disputada (pedido, faixa, vaga, equipe atual, contrato, salário, temporadas que faltam, multa de hoje e `rivalFunderId`); e `academy:funding_terms {personIds}`, com ID, valor pago e compensação do que o jogador financia. `people:hiring` não muda, porque é pública.
- **Reposição (D17, R-08).** Na fase `notice` do dia 1, **depois** da revisão e das respostas daquele instante; quem acabou de ser contratado não conta mais como livre. Passa pelas faixas na ordem do catálogo e completa cada uma até o tamanho da geração inicial (3 por função e faixa; 6 pilotos por faixa), **parando no total da D17: 15 por função e 30 pilotos** (C4). Assim, livres que sobram numa faixa por rescisão reduzem o que entra nas outras. Mesmo gerador; ninguém é retirado da lista. Quem entra é visto por todos ao mesmo tempo, mas as rivais só decidem no mês seguinte.
- A próxima reposição fica guardada em `nextReplenishAt` (C5) e entra em `market:next_due`, sem parar o turno.

### 4.7 Contratar quem já tem equipe (D18)

**Quando vale.** Funcionário ou piloto com contrato em outra equipe, inclusive a do jogador. Cada equipe perde no máximo uma pessoa por mês, contado pela data da resposta. O `market` guarda as perdas do mês em `losses`. Jovem financiado não conta: ele não tem contrato.

**A situação do envio é a que vale (C1).** A proposta guarda em `fromTeamId` a equipe em que a pessoa estava, ou nulo se estava livre. Na resposta:

| No envio | Na resposta | Resultado |
| --- | --- | --- |
| Livre | Livre | Regra atual |
| Livre | Contratada por alguém | `person_unavailable`, como hoje. Ninguém leva, com multa, quem foi contratado na véspera |
| Na equipe A | Na equipe A | Disputa com o contrato atual |
| Na equipe A | Livre, porque rescindiu | Regra dos livres, sem multa |
| Na equipe A | Em outra equipe | `person_unavailable` |

**A pessoa escolhe (R-06).** O contrato atual entra na disputa como se fosse uma proposta: salário atual, reputação da equipe atual e temporadas que faltam, contando a corrente, com o mesmo fator sorteado. Ela só muda se uma proposta vencer; em empate, fica. A reputação vem do estado-base, se a equipe é a do jogador, ou do E3, se é rival. A proposta precisa cobrir o salário pedido da faixa.

**Adaptação de `transfer.resolve` (C3).** Ela foi escrita e testada para **duas** seções separadas, e com a mesma seção dos dois lados recusa por `person_unavailable`. Desde a DEV-025A todas as pessoas ficam numa seção só. Passa a receber uma seção e as duas equipes: retira o contrato antigo, grava o histórico e cria o novo numa única cópia, sem mover a pessoa de lista. `hire` se divide em duas partes: a que grava o contrato, comum; e a conferência de vagas pelas instalações, que só roda para a equipe do jogador. As vagas da rival são conferidas antes, no `market`, com os números do E3, e de novo por `rivals` ao receber o E5. O elenco é conferido por equipe. Os casos de teste da J6 continuam, com a forma nova.

**A troca,** na resposta e tudo ou nada:
1. multa de 25% do restante, calculada **no instante da resposta**;
2. a equipe nova paga `transfer_fee` e a parte imediata do contrato novo, e as duas entram na conferência de caixa livre; a anterior recebe `transfer_income`;
3. na equipe de origem, a folha pendente do contrato é cancelada (jogador) ou a classe é recalculada por `replace` (rival), **antes** de receber a multa;
4. a pessoa fica com um contrato só, e o histórico ganha `transferred` (PEND-025A-03).

Salário vencido continua devido pela equipe anterior. Se duas propostas do mesmo instante levariam duas pessoas da mesma equipe, vale a primeira por ID; a outra é recusada.

**Do lado do jogador:**
- `market:targets {teamId}` lista as pessoas de uma rival: nome, função ou papel, faixa, idade, salário pedido e, no piloto, a estimativa do valor **atual** dos atributos. São os campos que `market:list` mostra dos livres, **menos o potencial estimado** (A2): a DEV-025A §4.9 proíbe que o potencial de piloto de rival saia, e a R-07 só abriu exceção para faixa e multa. A tela de equipes da DEV-028B §4.7 também o esconde.
- `market:quote` mostra também a multa que ele pagaria. As rivais usam a mesma cotação.
- **Exceção expressa à DEV-025A §4.9 (R-07; C13).** Ela proíbe que saiam salário e faixa exata das pessoas de rivais. Saem dois dados: a **faixa**, porque o salário pedido já a revela, e a **multa**, que permite estimar o salário. Continuam sem sair: salário atual, contrato, valor interno, potencial exato **ou estimado** e o resto da lista de lá.
- **`people:identify`** (DEV-030A §4.4) passa a responder por **qualquer** pessoa, com nome e função, sem equipe nem salário. O ajuste da DEV-025A, que tratava pessoa de rival como inexistente, perde o motivo, porque `market:targets` mostra esses nomes. Sem isso, quem o jogador disputasse apareceria como "—". Jovem entra também.
- `market:offer` passa a aceitar essas pessoas. Recusas novas: `team_loss_limit` (a equipe já perdeu alguém no mês) e, na resposta, `stayed_with_team`.
- Quando perde alguém, recebe um aviso com nome, equipe nova e multa recebida, que para o turno (R-09), pelo mecanismo da §4.11. Não há contraproposta: a regra comum não a tem.

**Ninguém escolhe o jogador por ser o jogador.** A avaliação não sabe de quem é a pessoa. O T07 mede quantas ele perde em um ano e compara com a média das rivais de reputação e tamanho parecidos.

### 4.8 Atraso, recuperação e reestruturação (D11)

**Quando começa (R-11).** A D11 fala em "na crise", que começa aos 90 dias. Só que a rival decide uma vez por mês: para as contas que vencem no dia 1 de fevereiro em diante, entre os 90 e os 120 dias cabe **uma só** revisão, e a da conta de 1º de fevereiro cai no próprio dia da insolvência. Por isso:

| Situação | O que a rival faz |
| --- | --- |
| Primeira conta vencida | Para todo gasto voluntário. Cancela obra e pode tomar crédito |
| 90 dias (crise) | Além disso, vende e rescinde. Entra em **recuperação** |
| 120 dias | Reestrutura a dívida |

**Medidas, nesta ordem, só até cobrir** o que está vencido e o que vence até o próximo dia 1. Refaz a conta depois de cada uma:
1. cancelar a obra em andamento, que devolve 50%;
2. crédito de 12 meses nas regras comuns, até 30% da receita garantida, se a projeção até 31/12 suportar as parcelas. Vem antes da venda porque custa 1% ao mês, e a venda perde 40% do valor;
3. vender o nível mais alto do que não é obrigatório: túnel, supercomputador, centros de pesquisa do maior para o menor nível, centro de treinamento sem jovem; por fim, níveis do núcleo acima do mínimo. Só nível cujas vagas estejam livres. `CAPACITY_REDUCED` e a manutenção seguem a regra comum;
4. rescindir com funcionário, do maior salário para o menor, quando a folha poupada até 31/12 é maior que a multa, sem baixar de metade das vagas ocupadas. Com conta vencida, a multa segue a DEV-021C: vence no próximo dia 1, sem exigir caixa. Piloto não é rescindido: o elenco 2 + 2 vem primeiro.

Rescisão da rival: `replace` na folha, depois a multa, com o ID do contrato como chave (DEV-021C §4.7), e então o E6, para `people` retirar o contrato e deixar a pessoa livre. A revisão refaz a conta com a lista de contratos já sem ela.

**Aos 120 dias.** No marco, na fase `notice`, depois da última tentativa de pagamento:
- as obrigações **vencidas** saem da lista e viram uma dívida única, em 12 parcelas pela fórmula comum do empréstimo, a primeira no próximo dia 1. A pendente, inclusive multa, mantém o vencimento dela;
- nenhum dinheiro entra no caixa;
- reputação −10, pelo evento já ativo `insolvency_not_settled`;
- nenhum empréstimo novo até quitar a dívida. Empréstimos antigos continuam;
- as parcelas até 31/12 viram obrigações; as demais ficam no plano, como no empréstimo comum.

**Nova insolvência** durante a dívida: o saldo e as novas vencidas viram um plano só, com novas 12 parcelas e nova perda de reputação (R-12). Nunca há dois planos, e a equipe nunca fecha (025.17).

**Saída (13C.1, R-13).** Ao mesmo tempo: nenhuma vencida; 90 dias regulares seguidos, contados do dia seguinte à quitação; e projeção de caixa sem ficar negativa em nenhum dia dos próximos 90, ou até 31/12, com receitas garantidas e compromissos. Novo atraso reinicia a contagem. A saída é conferida na revisão mensal. Conta paga antes dos 90 dias não abre recuperação.

**Dívida da reestruturação não impede a saída (B2).** A 13C.1 não exige quitação: as parcelas contam na projeção de caixa como qualquer compromisso. Depois da saída, a rival volta a decidir normalmente, mas continua **sem empréstimo novo até quitar** (D11).

Em recuperação, a rival só paga, repõe piloto do elenco 2 + 2 e toma as medidas acima. **Com conta vencida não repõe:** o caixa livre desconta a vencida, que só existe porque faltou dinheiro, e a regra comum recusaria a proposta. Quitadas as vencidas, repõe pela conferência da §4.3, sem a reserva. O risco é pequeno: piloto não é rescindido, e a equipe perde no máximo uma pessoa por mês. `financialStatus` mostra **crise**.

### 4.9 Dinheiro e lançamentos

| Tipo novo | Sinal | Classe do teto | Uso |
| --- | --- | --- | --- |
| `restructured_installment` | − | Sem classe, como `loan_installment` | Parcela da D11. Entra em `INTERNAL` e numa lista nova, `RIVAL_ONLY`: pedido de módulo é recusado, e a linha ou a obrigação na equipe do jogador também (C10) |
| `academy_compensation_fee` | − | `contract_termination_fees` (fora do teto) | Quem contrata o jovem financiado por outra |
| `academy_compensation_income` | + | Sem classe | Quem financiava |

- **Referências no razão do jogador,** na tabela da DEV-026A §4.9: `academy_compensation_fee` → contrato novo, como `transfer_fee`; `academy_compensation_income` → financiamento encerrado.
- A transformação em dívida não gera lançamento: nada foi pago. As parcelas entram no razão quando pagas.
- Consequência declarada: salário dentro do teto que virou dívida deixa de contar no teto daquele ano (R-12).
- O razão da rival é resumido, sem número de lançamento. Por isso, nos empréstimos dela, `payments` e `repaidEntry` guardam temporada e mês do pagamento. `team_credit.gd` não muda: a conversão fica em `rival_team.gd`.

### 4.10 Academia (D21)

- Só as oito formadoras, uma por vez na ordem comum, com a vaga do próprio centro de treinamento e US$ 15.000 por mês. No máximo um jovem cada: dos 12, sobram ao menos quatro para o jogador. Se um jovem sai, ela pode financiar outro no mês seguinte.
- **Escolha (R-14).** Maior soma dos potenciais **estimados** × fator da D19. Prioritários: os três atributos com maior distância estimada entre potencial e valor atual.
- Usa `team_academy.gd` e `academy_fees.gd` com os dados da rival, e guarda a mesma subseção do jogador (§4.13). O treino é pedido por `rivals.training_requested`, interno, e aplicado por `people` com a regra do jogador.
- **Financiadora visível.** O jovem ganha `rivalFunderId` em `people`, preenchido quando `rivals` publica `rivals.youth_funded`. O que o jogador financia continua só na `academy`, e `rivals` a consulta antes de escolher. `academy:list` mostra quem o financia, e `academy:fund` recusa com `funded_by_other_team`. Duas equipes nunca financiam o mesmo jovem.
- **Lista de observação (PEND-025-ACAD-01).** O jovem contratado por outra equipe sai dela. Financiado por outra, permanece: ainda pode ser contratado aos 18.

**Prioridade de sete dias (B4).** Vale para jovem de 18 anos ou mais, financiado por uma equipe e pretendido por outra, com `priority.resolve`. A prioridade é de quem financiava **no envio**; a compensação é de quem financia **na resposta**, sobre o que já recebeu dele em mensalidades.

**Financiadora rival.** A intenção é decidida antes, na revisão do dia 1, e guardada em `keepsYouth` com papel, salário e duração; só com lugar no elenco e disponível para o salário. A proposta alheia é respondida no dia seguinte, como as outras: o E3 traz os termos da financiadora, já conferidos de novo. Assim nada se decide fora do dia 1. Sem `keepsYouth`, o jovem é disputado pela regra comum.

**Financiadora é o jogador (R-15).** É a única proposta que não se responde no dia seguinte:

| Momento | O que acontece |
| --- | --- |
| Dia 1, 0h | A rival propõe. O E1 diz que o jogador financia o jovem; o `market` guarda na proposta `priority {until, answer}`, com `until` à 0h do dia 8, 168 horas depois, e `answer` vazia, e agenda o aviso que para o turno |
| Até 0h do dia 8, inclusive | O jogador pode **assinar**, com `market:offer`, ou **liberar**, com `academy:release`. A `academy` avisa o `market` pelo E9. Liberar mantém o financiamento, e ele recebe a compensação se o jovem sair; **encerrar o financiamento também libera, mas sem compensação** |
| Resposta dada | `answer` passa a `offer` ou `release` em cada proposta pendente pelo jovem, e elas passam a vencer à 0h do dia seguinte à resposta |
| Sem resposta | Vencem à **0h do dia 9**, o dia seguinte ao prazo. No instante exato do prazo, `priority.resolve` ainda responde `waiting`: vencer ali deixaria a proposta pendente numa posição já passada, e o calendário pararia com `due_in_past` |

- **O vencimento é sempre 0h do dia seguinte ao fim do prazo ou à resposta,** e nunca o próprio prazo.
- **A resposta do jogador é uma só.** Para ela não se perder à toa, `market:offer` confere já no envio, neste caso, o salário pedido, o lugar no elenco e o caixa livre. Recusada no envio, a resposta não foi usada.
- **Se a proposta dele falhar na resposta,** por algo que mudou de um dia para o outro, o jovem fica liberado **naquele mesmo instante**, e as pretendentes são resolvidas ali pela regra comum. Se nenhuma puder contratar, ele continua jovem e financiado, sem proposta pendente. O mesmo vale quando a financiadora é rival. `priority.resolve` diz só de quem é a vez: o `market` não a consulta de novo depois da falha.
- Proposta do jogador depois do prazo, **ou depois de liberar**, disputa pela regra comum. É `answer`, e não a data, que diz isso: entre dois comandos o relógio não anda.
- **`market:youth_requests`**, consulta nova: jovem, rival, prazo e resposta dada, dos pedidos pendentes ao jogador. A tela a usa, e `academy:release` também: sem pedido, já respondido ou fora do prazo, recusa com `no_pending_request`. Para isso a `academy` passa a depender do `market`, que já vem antes dela na ordem e não a consulta. O `market` ignora E9 sem pedido pendente.
- **Só conta como resposta a proposta enviada depois do pedido (A3).** Exemplo: o jogador propõe ao jovem em 31/1; em 1/2, à 0h, a rival propõe e, no mesmo instante, a proposta dele é respondida.
  - **Aceita:** o jovem é piloto. O `market` retira **naquele mesmo instante** todo pedido com `priority` por ele. A rival não recebe resposta nem paga nada, e `market:youth_requests` deixa de mostrá-lo. A regra vale para qualquer contratação do jovem, por qualquer caminho.
  - **Recusada:** não gasta a resposta única. O pedido continua aberto, com `answer` vazia e o prazo inteiro.
- Se houver mais de uma pretendente, o prazo é o da primeira. Todas propõem no dia 1, então é o mesmo.
- **Compensação.** Quem contrata paga 150% das mensalidades efetivamente pagas, junto com a contratação. O valor vem no E3, que `rivals` monta com o próprio registro ou com `academy:funding_terms`, e **entra na conferência de caixa livre** com a multa e a folha. A financiadora recebe na mesma transação. Sem contratação, não há compensação.
- `rivals:youth_funding {personId}` devolve quem financia e a compensação de hoje, para a tela somar ao custo quando o jogador quiser um jovem de rival.

Na primeira temporada isso é raro: os jovens nascem com 16 ou 17 anos, e o elenco das rivais começa completo.

### 4.11 Avisos que param o turno (B5)

O turno só para num item que **já** vem com `mandatory` verdadeiro em `next_due`, antes do processamento. Marcar a proposta como obrigatória revelaria que uma rival tentou, mesmo quando a pessoa fica. Por isso o aviso é um item próprio, guardado depois do fato, em `market.notices`:

```
{kind: "person_lost" | "youth_wanted", personId, teamId: a rival, amountCents, dueAt: instante, done: bool}
```

| Aviso | Nasce | Vence | Por que é aceito |
| --- | --- | --- | --- |
| `person_lost` | Na resposta em que o jogador perde a pessoa, 0h, fase `notice` | **1h do mesmo dia,** fase `notice` | `notice` é a última fase; à 0h o item seria recusado com `schedule_in_past` |
| `youth_wanted` | Na revisão do dia 1, 0h, fase `monthly_decision` | 0h do mesmo dia, fase `notice` | A fase é posterior à atual. **Se uma proposta do jogador ao jovem vence nessa mesma 0h,** o aviso espera o resultado: aceita, não nasce; recusada, nasce ali e vence à 1h (A3) |

- Os dois são conferidos por `SimInstant.check_schedule`, entram em `market:next_due` com `mandatory` verdadeiro e chave `<kind>:<personId>`. Ao vencer, `done` fica verdadeiro. Se a pessoa **fica**, nenhum aviso nasce e nada para.
- `amountCents` é a multa recebida ou a compensação que o jogador receberia hoje.
- `market:notices` devolve os avisos já vencidos do mês corrente, para a tela mostrar depois do turno e também depois de abrir o save. Aviso vencido de mês anterior é retirado quando entra outro ou na reposição do dia 1. O prazo de resposta do jovem sai de `market:youth_requests`.
- **Ensaio** com o `calendar` e o `TurnService` da `main`: item à 0h na mesma fase, recusado; à 1h, o turno para ali e o seguinte continua normalmente; item em `notice` nascido em `monthly_decision` para na 0h do dia 1.

### 4.12 Patrocínio mensal (PEND-025A-07)

Com os sete espaços assinados e contratos de ao menos uma temporada, nenhuma rival tem espaço vago até 31/12. Religar a agenda não mudaria nada na 0.2.0 e custaria 41 verificações por mês. Fica para a virada (R-16): `offers` vazia e `nextOffersAt` nulo continuam exigidos, como na DEV-025A.

### 4.13 Save, migração e conferências (PEND-025A-08)

| Seção | Campos novos | Migração |
| --- | --- | --- |
| `rivals` v2 | Por equipe: `academy`, `keepsYouth`, `recovery {since, regularSince}` ou nulo, `restructuring {principalCents, startedAt, payments}` ou nulo, `removedCostCents` por temporada; na seção: `nextReviewAt` | Vazios e nulos; próxima revisão no dia 1 seguinte; nula depois de 1/12 |
| `market`, próxima versão | Por proposta: `fromTeamId` e `priority {until, answer}` ou nulo; `offers` de qualquer equipe; `losses [{teamId, personId, at}]`; **`nextReplenishAt`** (C5); `notices` (§4.11) | `fromTeamId` e `priority` nulos, listas vazias; próxima reposição no dia 1 seguinte, nula depois de 1/12 |
| `people`, próxima versão | `rivalFunderId` no jovem; no histórico, `transferred` e `compensated {at, fundingId, fromTeamId, toTeamId, contractId, paidFeesCents, amountCents}` | `rivalFunderId` nulo |

- **`academy` da rival (C8):** nas formadoras, a mesma subseção que o jogador tem e que `team_academy.gd` lê: `fundings [{id, personId, since, priorities, pendingEntryBp}]`, `lastEvolutionAt` e `nextEvolutionAt`, mais `paidFeesCents` em cada financiamento, porque o razão resumido não diz quanto cada um pagou. `filter` e `watchlist` ficam vazios. Nas outras, nulo.
- A seção `academy` do jogador **não muda**: a proposta que espera resposta fica no `market`.
- **Uma migração só (R-17).** Se a implementação for em dois PRs, o primeiro já traz todos esses campos, e exige vazio o que o segundo vai usar. O segundo só libera o conteúdo, sem versão nova de seção. No primeiro, nenhuma rival propõe a jovem financiado pelo jogador, porque a prioridade ainda não existe.

Conferências da rival, que somam às da DEV-025A §4.8 e recusam o save como corrompido, com motivo próprio:
- **Obras:** no máximo uma, dentro dos limites da §4.1, com custo positivo. `costCents` é a soma dos níveis. O pago em obras é a soma dos níveis atuais, da obra em curso, dos níveis vendidos e das obras canceladas. Como o vendido e o cancelado saem da lista, a rival guarda a soma desses custos em `removedCostCents`, por temporada. O recebido por venda e cancelamento não pode passar dela.
- **Transferências e compensações, rival:** `transfer_fee`, `transfer_income`, multas e compensações por equipe iguais à soma do histórico das pessoas.
- **Transferências e compensações, jogador (C9):** cada `transfer_income`, `transfer_fee`, `academy_compensation_income` e `academy_compensation_fee` do razão corresponde a uma linha do histórico, com a mesma data, valor e contrato ou financiamento, e nenhuma linha fica sem lançamento.
- **Valor da compensação, jogador e rival (A1).** O razão não diz de quem é cada mensalidade: só a entrada cita o financiamento; as demais citam a obrigação, que sai da lista ao ser paga. Por isso a linha `compensated` guarda `paidFeesCents`, e conferem-se duas coisas: `amountCents` é 150% dele, com o arredondamento de `compensation`; e a soma dos `paidFeesCents` de todas as compensações recebidas pela equipe até ali não passa do total de `academy_fee` dela. No jogador, conta só o que foi lançado antes da receita; na rival, o total até o mês da compensação, somado ao `paidFeesCents` do financiamento ativo. Os 150% são constante da conferência, e não leitura do catálogo.
- **Limite aceito:** com dois ou mais financiamentos, trocar valor pago entre eles sem passar do total não é detectado.
- **Crédito:** desembolsos e parcelas por mês iguais às linhas do razão; dívida da D11 com principal positivo, 12 parcelas e nenhum desembolso.
- **Recuperação (B2 e C7):** aberta se a vencida mais antiga tem **mais** de 90 dias; com exatamente 90, aberta ou não, porque a fase `notice` do dia pode ainda não ter rodado, como `Delinquency` já aceita. Com 120 dias, vencida só no próprio dia do marco; mais que isso, nunca. Dívida ativa **não** exige recuperação aberta.
- **Mercado:** equipe conhecida; uma proposta por equipe e pessoa; no máximo uma a funcionário e uma a piloto por rival; nenhuma equipe duas vezes em `losses` no mesmo mês; `fromTeamId` diferente do proponente.
- **Vencimento da proposta:** 0h do dia seguinte ao envio. Com `priority` sem resposta, 0h do dia seguinte ao prazo; com resposta, 0h de um dia entre o seguinte ao envio e o seguinte ao prazo, os dois incluídos. `priority` só em proposta de rival a jovem de 18 anos ou mais com `until` 168 horas depois do envio, e igual em todas as propostas pelo mesmo jovem. Pedido com `priority` por quem já não é jovem é recusado: a retirada da §4.10 garante que o save legítimo nunca o tenha.
- **Avisos:** posição da §4.11; no máximo um `person_lost` por mês, com a perda correspondente em `losses`; não vencido, nunca em data passada.
- **Reposição:** `nextReplenishAt` é o próximo dia 1, ou hoje se for dia 1; nulo depois de 1/12.
- **Jovens:** financiadora única; em rival, só formadora e um por equipe; mensalidade pendente correspondente; `paidFeesCents` não passa do `academy_fee` da equipe.
- Nada lê preço do catálogo, pela razão da DEV-025A §4.8.

A categoria do elenco continua a do catálogo (PEND-025A-05, até a Q02). Snapshot e formato do arquivo não mudam.

### 4.14 Desempenho

- Virar o dia 1 com as 41 decisões: até 1,5 s no contêiner (a DEV-025A pede 1 s sem decisões). Dia 2, com as respostas: até 1 s.
- Um ano completo, salvando e abrindo a cada mês, dentro das metas da DEV-025A §4.10.
- A lista de candidatos é montada uma vez por revisão, por função e faixa, e não por equipe. Quem não mudou mantém a mesma referência (PERF-025).
- O limite de 1.024 eventos por comando não é alcançado: a revisão publica um evento por tipo, com a lista dentro.

## 5. Aceite

| ID | Critério |
| --- | --- |
| A01 | Catálogo igual à §4.1, com invariantes: seis perfis, pesos de 0 a 10, limites positivos |
| A02 | Decisões só no dia 1, na ordem da §4.2; nenhuma para o turno, salvo pelos avisos da §4.11 |
| A03 | Nenhuma rival gasta além do disponível, ou do caixa livre para completar o elenco 2 + 2; faz mais de uma proposta de cada tipo, mais de uma obra, passa de dois níveis acima do mínimo ou de quatro centros |
| A04 | Mesma semente e mesmos comandos, mesmo ano, inclusive salvando e abrindo no meio |
| A05 | Mesma ordem dada ao jogador e à rival na mesma situação: mesmo custo, mesma recusa, mesmo caixa |
| A06 | Mudar potencial exato, valor interno, caixa de outra equipe ou proposta do jogador não muda a escolha da rival |
| A07 | Uma pessoa, um contrato, em qualquer disputa ou transferência; a multa paga é igual à recebida, também com o jogador numa das pontas |
| A08 | Cada equipe perde no máximo uma pessoa por mês, o jogador incluído. Ele é avisado, com parada do turno, só quando a perda acontece |
| A09 | Reposição uma vez por mês, depois da revisão e das respostas, sem passar de 15 por função nem de 30 pilotos |
| A10 | Rival com atraso segue a §4.8 até sair, mesmo com parcelas da dívida em aberto; 120 dias não criam dinheiro nem fecham equipe |
| A11 | Caixa = soma do razão em todas as equipes, todos os meses, com obras, vendas, crédito, multas e academia |
| A12 | No máximo um jovem por formadora; prioridade e compensação nos dois sentidos; nenhuma sequência de respostas prende o jovem ou o calendário |
| A13 | Save da DEV-025A migra e segue; cada adulteração da §4.13 é recusada |
| A14 | Sem rival na disputa, a proposta do jogador tem a mesma resposta e o mesmo custo de antes. Até a primeira revisão, dinheiro, pessoas e sorteio idênticos (C6) |
| A15 | Metas da §4.14 e suíte completa local (OPS-CI-02), com o tempo antes e depois |
| A16 | Nenhum salário, contrato ou valor de rival em evento público; só as duas exceções da §4.7 em consulta |

## 6. Testes

| ID | Tipo | Conteúdo |
| --- | --- | --- |
| T01 | Unidade | Catálogo e invariantes |
| T02 | Unidade | Custo fixo, reserva e disponível por perfil; um centavo acima e abaixo; receita futura fora; piloto do elenco 2 + 2 que cabe no caixa livre e não na reserva, sem vencida e com vencida |
| T03 | Unidade | Escolha de vaga, pessoa e proposta; livre primeiro e exceção da agressiva; elenco completo; fator nos dois extremos; empate |
| T04 | Unidade | Obra: quadro incompleto, obra em curso, limites de nível e de centros, pesos zero, instalação nova |
| T05 | Unidade | Disputa com 2, 3 e 42 equipes; desempate; contrato atual vencendo, perdendo e empatando; pedido por equipe; cada linha da tabela de envio e resposta da §4.7 |
| T06 | Integração | Transferência rival→rival, rival→jogador e jogador→rival: multa no instante, folha dos dois lados, no dia 1 e fora dele, com salário vencido; limite de perdas no mesmo instante e na virada do mês; **jogador propõe a pessoa de rival sem outra rival na disputa**; caixa do jogador conferido nas duas pontas; casos da J6 na forma nova; E1 a E9 com conteúdo e ordem |
| T07 | Integração | Um ano com 41 rivais e um jogador ativo, duas vezes, com o mesmo hash; quantas pessoas cada equipe perde; propostas, obras e turnos parados |
| T08 | Integração | Equivalência entre jogador e rival para cada ordem: obra, venda, crédito, contratação, rescisão e jovem |
| T09 | Integração | Informação: troca de cada dado oculto sem mudar a decisão; consultas e eventos públicos sem valor interno nem salário de rival; `people:bidding` e `academy:funding_terms` recusadas de fora; `market:targets` sem potencial, e trocar o potencial estimado de um contratado sem mudar a decisão da formadora; `people:identify` de livre, contratado, jovem e pessoa de rival |
| T10 | Integração | Recuperação com equipe sintética nas três categorias: vencimento em 1/2 e em 1/3; cada medida isolada e em sequência; pagamento aos 89 dias; 120 dias; multa vencida e multa pendente; segunda insolvência; 89 e 90 dias regulares; **saída com parcelas da dívida em aberto, salva e reaberta no mês**; empréstimo recusado depois da saída; save no dia dos 90 e dos 120 antes e depois de `notice`; rescisão retira o contrato de `people`; vencimento depois de 2/9 |
| T11 | Integração | Academia: 12 jovens disputados; resposta em 167, 168 e 169 h; sem resposta, contratação à 0h do dia 9; financiadora rival com e sem vaga; jogador assina, libera, **libera e propõe em seguida**, **propõe em 31/1 e é aceito ou recusado em 1/2, com o pedido da rival no mesmo instante**, encerra o financiamento e não responde; **resposta que falha por salário, elenco e caixa, no envio e na resposta**, com pretendente que pode e que não pode; compensação que não cabe no caixa; compensação com mensalidade vencida; lista de observação |
| T12 | Integração | Reposição: nada a repor, faixa vazia, faixa cheia por rescisões com o total no limite; uma vez só no dia 1, salvando antes e depois; com respostas no mesmo instante; pessoa nova invisível à revisão do mesmo dia |
| T13 | Integração | Migração de cada seção; salvar e abrir nos 12 meses e entre a proposta e a resposta; uma adulteração por regra, inclusive as do razão do jogador e `restructured_installment` nele; save depois de 1/2 nos dois casos do A3; compensação com dois jovens financiados, um deles com mensalidade vencida, e `paidFeesCents` acima do total pago |
| T14 | Integração | Tetos de valores no pior mundo da §4.1, crescido por um ano de política |
| T15 | Desempenho | Metas da §4.14, composição de produção |
| T16 | Regressão | Contra uma cópia congelada: de 1/1 até a véspera da primeira revisão, mesmo dinheiro, pessoas e sorteio; um ano com revisão e reposição desligadas no catálogo de teste, idem |
| T17 | Integração | Avisos: perda para o turno à 1h, uma vez; pessoa que fica não para nem deixa rastro; pedido de jovem para na 0h do dia 1; save entre o fato e o aviso; dois avisos no mês; `market:notices` antes e depois do vencimento |

**Mutações**, todas detectadas: M1 reserva ignorada; M2 receita futura contada; M3 segunda obra ou segunda proposta aceita; M4 quinto centro; M5 terceiro nível acima do mínimo; M6 obra com quadro incompleto; M7 decisão lendo potencial exato; M8 decisão vendo a proposta do jogador; M9 fator fixo em 1,0; M10 sorteio das rivais no RNG do mercado; M11 desempate pelo número de `team:<n>`; M12 contrato atual fora da disputa; M13 multa calculada no envio; M14 multa paga e não recebida; M15 `replace` esquecido na equipe de origem; M16 multa antes da troca da folha; M17 duas perdas no mês; M18 perda do jogador sem aviso; M19 reposição antes da revisão; M20 dinheiro novo na reestruturação; M21 multa pendente levada à dívida; M22 empréstimo aceito com dívida ativa; M23 saída com 89 dias; M24 reputação não reduzida; M25 dois financiadores; M26 prioridade vencida um instante antes; M27 compensação sobre mensalidade não paga; M28 evento interno exposto; M29 rival parando o turno; M30 crédito tomado na execução, sem ordem; M31 `market` responde sozinho com a equipe atual rival; M32 `people.income_requested` fora de `REQUESTS`; M33 rescisão que não retira o contrato; M34 dívida ativa exige recuperação; M35 reserva aplicada ao elenco 2 + 2; M36 proposta vencendo no instante do prazo; M37 jovem preso depois de resposta que falha; M38 compensação fora da conferência de caixa; M39 proposta marcada como obrigatória; M40 aviso à 0h; M41 pessoa contratada na véspera levada com multa; M42 `person_hired` publicado para rival; M43 reposição acima do total; M44 reposição repetida no mesmo dia; M45 `costCents` sem o nível novo; M46 parcela da D11 aceita no razão do jogador; M47 proposta feita depois de liberar ainda com prioridade; M48 proposta de rival visível em `market:offers`; M49 pedido da rival pendente depois de o jovem assinar; M50 proposta anterior ao pedido gastando a resposta única; M51 `paidFeesCents` sem conferência; M52 potencial estimado em `market:targets` ou na avaliação de contratado.

### 6.1 Testes existentes que mudam

- Os da DEV-025A que exigem `works` e `loans` vazios, um ano sem mudança no quadro e pessoa de rival recusada em `market:offer`. `offers` e `nextOffersAt` de patrocínio não mudam.
- Os de `market` com a recusa única `offer_already_pending` e o desempate por `team:<n>` (`test_dev020_t07_rivals`).
- Os da transferência pura da DEV-021: mesma cobertura, com uma seção só.
- O de `people:identify`, que na DEV-025A tratava pessoa de rival como inexistente.
- O da lista `REQUESTS` do `economy` e o da tabela de tipos.
- Os que atravessam um dia 1 na composição de produção: o mercado muda todo mês. A lista final sai no relatório.

## 7. Riscos

| Risco | Mitigação |
| --- | --- |
| O jogador sente que as rivais o perseguem | Avaliação cega à equipe; limite de uma perda por mês; T07 mede e compara |
| Dinheiro sobrando em todas: os perfis se diferenciam pouco pela reserva | Declarado (§4.3). Diferença vem dos pesos e do quadro; equilíbrio só na 0.4.0 |
| Entrega grande demais para uma revisão | Dois PRs de implementação (R-17) |
| Crise sem ocorrência natural na 0.2.0 | Equipe sintética no T10, nas três categorias |
| Regras de rival e jogador se afastarem | Mesmas funções puras; T08 |
| Troca de eventos entre `market` e `rivals` difícil de seguir | Eventos nomeados, com origem, destino e conteúdo na §4.6, e teste próprio |
| Números novos errados | Todos no catálogo, [E]; o relatório traz o ano simulado para ajuste |

## 8. Pendências

- **PEND-025B-01:** renovação, patrocínio mensal, fechamento do razão e parcelas depois de 31/12, na virada (Q02).
- **PEND-025B-02:** competência dos profissionais no fator da D19, na 0.3.0.
- **PEND-025B-03:** telas de pessoa contratada por outra equipe, aviso de perda e resposta dos sete dias. As consultas (`market:targets`, `market:notices`, `market:youth_requests`, `rivals:youth_funding`) saem daqui; o lugar delas nas DEV-028 e DEV-030B ainda não está escrito.
- **PEND-025B-04:** a frase da T-09, que diz que pagar mais não traz vantagem, deixa de valer quando esta entrega entrar.
- **Encerra:** PEND-025A-02, -03, -06 e -08; PEND-025-ACAD-01; PEND-PERF025-08. A PEND-025A-07 passa à virada, se a R-16 for aprovada. A PEND-025A-05 continua.

## 9. Revisão complementar

Revisão documental por FEM-CCD. A rev. 1.0 foi conferida contra a `main` em `c296537`; a 1.1, contra `2e4168a`; a 1.2, contra `762e878`, já com a DEV-026A. Sem alteração de código: `code-review` não se aplica, e a suíte não foi executada. Pacote CCGS 1.3.0 não lido (zip indisponível nesta sessão; limitação registrada).

Conferidos por conta descartável, com os catálogos da `main`: caixa e custo fixo por perfil (§4.3), obras e contratações do ano (§4.5) e datas da crise (§4.8). A simulação é simplificada, fora do Godot, e não prova o comportamento do código. As contas usam capital do investidor conservador, competitivo e elite, reputação 20, 50 e 70, sete patrocínios e folha pela média das faixas.

**Na rev. 1.1,** ensaio descartável com o `calendar` real: aviso à 0h recusado e à 1h com parada; prioridade em 168 h, 169 h e no dia seguinte, com e sem resposta. A cascata dos eventos E1 a E9 foi conferida por leitura de `module_transaction.gd` (fila única, na ordem dos módulos, com `ask` vendo o que já mudou), e não executada.

A auditoria deve ser feita por outra pessoa que não o FEM-CCD, autor deste texto.

## 10. Decisões

### 10.1 Já aprovadas e aplicadas

D05, D11, D16 a D19 e D21 (LEV-025, 25/12/2026); E-01, E-06 e E-07 (DEV-025A, 26/12/2026); opção A da PEND-021-02 (DEV-021C); Q01.

### 10.2 Desta entrega

**R-01 a R-15: aprovadas pelo criador como recomendadas, em 26/12/2026 às 23:22,** conforme o registro no PR nº 196. A R-11 altera expressamente a letra da D11. **R-16 e R-17: sem decisão registrada até esta revisão.**

| ID | Pergunta | Recomendação |
| --- | --- | --- |
| **R-01** | A reserva em meses se soma ao que já está comprometido até 31/12, ou os dois se sobrepõem? | **Soma.** Sobrepostos, os compromissos do ano passam da reserva até o meio do ano ou mais, e os perfis ficariam iguais nesse período. A reserva não vale para completar o elenco 2 + 2 |
| **R-02** | Que obra cada perfil prefere, e a conservadora constrói? | **A tabela da §4.5, com a conservadora sem obra voluntária,** como na G-05. Ajustar depois do primeiro ano simulado |
| **R-03** | Obra nova só com o quadro completo? | **Sim.** Sem isso, seriam cerca de 300 obras no ano e quase 700 vagas vazias |
| **R-04** | Quanto e por quanto tempo a rival oferece? | **O salário pedido, com 10% a mais só na agressiva; de 2 a 4 temporadas conforme o perfil** (§4.4) |
| **R-05** | Quando a rival procura quem já tem equipe? | **Só quando nenhum livre serve; a agressiva, sempre.** Na simulação, os livres bastam quase sempre. Sem a exceção, a D18 quase só aconteceria do jogador para as rivais |
| **R-06** | A pessoa contratada aceita sair como? | **O contrato atual disputa como uma proposta,** com salário, reputação e tempo restante; empate, fica. Nenhuma fonte define isso, e sem a regra todos trocariam de equipe pelo mesmo salário |
| **R-07** | O jogador vê a multa antes de propor? | **Sim, só na cotação.** Ela permite estimar o salário atual da pessoa, mas sem ela ele não saberia quanto vai pagar. A rival vê o mesmo. **É exceção expressa à DEV-025A §4.9,** junto com a faixa de quem trabalha em rival, que o salário pedido já revela |
| **R-08** | Os livres chegam antes ou depois da decisão das rivais? | **Depois, no mesmo dia 1.** O jogador avança em turnos de até três dias; se chegassem antes, as rivais poderiam levar os melhores no dia 2, antes de ele voltar a jogar. Sempre com o teto total da D17 |
| **R-09** | Perder uma pessoa para o turno? | **Sim, à 1h do dia em que ela sai** (§4.11). No máximo uma vez por mês. Se a pessoa fica, nada para e nada aparece |
| **R-10** | Rival demite piloto para trazer outro melhor? | **Não na 0.2.0.** Sem corrida não há ganho, e ela ficaria abaixo do 2 + 2. Rever na 0.4.0 |
| **R-11** | As medidas de recuperação começam aos 90 dias ou na primeira conta vencida? | **Corte, cancelamento de obra e crédito, na primeira; venda e rescisão, aos 90.** Entre 90 e 120 dias cabe uma só decisão mensal. **Muda a letra da D11 e precisa de aprovação expressa** |
| **R-12** | A dívida reestruturada conta no teto, e o que acontece numa segunda insolvência? | **Fora do teto, como o empréstimo; e um plano só, refeito, com nova perda de 10 pontos.** Na 0.2.0 a folha ocupa menos de 8% do teto, e o efeito é nulo |
| **R-13** | A recuperação pode acabar com parcelas da dívida em aberto? E, até lá, o jogador vê "atenção" ou "crise"? | **Pode:** a 13C.1 não exige quitação, e a D11 já proíbe empréstimo novo até quitar. **Vê crise** até a saída. A E-06 só olhava contas vencidas |
| **R-14** | Como a formadora escolhe o jovem? | **Maior potencial estimado, com o fator de 0,90 a 1,10,** e treino nos três atributos com mais espaço para crescer |
| **R-15** | Como o jogador responde quando querem o jovem que ele financia? | **Aviso que para o turno, com duas respostas: assinar ou liberar.** Em sete dias sem resposta, libera. A resposta é uma só; se a proposta dele falhar, o jovem fica liberado |
| **R-16** | Religar já as ofertas mensais de patrocínio das rivais? | **Não; na virada.** Nenhuma terá espaço vago na 0.2.0 |
| **R-17** | Uma implementação ou duas? | **Duas, em PRs seguidos:** 1) revisão mensal, mercado, transferência e obras; 2) recuperação e academia. O primeiro já traz os campos de save do segundo, para haver uma migração só. A ordem aprovada não muda, e não há APK entre elas (E-08) |
