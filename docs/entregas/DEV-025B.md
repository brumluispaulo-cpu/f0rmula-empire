# DEV-025B — Comportamento das 41 equipes rivais

**Revisão 1.0 · 27/12/2026 · Claude Code (FEM-CCD) · Motorsport Empire · Fórmula Empire (en: Formula Empire)**

**Especificado, não implementado.** Ordem aprovada: CONT-003 → DEV-026A → DEV-025A → **DEV-025B** → DEV-026B. A implementação depende da DEV-025A integrada em código, da auditoria deste texto, das decisões da §10.2 e de nova autorização.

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
| Código da `main` em `c296537` | Contratos atuais |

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
- comandos, consultas e avisos de que o jogador precisa para agir sobre isso.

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
| `core/domain/rivals/rivals_section.gd`, `rival_team.gd`, `rival_slice.gd` | Versão 2, migração, conferências e efeitos novos |
| `modules/rivals/rivals_module.gd`, `rivals_queries.gd` | Fase `monthly_decision`, eventos e consultas |
| `core/domain/market/market_section.gd`, `team_market.gd`, `offer_resolution.gd`, `market_generation.gd`; `modules/market/*` | Propostas de várias equipes, contrato atual na disputa, desempate, reposição e perdas do mês |
| `core/domain/people/people_section.gd`, `transfer.gd`, `team_people.gd`; `modules/people/*` | Transferência ligada, histórico `transferred` e financiadora do jovem |
| `core/domain/academy/*`, `modules/academy/*` | Prioridade ligada, resposta do jogador e saída da lista de observação |
| `core/domain/economy/ledger_kinds.gd` | Tipos novos da §4.9 |
| `core/application/career/career_session.gd` | Mais itens em `INTERNAL_EVENTS` |
| Textos; `tests/…/test_dev025b_*`; `CONTRATOS-TECNICOS.md`, `SALVAMENTOS.md`, `CATALOGOS.md`, `ESTADO-DA-CARREIRA.md`, `REFERENCIAS-EXTERNAS.md` | Motivos e avisos novos, testes e contratos |

**Proibido:** `simulation/`; `application_session.gd`; `module_transaction.gd`; `LEDGER_KEYS`; copiar regra econômica para dentro de `rivals`; ler valor interno ou potencial exato de pessoa, proposta do jogador ou caixa de outra equipe para decidir; qualquer peso, exceção ou sorteio que dependa de a equipe ser a do jogador, salvo a posição fixa no desempate (§4.6); mudar o resultado do jogador quando nenhuma rival disputa com ele.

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
| Reposição | até 15 funcionários por função e 30 pilotos | D17 |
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
| `notice` | Reposição do mercado livre (R-08), treino da academia, avisos |

- As propostas enviadas pelas rivais no dia 1 são respondidas à 0h do dia 2, na fase `notice`, junto com as do jogador que vencerem ali (D16). O mercado não tem uma vez das rivais e outra do jogador.
- Uma única transação para as 41. `rivals:next_due` ganha a posição da revisão, com `mandatory` falso: **decisão de rival nunca para o turno**.
- **Primeira revisão:** o dia 1 seguinte ao nascimento. Numa carreira nova, 1º de fevereiro; o jogador tem janeiro inteiro sem concorrência.
- **A revisão usa uma fotografia do mercado,** a mesma para as 41, tirada antes da primeira decidir. Ser a primeira do catálogo não dá vantagem; quem disputa a mesma pessoa é resolvido pela regra comum no dia 2.
- **Revalidação (IA-001).** Antes de executar, a ordem é conferida de novo pelas regras puras. Ela pode ser executada ou cancelada, nunca trocada por outra nem ampliada. Cancelada, a equipe espera o mês seguinte.
- **Fora do dia 1** só acontece o que já está na lista fechada da IA-001: pagar o que vence e as medidas de recuperação. A reestruturação dos 120 dias (§4.8) é uma delas. Nada se acrescenta à lista.
- Cada ordem tem valor máximo e motivo, publicados no evento interno `rivals.month_decided`, para teste. Não vão para o save nem para a tela.

