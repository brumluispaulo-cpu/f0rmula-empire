# DEV-019+020 — Relatório de entrega: pessoas e mercado de profissionais

Status: **aguardando auditoria (FEM-CCH)** | Alvo: v0.2.0 | Data: 25/12/2026
Branch: `dev/019-020-pessoas-mercado` | Base: `main` @ `62e759f`, com a `002ed1b` (PRs nº 162 a 164 e 166 a 171) mesclada | Executor: FEM-CCD (Claude Code)
Especificação: [DEV-019+020](DEV-019-020.md) rev. 1.2, com os nomes da [CONT-002](CONT-002.md) rev. 2.0

> CI do GitHub suspenso por custo (OPS-CI-02). A suíte completa local é rodada no último commit; o SHA e a linha RESUMO ficam em comentário no PR.

## 1. Resultado

A carreira passa a ter pessoas. Toda carreira nova começa com 105 profissionais livres (15 por função, 3 por faixa) e nenhum funcionário. O jogador envia proposta, recebe a resposta às 0h do dia seguinte e, se aceita, paga os dias que restam do mês e a folha até dezembro. Um save anterior ganha o mercado no dia seguinte ao da abertura. O catálogo sobe para a 2.4.0. O snapshot continua na v5, com duas seções novas, `people` e `market`. Não há tela nova.

| Verificação | `main` @ `002ed1b` | Com a entrega |
| --- | --- | --- |
| Arquivos de teste | 156 | 165 |
| Testes | 914 | 969 |
| Catálogos | 30, com 269 registros | 32, com 302 registros |

Partiu da `62e759f`, com 894 testes. O resultado da suíte no último commit fica no PR. As ferramentas Android, na parte simulada, passam nas 357 verificações; o `shellcheck` não está instalado nesta sessão.

## 2. O que mudou

| Arquivo | Conteúdo |
| --- | --- |
| `core/domain/people/people_slice.gd` | Recorte do catálogo: funções, faixas, tipo do salário e grupo de vagas |
| `core/domain/people/staff_vacancies.gd` | Vagas por grupo, pela função de capacidade da DEV-018 (R3) |
| `core/domain/people/payroll_schedule.gd` | Parte imediata e folhas até 31/12 |
| `core/domain/people/person_names.gd` | País e nome de toda pessoa gerada, com as combinações proibidas; a DEV-021+022 usa a mesma |
| `core/domain/people/people_section.gd`, `team_people.gd` | Seção do save; receber pessoas, contratar, conferir vagas |
| `core/domain/market/market_slice.gd`, `market_stream.gd`, `market_generation.gd` | Recorte, fluxo de sorteio próprio e geração dos 105 |
| `core/domain/market/offer_scoring.gd`, `offer_resolution.gd` | Razão, escore, fator, desempate e conferência acumulada |
| `core/domain/market/market_section.gd`, `team_market.gd` | Seção do save; abrir, enviar, responder |
| `modules/people/`, `modules/market/` | Um comando, oito consultas e `next_due`, cinco eventos |
| `entity_id_allocator.gd`, `economy_module.gd`, `calendar_module.gd`, `production_modules.gd` | Namespaces, pedidos assinados, ordem e fábrica do gerador |
| `data/catalogs/v2/`, `catalog_schema.gd`, `catalog_content_rules.gd`, `catalog_set_validator.gd`, `tools/` | Catálogo 2.4.0 |
| `localization/` | 18 textos em pt-BR e en |

Contratos: [CONTRATOS-TECNICOS §18](../CONTRATOS-TECNICOS.md), [ESTADO-DA-CARREIRA §15](../ESTADO-DA-CARREIRA.md), [CATALOGOS](../CATALOGOS.md) e [SALVAMENTOS §6](../SALVAMENTOS.md).

**Recortes do catálogo (§4.8).** `people`: `staff_functions`, `staff_salary_references`, `contract_rules`, `facility_capacities`, `countries` e o recorte das instalações. `market`: `market_rules`, `person_names`, `reputation`, o recorte do `people` e o do teto de gastos.

## 3. Desvios da especificação

