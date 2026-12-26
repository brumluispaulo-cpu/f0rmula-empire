# DEV-030A — Início e avanço do tempo

**Revisão 1.0 · 26/12/2026 · FEM-CCD · Motorsport Empire · Fórmula Empire (en: Formula Empire)**

**Especificado, não implementado.** Segunda entrega da ordem do [`LEV-027-030.md`](../analises/LEV-027-030.md) §7. Parte da **DEV-027A** (PR nº 185, `70e99da`) e não repete o que é dela: divisão do `app_root`, áreas e abas, textos por módulo, nomes, componentes e motivos de recusa.

| Condição para virar código | Situação em 26/12/2026 |
| --- | --- |
| Auditoria desta especificação | Pendente |
| **Código da DEV-026A e, depois, da DEV-027A na `main`** | **Pendente.** Da DEV-026A só a especificação está na `main`; a da DEV-027A está em auditoria |
| Decisão da O-01 (§9) | Pendente |
| Autorização do criador para implementar | Pendente |

Se a auditoria mudar um contrato da DEV-027A usado aqui, esta especificação recebe revisão antes do código.

## 0. Fontes

| Fonte | Uso |
| --- | --- |
| [`LEV-027-030.md`](../analises/LEV-027-030.md) §§3 a 9 | T-01, T-06, T-07, T-08, T-11 e T-15; lacunas L-03, L-04 e L-05 |
| [`VISUAL-020.md`](../VISUAL-020.md) §§3.3, 3.4, 4 a 6 e 8 | V-02 a V-05 e V-07 a V-09, aprovadas em 26/12/2026 |
| DEV-027A (PR nº 185) §§4.2, 4.5, 4.6 e O-04 | Base. Pela O-04, as mudanças visíveis aprovadas entram aqui |
| [`GDD-CONSOLIDADO.md`](../GDD-CONSOLIDADO.md) UX-01, UX-03, UX-04, UX-07, UX-08, §13C.1, §13D.5; registro 015.25, 027.07, 027.26 | Conteúdo do Início, alertas e marcos de atraso |
| [`DEV-013.md`](DEV-013.md) §§4.4 a 4.6; [`DEV-016-017.md`](DEV-016-017.md) | Turno, paradas, 31/12 e fim de carreira |
| [`PEND-015-03-RELATORIO.md`](PEND-015-03-RELATORIO.md) §5 | PEND-015-04: textos vencidos e lista sem limite |
| Código da `main` `deb60c9` | Lido e, no ensaio da §4.3, executado |

## 1. Objetivo

Deixar o jogador **avançar o tempo** e entender o que aconteceu, com o Início mostrando o que importa: situação, pendências, caixa, teto e próximos vencimentos. É a primeira entrega que muda a tela.

## 2. Escopo

**Inclui**
- "Avançar 3 dias" e "Até o fim do mês", com interrupção (§4.1 a §4.3; T-01, T-07);
- resumo do último avanço (§4.4; L-04);
- pendências calculadas, sem guardar no save (§4.5; T-06, L-05);
- Início em duas abas, Painel e Notificações, com Calendário bloqueado (§4.6; V-09);
- cabeçalho, ordem dos menus, motivo do bloqueio, avançar no rodapé, ícones e cor da categoria (§4.7; V-02 a V-05, V-07, V-08);
- situação do save com a data do último (§4.8; T-15);
- 31/12, fim de carreira e o aviso comum de "passa de 31/12" (§4.9; T-08);
- textos vencidos do Início e limite na lista de lançamentos (PEND-015-04).

**Exclui**
- telas de Empresa, Pessoas e Mercado, que continuam bloqueadas (DEV-027B, 028A, 028B e 028C);
- movimentações por mês: DEV-027B;
- confirmação de empréstimo e patrocínio (V-06): na tela que envia o comando;
- pendências da academia (DEV-028C) e das rivais (DEV-030B);
- renovação de contrato, virada de temporada e salvamento automático;
- notificação lida, filtros e histórico; notificação do Android;
- regra do tempo, saves, catálogos e APK.

## 3. Arquivos