### 4.3 Quanto a rival pode gastar

- **Custo fixo** = folha mensal vigente + manutenção mensal + parcela mensal de empréstimo ou dívida.
- **Disponível** = caixa livre da regra comum (caixa menos tudo o que já está comprometido até 31/12) − meses de reserva do perfil × custo fixo (R-01).
- Receita de patrocínio ainda não recebida não entra (INV-02).
- O custo conferido é o total até 31/12: na contratação, folha e multa; na obra, preço, manutenção e folha das vagas que o perfil vai ocupar; no jovem, as mensalidades.
- O teto de gastos vale como para o jogador.

**Ordem da revisão (D05):** 1) havendo vencida ou recuperação em curso, só a §4.8; 2) completar o elenco 2 + 2; 3) repor funcionário que saiu ou ocupar vaga nova; 4) prioridade do perfil: obra e, na formadora, jovem **antes** da obra. Cada decisão diminui o disponível da seguinte.

**A reserva quase não limita na 0.2.0.** Conta feita com os catálogos: na Bronze, uma formadora com o menor capital de investidor teria em fevereiro cerca de US$ 8 milhões disponíveis, já descontada a reserva, e a obra mais cara permitida custa US$ 1,8 milhão. Sem corrida, viagem nem projeto, sobra dinheiro em todas as categorias. Quem segura o crescimento é a regra da §4.5, não o caixa.

### 4.4 Contratações

**Qual vaga.** Piloto: o papel que falta, titular antes de reserva. Funcionário: a função com a maior falta em relação ao quadro-alvo (vagas × ocupação do perfil, arredondada por instalação, como na DEV-025A §4.4); empate, a ordem do catálogo. No alvo, não contrata (D05).

**Quem.** Entre os que atendem à vaga e cabem no disponível, a maior avaliação:

| | Avaliação, antes do fator |
| --- | --- |
| Funcionário | Peso da faixa dele na categoria (`rival_world_rules`, D13) |
| Piloto | Peso da faixa × soma dos 16 atributos **estimados**; na formadora, soma também dos potenciais estimados |

Multiplica-se por um fator sorteado de 0,90 a 1,10 para cada opção, no RNG de `rivals`, em ordem de ID; empate, menor ID (D19). A rival usa as mesmas estimativas que o jogador lê, com o mesmo desvio, e o mesmo salário pedido.

**Livre primeiro (R-05).** Só procura quem tem equipe quando nenhum livre atende à vaga. A agressiva é a exceção: compara livres e contratados desde o início.

**Quanto oferece (R-04).** O salário pedido, mais 10% na agressiva. Duração em temporadas: conservadora e comercial 2; equilibrada e agressiva 3; formadora e inovadora 4.

**Elenco completo não muda (R-10).** Nenhuma rival demite piloto para trazer outro melhor.

### 4.5 Obras

- Só com o quadro-alvo completo, nenhuma obra em andamento e nenhuma vencida (R-03).
- Opções: construir instalação que não tem (nível 1) ou subir um nível, até o mínimo da categoria + 2 e o nível máximo do catálogo. Vale para instalação nova também. No máximo quatro centros de pesquisa (E-07).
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
- **O jogador não vê** quem mais disputa a pessoa, e a rival também não vê a proposta dele. Perdendo, ele recebe `outbid`, como já previsto.
- **Disputa.** Vale a regra atual: 60% salário, 25% reputação, 15% duração, com o fator já sorteado no RNG do `market`. **Desempate (PEND-025A-06):** equipe do jogador primeiro, depois a ordem do catálogo. Essa ordem define também a sequência do sorteio. Empate exato só ocorre com pontuação final idêntica; a posição fixa existe para o resultado ser reproduzível.
- **Dependência entre módulos.** `rivals` consulta `market`, então `market` não pode consultar `rivals`: seria um ciclo. A troca é por eventos internos, na mesma transação:

