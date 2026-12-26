# DEV-021+022 — Relatório de entrega: contratos e pilotos

Status: **aguardando auditoria (FEM-CCH)** | Alvo: v0.2.0 | Data: 26/12/2026
Branch: `dev/021-022-pilotos-contratos` | Partiu da `main` @ `5668d4f`; tem mescladas a `88ed855` (PERF-025) e a `f80c9d7` (PRs nº 141, 172 e 176, só documentos) | Executor: FEM-CCD (Claude Code)
Especificação: [DEV-021+022](DEV-021-022.md) rev. 1.3, autorizada pelo criador em 25/12/2026 21:00, com os nomes da [CONT-002](CONT-002.md) rev. 2.1

> CI do GitHub suspenso por custo (OPS-CI-02). A suíte completa local é rodada no último commit; o SHA e a linha RESUMO ficam em comentário no PR.

## 1. Resultado

A carreira passa a ter pilotos e rescisão. O mercado inicial ganha 30 pilotos livres, 6 por faixa salarial, com 16 atributos cada. O jogador vê só estimativas, com erro de até 5 pontos. Contrata até 2 titulares e 2 reservas, pelo mesmo fluxo de proposta dos funcionários. Pode rescindir qualquer contrato pagando 25% do que falta. A transferência entre equipes existe como regra pura, testada com equipes sintéticas e sem ligação ao jogo até a DEV-025.

Um save da DEV-019+020 abre com tudo o que tinha, e os pilotos nascem no primeiro vencimento do calendário. O catálogo sobe para a 2.5.0, já com os sobrenomes femininos (PEND-CONT002-04). O snapshot continua na v5; as seções `people` e `market` passam à versão 2. Não há tela nova.

| Verificação | `main` @ `f80c9d7` | Com a entrega |
| --- | --- | --- |
| Arquivos de teste | 170 | 180 |
| Testes | 996 | 1.046 |
| Catálogos | 32, com 302 registros | 32, com 304 registros |

As ferramentas Android, na parte simulada, passam nas 357 verificações; o `shellcheck` não está instalado nesta sessão.

## 2. O que mudou

| Arquivo | Conteúdo |
| --- | --- |
| `core/domain/market/driver_generation.gd` | Geração dos 30 pilotos, no fluxo de sorteio do mercado |
| `core/domain/people/driver_estimate.gd` | Estimativa: o único caminho do valor interno para uma consulta |
| `core/domain/people/driver_roster.gd` | Papéis e limites do elenco, lidos da categoria |
| `core/domain/people/termination.gd` | Multa: uma conta, um arredondamento |
| `core/domain/people/transfer.gd` | Transferência entre duas equipes |
| `people_section.gd`, `team_people.gd`, `people_slice.gd`, `person_names.gd` | Pilotos, papel e histórico no save; rescisão; recorte; sobrenome feminino |
| `market_section.gd`, `team_market.gd`, `offer_resolution.gd`, `market_generation.gd`, `market_slice.gd` | Papel na proposta, geração do que falta, elenco e escore |
| `modules/people/`, `modules/market/` | `people:terminate`, `people:drivers`, `people:terminate_quote`; migrações 1 → 2 |
| `ledger_kinds.gd`, `economy_module.gd` | Três tipos no razão; `people.obligation_cancelled` em `REQUESTS` |
| `career_session.gd` | `execute` retira da resposta os eventos internos |
| `production_modules.gd` | Catálogos de pilotos no recorte do `people` |
| `data/catalogs/v2/`, `catalog_schema.gd`, `catalog_content_rules.gd`, `catalog_set_validator.gd`, `tools/` | Catálogo 2.5.0 |
| `localization/` | 11 textos em pt-BR e en |

Contratos: [CONTRATOS-TECNICOS §14 e §18](../CONTRATOS-TECNICOS.md), [ESTADO-DA-CARREIRA §15](../ESTADO-DA-CARREIRA.md), [CATALOGOS](../CATALOGOS.md) e [SALVAMENTOS §6](../SALVAMENTOS.md).