| Pode alterar ou criar | Motivo |
| --- | --- |
| `core/application/time/advance_run.gd`, `turn_summary.gd`, `season_notice.gd` (novos) | Avanço em passos, resumo e aviso de 31/12 |
| `core/application/time/turn_service.gd` | Turno executável passo a passo, com `advance` igual ao de hoje |
| `core/application/notices/pending_items.gd` (novo) | Pendências |
| `modules/people/people_queries.gd`, `people_module.gd` | Consulta `people:identify`, só leitura (§4.4) |
| `ui/composition/time_flow.gd` (novo); `app_root.gd`, `app_context.gd`, `screen_factory.gd`, `area_panels.gd` | Ligar o avanço à tela |
| `ui/composition/save_coordinator.gd` | Só acrescentar a data e o estado curto em `status` (§4.8) |
| `ui/screens/manager_home/manager_home_screen.gd`, `start_panel.gd`; `notifications_view.gd`, `manager_header.gd` (novos) | Moldura e Início |
| `ui/layout/ui_nav_rail.gd`, `ui/theme/ui_tokens.gd` | Menu bloqueado que responde ao toque; três cores de categoria |
| `ui/screens/app_text.gd` | Formatos de data curta e longa |
| `localization/modules/home/`, `calendar/`; `localization/pt_br.gd`, `en.gd` | Textos novos; retirar os vencidos |
| `tests/…/test_dev030a_*`, fixtures de `tests/` e as adaptações da §4.10 | Testes |
| `docs/NAVEGACAO.md`, `docs/SISTEMA-VISUAL.md`, `docs/CONTRATOS-TECNICOS.md`, `docs/REFERENCIAS-EXTERNAS.md` | Contratos e registro de uso |

**Proibido:** `core/domain/`, `simulation/`, `persistence/`, `data/`, `modules/` fora dos dois arquivos de `people`, `core/application/application_session.gd`, `module_transaction.gd`, `core/application/career/`, `ui/screens/team_creation/`, `ui/screens/slots/`, `project.godot` e `export_presets.cfg`. Nenhuma versão de save, seção ou catálogo muda.

## 4. Projeto

### 4.1 Os dois botões

| Botão | O que faz | Para em |
| --- | --- | --- |
| **Avançar 3 dias** (principal) | Um turno de até 72 h, a regra da DEV-013 | Obrigatório, 31/12 às 23h ou fim de carreira |
| **Até o fim do mês** (secundário) | Repete o mesmo turno. O último é encurtado para terminar às **23h do último dia do mês** | O mesmo e, **ao fim do turno em que ocorrer**: resposta de proposta, oferta nova de patrocínio ou pedido de parar |

- Às 23h do último dia do mês, o botão mira o fim do mês seguinte. É o mesmo horário em que a temporada termina.
- Conta vencida, marco de crise ou insolvência e obra concluída já são obrigatórios no código. Não há regra nova para eles.
- Resposta e oferta **não** cortam o turno no meio: T-07 manda repetir o turno de três dias sem mudar a regra do tempo.
- Nenhum dos dois pede confirmação nem salva.

### 4.2 Avanço em passos

**`TurnService`** ganha `begin(hours)`, que devolve um turno com `step()` e `result()`. Cada `step()` é um `calendar:step`, uma transação confirmada. `advance(hours)` passa a ser "começar e repetir até acabar", com **o mesmo resultado, erros e textos de motivo de hoje**.

**`advance_run.gd`** junta turnos e não conhece tela:

```
AdvanceRun.open(session, "turn" | "month") → Result
step()          → um passo; no fim do turno, decide se para
request_stop()  → para ao fim do turno em curso; só vale no modo "month"
is_done(), position()
result()        → {from, to, stoppedBy, steps, summary}
```

`stoppedBy`, do mais forte para o mais fraco: `error`, `career_ended`, `season_end`, `mandatory`, `answer`, `offers`, `stopped`, `limit`. Vale o primeiro que ocorreu.

**`time_flow.gd`** (composição), na ordem:
1. recusa se já há avanço, salvamento ou carga em curso;
2. mostra o painel de carregamento da DEV-027A e **espera ele ser desenhado**;
3. roda **um passo por quadro**, atualizando a data. Sem relógio, sem `_process` e sem thread;
4. no fim, relê a moldura e o painel **uma vez**, atualiza o estado do save e vai para Início / Painel, no resumo.