| Evento interno | De → para | Conteúdo |
| --- | --- | --- |
| `rivals.offers_requested` | `rivals` → `market` | Propostas do mês, para o `market` dar os IDs e guardar |
| `market.answers_due` | `market` → `rivals` | Propostas de rivais que vencem neste instante |
| `rivals.offer_context` | `rivals` → `market` | Caixa livre, margem do teto, reputação e vagas de cada rival envolvida |

  Todos entram em `INTERNAL_EVENTS`. Sem proposta de rival no instante, o `market` responde no próprio passo, como hoje.
- **Contratado.** `market.person_hired` já leva `teamId`. `people` grava o contrato; se a equipe é rival, `rivals` cobra a parte imediata do contrato novo e chama `rival_payroll.replace` (PEND-025A-02). O `economy` do jogador só recebe pedidos da equipe dele.
- **Reposição (D17, R-08).** Na fase `notice` do dia 1, **depois** da revisão: completa cada faixa até o tamanho da geração inicial (3 por função e faixa; 6 pilotos por faixa), com o mesmo gerador. Ninguém é retirado da lista. Quem entra é visto por todos ao mesmo tempo, mas as rivais só decidem no mês seguinte.

### 4.7 Contratar quem já tem equipe (D18)

**Quando vale.** Funcionário ou piloto com contrato em outra equipe, inclusive a do jogador. Cada equipe perde no máximo uma pessoa por mês. O `market` guarda quem já perdeu, em `losses {season, month, teamIds}`.

**A pessoa escolhe (R-06).** O contrato atual entra na disputa como se fosse uma proposta: salário atual, reputação da equipe atual e temporadas que faltam, contando a corrente, com o mesmo fator sorteado. Ela só muda se uma proposta vencer; em empate, fica. A proposta precisa cobrir o salário pedido da faixa.

**A troca.** `transfer.resolve`, já escrita e testada na DEV-021, na resposta do dia seguinte e tudo ou nada:
1. multa de 25% do restante, calculada **no instante da resposta**;
2. a equipe nova paga `transfer_fee` e a parte imediata do contrato novo, e as duas entram na conferência de caixa livre; a anterior recebe `transfer_income`;
3. na equipe de origem, a folha pendente do contrato é cancelada (jogador) ou a classe é recalculada por `replace` (rival), **antes** de receber a multa;
4. a pessoa fica com um contrato só, e o histórico ganha `transferred` (PEND-025A-03).

Salário vencido continua devido pela equipe anterior. Se duas propostas do mesmo instante levariam duas pessoas da mesma equipe, vale a primeira por ID; a outra é recusada.

**Do lado do jogador:**
- `market:targets {teamId}` lista as pessoas de uma rival: nome, função ou papel, faixa, idade, salário pedido e, no piloto, os atributos estimados.
- `market:quote` mostra também a multa que ele pagaria (R-07). As rivais usam a mesma cotação.
- `market:offer` passa a aceitar essas pessoas. Recusas novas: `team_loss_limit` (a equipe já perdeu alguém no mês) e, na resposta, `stayed_with_team`.
- Quando perde alguém, recebe `market.person_lost`, com nome, equipe nova e multa recebida. O aviso para o turno (R-09). Não há contraproposta: a regra comum não a tem.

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

Rescisão da rival: `replace` na folha, depois a multa, com o ID do contrato como chave (DEV-021C §4.7).

**Aos 120 dias.** No marco, na fase `notice`, depois da última tentativa de pagamento:
- as obrigações **vencidas** saem da lista e viram uma dívida única, em 12 parcelas pela fórmula comum do empréstimo, a primeira no próximo dia 1. A pendente, inclusive multa, mantém o vencimento dela;
- nenhum dinheiro entra no caixa;
- reputação −10, pelo evento já ativo `insolvency_not_settled`;
- nenhum empréstimo novo até quitar a dívida. Empréstimos antigos continuam;
- as parcelas até 31/12 viram obrigações; as demais ficam no plano, como no empréstimo comum.

