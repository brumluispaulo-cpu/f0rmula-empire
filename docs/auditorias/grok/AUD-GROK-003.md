**AUD-GROK-003 — Auditoria e compatibilização das regras econômicas**

Encaminhar ao ChatGPT (coordenação). Parecer consultivo. Não inventa valor, não altera código, catálogo, regra ou parâmetro, não integra laboratório, não implementa a 0.2.0, não gera APK e não realiza merge.

| Campo | Valor |
|---|---|
| `main` consultada | `1cff3aa8c739a1915582a625268d15b18a5e3f9a` |
| GDD consolidado | `docs/GDD-CONSOLIDADO.md`, rev. 1.2.0, 06/12/2026. O próprio texto diz que decisões mais recentes prevalecem e que o mestre conserva o histórico |
| GDD mestre | `docs/GDD-MESTRE.md`, seções econômicas citadas abaixo |
| Registro | `docs/REGISTRO-DE-DECISOES.md`, F1000-015, 029A, 029B, 029D e 031A com status APROVADO no índice |
| Plano | `docs/PLANO-DE-DESENVOLVIMENTO.md`, 0.2.0 Gestão e pessoas, F1000-032B |
| Catálogos | `data/catalogs/v1/`, `catalogVersion` 1.0.0 |
| Decisões 0.2.0 | PR [#52](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/52), `docs/entregas/V020-DECISOES.md` @ `ea06817f665f5f3e66a4d7107c630b86f5bc7df9`, aberto, não mergeado |
| Auditorias anteriores | PR [#50](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/50) e PR [#51](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/51) |
| Testes nesta sessão | Nenhum |

**Parecer:** os parâmetros monetários fechados nas rodadas 029A, 029B, 029D e 031A coincidem entre o mestre, o consolidado e, quando existem, os catálogos. O que não coincide é o estatuto: o mestre ainda carrega a lista antiga de “parâmetros pendentes” de F1000-015, posterior e já substituída. Os laboratórios acrescentam probabilidade, arredondamento e limite de crédito que não são regra. Q04 exige catálogo versionado antes do código, e a maior parte das tabelas ainda não está em `data/catalogs/v1/`. Q05 fecha a proporcionalidade e os meses parciais, e deixa abertos a contagem dos dias e o arredondamento do centavo. Nenhum P0. Isto não autoriza implementação.

## 1. Regras econômicas oficialmente aprovadas

Fonte de precedência usada aqui: o que 031A e o consolidado fecharam prevalece sobre proposta anterior. Onde o mestre ainda diz “a definir” e nenhuma decisão posterior fecha, o item continua pendente. Não é regra.

Moeda: dólar do jogo (015.01). Sem impostos (015.23). Dinheiro de implementação já é centavo inteiro no catálogo e na arquitetura; as tabelas aprovadas estão em dólares da primeira temporada. A conversão observada nos arquivos existentes é 1 dólar = 100 centavos. Exemplo conferido: teto F3000 `annualCostCapCents` `2500000000` = 25.000.000 dólares; sede `baseBuildCents` `25000000` = 250.000 dólares.

Contratos comerciais: um investidor principal, sem participação nem dividendo (015.02–03). Capital inicial integral (029A.03). Duração 1–5 temporadas. O jogador só aceita ou recusa; não há contraproposta (015.26). Sete espaços, um contrato cada: principal, asa dianteira, asa traseira, sidepods (um espaço, não dois), cobertura, uniformes, capacetes (029A.08). Pagamento anual ou mensal, conforme a oferta (029A.11). Contrato vigente não é reindexado; inflação entra nas ofertas novas (031A.04). Na promoção ou no rebaixamento, encerram sem multa os contratos comerciais e os de fornecedores; pilotos e funcionários permanecem; dívida já constituída não se extingue (016.26, 029A.32). Q02 mantém a execução da promoção, do rebaixamento e do regulamento na 0.4.0. A 0.2.0 prepara a dependência e não executa a transição.

Metas e acerto do investidor: só posição de construtores. Multa sobre o valor anual: 1 posição abaixo 5%, 2 = 10%, 3 = 20%, 4 = 30%, 5 = 40%, 6 ou mais = 50% (029A.05). Bônus 5% por posição acima, teto 25% (029A.06). Acerto no fim da temporada (029A.07).

Prêmios e transmissão: prêmio de corrida por piloto classificado nas posições 1–10, crédito da equipe após resultado oficial; bônus do piloto é despesa separada (029A.12–13). Prêmio anual de construtores linear, P(p) = Pmax − (p−1) × (Pmax−Pmin) / (N−1), N = 16, 14 ou 12 (029A.15). Transmissão integral no início da temporada (029A.17). Operação por GP inclui logística e pneus e entra no teto (029A.18, 029A.28). Logística não depende de rota (015.22).

Teto: F3000 25 milhões, F2000 75 milhões, F1000 200 milhões (015.19, 029A.01). Margem não usada não acumula; caixa acumula (029A.25, 015.20). Dentro do teto: desenvolvimento, fabricação, engenharia, operação, logística, pneus e salários de engenharia, fabricação e operação. Fora: instalações, pilotos e demais setores (015.18, 029A.26–27). Projeto do ano seguinte conta no ano da despesa (029A.29). Reservar margem para o obrigatório já assumido e bloquear gasto novo que exceda caixa livre ou margem, sem contar duas vezes a reserva (031A.01–02).

Empréstimo: 1% ao mês sobre o saldo devedor; parcela = P × i / (1 − (1+i)^(−n)); prazos 12, 24 ou 36 meses; vários ao mesmo tempo; quitação antecipada corta juros futuros; sem garantia real (029A.20–24, 015.17). Limite: saldo devedor agregado até 30% da receita contratual garantida da temporada, sem empréstimos e sem premiação futura incerta (031A.05–06). Reputação e capacidade continuam como filtro (015.17, 029A.22), sem limiar numérico de reputação aprovado.

Insolvência: o prazo de 90 dias começa quando uma obrigação vencida deixa de ser paga, não quando o caixa chega a zero (031A.07). Na categoria de entrada, carreira encerrada se o jogador não regularizar (031A.08). Nas superiores, prioridade de rebaixamento financeiro no fim da temporada se houver recuperação viável e substituto; se inviável, game over (031A.09). O intervalo entre o dia 90 e a virada do ano não está fechado (031A.09 e a pendência do consolidado). Adversário não recebe capital grátis nem fali de vez: reduz gasto e reestrutura (029A.31, 031A.10).

Instalações: pagamento integral no início; nível anterior segue operando durante a melhoria; manutenção mensal = base × nível; venda = 60% do investimento acumulado corrigido pela inflação; cancelamento = 50% do ainda não executado (029B.05, 029B.09–12). Venda proibida se a instalação é obrigatória ou tem atividade em andamento (029B.25). Mínimos: sede, fábrica, garagem e almoxarifado nível 1 na entrada; nível 2 na F2000 e nível 3 na F1000 para promover (029B.06, 029B.13). Almoxarifado até nível 5; as outras até 10.

Pessoas: folha no dia 1, proporcional ao período contratado quando necessário (029B.21). Rescisão antecipada = 25% dos salários restantes, para funcionário e piloto (029B.22, 029D.06). Livre não paga taxa. Contratar alguém de outra equipe paga a essa equipe a mesma multa (029D.07–08). Q05 acrescenta: o salário restante é proporcional ao período restante, com meses parciais, e a multa continua 25%. Não define o calendário dos dias nem o arredondamento.

Pilotos e reputação comercial: referências iguais entre categorias para habilidade equivalente (029D.02). Reserva = 40% da referência de titular (029D.03). Bônus de pódio não cumulativos na mesma corrida (029D.04). Reputação inicial 10 (029D.24), faixa 0–100, M = 0,75 + 0,005R, de 0,75× a 1,25× (029D.26). Jovem: 15.000 dólares por mês, 180.000 por ano, até quatro, transferência a 150% do investido (029D.19–20).

Promoção, dados para a 0.4.0 e não execução na 0.2.0 (Q02): pontos de acesso 25, 15, 5 e 0; 50 para elegibilidade (029D.27). Reserva própria de 5 milhões para a F2000 e 15 milhões para a F1000, com inflação, sem empréstimo novo para compor a reserva (029D.28, 031A.13). No máximo uma promoção por transição (029D.29). Engenheiros × 0,8 na transição; pilotos não perdem atributo (029D.33).

Q01: a administração adversária entra na 0.2.0 e usa as mesmas regras econômicas e administrativas do jogador. Q03: não há ganho de reputação por vitória, pódio ou título até existirem corridas, e não se usam resultados esportivos fictícios. Q07: especificação da 0.2.0 pode ser preparada antes da 0.1.0; código de produção não.

## 2. Inventário de tabelas, fórmulas e parâmetros

Valores em dólares da primeira temporada, salvo o multiplicador e os percentuais. Conferidos no mestre e, nas tabelas repetidas, no consolidado.

Investidor inicial e meta (029B.24, 031A.03). O catálogo `investor_profiles.json` guarda os mesmos centavos e as mesmas posições.

| Perfil | Capital F3000 / F2000 / F1000 | Meta F3000 / F2000 / F1000 |
| --- | ---: | ---: |
| Conservador | 10 / 30 / 80 milhões | 12º / 11º / 9º |
| Moderado | 15 / 45 / 120 milhões | 9º / 8º / 7º |
| Competitivo | 20 / 60 / 160 milhões | 6º / 5º / 5º |
| Ambicioso | 25 / 75 / 200 milhões | 3º / 3º / 2º |
| Elite | 30 / 90 / 240 milhões | 1º / 1º / 1º |

Há 15 investidores em `investors.json`. Cinco têm perfil inicial. Dez têm `initialOfferProfileId` nulo. Não há tabela aprovada de oferta para esses dez.

Receitas, custos e teto (029A):

| Item | F3000 | F2000 | F1000 |
| --- | ---: | ---: | ---: |
| Patrocínio principal anual | 3.000.000 | 9.000.000 | 25.000.000 |
| Cada secundário anual | 600.000 | 1.800.000 | 5.000.000 |
| Sete espaços, referência | 6.600.000 | 19.800.000 | 55.000.000 |
| Transmissão anual | 2.000.000 | 6.000.000 | 16.000.000 |
| Patrocínio de referência + transmissão | 8.600.000 | 25.800.000 | 71.000.000 |
| Prêmio anual do campeão | 4.000.000 | 12.000.000 | 32.000.000 |
| Prêmio anual do último | 500.000 | 1.500.000 | 4.000.000 |
| Operação por GP | 75.000 | 225.000 | 600.000 |
| Operação de 24 GPs | 1.800.000 | 5.400.000 | 14.400.000 |
| Teto anual | 25.000.000 | 75.000.000 | 200.000.000 |

Prêmio por piloto classificado, posições 1 a 10 (029A): F3000 150, 120, 100, 80, 65, 50, 40, 30, 20 e 10 mil; F2000 o triplo; F1000 oito vezes o valor da F3000. Não há prêmio aprovado da 11ª posição em diante.

Instalações, nível 1, construção e manutenção mensal (029B), iguais ao catálogo em centavos: sede 250.000 / 5.000; fábrica 650.000 / 12.000; garagem 350.000 / 8.000; almoxarifado 150.000 / 3.000; túnel 1.200.000 / 20.000; supercomputador 900.000 / 15.000; treinamento 200.000 / 4.000; pesquisa aero 350.000 / 6.000; carroceria 300.000 / 5.000; potência 500.000 / 8.000; híbrido 450.000 / 7.000; transmissão 300.000 / 5.000; chassi 350.000 / 6.000; auxiliares 250.000 / 4.000.

Incremento sobre o preço-base do nível 1 e prazo: 100% / 15 dias, 75% / 20, 100% / 25, 125% / 30, 150% / 40, 200% / 50, 250% / 60, 300% / 75, 400% / 90, 500% / 120. O catálogo `facility_levels.json` repete esses dez pares. A soma obrigatória sem inflação, escrita no mestre, é F3000 1,4 milhão e 28 mil por mês, F2000 2,45 milhões e 56 mil, F1000 3,85 milhões e 84 mil. A soma dos quatro itens de nível 1 no catálogo fecha 1,4 milhão e 28 mil. Os patamares seguintes usam os percentuais e o nível mínimo já catalogados; não são um segundo preço.

Salários mensais de referência do staff (029B): engenheiro 4.000 / 10.000 / 25.000; técnico de fabricação 2.500 / 6.000 / 12.000; mecânico 2.500 / 6.000 / 12.000; engenheiro de corrida 5.000 / 12.000 / 30.000; administrativo 2.000 / 4.000 / 8.000; comercial 3.000 / 7.000 / 15.000; desenvolvimento de pilotos 3.000 / 8.000 / 18.000. As duas faixas intermediárias entre esses três marcos não têm número aprovado.

Pilotos, titular / reserva por mês (029D): iniciante 10.000 / 4.000; promessa 25.000 / 10.000; experiente 60.000 / 24.000; elite 150.000 / 60.000; excepcional 350.000 / 140.000. O reserva de 40% fecha com essas linhas. Bônus sobre o salário mensal: pole 10%, vitória 30%, segundo 20%, terceiro 10%, título de pilotos 200%, título de construtores 100%.

Reputação: faixas 0–19, 20–39, 40–59, 60–79, 80–100. Eventos: vitória +0,5; pódio sem vitória +0,2; cumprir meta +2; superar meta +4; título de construtores +5; promoção +5; descumprir meta −3; rebaixamento −5; insolvência não regularizada −10.

Fórmulas fechadas no texto, sem modo de arredondamento aprovado: prêmio linear de construtores; parcela do empréstimo; M = 0,75 + 0,005R; manutenção = base × nível; multa = 25% do salário restante; inflação de 3% ao ano sobre ofertas novas, preços, salários de referência e teto, não sobre contrato vigente.

Parâmetros aprovados que pertencem à engenharia (0.3.0 no plano), não à execução da 0.2.0, e que o razão futuro não pode contradizer: classes de material 5, 8, 15, 25, 40 e 70 mil (029C); custos e prazos de desenvolvimento e fabricação dos 15 componentes na tabela 029C; testes de supercomputador, túnel e pista na tabela 029C. O mestre deriva dali um desembolso inicial de referência e avisa que isso não comprova sustentabilidade anual. Essa derivação não é catálogo.

## 3. O que falta nos catálogos

Presente em `data/catalogs/v1/`: categorias com grid, vagas, 24 corridas, nível mínimo de instalação e teto; perfis de investidor com capital e meta; 15 investidores; 14 instalações e 10 níveis; reputação inicial 10 e data inicial 1/1 da temporada 1 em `career_defaults.json`.

Ausente, embora a tabela ou a fórmula já esteja aprovada:

- patrocínio principal e secundário, transmissão, operação por GP e prêmios de corrida;
- extremos do prêmio de construtores e a identificação da fórmula linear;
- multa e bônus do investidor;
- inflação de 3% e o alcance “só oferta nova”;
- juros, prazos e limite de 30% do empréstimo;
- salários de staff e de pilotos, bônus e a regra dos 40%;
- 60% da venda, 50% do cancelamento e manutenção = base × nível, fora o que já está como preço-base;
- faixas e eventos de reputação, e o multiplicador 0,75 + 0,005R;
- pontos de acesso, reservas de 5 e 15 milhões e o fator 0,8 dos engenheiros;
- financiamento juvenil e os 150%;
- a alíquota de 25% da rescisão.

Q04 manda transformar todas as tabelas econômicas aprovadas em catálogos versionados antes da implementação. Esse passo não está feito. Inventar o número que a tabela não tem, para “completar” o arquivo, continuaria proibido.

## 4. Divergências entre texto antigo e decisão recente

| Tema | Texto antigo | Texto que prevalece | Efeito |
|---|---|---|---|
| Lista de F1000-015, “parâmetros pendentes” | Juros, multa, inflação, prêmios e teto ainda por aprovar | 029A, 029B, 029D e 031A aprovam tabelas e fórmulas. 031A diz que a rodada prevalece sobre pendência anterior conflitante | Não usar a lista de 015 como se os números ainda não existissem. O parágrafo antigo permanece no mestre como histórico |
| Fim dos contratos na promoção | A observação original de 015 falava em todos os contratos | 016.26 e 029A.32: só comerciais e fornecedores; profissionais ficam; dívida constituída fica | O consolidado segue a regra nova |
| Sidepods | Havia leitura de dois espaços | 029A.08: um espaço de sidepods, sete no total | Consolidado alinhado |
| Inflação do contrato vigente | 029A.19 deixou a aplicação “a definir” | 031A.04: vigente fixo; inflação nas ofertas novas. O consolidado inclui também preços, salários de referência e teto | O arredondamento da inflação não foi fechado |
| Base do limite de 30% | 029A.22 chamava a base de proposta | 031A.05–06: receita contratual garantida da temporada, sem empréstimo e sem prêmio incerto, sobre o saldo devedor agregado | É a regra atual |
| Execução da temporada e da reputação esportiva | Tabelas de prêmio, multa e reputação por resultado estão aprovadas | Q02 e Q03, PR #52: não executar transição na 0.2.0; não usar resultado fictício; bloquear vitória, pódio e título até a corrida | A tabela não foi revogada. Fica inativa até haver resultado real |

Não encontrei outro número monetário em que o consolidado contradiga a tabela de 029A, 029B ou 031A. Os catálogos existentes também não contradizem essas tabelas nos campos que possuem.

Q06 não é regra econômica. O mestre aprova declínio físico de 1–3 pontos a partir dos 33 anos e deixa “atributos físicos elegíveis” sem a lista (029D.12–13 e a pendência de 029D). O PR #52 considera reflexos e resistência física só depois de confirmar compatibilidade com o GDD. Essa confirmação não está no texto lido. Q06 segue condicional. Não é parâmetro para implementar.

## 5. Oficial e hipótese de laboratório

Os três laboratórios estão em PRs abertos, isolados, e o PR #52 não autoriza integrá-los.

| Origem | Oficial que o texto respeita | Hipótese que não pode virar regra |
|---|---|---|
| LAB-003, PR #13 | Centavos, 3% em oferta nova, teto, 1% ao mês, 90 dias pela obrigação mais antiga, instalações mínimas, cinco perfis | Probabilidade-base de 45% ao ano para patrocínio; renovação de 85%; pilotos a 12 mil por mês; folha de dois anos com quadro mínimo inventado para o cenário; triagem com reputação ≥ 5 e parcelas limitadas a 25% da receita, diferente dos 30% de 031A.06; arredondamento ao centavo mais próximo com empate afastado de zero; ponto fixo de oito casas na anuidade. O relatório separa hipótese de regra e avisa que o caixa acumulado e o uso máximo de teto de 35,72% saem dessas hipóteses |
| LAB-004, PR #16 | Grids 16/14/12, sete espaços, metas e tabelas de prêmio, decisão mensal | Chances de oferta 42% e 72%, renovação 50% e 74%, ofertas salariais de 100% a 130%, colchão em meses, nível experimental 4 e três pilotos mais três engenheiros por mês. Isso não está no GDD |
| LAB-006, PR #22 | Um contrato ativo, 1–5 temporadas, 25%, falha sem alterar estado, livre sem taxa | Meses restantes inteiros vindos de relógio sintético e salários múltiplos de 4 centavos para evitar fração. Q05 substitui a contagem inteira de meses ao exigir mês parcial. O artifício dos 4 centavos não é parâmetro oficial |

Nenhuma probabilidade de geração de oferta foi aprovada. 029A ainda registra a fórmula das ofertas como pendente.

## 6. Riscos de desequilíbrio, exploração e insolvência

Não executei simulação. O que segue é leitura da regra, não medição.

- Caixa fora do teto. Instalações, pilotos e vários salários não consomem o teto, e o caixa não usado passa de ano. Um capital inicial de 10 a 30 milhões contra 1,4 milhão de estrutura obrigatória deixa folga grande antes de qualquer corrida. Isso está escrito. Não é, por si, defeito. Também não prova que a temporada feche, como o próprio 029C adverte na derivação de referência.
- O resultado do LAB-003, em que 150 trajetórias chegam a 100 temporadas sem empréstimo, vale só para as hipóteses daquele laboratório. Não é evidência de que os cinco investidores oficiais sejam sustentáveis.
- Empréstimo. Se a receita “garantida” incluir prêmio ou transmissão ainda não devida de um modo mais largo que 031A.05, o limite de 30% infla. A exploração é de implementação, não da tabela.
- Centavo da parcela e do prêmio linear. A fórmula oficial não diz o resto. Sem regra de resto, duas implementações divergem no último centavo e a quitação antecipada pode sobrar ou faltar juros.
- Rescisão com mês parcial, antes de existir contagem e arredondamento. Demitir no primeiro ou no último dia do mês muda o saldo se cada chamada escolher um critério. É o buraco que Q05 deixou aberto de propósito.
- Venda a 60% com correção inflacionária. 029B.10 traz uma proposta operacional de corrigir cada desembolso desde a data, sem correção dupla, e não a fecha como decisão numerada. Correção dupla seria geração de caixa. Não implementar o método até ele ser aprovado.
- Cancelamento a 50% do “não executado” sem critério de avanço físico (029B.11). O jogador poderia cancelar quase no fim e recuperar metade se o avanço não estiver definido.
- Resultado fictício. Prêmio de corrida, prêmio de construtores, multa, bônus e reputação esportiva pagam ou punem conforme a posição. Q03 proíbe resultado fictício. Usar a tabela com uma classificação sintética criaria receita e reputação sem corrida. A tabela fica dormente.
- Duas economias. Integrar LAB-003 ou LAB-004 ao lado do domínio do jogador viola Q01 e o limite de 30%.
- Insolvência. O relógio oficial é a obrigação vencida e não paga. Caixa zero com nada vencido não inicia os 90 dias. O tratamento entre o dia 90 e o fim do ano continua aberto (031A.09). Na 0.2.0 não há rebaixamento executado (Q02); o game over da categoria de entrada, esse sim, está aprovado para quando a insolvência existir.

## 7. Arquitetura compartilhada, conforme Q01

Proposta de organização, sem código e sem parâmetro novo.

Um único núcleo econômico, puro, sem UI e sem relógio de parede. Jogador e equipes adversárias chamam as mesmas operações: aceitar ou recusar contrato, lançar folha, construir, emprestar, quitar, vender quando a regra permitir, registrar obrigação e avançar vencimento. A operação que falha não altera caixa, teto, contrato nem dívida.

A diferença aprovada de representação não é segunda tabela de preços. 031A.27 mantém adversário com orçamento, material e capacidade agregados, sem estoque peça a peça e sem recurso infinito. O preço, o teto, a multa e o juro são os do mesmo catálogo. 031A.26 limita a administração adversária a uma decisão mensal, mais a execução dos compromissos na data. Isso não inclui IA de corrida, resultado sintético nem transição de temporada: o limite do PR #52 diz isso com estas palavras.

Os lançamentos que dependem de classificação oficial ficam atrás de uma porta fechada na 0.2.0. A porta não aceita posição inventada. Prêmio de corrida, prêmio linear, multa e bônus do investidor e os eventos de reputação ligados a resultado ou a título não correm. Reputação por insolvência não regularizada não depende de corrida; pode existir quando o relógio de 90 dias for real.

O estado entra no snapshot da carreira, em centavos int64, com migração testada quando a produção for autorizada. Até lá, Q07 impede esse código na `main`.

## 8. Organização dos catálogos, conforme Q04

Proposta de arquivos. Os números seriam só os já aprovados. O que não tem número aprovado não entra no arquivo.

Manter, sem alteração nesta auditoria, os nove catálogos atuais. Acrescentar, numa versão nova do conjunto, antes de qualquer módulo econômico de produção:

| Catálogo proposto | Conteúdo já aprovado | Fica de fora até decisão |
| --- | --- | --- |
| Referências de patrocínio e transmissão | Tabela 029A, por categoria | Fórmula da oferta e probabilidade |
| Prêmios de corrida | Dez posições por categoria | Posição 11 em diante |
| Prêmio de construtores | Pmax, Pmin e a fórmula com N do grid | Resto da divisão |
| Operação de GP | 75 / 225 / 600 mil | Nada além disso |
| Acerto do investidor | 5/10/20/30/40/50 e bônus 5% até 25% | Nada |
| Inflação | 3% ao ano; vigente não reindexa | Modo de arredondar e a base de dias |
| Empréstimo | 1% ao mês, 12/24/36, limite 30%, fórmula da parcela | Resto da parcela e juros de mora |
| Salários de staff | Três colunas por função | As duas faixas interpoladas |
| Salários e bônus de pilotos | Cinco faixas, 40%, percentuais de bônus | Limiar de atributo que escolhe a faixa |
| Reputação | Faixas, eventos, M = 0,75 + 0,005R, inicial 10 | Eventos que Q03 desliga marcados como inativos, não apagados |
| Rescisão | Alíquota 25% e a frase de Q05 | Contagem de dias e arredondamento |
| Instalações, política | 60%, 50%, manutenção = base × nível | Método da correção e do avanço físico |
| Promoção, só dado | Pontos 25/15/5/0, limiar 50, reservas 5 e 15 milhões, fator 0,8 | Execução, que Q02 deixa na 0.4.0 |
| Formação | 15.000 por mês, 150%, máximo quatro | Nada além do texto |

O manifesto passaria a listar esses arquivos na mesma versão de conjunto. Enquanto o arredondamento não existir, o catálogo não deve gravar um modo de arredondamento “provisório”.

## 9. Multa de rescisão, conforme Q05

Regra anterior já aprovada: 25% dos salários restantes (029B.22 e 029D.06), e o salário do período contratado pode ser proporcional (029B.21). Q05 precisa o restante: a base é o salário do período contratual que ainda falta, incluindo meses parciais, e a alíquota continua 25%.

O PR #52 diz, na seção de limites, que Q05 não define a contagem dos dias nem o arredondamento monetário, e que isso deve ser especificado e aprovado quando necessário. Este parecer não escolhe mês de 30 dias, dias civis, segundos simulados, truncamento nem meio centavo.

Consequência prática: um contrato que termina numa fronteira inteira de mês pode ser descrito só com a alíquota e os salários mensais inteiros das tabelas, porque 25% de um número inteiro de dólares fecha em centavos. Um mês parcial introduz fração. Sem a convenção, duas contas corretas em relação ao texto atual podem diferir no centavo. O atalho do LAB-006, meses inteiros e salários múltiplos de 4 centavos, deixa de servir como especificação.

Até a aprovação da contagem e do arredondamento, a implementação de produção da rescisão parcial não atende Q05. A especificação pode registrar a alíquota e a proporcionalidade e apontar a lacuna, sem preenchê-la.

## 10. Decisões ainda pendentes

Não estão fechadas por 029A–031A nem por Q01–Q07:

- contagem de dias e arredondamento da rescisão (o próprio PR #52);
- resto em centavos da parcela do empréstimo e do prêmio linear;
- arredondamento da inflação de 3%;
- juros de mora, citados como ainda por definir na conciliação de 029A;
- fórmula e calendário das ofertas comerciais, inclusive dos dez investidores sem perfil inicial;
- limiares que separam as cinco faixas salariais e a interpolação das duas faixas do staff;
- critério de avanço físico do cancelamento a 50% e o método, ainda proposto, da correção na venda a 60%;
- o que acontece entre o 90º dia de insolvência e a virada do ano;
- se multa, bônus e prêmio de construtores, que exigem posição e não estão nomeados na frase de Q03, permanecem dormentes junto com vitória, pódio e título. A proibição de resultado fictício aponta que sim. Falta a confirmação explícita do criador para não alargar Q03 por inferência;
- Q06, condicional e fora do razão;
- qualquer probabilidade usada nos laboratórios.

## 11. Cenários de teste e aceite

Proposta. Nenhum foi executado aqui. O teste que dependa de convenção ausente fica bloqueado, não “passando” com um critério inventado.

| ID | Cenário | Aceite |
|---|---|---|
| T01 | Falha no meio de um lançamento | Caixa, teto consumido, reserva, dívida e contratos ficam iguais ao estado anterior |
| T02 | Gasto de engenharia acima da margem livre, e salário de piloto no mesmo valor | O primeiro é recusado. O segundo não debita o teto |
| T03 | Pedido de empréstimo | Recusado se o saldo devedor agregado passasse de 30% da receita contratual garantida. Prêmio futuro e o próprio empréstimo não entram na base |
| T04 | Caixa zero sem obrigação vencida, e depois uma obrigação vencida e não paga | Os 90 dias não começam no primeiro caso. Começam no segundo |
| T05 | Contrato vigente atravessa a virada; oferta nova no mesmo perfil | O valor vigente não muda. A oferta nova pode aplicar 3% só quando o arredondamento estiver aprovado. Até lá, o teste cobre apenas o vigente fixo |
| T06 | Jogador e adversário recebem a mesma operação e os mesmos dados | O delta de caixa, teto e dívida é o mesmo |
| T07 | Tentativa de creditar prêmio ou reputação de vitória sem resultado oficial | Recusada. Nenhuma posição sintética é aceita |
| T08 | Carga do conjunto de catálogos sem um arquivo da seção 8 | A leitura do conjunto falha. Não há padrão silencioso |
| T09 | Cinco perfis pagam só a estrutura obrigatória de nível 1 da F3000, em centavos do catálogo | O débito é a soma do catálogo. O caixa restante não é negativo. Isso não afirma sustentabilidade da temporada |
| T10 | Rescisão em fronteira de mês, salário da tabela | 25% do salário mensal vezes os meses inteiros restantes, em centavos exatos |
| T11 | Rescisão com mês parcial | Não faz parte do aceite enquanto contagem e arredondamento não forem aprovados. O teste existe e fica marcado como bloqueado |
| T12 | Venda a 60% e cancelamento a 50% | Não entram no aceite da 0.2.0 enquanto o método de correção e o avanço físico não forem aprovados |

A07 da AUD-GROK-002, sobre os cinco investidores serem viáveis na temporada, continua sem demonstração oficial. T09 não o substitui.

## 12. Sequência econômica da 0.2.0

Recomendação ao coordenador. Não é autorização de código. Q07 permite escrever e auditar a especificação antes de a 0.1.0 terminar. O código de produção continua atrás da fundação.

1. Especificar os catálogos da seção 8 só com número aprovado, e a lista do que está de propósito ausente.
2. Especificar o núcleo único da seção 7 e a porta fechada dos lançamentos que exigem classificação.
3. Especificar obrigações e o turno de três dias apenas no que a folha, a obra e os 90 dias precisam. Sem transição de temporada.
4. Contratos de aceitar ou recusar, investidor, patrocínio, staff e piloto, com a rescisão inteira de T10 e a parcial de T11 bloqueada.
5. Instalações só no pagamento, no prazo em dias e na manutenção = base × nível. Venda e cancelamento ficam de fora até a decisão do método.
6. Folha do dia 1 e mercado sem gerador de oferta. Se a oferta não tiver regra aprovada, o teste injeta a oferta como dado, não como probabilidade de laboratório.
7. Chamada adversária mensal sobre o mesmo núcleo, sem resultado esportivo.
8. Só então, e só depois da 0.1.0, implementar nessa ordem. Não copiar `tests/experiments` de LAB-003, LAB-004 ou LAB-006.

## Achados

| ID | Pri. | Evidência | Esperado × observado | Confiança |
|---|---|---|---|---|
| E01 | P1 | Q04; lista de `data/catalogs/v1/`; tabelas 029A, 029B e 029D | As tabelas econômicas aprovadas deveriam estar em catálogo antes do código. A maior parte não está | Alta |
| E02 | P1 | LAB-003, triagem a 25% e reputação ≥ 5; LAB-004, percentuais de oferta; PR #52, sem integração | Hipótese de laboratório não é regra e, no limite de crédito, diverge dos 30% de 031A.06 | Alta |
| E03 | P2 | F1000-015, parâmetros pendentes, contra 029A e 031A | Quem ler só o bloco antigo trata como abertos números já aprovados | Alta |
| E04 | P2 | Q05 e o limite do PR #52 | A proporcionalidade com mês parcial está aprovada. A contagem dos dias e o centavo não estão | Alta |
| E05 | P2 | 029A.15 e 029A.20 | As fórmulas do prêmio linear e da parcela não têm resto aprovado | Alta |
| E06 | P2 | Q03; 029A.12–15 e 029A.05–07 | Prêmio e multa precisam de posição. Resultado fictício está proibido. Falta confirmação de que esses lançamentos também ficam dormentes na 0.2.0 | Alta para a lacuna; a extensão além de vitória, pódio e título é leitura, não decisão nova |
| E07 | P3 | 029B.10–11 | Venda a 60% e cancelamento a 50% existem; o método da correção e o avanço físico não | Alta |
| E08 | P3 | 029D.12–13 e Q06 | O declínio físico não nomeia reflexos e resistência. Q06 permanece condicional e fora deste razão | Alta |

Nenhum P0. Não há, nesta leitura, perda de save nem lançamento implementado de forma errada: o domínio econômico de produção ainda não existe. `modules/` segue só com README.

## Limitações

Não reexecutei LAB-003, LAB-004 nem LAB-006. Não li até o fim os CSVs e os gráficos desses relatórios; li as regras, as hipóteses e os avisos de que o resultado depende delas. Não extraí de novo cada linha de 029E, de materiais além da tabela 029C, nem o GDD mestre fora das seções econômicas e de versão. Não abri o diff de código dos laboratórios além dos relatórios e da especificação do LAB-006. O PR #52 não está mergeado; as decisões foram lidas nele, como registro da aprovação do criador, e não foram editadas.

## Próximos passos sugeridos

1. Não implementar produção econômica e não mergear laboratório.
2. Confirmar com o criador o item E06, se multa, bônus e prêmio de construtores ficam dormentes na 0.2.0.
3. Especificar contagem de dias e arredondamento da rescisão, e o resto das fórmulas de parcela e de prêmio, antes de qualquer código que precise deles.
4. Preparar, se Q07 for usado, só a especificação dos catálogos e do núcleo único.

**CONTINUAR NO CHAT ATUAL** para esclarecer este parecer. **NOVO CHAT** para outra auditoria. Não iniciar a AUD-GROK-004 a partir daqui.