| Ponto | O que foi feito | Motivo |
| --- | --- | --- |
| `catalog_set_validator.gd` fora da §3 | Confere ponto médio, soma dos pesos, divisões exatas e um conjunto de nomes por país | R5 e H2 pedem a recusa, e as regras entre registros ficam nesse arquivo desde a DEV-012 |
| `person_names.gd`, arquivo novo fora da §3 | Sorteio de país e nome numa função só | A CONT-002 rev. 2.0 vale para toda pessoa gerada |
| `README.md`, `data/README.md`, `tools/android/` fora da §3 | Versão e contagens do catálogo | Citavam a 2.3.0 |
| `market` também com `allocatesIds: true` | A §4.8 só o declara para o `people` | As propostas têm ID próprio, `market_offer` (§4.5) |
| `entity_number`, em arquivo autorizado | Leitura mais curta do número, com o mesmo resultado | A conferência das pessoas lê centenas de IDs por passo (§8) |
| `career_composition.gd`, autorizado só para a ordem dos módulos | O leitor do catálogo é aberto uma vez e compartilhado entre as carreiras | A ordem é montada em `production_modules.gd`. O catálogo maior dobrou o tempo de abertura, repetido a cada carreira criada e a cada save conferido (§8). O leitor não muda depois de aberto e só devolve cópias; o RNG continua próprio de cada sessão |

`LEDGER_KEYS`, `simulation/`, `core/application/`, `modules/commercial/`, `modules/facilities/` e a forma da base não mudaram.

## 4. Decisões de implementação

A especificação não fixava estes pontos. Peço conferência:

| Ponto | Escolha | Motivo |
| --- | --- | --- |
| Várias propostas pela mesma pessoa e outras no mesmo instante | As da mesma pessoa são decididas juntas, na vez da primeira | "Ordem de ID" e "disputa por pessoa" se cruzam |
| Vaga no envio | Confere só as vagas livres hoje, sem contar propostas pendentes | O jogador pode disputar mais gente do que vagas; quem sobra é recusado na resposta |
| Ordem de países no sorteio | Texto do `countryId` | Ordem do arquivo mudaria o mercado se um país fosse reordenado |
| Consultas `people:free` e `people:hiring` | Internas, fora da tabela da §4.7 | O `market` só lê o `people` por consulta |
| Falha de consulta, sorteio ou conta na resposta | Recusa com `calculation_failed` | B5: a resposta nunca para o turno |
| Recusa sem evento | Fica em `market:offers` | A §4.5 só lista `offer_sent`, `person_hired` e `people_generated` |
| `market:quote` | Devolve também `blockedBy`, o motivo que recusaria hoje | A tela evita uma proposta sem chance |
| Coerência entre `people` e `market` no save | Cada seção é conferida só com o estado-base | É o que o núcleo entrega a `validateSection`. Proposta a pessoa que não existe é recusada na resposta |

**Combinações proibidas (CONT-002 rev. 2.0).** O sobrenome é sorteado só entre os permitidos para o prenome, por decisão do criador e pela DEV-021+022 §4.2. São sempre quatro sorteios por pessoa. O validador também recusa um prenome sem nenhum sobrenome permitido, que não teria o que sortear; hoje nenhum está nesse caso.

**Ordem dos recursos:** `insufficient_free_cash`, `cap_margin_exceeded`, `capacity_exceeded`, nesta ordem, quando mais de um falta.

## 5. Testes existentes adaptados

Nenhum foi removido ou enfraquecido.

| Motivo | Arquivos |
| --- | --- |
| Catálogo 2.4.0, 32 catálogos, 302 registros | `dev004_c03`, `dev004_c04`, `dev004_t02`, `dev004_t04`, `dev004_t08`, `dev004_t09`, `dev005_t02`, `dev005_t05`, `dev005_t07`, `dev006_t08`, `dev011_t15`, `dev012_t01_t02`, `dev012_t03`, `dev012_t04`, `dev012_t08`, `dev012_t11`, `dev017_t09`, `dev018_t07` |
| Módulos novos na lista de produção e seções novas | `dev011_t02`, `dev013_t02`, `dev013_turns`, `dev014_t09`, `dev015_t07`, `dev018_t05`, `t11_scope_regression` |
| 105 IDs a mais na abertura | `dev007_t04_t06` |

Mudanças que vão além de trocar um valor:

- **`dev012_t04`:** a lista de termos proibidos no catálogo inclui `weight`. Os três pesos do escore entram como exceção pelo nome exato; qualquer outro peso continua reprovado. Os salários das faixas 2 e 4 são conferidos pelo ponto médio.
- **`dev004_c03`:** tirar um país agora esbarra primeiro na biblioteca de nomes. O teste confere essa recusa e depois a da contagem.
- **`facilities_lab.gd`:** monta o `economy` sem os pedidos do `people`, que ali não existe.
- **`tools/verify_catalog_pck.sh`:** o controle da contagem tira um país do pacote; agora tira também a biblioteca de nomes dele, para só a contagem ficar errada.
- **`career_fixtures.gd`:** o leitor do catálogo é aberto uma vez por execução. Ele não muda depois de aberto e só devolve cópias; criar uma carreira num teste caiu de cerca de 1,3 s para 0,14 s. Nenhuma verificação mudou, e a abertura continua testada em DEV-004 e DEV-012.
- **`legacy_saves.gd`:** ganha dois saves reais gravados com o código da DEV-018 (`62e759f`), um deles com obra em andamento.

## 6. Aceite

| ID | Evidência |
| --- | --- |
| A01 | §1 e §5 |
| A02 | T04, T08 |
| A03 | T02, T05, T06 |
| A04 | T01: as sete funções contra a tabela do GDD; T05 |
| A05 | T05: um centavo abaixo é recusado; T03 |
| A06 | T05: seis datas, com o total do ano; crise |
| A07 | T04. Os três primeiros nomes, as idades e o estado do sorteio foram conferidos por uma conta separada, em Python, com a CONT-002 rev. 2.0. T01: as 27.306 combinações permitidas saem e as 1.494 proibidas não; T04: 2.100 pessoas de 20 carreiras, nenhuma proibida |
| A08 | T03, T07 |
| A09 | T04, T05, T08 |
| A10 | T08: sete datas, inclusive 30/12 e 31/12, e saves reais |
| A11 | T08: 73 adulterações na tabela e mais três, cada uma pelo próprio motivo |
| A12 | T07, T09 e §8 |

## 7. Mutações

Em cópias descartáveis, sobre os testes novos sem o T09 (controle aprovado).

**M1 a M14 detectadas**, com variantes: ponto médio sem conferir (M1); dois contratos e contratação de quem já tem um (M6); desempate por texto do ID (M9); sorteio comum também na resposta (M10); caixa, margem e vagas sem acumular (M11); pessoas recebidas de novo (M13); geração na temporada seguinte (M14). A M5 deslocada um mês é recusada pelo `economy`, por vencer no passado; por isso rodaram mais duas, folha sem dezembro e primeira folha em dobro.

Mais 26, também detectadas:

- **Sorteio e escore:** fluxo que não persiste; propósito fora do estado inicial; países fora da ordem de texto; faixa de idade; fator sem o extremo; sorteio sem disputa; divisão com resto aceita.
- **Dinheiro:** tipo do salário; folha marcada como voluntária; parte imediata não cobrada; folha não registrada; margem do teto cobrada de quem fica fora dele.
- **Propostas:** segunda colocada que não assume; resposta que para o turno; falha que para o turno; respostas que se acumulam; envio repetido; vaga sem conferir no envio; contratados na lista de livres; fim do contrato uma temporada depois; `market:quote` sem o motivo.
- **Save:** funcionários acima das vagas; histórico, data da proposta e atributo sem conferir; ID não canônico.

Mais 7 da CONT-002 rev. 2.0, detectadas: combinação proibida aceita; só a última proibida de cada prenome; um sorteio a mais; e, no validador, par fora das listas, par repetido, prenome sem sobrenome e proibidas não conferidas. As que tocam o sorteio foram repetidas depois da mudança.

Nenhuma escapou.

## 8. Desempenho e tamanho do save

Headless, contêiner da sessão. Cenário da DEV-018 §4.9 (razão de 5.000 lançamentos, 420 obrigações vencendo, 20 empréstimos, 14 obras) com 105 livres, 40 funcionários e as 440 folhas deles:

| Turno | Tempo | Meta |
| --- | --- | --- |
| 9 passos (§4.10) | **746 a 806 ms** isolado | 1.000 ms, conferida no T09 pela melhor de três medições |
| 12 passos: 40 folhas em 1/2, uma resposta e as 420 obrigações | 1.086 a 1.143 ms | só registrado |