**Sobrenomes femininos.** `person_names` ganha `familyNamesFeminine` na Polônia e na República Tcheca, 30 formas na ordem de `familyNames`. Valem para os 15 últimos prenomes de cada país. Os 9 pares proibidos que mudam de grafia foram trocados (4 e 5); o total segue em 1.494. O número de sorteios não muda. Por isso, os 105 profissionais de uma carreira nova são os mesmos de antes, com o sobrenome flexionado ("Tereza Beneš" passa a "Tereza Benešová"). Saves gravados guardam os nomes que já tinham.

## 3. Desvios da especificação

| Ponto | O que foi feito | Motivo |
| --- | --- | --- |
| 304 registros, e não 303 | Os parâmetros dos pilotos são um segundo registro de `market_rules`, `driver_market_rules:standard` | A §3 só citava a contagem de `cost_cap_scope` (8 para 9). Num registro só, os campos dos dois mercados se misturariam |
| `market_rules` e `person_names` no esquema 2 | O formato mudou | O leitor da 2.4.0 não aceita os campos novos |
| `catalog_set_validator.gd` fora da §3 | Intervalos e contagem dos pilotos | As regras entre registros ficam nesse arquivo. O `person_names.json` entrou na §3 pelo PR nº 172 |
| `production_modules.gd` fora da §3 | Entrega quatro catálogos a mais ao recorte | O módulo não abre o catálogo |
| `README`, `data/`, `modules/`, `tools/android/` | Versão, contagens e regra dos eventos internos | Citavam a 2.4.0 |
| `transfer.resolve` recebe também `slice` | Percentual, durações e elenco vêm do catálogo | A assinatura da §4.5 não trazia as regras |
| `role` e `functionId` vazios, e não nulos | Texto vazio onde não se aplica | A conferência do save exige um tipo por campo |

`LEDGER_KEYS`, `simulation/`, `module_transaction.gd`, `application_session.gd`, `modules/commercial/`, `modules/facilities/` e a forma da base não mudaram.

## 4. Decisões de implementação

A especificação não fixava estes pontos. Peço conferência:

| Ponto | Escolha | Motivo |
| --- | --- | --- |
| `market:quote` | Aceita `role`, obrigatório para piloto | Sem o papel não há salário pedido |
| Elenco cheio | O papel é tratado como um grupo de vagas, com motivo próprio | A mesma conferência acumulada serve a funcionários e pilotos |
| `terminate_quote` | Devolve a multa, a folha cancelada, a vencida, o caixa livre antes e depois e `blockedBy` | A tela mostra por que não cabe |
| Histórico no save | Alterna contratação e rescisão e termina no contrato atual; número de contrato crescente | Recusa adulteração sem depender do `economy` |
| `transferred` no histórico | Só na regra pura; um save com ele é recusado | Nada o grava até a DEV-025 |
| Tipos novos do razão | Sem fase: pedidos como parcela são recusados com `unknown_phase` | A especificação os define como imediatos |
| Save anterior à DEV-019 aberto em 31/12 | Sem mercado, como antes. Se ainda houver um vencimento no dia, tudo nasce nele | Consequência da R2 |

### Contrato de escrita da PERF-025

A `88ed855` mudou o que um módulo pode escrever ([CONTRATOS-TECNICOS §12.2](../CONTRATOS-TECNICOS.md)): dentro de um campo da seção, só leitura; o que não muda continua o mesmo objeto. Reli todas as escritas de `people` e `market`. Todas trocam a lista ou montam uma nova, então **nenhum código de jogo precisou mudar**. O DEV-021 T10 prova isso com as seções travadas: receber, contratar, rescindir, transferir, gerar, propor, responder e migrar não escrevem no que receberam, e só a pessoa ou a proposta alterada é objeto novo.

As duas seções não usam `view.approved`, que é opcional: o desempenho já está bem abaixo da meta (§8).