**Nova insolvência** durante a dívida: o saldo e as novas vencidas viram um plano só, com novas 12 parcelas e nova perda de reputação (R-12). Nunca há dois planos, e a equipe nunca fecha (025.17).

**Saída (13C.1, R-13).** Ao mesmo tempo: nenhuma vencida; 90 dias regulares seguidos, contados do dia seguinte à quitação; e projeção de caixa sem ficar negativa em nenhum dia dos próximos 90, ou até 31/12, com receitas garantidas e compromissos. Novo atraso reinicia a contagem. A saída é conferida na revisão mensal. Conta paga antes dos 90 dias não abre recuperação.

Em recuperação, a rival só paga, repõe piloto do elenco 2 + 2 e toma as medidas acima. `financialStatus` mostra **crise**.

### 4.9 Dinheiro e lançamentos

| Tipo novo | Sinal | Classe do teto | Uso |
| --- | --- | --- | --- |
| `restructured_installment` | − | Sem classe, como `loan_installment` | Parcela da D11. Interno: só `rivals` lança |
| `academy_compensation_fee` | − | `contract_termination_fees` (fora do teto) | Quem contrata o jovem financiado por outra |
| `academy_compensation_income` | + | Sem classe | Quem financiava |

- A transformação em dívida não gera lançamento: nada foi pago. As parcelas entram no razão quando pagas.
- Consequência declarada: salário dentro do teto que virou dívida deixa de contar no teto daquele ano (R-12).
- O razão da rival é resumido, sem número de lançamento. Por isso, nos empréstimos dela, `payments` e `repaidEntry` guardam temporada e mês do pagamento. `team_credit.gd` não muda: a conversão fica em `rival_team.gd`.

### 4.10 Academia (D21)

- Só as oito formadoras, uma por vez na ordem comum, com a vaga do próprio centro de treinamento e US$ 15.000 por mês. No máximo um jovem cada: dos 12, sobram ao menos quatro para o jogador. Se um jovem sai, ela pode financiar outro no mês seguinte.
- **Escolha (R-14).** Maior soma dos potenciais **estimados** × fator da D19. Prioritários: os três atributos com maior distância estimada entre potencial e valor atual.
- Usa `team_academy.gd` e `academy_fees.gd` com os dados da rival. O treino é pedido por `rivals.training_requested`, interno, e aplicado por `people` com a regra do jogador.
- **Financiadora visível.** O jovem ganha `rivalFunderId` em `people`, preenchido quando `rivals` publica `rivals.youth_funded`. O que o jogador financia continua só na `academy`, e `rivals` a consulta antes de escolher. `academy:list` mostra quem o financia, e `academy:fund` recusa com `funded_by_other_team`. Duas equipes nunca financiam o mesmo jovem.
- **Lista de observação (PEND-025-ACAD-01).** O jovem contratado por outra equipe sai dela. Financiado por outra, permanece: ainda pode ser contratado aos 18.

**Prioridade de sete dias.** Vale para jovem de 18 anos ou mais, financiado por uma equipe e pretendido por outra, com `priority.resolve`:
- a proposta fica pendente até a financiadora responder ou o prazo acabar, o último instante incluído. É a única proposta que não se responde no dia seguinte. Havendo mais de uma pretendente, o prazo conta da primeira proposta; liberado o jovem, elas disputam pela regra comum;
- **financiadora rival:** a intenção é decidida antes, na revisão do dia 1, e guardada em `keepsYouth`: verdadeira só com vaga no elenco e disponível para o salário. Quando chega a proposta, a resposta sai no dia seguinte, conferida de novo. Assim nada se decide fora do dia 1;
- **financiadora é o jogador (R-15):** aviso que para o turno. Ele responde com `market:offer`, que assina com o jovem, ou `academy:release`, que libera. Sem resposta, o prazo libera;
- quem contratar paga 150% das mensalidades efetivamente pagas, junto com a contratação e dentro da conferência de caixa. A financiadora recebe na mesma transação. Sem contratação, não há compensação.