- **As 40 pessoas entram pelo save.** O mercado inicial só tem 105 ao todo; 105 livres mais 40 contratados só existirão quando ele se repuser.
- **O que custa:** as folhas, conferidas pelo `economy` a cada passo, cerca de 170 a 220 ms no turno. As pessoas custam bem menos: a conferência da seção caiu de 6,7 para 2,5 ms por passo nesta entrega, com uma leitura mais curta dos IDs e dos tipos.
- **O PR nº 163 (PERF-019) está mesclado e conta.** Antes dele, o mesmo turno levava de 858 a 901 ms isolado, já com a leitura mais curta. Com a máquina ocupada e sem os dois ganhos, chegou a passar da meta (1.153 ms).
- **A folga** é de cerca de 20%. Cada entrega que registrar mais obrigações vai reduzi-la (PEND-PERF019-01).

**Abertura do catálogo.** Os 1.494 pares dobraram o tempo de abrir o catálogo, de 99 para 205 ms. Com o leitor aberto uma vez só, o custo fica na primeira carreira:

| Composição do jogo | `main` | Com a entrega |
| --- | --- | --- |
| Primeira carreira criada | 122 ms | 400 ms |
| Criar outra | 127 ms | 130 ms |
| Restaurar um save | 160 ms | 153 ms |

**Save:** a seção `people` ocupa 71 KB com 145 pessoas, cerca de 490 bytes por pessoa; a `market`, 0,3 KB. O save inteiro do cenário tem 1,31 MB, quase todo do razão de 5.000 lançamentos e das obrigações.

## 9. Revisão complementar

CCGS 1.3.0: nenhum arquivo do pacote lido, porque o zip está indisponível nesta sessão (limitação registrada). Revisão própria nos eixos do CLAUDE.md:

| Eixo | Resultado |
| --- | --- |
| `code-review` | Diff relido contra a especificação; desvios na §3 e escolhas na §4 |
| `security-audit` | Seções conferidas por forma, ordem, IDs já alocados e coerência com o estado-base. Atributo com valor no save é recusado. O que o save não prova está na §10 |
| `perf-profile` | §8. Um achado, corrigido: a conferência das pessoas |
| `localize` | 18 textos em pt-BR e en, com teste nos dois idiomas |
| `godot-gdscript-specialist` | Regras estáticas e puras, tipadas; recortes somente leitura |
| `engine-reference/godot` | Nenhuma API nova do motor. `String.to_int` só é usada até 18 dígitos, que sempre cabem em int64 |

## 10. Limites e pendências

- **PEND-019-01:** mecânicos do pit como grupo próprio, na 0.4.0.
- **PEND-019-02:** geração anual e reposição do mercado, na virada (Q02). Até lá, um save anterior aberto em 31/12 fica com o mercado vazio, e proposta enviada em 31/12 fica pendente.
- **PEND-019-03:** a suíte passou do limite de 1.200 s da etapa de testes, porque o catálogo era reaberto a cada carreira. A causa foi corrigida nos testes (§5) e na composição (§3). O tempo da rodada final fica no PR.
- **PEND-019-05:** medir em Android a primeira abertura do catálogo, que cresceu com os 1.494 pares (§8). A abertura única é a S1 da [PERF-025-PRE](../analises/PERF-025-PRE.md), parte da DP-03, ainda em decisão: entrou aqui para não deixar o jogo mais lento. A S2 não foi tocada.
- **PEND-CONT002-01:** atendida pela rev. 2.0.
- **CONT-002 rev. 2.1:** os sobrenomes femininos da Polônia e da República Tcheca foram aprovados para entrar depois desta entrega. Os dados daqui são os da rev. 2.0. Quando entrarem, mudam `person_names.gd`, o validador e o golden ("Tereza Beneš" passa a "Tereza Benešová").
- **Sem rescisão, demissão ou renovação:** ficam para a entrega que as especificar. Quem vende uma instalação com gente demais só pode manter a instalação.
- **SEC-020-A (PR nº 170):** a conferência única ao abrir o save cobre o mercado. Antes dela, uma resposta com hora já passada no mesmo dia abria e travava o turno; agora o save é recusado com `due_in_past`, e o caso entrou no T08.
- **Limites do validador:** não confere se cada contrato tem a folha registrada no `economy`: apagar as parcelas do arquivo deixaria o funcionário sem folha. O caso exige editar o arquivo.