**Durante o avanço:**

| Situação | Comportamento |
| --- | --- |
| Qualquer outro botão, menu ou comando | Bloqueado |
| Voltar, no modo mês | Igual a "Parar": interrompe ao fim do turno |
| Voltar, no modo de 3 dias | Não faz nada; não há "Parar" |
| Aplicativo vai para segundo plano | O avanço pausa entre dois passos e continua na volta |
| Pedido de fechar o aplicativo | Para ao fim do passo em curso e mostra a confirmação de saída atual |

**Falha num passo:** o que foi confirmado continua valendo. A tela relê, mostra o resumo até ali e avisa: "O avanço parou em {data} por um problema. O que aconteceu até aqui foi mantido." Nunca aparece código interno.

### 4.3 Quantos toques custa um ano

Ensaio desta especificação: cópia descartável de `deb60c9`, Godot 4.7.2-stable, módulos de produção, sem rivais, repetindo turnos com as paradas da §4.1.

| Carreira | Toques em "Até o fim do mês" | Paradas antes do fim do mês |
| --- | ---: | --- |
| Sem assinar nada | **23** | 11 por oferta nova, no começo de cada mês |
| Com sete patrocínios e seis propostas em 1/1 | **13** | 1 por resposta, em 4/1 |

- Só com "Avançar 3 dias" são 122 toques (LEV-027-030 §1).
- Pior turno: 43 ms e quatro passos, **em contêiner e sem rivais**. A meta é 3 s por turno no aparelho com 42 equipes; a medição final é da DEV-030B.
- Em todos os turnos, a soma dos lançamentos novos foi igual à variação do caixa. A §4.4 usa essa igualdade.

### 4.4 Resumo do último avanço

**`turn_summary.gd`** tira uma fotografia antes e outra depois do avanço **inteiro**, só com consultas, e compara. Como nenhum comando do jogador entra no meio, tudo que mudou veio do tempo.

| Bloco | De onde vem |
| --- | --- |
| **Por que parou** (primeiro) | `stoppedBy` e o item obrigatório |
| Entrou e saiu | Lançamentos novos do razão, somados por tipo; total de cada lado e variação do caixa |
| Contas que venceram | Obrigações vencidas depois e não antes |
| Respostas de propostas | Respostas com `answeredAt` depois do início; aceita, ou recusada com o motivo |
| Ofertas de patrocínio | Quantidade de ofertas novas |
| Obras concluídas | Itens de obra dos passos, com tipo e nível lidos na fotografia de antes |

- Bloco vazio não aparece. Sem nada: "Nada de novo entre {data} e {data}".
- **Nome da pessoa:** `market:offers` só traz o código. A consulta nova **`people:identify {personIds}`** devolve `[{personId, name, functionId}]`, com `functionId` vazio para piloto, contratado ou livre. Sem estimativas nem valor interno. Código desconhecido fica de fora da resposta, e a tela mostra "—".
- O resumo é entregue como dados; os textos ficam na tela, nos dois idiomas.
- Fica **só na memória** da sessão. Outro avanço o substitui; carregar ou criar carreira o apaga. Trocar idioma ou tamanho do texto o mantém.

### 4.5 Pendências (T-06)

**`pending_items.gd`** calcula a lista na hora, por consultas. Nada é guardado, nada é marcado como lido, e o item some quando o assunto se resolve.

```
item: {id, level, kind, args, target: {area, tab, itemId}}
```

| Assunto | Aparece quando | Nível | Leva a |
| --- | --- | --- | --- |
| Insolvência próxima ou carreira encerrada | Estágio `crisis` ou `insolvent` | Crítica | Empresa / Finanças |
| Conta vencida | Há vencida, com dias de atraso e próximo marco | Crítica | Empresa / Finanças |
| Teto estourado | Margem negativa | Crítica | Empresa / Finanças |
| Teto perto do limite | Margem até **10% do teto** (O-01) | Importante | Empresa / Finanças |
| Caixa projetado negativo | Primeiro dia abaixo de zero até 31/12, só com receita garantida | Importante | Empresa / Finanças |
| Oferta de patrocínio | Há oferta válida; importante se alguma vence em até 3 dias | Informação | Empresa / Contratos |
| Contrato no último ano | Faltam até 90 dias; importante a partir de 30 (T-11) | Informação | Pessoas ou Empresa / Contratos |
| Proposta enviada | Aguarda resposta | Informação | Mercado / Contratações |
| Resposta recebida | Nos sete dias seguintes à resposta | Informação | Mercado / Contratações |