Na primeira temporada isso é raro: os jovens nascem com 16 ou 17 anos, e o elenco das rivais começa completo.

### 4.11 Patrocínio mensal (PEND-025A-07)

Com os sete espaços assinados e contratos de ao menos uma temporada, nenhuma rival tem espaço vago até 31/12. Religar a agenda não mudaria nada na 0.2.0 e custaria 41 verificações por mês. Fica para a virada (R-16): `offers` vazia e `nextOffersAt` nulo continuam exigidos, como na DEV-025A.

### 4.12 Save, migração e conferências (PEND-025A-08)

| Seção | Campos novos | Migração |
| --- | --- | --- |
| `rivals` v2 | Por equipe: `academy {funded, keepsYouth}`, `recovery {since, regularSince}` ou nulo, `restructuring {principalCents, startedAt, payments}` ou nulo, `removedCostCents` por temporada; na seção: `nextReviewAt` | Vazios e nulos; próxima revisão no dia 1 seguinte; nula depois de 1/12 |
| `market`, próxima versão | `losses`; `offers` de qualquer equipe; prazo de até sete dias só na proposta a jovem financiado por outra | Nenhuma perda no mês |
| `people`, próxima versão | `rivalFunderId` no jovem; `transferred` no histórico | `rivalFunderId` nulo |
| `academy`, próxima versão | Proposta de rival aguardando resposta | Nenhuma |

Conferências da rival, que somam às da DEV-025A §4.8 e recusam o save como corrompido, com motivo próprio:
- **Obras:** no máximo uma, dentro dos limites da §4.1, com custo positivo. O pago em obras é a soma dos níveis atuais, da obra em curso, dos níveis vendidos e das obras canceladas. Como o vendido e o cancelado saem da lista, a rival guarda a soma desses custos em `removedCostCents`, por temporada. O recebido por venda e cancelamento não pode passar dela.
- **Transferências:** `transfer_fee`, `transfer_income` e multas por equipe iguais à soma do histórico das pessoas.
- **Crédito:** desembolsos e parcelas por mês iguais às linhas do razão; dívida da D11 com principal positivo, 12 parcelas e nenhum desembolso.
- **Recuperação:** aberta se há vencida de 90 dias ou mais; dívida ativa exige recuperação aberta; vencida de mais de 120 dias só no próprio dia do marco.
- **Mercado:** equipe conhecida; uma proposta por equipe e pessoa; no máximo uma a funcionário e uma a piloto por rival; ninguém em `losses` duas vezes.
- **Jovens:** financiadora única; em rival, só formadora e um por equipe; mensalidade pendente correspondente.
- Nada lê preço do catálogo, pela razão da DEV-025A §4.8.

A categoria do elenco continua a do catálogo (PEND-025A-05, até a Q02). Snapshot e formato do arquivo não mudam.

### 4.13 Desempenho

- Virar o dia 1 com as 41 decisões: até 1,5 s no contêiner (a DEV-025A pede 1 s sem decisões). Dia 2, com as respostas: até 1 s.
- Um ano completo, salvando e abrindo a cada mês, dentro das metas da DEV-025A §4.10.
- A lista de candidatos é montada uma vez por revisão, por função e faixa, e não por equipe. Quem não mudou mantém a mesma referência (PERF-025).
- O limite de 1.024 eventos por comando não é alcançado: a revisão publica um evento por tipo, com a lista dentro.

## 5. Aceite