## 5. Testes existentes adaptados

Nenhum foi removido ou enfraquecido.

| Motivo | Arquivos |
| --- | --- |
| Catálogo 2.5.0, 304 registros, esquemas 2, oito classes do teto | `dev004_c03`, `dev004_c04`, `dev004_t02`, `dev004_t04`, `dev004_t08`, `dev004_t09`, `dev005_t02`, `dev005_t05`, `dev005_t07`, `dev006_t08`, `dev011_t15`, `dev012_t01_t02`, `dev012_t03`, `dev012_t04`, `dev012_t08`, `dev012_t11`, `dev014_t01`, `dev017_t09`, `dev018_t07`, `dev020_t08` |
| 30 pessoas a mais na abertura | `dev007_t04_t06`, `dev020_t04`, `dev020_t08` |
| Seções na versão 2, papel e linha `salary_driver` | `dev013_t02`, `dev013_turns`, `dev014_t09`, `dev015_t07`, `dev019_t01`, `dev020_t05`, `dev020_t08`, `dev020_t09` |

- **`dev020_t04`:** o nome "Benešová" e o estado do sorteio depois dos pilotos foram conferidos por uma conta separada, em Python. O estado depois dos 105 é o mesmo de antes.
- **`dev020_t09`:** o cenário de desempenho tem agora os 30 pilotos livres e 4 contratados (§4.9). A meta não mudou.
- **`dev014_t01`:** os três tipos imediatos entram numa lista própria; os demais continuam tendo de ter fase.
- **`legacy_saves.gd`:** ganha três saves reais gravados com o código da `5668d4f`: rascunho, equipe com três contratados e duas propostas pendentes, e carreira com o mercado por gerar.

## 6. Aceite

| ID | Evidência |
| --- | --- |
| A01 | §1 e §5 |
| A02 | DEV-022 T01 |
| A03 | DEV-022 T02 e T04: consultas, eventos e respostas percorridos campo a campo |
| A04 | DEV-022 T05: no envio e no acumulado do instante, nos dois papéis; T08, no save |
| A05 | DEV-022 T04 (as cinco faixas) e T05 |
| A06 | DEV-021 T03: os três exemplos da §6 e o empate de meio centavo; T06: 31/12 |
| A07 | DEV-021 T06: o cenário da B3, com ordem dos eventos, um centavo a menos, recusa que desfaz tudo e vencida mantida |
| A08 | DEV-021 T07 |
| A09 | DEV-022 T04; o RNG da carreira é igual ao de um app sem mercado |
| A10 | DEV-022 T08: reabre idêntico, mesmo futuro byte a byte, três saves reais |
| A11 | DEV-022 T08: 48 adulterações na tabela, cada uma pelo próprio motivo, e os elencos 3 + 0 e 2 + 3 |
| A12 | DEV-021 T07 e DEV-022 T09: 40 dias aleatórios, duas sementes, com propostas, recusas e rescisões; §8 |
| A13 | DEV-022 T04: evento ausente das respostas e de `ui/`; 600 pilotos de 20 carreiras, nenhuma combinação proibida |

## 7. Mutações

Em cópias descartáveis, 60 ao todo: **M1 a M15 detectadas**, várias com mais de uma forma (na regra, no save e na integração), e mais 36 próprias. Rodaram antes da mescla da PERF-025. Depois dela, repeti as quatro que passam pelo `economy` e fiz as duas do contrato de escrita.

- **Multa e rescisão:** arredondar para baixo; uma temporada a menos; rescindir contrato vencido; contrato que fica; sem histórico; multa dentro do teto.
- **Proposta:** escore pelo pedido do papel; reserva tendo de cobrir o pedido de titular; papel aceito para funcionário; contratar além do elenco.
- **Geração:** funcionários gerados de novo; marca não gravada; vencimento hoje ou em 1/1 seguinte; geração antes das respostas; sem formas femininas; metade errada dos prenomes; idade máxima.
- **Save:** histórico sem alternar, de outro contrato, com número repetido ou com datas trocadas; pessoa sem registro; papel desconhecido; estados reservados; papel de piloto antes da geração; migração com papel errado.
- **Transferência:** fora de ordem; sem cancelar a folha.
- **Contrato de escrita:** lista de contratos editada no lugar; todas as pessoas recriadas.