- **Uma linha por assunto**, com a quantidade. Contratos se dividem em funcionários, pilotos e patrocínios; com um só, a linha leva à pessoa.
- Conta vencida em crise gera **uma** linha, com o nível mais alto.
- O texto do contrato diz que a renovação chega com a virada de temporada, em versão futura.
- Ordem: nível, depois data, depois `id`. O mesmo estado dá sempre a mesma lista.
- **Obra concluída** não vira pendência: o save não guarda a data da conclusão. Ela aparece no resumo do avanço.
- Cada assunto é uma função numa lista. A DEV-028C e a DEV-030B acrescentam as suas com uma linha.
- **Atalho para área ainda bloqueada:** a linha não é tocável e diz a versão prevista. Quando a entrega abrir a área, o atalho passa a funcionar sem mudar este arquivo. Se o item não existir mais, vale o aviso da VISUAL-020 §5.4.

### 4.6 Início

**Aba Painel**, nesta ordem:

| Bloco | Conteúdo |
| --- | --- |
| Aviso fixo, se houver | Atraso, crise, 31/12 ou fim de carreira (§4.9) |
| Último avanço | Por que parou e a variação do caixa; "Ver tudo" abre Notificações |
| Pendências | As três primeiras e "Ver todas (n)"; vazio: "Nenhuma pendência" |
| Caixa | Caixa, livre até 31/12 e vencido, se houver |
| Teto da temporada | Gasto, comprometido e margem. **Bloco próprio**, nunca somado ao caixa |
| Próximos vencimentos | As três próximas datas, com o total por tipo |
| Últimas movimentações | **Cinco** lançamentos, do mais novo para o mais antigo, com data |
| Equipe | Identidade, reputação, investidor e meta, e número de instalações |
| Campeonato, próximo evento e pontos de acesso | Uma linha: "Chegam na versão 0.4.0" |

Em 960 × 540, com texto normal e grande, a primeira dobra mostra o motivo da parada e a primeira pendência, ou caixa e teto quando não há nenhum dos dois.

**Aba Notificações:** o resumo inteiro do último avanço e, abaixo, todas as pendências, com o nível em símbolo, cor e texto. O título da aba traz a quantidade. Sem avanço na sessão: "Nenhum avanço desde que a carreira foi aberta".

**Aba Calendário:** bloqueada, versão 0.4.0.

**PEND-015-04 e textos que saem:** "Nenhum tempo passa nesta versão", "Livro-caixa inicial", "Finanças iniciais (USD)", o cartão "Áreas em desenvolvimento" (substituído pelo toque no menu bloqueado) e a lista integral de lançamentos.

### 4.7 Moldura gerencial (V-02 a V-05, V-07, V-08)

**Cabeçalho em duas linhas** (`manager_header.gd`):
1. nome da equipe, em tamanho de seção, e selo da categoria com nome e cor;
2. data e temporada, caixa e situação do save.

Nome longo quebra a linha; nada é cortado. As cores `#B68A5F`, `#B8C5D8` e `#D6B75B` entram em `ui_tokens.gd` e **só no selo**. Depois de cada comando aceito, a segunda linha é relida.

**Ordem dos menus:** Início, Empresa, Pessoas, Mercado; depois Engenharia, Garagem, Competição e Análises. É a ordem das linhas do registro da DEV-027A. A ordem do GDD volta quando os quatro últimos abrirem.

**Menu ou aba bloqueada:** responde ao toque e ao teclado, mas não é selecionada nem troca a tela. O motivo aparece numa faixa acima do conteúdo, também para o leitor de tela, até o próximo toque em menu ou aba.