| ID | Critério |
| --- | --- |
| A01 | Catálogo igual à §4.1, com invariantes: seis perfis, pesos de 0 a 10, limites positivos |
| A02 | Decisões só no dia 1, na ordem da §4.2; nenhuma para o turno |
| A03 | Nenhuma rival gasta além do disponível, faz mais de uma proposta de cada tipo, mais de uma obra, passa de dois níveis acima do mínimo ou de quatro centros |
| A04 | Mesma semente e mesmos comandos, mesmo ano, inclusive salvando e abrindo no meio |
| A05 | Mesma ordem dada ao jogador e à rival na mesma situação: mesmo custo, mesma recusa, mesmo caixa |
| A06 | Mudar potencial exato, valor interno, caixa de outra equipe ou proposta do jogador não muda a escolha da rival |
| A07 | Uma pessoa, um contrato, em qualquer disputa ou transferência; a multa paga é igual à recebida |
| A08 | Cada equipe perde no máximo uma pessoa por mês, o jogador incluído, e ele é avisado |
| A09 | Reposição completa só até o tamanho inicial, depois da revisão |
| A10 | Rival com atraso segue a §4.8 até sair; 120 dias não criam dinheiro nem fecham equipe |
| A11 | Caixa = soma do razão em todas as equipes, todos os meses, com obras, vendas, crédito, multas e academia |
| A12 | No máximo um jovem por formadora; prioridade e compensação nos dois sentidos |
| A13 | Save da DEV-025A migra e segue; cada adulteração da §4.12 é recusada |
| A14 | Sem rival na disputa, o jogador tem os mesmos resultados de antes |
| A15 | Metas da §4.13 e suíte completa local (OPS-CI-02), com o tempo antes e depois |

## 6. Testes

| ID | Tipo | Conteúdo |
| --- | --- | --- |
| T01 | Unidade | Catálogo e invariantes |
| T02 | Unidade | Custo fixo, reserva e disponível por perfil; um centavo acima e abaixo; receita futura fora |
| T03 | Unidade | Escolha de vaga, pessoa e proposta; livre primeiro e exceção da agressiva; elenco completo; fator nos dois extremos; empate |
| T04 | Unidade | Obra: quadro incompleto, obra em curso, limites de nível e de centros, pesos zero, instalação nova |
| T05 | Unidade | Disputa com 2, 3 e 42 equipes; desempate; contrato atual vencendo, perdendo e empatando; pedido por equipe |
| T06 | Integração | Transferência rival→rival, rival→jogador e jogador→rival: multa no instante, folha dos dois lados, no dia 1 e fora dele, com salário vencido; limite de perdas no mesmo instante e na virada do mês |
| T07 | Integração | Um ano com 41 rivais e um jogador ativo, duas vezes, com o mesmo hash; quantas pessoas cada equipe perde; propostas, obras e turnos parados |
| T08 | Integração | Equivalência entre jogador e rival para cada ordem: obra, venda, crédito, contratação, rescisão e jovem |
| T09 | Integração | Informação: troca de cada dado oculto sem mudar a decisão; consultas e eventos públicos sem valor interno |
| T10 | Integração | Recuperação com equipe sintética nas três categorias: vencimento em 1/2 e em 1/3; cada medida isolada e em sequência; pagamento aos 89 dias; 120 dias; multa vencida e multa pendente; segunda insolvência; 89 e 90 dias regulares; saída; vencimento depois de 2/9 |
| T11 | Integração | Academia: 12 jovens disputados; sete dias no último instante e um instante depois; financiadora rival com e sem vaga; jogador assina, libera e não responde; compensação com mensalidade vencida; lista de observação |
| T12 | Integração | Reposição: nada a repor, faixa vazia, lista acima do tamanho por rescisões; pessoa nova invisível à revisão do mesmo dia |
| T13 | Integração | Migração de cada seção; salvar e abrir nos 12 meses e entre a proposta e a resposta; uma adulteração por regra |
| T14 | Integração | Tetos de valores no pior mundo da §4.1, crescido por um ano de política |
| T15 | Desempenho | Metas da §4.13, composição de produção |
| T16 | Regressão | Jogador sem disputa: mesmo dinheiro, pessoas e sorteio de uma cópia congelada |