Duas escaparam na primeira rodada, por falta de teste: número de contrato nunca alocado e registro sobrando no fim da lista. Os casos foram acrescentados ao T08, e as duas passaram a ser detectadas. Nenhuma escapa.

## 8. Desempenho e tamanho do save

Headless, contêiner da sessão, em série e sem outra carga; duas execuções de cada lado, alternadas. Cenário da DEV-019+020 §4.10 com 30 pilotos livres e 4 contratados:

| Turno | `main` @ `f80c9d7` | Com a entrega | Meta |
| --- | --- | --- | --- |
| 9 passos | 157 a 188 ms | **169 a 201 ms** | 1.000 ms |
| 12 passos | 237 e 245 ms | 256 e 274 ms | só registrado |

A entrega acrescenta 44 obrigações e 34 pessoas ao cenário e custa de 10 a 30 ms por turno. Antes da PERF-025, o mesmo cenário levava de 563 a 712 ms em 9 passos.

**Save:** a seção `people` passa de 71 para 106 KB. São 34 pilotos, cerca de 1 KB cada, por causa das quatro listas de 16 números. O save inteiro do cenário vai de 1,31 para 1,36 MB.

## 9. Revisão complementar

CCGS 1.3.0: nenhum arquivo do pacote lido, porque o zip está indisponível nesta sessão (limitação registrada). Revisão própria nos eixos do CLAUDE.md:

| Eixo | Resultado |
| --- | --- |
| `code-review` | Diff relido contra a especificação; desvios na §3 e escolhas na §4. Quatro achados, corrigidos (abaixo) |
| `security-audit` | Listas do piloto conferidas por tamanho, tipo, faixa e coerência; papel, elenco e histórico conferidos. O que o save não prova está na §10 |
| `perf-profile` | §8 |
| `localize` | 11 textos em pt-BR e en, com teste nos dois idiomas |
| `godot-gdscript-specialist` | Regras estáticas e puras, tipadas; recortes somente leitura |
| `engine-reference/godot` | Um achado (1, abaixo). Nenhuma API nova do motor |

Achados, todos corrigidos nesta branch:

1. **Papel de tipo errado.** `role` numérico no comando ou na consulta era recusado, mas o motor registrava erro, porque `Array[String].has` só aceita texto. A conferência passou para `Roster.is_role`, com teste.
2. **Motivo trocado no save.** `driversGenerated` falso com proposta a piloto era recusado como `market_generation_invalid`. Agora é `market_offers_before_generation`.
3. **Testes do save incompletos.** Os dois casos da §7.
4. **Crise sem teste.** A §4.4 diz que a crise não bloqueia a rescisão; faltava provar. O teste confirmou e mostrou a PEND-021-02.

## 10. Limites e pendências

- **PEND-021-01:** expiração e renovação na virada (Q02).
- **PEND-021-02 (nova, para decisão do criador):** quem tem conta vencida não consegue rescindir. A crise não trava a rescisão, mas uma conta só fica vencida quando é maior que o caixa; o caixa livre fica negativo e não paga a multa, nem com a folha liberada. É o que resulta de tratar a multa como cobrança voluntária (§4.4). Na prática, a equipe em dificuldade não pode cortar a folha.
- **PEND-022-01** e **PEND-022-02:** como na especificação.
- **PEND-CONT002-04:** atendida.
- **Coerência entre `people` e `market`:** cada seção é conferida só com o estado-base, limite já registrado na DEV-019+020. Proposta com papel que não serve à pessoa só existe em arquivo editado, e é recusada na resposta sem parar o turno (teste no T08).