| Área | Versão mostrada |
| --- | --- |
| Empresa, Pessoas, Mercado | 0.2.0, até a entrega delas abrir cada uma |
| Engenharia, Garagem | 0.3.0 |
| Competição, Análises | 0.4.0 |

**Ícones:** o menu passa a usar os oito da DEV-027A. O ✕ continua, ao lado, só no bloqueado. O item ativo tem marca além da cor.

**Rodapé**, igual em todas as áreas: Menu principal, Salvar, Até o fim do mês, **Avançar 3 dias**. Uma linha em 960 × 540, nos dois idiomas, com texto grande. A VISUAL-020 mediu 804 de 928 em português; o inglês é medido aqui. Bloqueado, o motivo fica no aviso do conteúdo, e não no rodapé.

**Voltar:** a ordem da VISUAL-020 §5.3, já na DEV-027A. De Notificações volta ao Painel; do Painel, ao menu principal.

### 4.8 Situação do save (T-15)

O salvamento continua **só manual**. `SaveCoordinator.status` ganha dois campos: `state` (`never`, `clean`, `dirty`, `failed`, `uncertain`, `blocked`, `unavailable`) e `savedOn`, a data da carreira no último save, ou `null`.

| Estado | Cabeçalho |
| --- | --- |
| `clean` | Salvo em 10 jan |
| `dirty` | Não salvo desde 10 jan |
| `never` | Ainda não salvo |
| `failed`, `uncertain`, `blocked`, `unavailable` | Frase curta com símbolo; o texto completo de hoje aparece numa faixa acima do conteúdo |

- `text`, `canSave` e `storage` não mudam. Os estados criados pela DEV-026A, como o de salvar em outro slot, entram na tabela na implementação.
- A comparação que decide `dirty` roda **uma vez**, no fim do avanço, e não a cada passo.
- A confirmação ao sair continua a mesma.

### 4.9 31/12, fim de carreira e compras que passam do fim (T-08)

| Situação | Aviso fixo no topo do Painel | Avançar | Salvar e consultar |
| --- | --- | --- | --- |
| Alerta de atraso | Dias de atraso e quantos faltam para a crise | Livre | Livre |
| Crise | Regra da crise e quantos dias faltam para a insolvência | Livre | Livre |
| 31/12, 23h | "Esta versão termina em 31 de dezembro. Você ainda pode consultar e salvar." | Bloqueado, com motivo | Livre |
| Carreira encerrada por insolvência | "A equipe não pagou as dívidas a tempo e a carreira terminou", com a data e a conta que venceu primeiro | Bloqueado, com motivo | Livre |

- Não há tela separada de fim de jogo: o Painel mostra o aviso, e as áreas continuam abertas para consulta.
- Encerrada em 31/12, vale o aviso de carreira encerrada.
- O bloqueio vem de `calendar:now` e `career:get_state`, sem tentar avançar.

**Compra que passa de 31/12.** `season_notice.gd` responde se um instante cai depois do fim da temporada atual. A DEV-027B, a DEV-028A e a DEV-028C usam essa função e o texto comum: "Termina em {data}; esta versão para em 31/12. Continuar?". Avisa e confirma, sem proibir. Aqui entram só a função, o texto e o teste, porque nenhuma compra tem tela ainda.

### 4.10 Convivência com outras entregas

- **Ordem:** DEV-026A, DEV-027A, DEV-030A. A branch `dev/030a` nasce da `main` com as duas primeiras **no código**.
- **`save_coordinator.gd`:** só os dois campos da §4.8. Defeito de salvamento encontrado no caminho vira pendência.
- **DEV-021C** (PR nº 184) e **DEV-023+024:** podem acrescentar tipos de obrigação e motivos. O resumo soma por tipo e reprova tipo sem texto (T03).
- **DEV-027B e DEV-028A,** em paralelo depois desta: cada uma abre a própria área no registro, sem mexer em `time_flow.gd` nem na moldura.