**Mutações**, todas detectadas: M1 reserva ignorada; M2 receita futura contada; M3 segunda obra ou segunda proposta aceita; M4 quinto centro; M5 terceiro nível acima do mínimo; M6 obra com quadro incompleto; M7 decisão lendo potencial exato; M8 decisão vendo a proposta do jogador; M9 fator fixo em 1,0; M10 sorteio das rivais no RNG do mercado; M11 desempate pelo número de `team:<n>`; M12 contrato atual fora da disputa; M13 multa calculada no envio; M14 multa paga e não recebida; M15 `replace` esquecido na equipe de origem; M16 multa antes da troca da folha; M17 duas perdas no mês; M18 perda do jogador sem aviso; M19 reposição antes da revisão; M20 dinheiro novo na reestruturação; M21 multa pendente levada à dívida; M22 empréstimo aceito com dívida ativa; M23 saída com 89 dias; M24 reputação não reduzida; M25 dois financiadores; M26 prioridade vencida um instante antes; M27 compensação sobre mensalidade não paga; M28 evento interno exposto; M29 rival parando o turno; M30 crédito tomado na execução, sem ordem.

### 6.1 Testes existentes que mudam

- Os da DEV-025A que exigem `works` e `loans` vazios, um ano sem mudança no quadro e pessoa de rival recusada em `market:offer`. `offers` e `nextOffersAt` de patrocínio não mudam.
- Os de `market` com a recusa única `offer_already_pending` e o desempate por `team:<n>` (`test_dev020_t07_rivals`).
- Os da transferência pura da DEV-021, que ganham o caminho ligado sem perder os casos atuais.
- Os que atravessam um dia 1 na composição de produção: o mercado muda todo mês. A lista final sai no relatório.

## 7. Riscos

| Risco | Mitigação |
| --- | --- |
| O jogador sente que as rivais o perseguem | Avaliação cega à equipe; limite de uma perda por mês; T07 mede e compara |
| Dinheiro sobrando em todas: os perfis se diferenciam pouco pela reserva | Declarado (§4.3). Diferença vem dos pesos e do quadro; equilíbrio só na 0.4.0 |
| Entrega grande demais para uma revisão | Dois PRs de implementação (R-17) |
| Crise sem ocorrência natural na 0.2.0 | Equipe sintética no T10, nas três categorias |
| Regras de rival e jogador se afastarem | Mesmas funções puras; T08 |
| Troca de eventos entre `market` e `rivals` difícil de seguir | Três eventos nomeados, contrato escrito e teste próprio |
| Números novos errados | Todos no catálogo, [E]; o relatório traz o ano simulado para ajuste |

## 8. Pendências

- **PEND-025B-01:** renovação, patrocínio mensal, fechamento do razão e parcelas depois de 31/12, na virada (Q02).
- **PEND-025B-02:** competência dos profissionais no fator da D19, na 0.3.0.
- **PEND-025B-03:** telas de pessoa contratada por outra equipe, aviso de perda e resposta dos sete dias. As consultas saem daqui; o lugar delas nas DEV-028 e DEV-030B ainda não está escrito.
- **PEND-025B-04:** a frase da T-09, que diz que pagar mais não traz vantagem, deixa de valer quando esta entrega entrar.
- **Encerra:** PEND-025A-02, -03, -06 e -08; PEND-025-ACAD-01; PEND-PERF025-08. A PEND-025A-07 passa à virada, se a R-16 for aprovada. A PEND-025A-05 continua.

## 9. Revisão complementar

Revisão documental por FEM-CCD, contra o código da `main` em `c296537`. Sem alteração de código: `code-review` não se aplica, e a suíte não foi executada. Pacote CCGS 1.3.0 não lido (zip indisponível nesta sessão; limitação registrada).

Conferidos por conta descartável, com os catálogos da `main`: caixa e custo fixo por perfil (§4.3), obras e contratações do ano (§4.5) e datas da crise (§4.8). A simulação é simplificada, fora do Godot, e não prova o comportamento do código. As contas usam capital do investidor conservador, competitivo e elite, reputação 20, 50 e 70, sete patrocínios e folha pela média das faixas.

A auditoria deve ser feita por outra pessoa que não o FEM-CCD, autor deste texto.

## 10. Decisões

### 10.1 Já aprovadas e aplicadas

