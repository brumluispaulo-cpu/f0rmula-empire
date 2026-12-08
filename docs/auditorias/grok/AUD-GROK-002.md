**AUD-GROK-002 — Dependências e planejamento da versão 0.2.0**

Encaminhar ao ChatGPT (coordenação). Parecer consultivo. Não implementa a 0.2.0, não altera código, regras, especificações nem parâmetros aprovados, e não realiza merge.

| Campo | Valor |
|---|---|
| Repositório | [brumluispaulo-cpu/F-rmula-1000-manager](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager), privado |
| SHA da `main` consultada | `1cff3aa8c739a1915582a625268d15b18a5e3f9a` |
| Plano | `docs/PLANO-DE-DESENVOLVIMENTO.md`, rev. 1.0, F1000-032B |
| Decisão de versões | `docs/REGISTRO-DE-DECISOES.md`, F1000-032B.01–15, status APROVADO |
| GDD | `docs/GDD-CONSOLIDADO.md`, rev. 1.2.0, blob `22e8d88d` |
| Decisões DEV-010 | PR [#48](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/48), `docs/entregas/DEV-010-DECISOES.md` @ `bac2fa09`, não mergeado |
| Testes nesta sessão | Nenhum. Não reexecutei suíte, laboratório nem compilação |

**Parecer:** a 0.2.0 está definida como gestão e pessoas, e ainda não tem módulo de produção. `modules/` contém só `README.md`. Os laboratórios úteis são provas isoladas em `tests/experiments/`, com hipóteses que não são regra oficial. A implementação de produção depende da 0.1.0 (F1000-032B.02 e a linha 0.2.0 do plano). Esta sequência é proposta de coordenação, não alteração do plano aprovado. Nenhum P0 novo. Isto não é aprovação para programar a 0.2.0.

## 1. Fontes e o que a 0.2.0 é

F1000-032B.01 reduz o jogo a cinco versões e mantém todas as funcionalidades aprovadas. 032B.02 reserva a primeira versão à fundação, criação, interface e saves. 032B.06 manda produzir catálogos conforme as dependências. 032B.07 manda especificar cada entrega antes de implementar. 032B.15 autoriza especificações e entregas progressivas conforme dependências, não autoriza saltar a 0.1.0.

O plano, release 0.2.0 Gestão e pessoas, lista:

- calendário gerencial;
- economia e teto;
- contratos;
- infraestrutura;
- funcionários;
- mercado;
- pilotos;
- formação;
- reputação e evolução.

Dependência e aceite escritos no plano: 0.1.0; transações conservam recursos; capacidades e contratos; avanço por horas e eventos; cinco investidores viáveis; regras não implementadas bloqueadas.

O que o plano coloca fora da 0.2.0, e portanto não entra nesta sequência como entrega de produção:

- 0.3.0: centros de projeto, materiais, fornecedores, produção, testes de peças, estoque, componentes externos, manutenção, acertos e modelos 3D.
- 0.4.0: circuitos, sessões, corrida, estratégia, IA, temporadas, transições, regulamentos, telemetria, relatórios, histórico, tutorial, áudio e integração.
- 1.0.0: calibração, validação integrada e direitos.

A palavra “IA” e as palavras “temporadas, transições” estão na linha 0.4.0, não na 0.2.0. O calendário da 0.2.0, no texto do plano, é o gerencial. Promoções, rebaixamentos e o ciclo de regulamento não foram movidos para a 0.2.0 por este parecer.

Decisões D01–D09 do PR #48 valem para o APK 0.1.0. Nenhuma delas escolhe parâmetro novo da 0.2.0. D08 adia o diagnóstico TEC-002.1 e mantém os laboratórios fora da integração daquela entrega.

Na `main` atual o produto termina no DEV-008 mais a especificação do DEV-009. O DEV-009 de código continua no PR [#43](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/43). Não há `docs/entregas/DEV-010.md`. O PR [#49](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/49) é etapa documental de ambiente Android, sem APK e sem aceite de licenças. A 0.1.0 segue incompleta. Isso continua sendo o portão da 0.2.0.

## 2. Módulos necessários

Nomes abaixo descrevem fronteiras já escritas no plano e no GDD. Não são pastas criadas. `modules/` segue vazio de código, como o README prevê para releases a partir da 0.2.0.

| Módulo | Regra de referência | O que precisa existir para o aceite do plano | Já na `main` |
|---|---|---|---|
| Calendário gerencial | GDD §1, turno de três dias interrompido por evento; F1000-003 e F1000-014 | Avanço por horas simuladas, sem pular vencimento, sem relógio de parede | Só `simulation/logical_clock.gd` (tick de 500 ms). Sem turno, sem agenda |
| Economia e teto | GDD §2, F1000-015 e F1000-029A | Caixa em centavos, teto, reserva, empréstimo, insolvência de 90 dias; transação que falha não consome recurso | `core/domain/values/money.gd` e catálogos de investidor/instalação. Sem razão contábil |
| Infraestrutura | GDD §3, F1000-016 e F1000-029B | Níveis, obra paga no início, prazo em dias, capacidade, manutenção, venda 60% | Catálogos `facilities.json` e `facility_levels.json`. Sem obra em andamento |
| Funcionários | GDD §3 | Sete funções, alocação por capacidade, folha no dia 1 | Não |
| Contratos | GDD §§2–4, F1000-017 | Investidor, até sete patrocínios, profissionais e pilotos, 1–5 temporadas, rescisão 25% | Não. A criação da equipe não conclui finanças nem carros (aceite do DEV-006) |
| Mercado | GDD §§2–4 | Ofertas aceitas ou recusadas, sem contraproposta; vaga e caixa | Não |
| Pilotos | GDD §4, F1000-017 e F1000-029D | 16 atributos, potencial, titular e reserva, contrato | Não |
| Formação | GDD §4 | Academia 16–23, custo mensal, até quatro jovens, prioridade de contratação | Não |
| Reputação e evolução | GDD §§2 e 4 | Índice 0–100, multiplicador comercial, ganho anual por idade, declínio físico desde os 33 | Reputação inicial 10 está no catálogo usado pelo DEV-004/006. Sem eventos nem evolução |

Tabelas de salário, patrocínio, transmissão, prêmio e operação por GP estão no GDD §2 e não estão em `data/catalogs/v1/`. Os arquivos dessa pasta são `career_defaults`, `categories`, `countries`, `facilities`, `facility_levels`, `identity_symbols`, `investor_profiles`, `investors`, `livery_templates` e `manifest`. O relatório do LAB-003 registra a mesma lacuna: esses valores “vêm das tabelas aprovadas do GDD, pois ainda estão fora dos catálogos DEV-004”.

## 3. Laboratórios que podem contribuir

Contribuição significa invariante ou cenário reutilizável numa especificação futura. Não significa merge. Todos os PRs abaixo estão abertos, nenhum fechado sem merge foi encontrado na consulta anterior, e o código amostrado fica em `tests/experiments/`.

| Laboratório | PR | Uso honesto para a 0.2.0 | Não reutilizar como regra |
|---|---|---|---|
| LAB-005 calendário | [#18](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/18) | Turno de 72 h, fila, gate, atividades só no tempo decorrido, folha como token no dia 1, ordem experimental de encerramento | Datas de fim de semana, corrida sintética, “não simular economia real”. Parte do escopo mistura temporada inteira, que o plano lista na 0.4.0 |
| LAB-003 economia | [#13](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/13) | Centavos, inflação 3%, teto, empréstimo 1% ao mês, 90 dias, instalações mínimas, cinco perfis | Probabilidades de patrocínio, escore esportivo ±25, salários de teste, “não inferir viabilidade econômica” no recorte do LAB-005 e vínculo gasto-resultado declarado como hipótese no próprio relatório |
| LAB-006 contratos | [#22](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/22) | Um contrato ativo, 1–5 temporadas, rescisão 25%, transferência paga a multa, falha não altera estado | Meses restantes informados por relógio sintético; arredondamento de data parcial adiado pelo próprio texto; sem folha e sem preferência de oferta |
| LAB-007 evolução | [#24](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/24) | 16 atributos, teto de ganho por idade, não passar do potencial, declínio 1–3 a partir dos 33 | Quais atributos são físicos é “subconjunto experimental”; sem aposentadoria e sem fórmula de treino |
| LAB-004 administração adversária | [#16](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/16) | Grelhas 16/14/12, decisão mensal, mercado com desempate por ID, caixa e teto | Perfis, chances 42/72/50/74 e escassez de três pilotos por mês são hipóteses. O plano não pôs “IA” na 0.2.0 |
| LAB-008 experiência de pista | [#25](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/25) | Fórmula aprovada do ganho, se a 0.2.0 vier a receber eventos de sessão já autorizados | Não há sessão na 0.2.0 do plano. Circuito e corrida são 0.4.0 |
| LAB-009 adaptação ao carro | [#26](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/26) | Nenhuma entrega da 0.2.0 | Peças e acerto são 0.3.0; a fórmula de milésimos é hipótese |
| LAB-010 fadiga | [#28](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/28) | Nenhuma entrega da 0.2.0 | Depende de distância de corrida; coeficientes são hipótese |
| LAB-001, 002, 011–018 | PRs #10, #12, #29, #31, #32, #34, #37, #38, #40, #42 | Nenhum módulo da linha 0.2.0 | Motor, circuitos, combustível, híbrido, pneu, clima, desgaste, falha, freio e setor |

LAB-003 e LAB-004 não têm `docs/labs/LAB-00N.md` na branch; o que existe é o relatório. LAB-005, 006, 007 e 008 têm especificação de laboratório, marcada como prova isolada e sem merge. Não li os relatórios até o fim nem reexecutei os testes que eles citam. Não afirmo que estejam verdes hoje.

## 4. Dependências entre os domínios

Ordem lógica observada nas regras, não uma ordem de pessoas:

1. Relógio gerencial antes de qualquer custo que dependa de dia, hora ou vencimento. Sem ele, folha, obra, contrato e os 90 dias de insolvência não têm instante comum.
2. Razão de caixa e teto antes de contratar, construir ou aceitar patrocínio. A falha precisa ser atômica sobre o mesmo estado.
3. Capacidade de instalação antes de admitir funcionário, projeto ou jovem. A tabela de níveis já está no catálogo; a ocupação não.
4. Contrato antes de folha e antes de mercado. Não há salário a pagar nem vaga a disputar sem vínculo com duração e rescisão.
5. Elenco de pilotos e funcionários antes de evolução, academia e reputação individual. Evolução sem pessoa é contador solto.
6. Mercado do jogador antes da administração adversária. O LAB-004 hoje tem economia própria. Se a IA não passar pelos mesmos comandos, caixa e teto divergem do GDD.
7. Reputação comercial pode existir sem corrida, porque meta de investidor, promoção e insolvência não exigem volta. Vitória, pódio e título exigem resultado esportivo. O plano só coloca corrida na 0.4.0.
8. Formação depende de centro de treinamento, caixa mensal e vaga de contrato. Não depende de pista.
9. Experiência de pista, fadiga e adaptação ao carro dependem de sessão ou peça. Ficam fora da integração da 0.2.0 enquanto essas entregas não existirem.
10. Persistência por último, quando o estado novo estiver fechado. O snapshot atual é o de carreira v2 (DEV-005/008). Cada módulo que gravar campo novo mexe em `career_snapshot.gd` e no codec.

O estado de produção hoje é rascunho ou equipe criada, identidade, RNG e saves. Não há fila de eventos, lançamento, funcionário nem piloto no domínio. Conferido em `core/domain/career/` e no README de `core/`.

## 5. O que pode ser feito ao mesmo tempo

Sem conflito de arquivo, agora, e sem mudar produção:

- Auditoria dos PRs de laboratório, cada um na própria pasta `tests/experiments/`.
- Leitura do DESIGN-001 (PR #44) e do ART-001 (PR #20). Não são módulos da 0.2.0.
- Rascunhos de especificação em arquivos novos e distintos, se o coordenador abrir essa frente. 032B.07 e 032B.15 permitem especificar conforme a dependência. Não autorizam editar o GDD nem o registro.

Não em paralelo sobre os mesmos arquivos de produção, quando a implementação for autorizada:

- calendário, economia, contratos e saves, porque todos estendem o mesmo snapshot, o dispatcher e o codec;
- LAB-003 e LAB-004, se alguém tentar copiar os dois modelos para `modules/`;
- PRs #43, #45 e #49, que acrescentam linhas no fim de `docs/REFERENCIAS-EXTERNAS.md`. O #49 declara esse conflito com o #45. Não retestei o merge.

Pode ser paralelo depois de um contrato de estado escrito e estável:

- telas que só leem DTOs;
- catálogos novos em arquivos novos, sem reeditar `manifest.json` ao mesmo tempo em dois PRs;
- testes de um módulo cuja porta já foi congelada na especificação.

## 6. Sequência técnica proposta

Proposta para o coordenador. Não cria entrega nem autoriza código. Cada passo só começa depois da especificação própria e da auditoria, como em 032B.07 e 032B.08. Falha crítica do passo anterior bloqueia o dependente (032B.11).

| Passo | Conteúdo | Depende de | Por que nesta ordem |
|---|---|---|---|
| G0 | 0.1.0 na `main`: DEV-009 integrado e DEV-010 com o aceite do plano, inclusive idiomas, preferências e APK de fundação | Estado atual | 032B.02 e a coluna de dependência da 0.2.0 |
| E1 | Especificação do catálogo econômico que ainda está só no GDD, sem número novo | G0 para merge de dado; o texto pode ser rascunhado antes | 032B.06. Evita constante espalhada |
| E2 | Especificação do turno gerencial: 72 h, interrupção, atividades, gates bloqueados quando a regra for de corrida | E1 não é pré-requisito lógico; G0 para código | É o relógio dos outros |
| E3 | Especificação da razão, do teto e da reserva, com falha atômica | E2 para vencimentos; o livro pode ser especificado contra um relógio de fixture | Aceite “transações conservam recursos” |
| E4 | Instalações operando: obra, prazo, capacidade, manutenção | E2 e E3 | Obra consome dia e dinheiro |
| E5 | Contratos de investidor, patrocínio, funcionário e piloto | E3 e E4 | Vaga e caixa |
| E6 | Folha e quadro, no dia 1, limitado pela capacidade | E2, E4 e E5 | Funcionários |
| E7 | Pilotos, atributos e evolução anual; academia em seguida | E4, E5 e E6 | Pessoa antes de treino |
| E8 | Mercado do jogador: aceitar ou recusar | E5–E7 | Sem algoritmo novo até decisão |
| E9 | Reputação que não exige corrida; eventos de vitória, pódio e título ficam bloqueados ou atrás de porta explícita | E3 e E5 | Não fingir campeonato |
| E10 | Administração adversária, só se a decisão de escopo a incluir na 0.2.0, pelos mesmos comandos de E3–E8 | E8 | Evita segunda economia |
| E11 | UI, migração de save e suite de aceite da versão | E2–E9, e E10 se existir | 032B.12 e 032B.13 |

E8 e E9 podem ser especificados em arquivos diferentes enquanto E2–E7 estão em auditoria, desde que não fechem fórmula que E1–E7 ainda não fixaram.

## 7. Riscos de integração e conflito entre desenvolvedores

- Copiar laboratório para produção. As branches trazem probabilidade, escore esportivo, atributo físico experimental e arredondamento provisório. Isso criaria regra não aprovada.
- Duas economias. LAB-003 simula uma equipe isolada. LAB-004 simula 41 adversárias com outro calendário sintético e outras chances. Integrar os dois sem um único razão quebra o teto e o caixa.
- Bases antigas. LAB-005 está em `f4955ad6`, LAB-003 em `9d0a78a4`, LAB-006 a LAB-010 em `11b3e56a` ou perto disso. A `main` é `1cff3aa8`. Não executei merge. O conflito de conteúdo pode ser pequeno porque as pastas são novas; o conflito de premissa é certo: esses laboratórios não conhecem o save do DEV-008 nem a navegação do DEV-007.
- Snapshot único. Dois desenvolvedores em `career_state.gd`, `career_snapshot.gd`, `persistence/saves/` e `core/application/career/` no mesmo ciclo vão colidir. A especificação do estado precisa ser de um PR só.
- Save. Campo novo sem migração apaga ou recusa carreira da 0.1.0. 032B.13 pede migração testada e aviso. O DEV-008 já recusa formato desconhecido; a 0.2.0 não pode passar a sobrescrever.
- Resultado esportivo sintético apresentado como corrida. 032B.05 e 032B.12 proíbem simular o que não existe e mostrar incompleto como pronto. O shell deve continuar bloqueando corrida, oficina e engenharia.
- Três PRs documentais da 0.1.0 editam `docs/REFERENCIAS-EXTERNAS.md` (#43, #45, #49). Não é módulo da 0.2.0, mas qualquer auditoria que também anexe linha nesse arquivo entra na mesma fila.
- PR #23 e #27 alteram `project.godot` e `export_presets.cfg`. Continuam fora da 0.2.0 e fora da 0.1.0, pelos títulos.

## 8. Critérios objetivos de aceite da 0.2.0

Medíveis em teste headless, salvo onde o plano já exige aparelho na grande versão (032B.09). Não substituem o aceite do plano; detalham como verificá-lo. Números são os já escritos no GDD ou no plano. Onde o laboratório inventou coeficiente, o critério é a ausência desse coeficiente.

| ID | Critério | Falha se |
|---|---|---|
| A01 | A `main` contém a 0.1.0 com DEV-009 e o APK de fundação registrado na entrega DEV-010 | A 0.2.0 for declarada pronta em cima de `1cff3aa8` ou só do PR #43 |
| A02 | Comando de dinheiro que falha devolve o estado anterior: caixa, teto consumido, contratos e snapshot iguais | Qualquer campo mudar no erro |
| A03 | Gasto dentro do teto é recusado quando passa da margem reservada ou do caixa livre. Piloto, instalação e setores fora do teto não debitam o teto | Um teste de piloto reduzir a margem regulamentar, ou um projeto passar com caixa insuficiente |
| A04 | Avanço pede no máximo 72 h e para no primeiro evento obrigatório. Atividade não progride além do intervalo em que esteve ativa. A folha do dia 1 não é pulada | O teste de gate ou de vencimento no meio do turno for ignorado |
| A05 | Obra e admissão respeitam a tabela de capacidade do catálogo de níveis | Contratar ou projetar acima da linha do nível |
| A06 | Uma pessoa tem no máximo um contrato ativo, duração 1–5 temporadas, rescisão 25% dos salários restantes em centavos, dois titulares e um reserva | Duplo vínculo, multa diferente ou elenco fora de 2+1 |
| A07 | As cinco identidades de investidor do catálogo abrem a temporada 1 com instalações mínimas da categoria de entrada e caixa não negativo depois desse pagamento, sem empréstimo novo para a reserva de promoção | Algum dos cinco perfis nascer insolvente ou sem oferta |
| A08 | Regras de corrida, peça, estoque e áudio permanecem bloqueadas na navegação, com motivo visível | Alguma dessas telas concluir ação de jogo |
| A09 | Save da carreira anterior à 0.2.0 ou migra com teste, ou é recusado com aviso, e nunca é apagado em silêncio | Carga sobrescrever, truncar ou apagar o arquivo incompatível |
| A10 | A mesma semente e a mesma lista de comandos produzem o mesmo razão, a mesma fila e os mesmos atributos | Segunda execução divergir |
| A11 | Textos novos têm chave pt-BR e en, sem motivo técnico cru | Chave só num idioma ou código interno na tela |
| A12 | CI headless da `main` no SHA da versão inclui os testes A02–A11. Aparelho, se houver APK da 0.2.0, fica em evidência da entrega, não numa afirmação desta auditoria | O relatório citar teste não executado |

A07 não está demonstrado pelos laboratórios. O LAB-003 declara hipóteses de esporte e de oferta e não é aceite oficial. O critério usa só o catálogo e o pagamento inicial das instalações mínimas, que o GDD já define.

## 9. Decisões do criador ainda necessárias

Não estão em D01–D09 nem no texto fechado do plano.

| ID | Decisão | Por que não dá para inferir |
|---|---|---|
| Q01 | A administração mensal das equipes adversárias entra na 0.2.0 ou espera a “IA” da 0.4.0? | O plano não lista IA na 0.2.0. O LAB-004 existe e o mercado sem adversário não exercita o aceite inteiro |
| Q02 | Encerramento de temporada, promoção e regulamento ficam no calendário gerencial ou na 0.4.0? | O plano separa “calendário gerencial” de “temporadas, transições”. O LAB-005 junta os dois e marca parte como hipótese |
| Q03 | Reputação por vitória, pódio e título fica bloqueada até a 0.4.0, ou há uma porta estatística explícita e rotulada como incompleta? | Sem corrida não há resultado oficial. Um escore sintético seria parâmetro novo |
| Q04 | Os salários, prêmios, patrocínios, transmissão e operação por GP passam a catálogo versionado antes do código? | 032B.06 pede catálogo conforme dependência; hoje estão só no GDD |
| Q05 | Como se conta o mês parcial da rescisão de 25%? | O LAB-006 adia o arredondamento de propósito |
| Q06 | Quais dos 16 atributos declinam a partir dos 33 anos? | O GDD diz declínio físico. O LAB-007 escolheu reflexos e resistência só como fixture |
| Q07 | A especificação da 0.2.0 pode ser mergeada na `main` antes do APK 0.1.0, ou só depois de G0? | 032B.15 permite preparar especificação; a coluna de dependência da 0.2.0 cita a 0.1.0. Código de produção antes de G0 não está sustentado por este parecer |

Enquanto Q01–Q03 e Q05–Q06 estiverem abertas, a especificação correspondente não deve escolher o valor. Q04 e Q07 são de ordenação, e o coordenador pode recomendá-las ao criador sem mudar número de jogo.

## 10. Publicação da AUD-GROK-001

Na abertura desta tarefa não havia pull request com head `audit/grok-001`. A branch existia, no commit `252920336e14dacf4deafb71f740f1df5237b36f`, com um único arquivo, `docs/auditorias/grok/AUD-GROK-001.md`, pai `1cff3aa8`.

O formulário do conector, na tarefa anterior, não concluiu o PR. Nesta tarefa a publicação foi retomada com a conta já autenticada no GitHub. O PR aberto é o [#50](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/50). Não foi mergeado. O arquivo da AUD-GROK-001 não foi reescrito aqui.

## Achados

| ID | Pri. | Evidência | Esperado × observado | Confiança |
|---|---|---|---|---|
| G01 | P1 | Plano, 032B.02; `modules/README.md`; PR #43 aberto; sem `DEV-010.md` | A 0.2.0 depende da 0.1.0. A fundação ainda não está fechada na `main` | Alta |
| G02 | P1 | Lista de `data/catalogs/v1/`; LAB-003, seção Fontes | Tabelas econômicas do GDD ainda não são catálogo. Implementar agora espalha número | Alta |
| G03 | P1 | Specs e relatórios LAB-003 a LAB-010; pastas `tests/experiments/` | Laboratório não é módulo. Hipótese de probabilidade, escore e atributo físico não pode entrar na produção | Alta |
| G04 | P2 | Plano 0.2.0 contra plano 0.4.0; LAB-005 §1 | Calendário gerencial e temporada/transição/IA estão em releases diferentes e o laboratório mistura os dois | Alta para o texto; a escolha é Q01–Q03 |
| G05 | P2 | `core/domain/career/` e README de `persistence/` | Vários desenvolvedores no mesmo snapshot e no mesmo codec vão colidir | Alta |
| G06 | P2 | Relatórios LAB-003 e LAB-004 | Dois modelos de caixa, incompatíveis entre si e com o domínio vazio da `main` | Alta |
| G07 | P3 | Último parágrafo do plano, já citado na AUD-GROK-001 como F08 | O status “DEV-001 aguardando implementação” continua obsoleto. Não corrigido, porque esta tarefa não edita esse arquivo | Alta |

Nenhum P0. Não há, nesta leitura, perda de save nem defeito novo no código integrado. Também não houve reexecução da suíte, então a ausência de P0 não é certificado do DEV-008.

## Limitações

Não li o GDD mestre nem o corpo inteiro do registro (111 759 caracteres); li o status e os itens 032B.01–15. Não li os relatórios LAB-003 e LAB-004 até o fim, nem os resultados numéricos. Não abri o desenho do DESIGN-001. Não confirmei CI individual de cada laboratório nesta sessão. Não fiz merge de prova. O critério A07 é leitura do plano e do GDD, não uma simulação executada aqui.

## Próximos passos sugeridos

1. Avaliar o PR #50 e este relatório. Não mergear laboratório nem iniciar código da 0.2.0.
2. Fechar a 0.1.0 antes de G0.
3. Levar Q01–Q07 ao criador antes das especificações E8–E10 e da rescisão parcial.
4. Se houver autorização só para texto, abrir especificações em arquivos novos, uma por PR, sem parâmetro novo.

**CONTINUAR NO CHAT ATUAL** para esclarecer este parecer. **NOVO CHAT** para outra auditoria.