**Testes existentes que mudam,** só no que a tela deixou de mostrar ou mudou de lugar: `test_dev007_t04_t06_flow_shell`, `test_dev007_t05_overview`, `test_dev007_t07_failures`, `test_dev007_c01_c03`, `test_dev008_t04_ui`, `test_dev008_t08_layout`, `test_pend_015_03_overview`, `test_dev009_t04_localization` e a lista de arquivos de `test_dev003_t10_scope`. A varredura de "não salva sozinho" passa a ler também `time_flow.gd` e `advance_run.gd`. Os testes da DEV-013 **não mudam**.

## 5. Aceite

| ID | Critério |
| --- | --- |
| A01 | "Avançar 3 dias" produz o mesmo estado, sequência e RNG que `TurnService.advance(72)` |
| A02 | "Até o fim do mês" equivale aos mesmos turnos dados à mão, termina às 23h do último dia e para nos casos da §4.1 |
| A03 | Interromper termina o turno em curso e não perde nem repete passo; toque duplo não abre dois avanços |
| A04 | A tela é desenhada antes do primeiro passo e entre os passos; nada mais responde durante o avanço |
| A05 | Resumo: entradas menos saídas é igual à variação do caixa em todo avanço de um ano; motivo da parada primeiro; nenhum código na tela |
| A06 | Pendências: cada linha da §4.5 aparece, muda de nível e some no limite certo; ordem estável; nada gravado |
| A07 | Início conforme a §4.6, com no máximo cinco lançamentos e nenhum dos textos vencidos |
| A08 | V-02 a V-05 e V-07 a V-09 conferidas em captura |
| A09 | A situação do save mostra a data certa e muda depois de cada avanço; o jogo nunca salva sozinho |
| A10 | 31/12 e fim de carreira bloqueiam o avanço com motivo e mantêm consulta e save, inclusive depois de carregar |
| A11 | Vazio, erro, bloqueado e encerrado, nos dois idiomas, nos tamanhos da VISUAL-020 §8, sem corte nem rolagem horizontal |
| A12 | Telas não importam `core/domain`, `modules/` nem `persistence/`; arquivos proibidos sem diferença; save byte a byte igual ao dos mesmos turnos sem a tela |
| A13 | Suíte completa local registrada (OPS-CI-02) |

## 6. Testes

| ID | Tipo | Conteúdo |
| --- | --- | --- |
| T01 | Unidade | `TurnService`: passo a passo contra `advance`, um ano, com obrigatório, falha, 31/12 e fim de carreira |
| T02 | Unidade | `AdvanceRun`: fim de cada mês, início às 23h do último dia, cada parada, prioridade entre paradas no mesmo turno, interrupção, dezembro |
| T03 | Integração | Resumo: cada bloco, vazio, vários turnos, falha no meio, contratado e recusado, obra; conta do caixa fechada em um ano; todo tipo do razão com texto |
| T04 | Unidade | Pendências: tabela da §4.5 nos dois lados de cada limite (3, 7, 30 e 90 dias; 10%), ordem, vencida em crise em uma linha, carreira encerrada |
| T05 | Integração | `people:identify`: funcionário, piloto, livre, contratado, desconhecido, parâmetro errado; nenhum valor interno |
| T06 | Integração | Fluxo na tela: tocar, painel desenhado, avançar, resumo, salvar, carregar, avançar de novo; toque duplo; voltar e "Parar"; segundo plano; fechar durante o avanço |
| T07 | Integração | Falha injetada num passo e na releitura: sem dado antigo como atual, com o progresso mantido |
| T08 | Integração | Moldura: ordem, bloqueados por toque e teclado, seleção intacta, ícones, selo, rodapé em uma linha, voltar, troca de idioma e de tamanho com resumo e aba preservados |
| T09 | Integração | Save: todos os estados da §4.8, data depois de salvar, avançar e carregar; varredura de salvamento automático |
| T10 | Integração | 31/12, encerrada, alerta e crise, na sessão e depois de carregar; `season_notice` antes, em e depois de 31/12 23h |
| T11 | Layout | Tamanhos, idiomas, margens e dados extremos da VISUAL-020 §8; primeira dobra; alvos de 48 e 64 |
| T12 | Desempenho | Releitura do Início com um ano de razão (355 lançamentos) até 100 ms no contêiner, menor de até 5; custo do avanço em passos, sem contar a espera dos quadros, até 10% acima de `advance`, lado a lado |