D05, D11, D16 a D19 e D21 (LEV-025, 25/12/2026); E-01, E-06 e E-07 (DEV-025A, 26/12/2026); opção A da PEND-021-02 (DEV-021C); Q01.

### 10.2 As que faltam

| ID | Pergunta | Recomendação |
| --- | --- | --- |
| **R-01** | A reserva em meses se soma ao que já está comprometido até 31/12, ou os dois se sobrepõem? | **Soma.** Sobrepostos, os compromissos do ano passam da reserva até o meio do ano ou mais, e os perfis ficariam iguais nesse período |
| **R-02** | Que obra cada perfil prefere, e a conservadora constrói? | **A tabela da §4.5, com a conservadora sem obra voluntária,** como na G-05. Ajustar depois do primeiro ano simulado |
| **R-03** | Obra nova só com o quadro completo? | **Sim.** Sem isso, seriam cerca de 300 obras no ano e quase 700 vagas vazias |
| **R-04** | Quanto e por quanto tempo a rival oferece? | **O salário pedido, com 10% a mais só na agressiva; de 2 a 4 temporadas conforme o perfil** (§4.4) |
| **R-05** | Quando a rival procura quem já tem equipe? | **Só quando nenhum livre serve; a agressiva, sempre.** Na simulação, os livres bastam quase sempre. Sem a exceção, a D18 quase só aconteceria do jogador para as rivais |
| **R-06** | A pessoa contratada aceita sair como? | **O contrato atual disputa como uma proposta,** com salário, reputação e tempo restante; empate, fica. Nenhuma fonte define isso, e sem a regra todos trocariam de equipe pelo mesmo salário |
| **R-07** | O jogador vê a multa antes de propor? | **Sim, só na cotação.** Ela permite estimar o salário atual da pessoa, mas sem ela ele não saberia quanto vai pagar. A rival vê o mesmo |
| **R-08** | Os livres chegam antes ou depois da decisão das rivais? | **Depois, no mesmo dia 1.** O jogador avança em turnos de até três dias; se chegassem antes, as rivais poderiam levar os melhores no dia 2, antes de ele voltar a jogar |
| **R-09** | Perder uma pessoa para o turno? | **Sim.** Acontece no máximo uma vez por mês e pede reposição |
| **R-10** | Rival demite piloto para trazer outro melhor? | **Não na 0.2.0.** Sem corrida não há ganho, e ela ficaria abaixo do 2 + 2. Rever na 0.4.0 |
| **R-11** | As medidas de recuperação começam aos 90 dias ou na primeira conta vencida? | **Corte, cancelamento de obra e crédito, na primeira; venda e rescisão, aos 90.** Entre 90 e 120 dias cabe uma só decisão mensal. Muda a letra da D11 |
| **R-12** | A dívida reestruturada conta no teto, e o que acontece numa segunda insolvência? | **Fora do teto, como o empréstimo; e um plano só, refeito, com nova perda de 10 pontos.** Na 0.2.0 a folha ocupa menos de 8% do teto, e o efeito é nulo |
| **R-13** | Durante a recuperação, já sem conta vencida, o jogador vê "atenção" ou "crise"? | **Crise,** até a saída da 13C.1. A E-06 só olhava contas vencidas |
| **R-14** | Como a formadora escolhe o jovem? | **Maior potencial estimado, com o fator de 0,90 a 1,10,** e treino nos três atributos com mais espaço para crescer |
| **R-15** | Como o jogador responde quando querem o jovem que ele financia? | **Aviso que para o turno, com duas respostas: assinar ou liberar.** Em sete dias sem resposta, libera |
| **R-16** | Religar já as ofertas mensais de patrocínio das rivais? | **Não; na virada.** Nenhuma terá espaço vago na 0.2.0 |
| **R-17** | Uma implementação ou duas? | **Duas, em PRs seguidos:** 1) revisão mensal, mercado, transferência e obras; 2) recuperação e academia. A ordem aprovada não muda, e não há APK entre elas (E-08) |