**Mutações:** M1 turno do mês com 72 h fixas passa do fim do mês; M2 mês termina à 0h; M3 não para na resposta; M4 não para na oferta; M5 "Parar" corta no meio do turno; M6 dois avanços ao mesmo tempo; M7 passo antes de desenhar o painel; M8 comando aceito durante o avanço; M9 resumo só do último turno; M10 lançamento fora do resumo; M11 resumo sobrevive a outra carreira; M12 recusa sem motivo; M13 limite de 30 ou 90 dias deslocado em um; M14 teto conferido sem o comprometido; M15 pendência com ordem instável; M16 conta vencida repetida; M17 caixa e teto somados; M18 menu bloqueado fica selecionado; M19 área aberta fora da ordem; M20 avanço salva sozinho; M21 data do save trocada pela atual; M22 avançar livre em 31/12; M23 salvar bloqueado na carreira encerrada; M24 valor interno de piloto em `people:identify`; M25 falha no meio esconde o que já aconteceu.

**Capturas** em `docs/entregas/evidencias/DEV-030A/`: Painel, Notificações, avançando, bloqueado, crise, 31/12 e encerrada, em 960 × 540 com texto normal e grande, nos dois idiomas.

## 7. Riscos

| Risco | Mitigação |
| --- | --- |
| Turno longo com 42 equipes trava a tela | Um passo por quadro. Um passo sozinho pode ser longo: medido na DEV-030B, no aparelho |
| Perda de progresso, sem salvamento automático | Situação e data sempre visíveis; Salvar no mesmo rodapé |
| Refazer `TurnService` muda a regra | T01 compara com o atual; testes da DEV-013 intocados |
| Jogador não nota a parada | Motivo da parada na primeira dobra |
| Oferta nova interrompe todo começo de mês | Medido: 11 vezes no pior caso, some com os espaços ocupados. É o que a T-07 pede |
| Início cheio demais em 960 × 540 | Ordem da §4.6, teste da primeira dobra e capturas |
| Áreas bloqueadas até as próximas entregas | O APK só sai no fim da DEV-030B (T-18) |
| Base mudar na auditoria | Revisão antes do código |

## 8. Pendências

- **PEND-030A-01:** DEV-026A e DEV-027A no código. Bloqueia a implementação.
- **PEND-030A-02:** tempo do turno no aparelho com rivais: DEV-030B.
- **PEND-030A-03:** pendências da academia (DEV-028C) e das rivais (DEV-030B, T-17).
- **PEND-030A-04:** destaque de vencimento "uma vez por contrato" (GDD §13D.5). Com a T-06, o aviso fica visível enquanto valer, porque nada é guardado. Rever quando houver notificação lida.
- **PEND-015-04:** resolvida por esta entrega.
- **PEND-027A-01 (O-04):** resolvida por esta entrega.

## 9. Pontos em aberto

| ID | Quem decide | Pergunta | Proposta |
| --- | --- | --- | --- |
| **O-01** | **Criador** | A partir de quanto avisar que o teto está perto? O registro 015.25 pede o alerta, mas não dá o número | **Margem até 10% do teto**, já descontado o comprometido até 31/12. Na Empire Bronze, US$ 2,5 milhões de 25 milhões |
| O-02 | Auditoria | Nome da pessoa por consulta nova ou guardado em `market:offers`? | Consulta em `people`: o `market` só guarda códigos, e a DEV-030B também vai usar |
| O-03 | Auditoria | Resposta de proposta visível por quanto tempo? | Sete dias. Vem do estado e sobrevive a carregar; o resumo não |

Nenhuma regra de jogo nova.

## 10. Revisão

- **Revisão documental** por FEM-CCD. `code-review` não aplicado, por não haver alteração de código. Suíte não executada, pelo mesmo motivo; CI não disparado (OPS-CI-02).
- **CCGS 1.3.0:** nenhum arquivo do pacote lido, porque o zip está indisponível nesta sessão (limitação registrada).
- **Ensaio da §4.3:** script numa cópia fora do repositório, dois cenários sem obra nem atraso. O tempo é de contêiner. As telas ainda não existem, então larguras e primeira dobra são metas, não medidas.
