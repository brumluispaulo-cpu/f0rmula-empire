# DEV-028C — Academia

**Revisão 1.2 · 01/01/2027 · FEM-CCD** — três correções pequenas da conferência do Code 6 no PR nº 199: N1, sem botão principal no detalhe enquanto há proposta pendente (§4.3); N2, texto próprio do limite do filtro, com o número do catálogo (§4.5); N3, as referências passam à DEV-030A rev. 1.4.

**Revisão 1.1 · 30/12/2026 · FEM-CCD** — aplica o parecer do Code 6 no PR nº 199 (B1 a B3, C1 a C12), registra as D-01 a D-03 como aprovadas e passa a partir da `main` `bdbc3cd`.

**Revisão 1.0 · 27/12/2026 · FEM-CCD · Motorsport Empire · Fórmula Empire (en: Formula Empire)**

**Implementado; aguarda auditoria.** Resultado e divergências no [`relatório`](DEV-028C-RELATORIO.md). Entrega 5 da ordem do [`LEV-027-030.md`](../analises/LEV-027-030.md) §7. Põe na tela a academia da DEV-023+024, que já está no código. Parte da [`DEV-027A`](DEV-027A.md) rev. 1.1, da [`DEV-030A`](DEV-030A.md) rev. 1.4, da [`DEV-027B`](DEV-027B.md) rev. 1.1, da [`DEV-028A`](DEV-028A.md) rev. 1.1 e da [`DEV-028B`](DEV-028B.md) rev. 1.2, e não repete o que é delas: painéis, atalhos, voltar, proposta, atributos, comparação e motivos.

| Condição para virar código | Situação em 01/01/2027 |
| --- | --- |
| Auditoria desta especificação | Conferida pelo Code 6; N1 a N3 aplicadas nesta revisão |
| Especificações DEV-027B, DEV-028A, DEV-028B e DEV-030A rev. 1.4 | **Integradas** |
| Código da DEV-023+024, DEV-026A, DEV-027A (duas partes) e DEV-030A | **Na `main`** |
| Código da DEV-028A e da DEV-028B | **Na `main`** |
| Código da DEV-027B | **Na `main`** |
| PEND-023-03, consulta do filtro gravado | **Decidida pelo criador:** entra aqui (§4.8) |
| Decisões D-01 a D-03 (§9) | **Aprovadas** pelo criador em 26/12/2026 22:03, como recomendadas |
| Autorização do criador para implementar | **Dada** |

## 0. Fontes

| Fonte | Uso |
| --- | --- |
| [`LEV-027-030.md`](../analises/LEV-027-030.md) §§3 a 9 | T-05, T-08, T-12, T-13 e T-14 |
| [`DEV-023-024.md`](DEV-023-024.md) rev. 1.3, §§4.1 a 4.5 e 4.8; [relatório](DEV-023-024-RELATORIO.md) §10 | Regras, comandos, consultas e PEND-023-03 |
| [`VISUAL-020.md`](../VISUAL-020.md) §§3.4, 4.3, 4.4, 5, 6 e 8 | Atributos, comparação, confirmação, atalhos, estados e tamanhos |
| [`GDD-CONSOLIDADO.md`](../GDD-CONSOLIDADO.md) §13D.4 | Vagas, filtro, prioritários, histórico por atributo |
| [`DEV-027A.md`](DEV-027A.md) §§4.2 a 4.7; [`DEV-030A.md`](DEV-030A.md) §§4.4, 4.5 e 4.9 | Painel, textos, motivos, contrato único do atalho, pendências e aviso de 31/12 |
| [`DEV-028A.md`](DEV-028A.md) §§4.4 e 4.5; [`DEV-028B.md`](DEV-028B.md) §§4.1 a 4.6 e 4.8 | Proposta, respostas, `ui_attributes`, `ui_comparison` e `gain` |
| [`DEV-027B.md`](DEV-027B.md) §§4.3 e 4.7 | Recusa por vaga ocupada, `endedAt` e atalho de instalação |
| [`DEV-025B.md`](DEV-025B.md) rev. 1.2 §4.10 | O que as rivais vão mudar na academia; fica fora |
| Código da `main` `425d496`, executado no ensaio da §10; `bdbc3cd`, relido na rev. 1.1: `modules/academy/`, `core/domain/academy/`, `modules/people/`, `core/application/notices/`, `localization/modules/`, `ui/` | Base |

## 1. Objetivo

Deixar o jogador **cuidar dos jovens pilotos**: ver os 12, filtrar, observar, comparar, financiar, escolher o que treinar, acompanhar a evolução e contratar a partir dos 18 anos. Fecha o menu **Pessoas**.

## 2. Escopo

**Inclui**
- Pessoas / Academia, com três seções: Jovens, Financiados e Observados (§4.2; T-05);
- detalhe do jovem, com os 16 atributos estimados e os pontos ganhos (§4.3; T-13);
- financiar, trocar prioritários e encerrar (§4.4);
- filtro com até três mínimos e lista de observação (§4.5; T-14);
- comparação de dois jovens (§4.6; T-12);
- proposta ao jovem de 18 anos ou mais, com papel (§4.7);
- consulta do filtro gravado e três acréscimos de leitura (§4.8; PEND-023-03);
- pendências da academia no Início (§4.9; PEND-030A-03).

**Exclui**
- relatório trimestral e destaque de quem passou a atender o filtro (T-14): 0.4.0, PEND-023-01;
- comparar jovem com piloto: a T-12 fala em dois pilotos **ou** dois jovens;
- financiadora rival, prioridade de sete dias, compensação e liberação (DEV-025B; PEND-028C-01);
- efeito dos funcionários de desenvolvimento (LAC-17, 0.3.0);
- saída aos 24 anos: na 0.2.0 ninguém passa dos 18, porque os jovens nascem com 16 ou 17;
- busca por nome e ordenar por atributo;
- qualquer regra, save, catálogo ou APK.

## 3. Arquivos

| Pode alterar ou criar | Motivo |
| --- | --- |
| `ui/screens/people/academy_view.gd`, `youth_detail.gd`, `youth_filter_form.gd`, `attribute_choice_view.gd`, `youth_compare_view.gd` (novos) | Telas da academia |
| `ui/screens/people/people_panel.gd` | Aba Academia |
| `ui/screens/market/offer_form.gd`, `offers_view.gd` | Receber jovem; levar a resposta à aba certa, com `academy:list` para saber quem é jovem (§4.7) |
| `ui/components/ui_attributes.gd` (da DEV-028B) | **Só** o texto curto opcional por linha, `mark` (§4.3). Sem ele, nada muda: a tela de pilotos fica igual |
| `ui/composition/area_panels.gd` | Só a linha da aba Academia |
| `modules/academy/academy_module.gd`, `academy_queries.gd` | `academy:filter` e dois campos do financiamento (§4.8) |
| `core/domain/academy/academy_fees.gd` | **Só** a função pura que soma vencidas e pendentes de um financiamento |
| `modules/people/people_queries.gd` | **Só** `gain` nas linhas de `people:youths`, pela função da DEV-028B |
| `core/application/notices/pending_items.gd` | Assuntos da academia (§4.9) |
| `localization/modules/academy/`, que já existe com os 17 motivos `academy.reason.*`; `people/`, `market/` e `home/` só no que for da tela deles | Textos novos, pt-BR e en |
| A tela de Instalações da DEV-027B | **Só** se já estiver no código: o destino da recusa por vaga ocupada passa de `""` a `funded` (§4.9) |
| `tests/…/test_dev028c_*`, vitrine e fixtures de `tests/`, `tests/fixtures/ui/reason_table.gd` e as adaptações da §6 | Testes |
| `docs/CONTRATOS-TECNICOS.md` §19.4, `modules/README.md`, `docs/NAVEGACAO.md`, `docs/REFERENCIAS-EXTERNAS.md`; relatório e capturas em `docs/entregas/` | Contratos e registro |

**Proibido:** o resto de `core/`, `simulation/`, `persistence/`, `data/`, os demais arquivos de `modules/`, os componentes de `ui/components/` fora o `mark` acima, a moldura, `time_flow.gd`, `project.godot` e `export_presets.cfg`. Nenhuma versão de save, seção ou catálogo muda.

## 4. Projeto

### 4.1 Regras de toda tela da academia

1. **Só estimativas,** com os textos da DEV-028B §4.1: rótulo "Estimativa", erro de até 5 pontos, sem nota, média, soma, contagem, posição nem radar.
2. **A faixa salarial do jovem é só preço.** Ela sai de uma média interna que nunca aparece (DEV-023+024 L4). A tela escreve "Faixa salarial: Iniciante", com "Define o salário pedido", e nunca explica a conta.
3. **Ordem da lista:** a de `academy:list`, por código da pessoa. Nenhuma ordenação por atributo ou potencial.
4. **Nada de regra na tela.** Preço, vagas, limites e motivos vêm de consulta. Prazos e percentuais de regra não são escritos no texto.
5. **A academia fica fora do teto,** e a tela diz isso no lugar da margem.

### 4.2 Pessoas / Academia

Seletor de seção, nesta ordem: **Jovens**, **Financiados** e **Observados**. Começa em Jovens, porque toda carreira nova já tem 12 jovens e ainda não tem vaga. A seção escolhida fica guardada enquanto o painel existir.

**Jovens**
1. Uma linha tocável do filtro: "Sem filtro: 12 jovens" ou "Velocidade a partir de 35: 9 de 12 jovens". Abre a §4.5.
2. A lista dos que atendem ao filtro gravado.

**Financiados**
1. "Vagas: 1 de 1 ocupadas", de `academy:capacity`. Nas vagas máximas: "As vagas não aumentam acima de 4" (LAC-18), com o número de `maxCapacity`.
2. A lista dos financiados, **sem** o filtro.
3. Sem centro de treinamento: "A academia precisa de um Centro de treinamento", com atalho para ele.
4. **Centro em obra** (`facilities:works`, item de `facility:training_center`), no lugar do pedido de construir ou melhorar, aqui e na §4.4:

| Situação | Texto |
| --- | --- |
| Primeira construção | "O centro fica pronto em {data}" |
| Melhoria, com `isMaximum` falso | "A melhoria do centro termina em {data} e abre mais uma vaga" |

A data vem de `completesAt`. Se passa do fim da temporada, por `season_notice.gd`, soma "; esta versão para em 31/12". Durante a melhoria, as vagas atuais continuam valendo.

**Observados:** "3 de 24" e a lista, **sem** o filtro.

**Linha do jovem**, com os dois dados e um estado do componente:

| Parte | Conteúdo |
| --- | --- |
| Nome | Como em Pilotos |
| Primeiro dado | Idade |
| Segundo dado | País. Em Jovens com filtro, no lugar dele, a estimativa dos atributos filtrados: "Velocidade 37, Chuva 41" |
| Estado em Jovens e Observados, o primeiro que valer | "Proposta enviada"; "Sem treino: mensalidade vencida"; "Financiado"; "Pode assinar", com 18 anos ou mais; "Observado" |
| Estado em **Financiados**, o primeiro que valer | "Proposta enviada"; "Sem treino: mensalidade vencida"; **"Pode assinar"**; "Financiado" |

Em Financiados todos são financiados: dizer isso em cada linha esconderia quem já pode assinar, que é o que a pendência da D-03 leva a procurar. Com a mensalidade vencida, a idade continua na linha.

**Vazios**

| Caso | Texto |
| --- | --- |
| Filtro sem resultado | "Nenhum jovem atende ao filtro." [Mudar filtro] |
| Sem financiados | "Você ainda não financia nenhum jovem." [Ver jovens] |
| Sem observados | "Você ainda não observa nenhum jovem." [Ver jovens] |
| Save antigo, antes da geração | "Os jovens chegam no próximo avanço" |

**Primeira dobra** em 960 × 540 com texto grande: seletor 50, linha do filtro 77, espaços 32 e o primeiro jovem 77 somam 236 dos 281 úteis medidos no parecer do nº 194. É soma de componentes; o T11 mede a tela.

### 4.3 Detalhe do jovem

1. Nome, idade, país e estado.
2. **Botão da ação principal**, um só, que leva ao bloco dela. Vale a primeira linha que servir:

| Situação | Botão |
| --- | --- |
| 18 anos ou mais, sem proposta pendente, financiado ou não | **Fazer proposta**, com "Ao assinar, o treino termina" ao lado se for financiado |
| Proposta pendente, financiado ou não | **Nenhum** (N1): o aviso da proposta enviada fica no lugar. Financiar continua no bloco dele, com o aviso de que o treino termina se a pessoa aceitar |
| Não financiado | **Financiar** |
| Financiado | **Prioritários** |

   As outras ações não somem: continuam nos blocos abaixo.
3. **Financiamento** (§4.4).
4. **Contrato profissional** (§4.7). Antes dos 18: "Pode assinar a partir dos 18 anos". A data não aparece, porque nenhuma consulta a informa.
5. **Atributos:** `ui_attributes.gd` da DEV-028B, com estimativa e potencial. Os prioritários levam a palavra "Prioritário", e não só cor. Quem ganhou mostra "+2 nesta temporada" (T-13).
   - **`mark`:** texto curto opcional por linha, já traduzido, na segunda linha que o ganho usa: "Prioritário · +2 nesta temporada"; só o que houver, se for um. Sem os dois, a segunda linha não existe. O componente não sabe o que é prioritário.
6. **Observar** ou **Deixar de observar**, sem confirmação, e **Comparar** (§4.6).

**O jovem deixou de ser jovem** (assinou): se está no elenco, a tela diz "Agora é piloto da equipe" e leva a Pilotos. Senão, volta à lista com "Este item não está mais disponível".

### 4.4 Financiamento

**Quem ainda não é financiado.** O bloco mostra, de `academy:quote`:

| Mostra | Campo |
| --- | --- |
| Entrada, paga agora, pelo resto do mês | `entryCents` |
| Mensalidade, todo dia 1 | `monthlyCents` |
| Total até 31/12, entrada incluída | `untilSeasonEndCents` |
| Caixa livre, com "Fora do teto de gastos" | `freeCashCents` |

- Abaixo: "Prioritários: Velocidade, Chuva" e [Escolher]. Vai de nenhum ao limite de `academy:filter`.
- Botão **"Financiar: US$ 7.741,94 agora"**, com o valor da entrada. A entrada proporcional pode ter centavos, e o formatador atual já os mostra.
- Textos fixos: "O caixa livre precisa cobrir a entrada e as mensalidades até 31/12"; "Treina todo dia 1, se a mensalidade do mês estiver paga"; "Os prioritários evoluem mais depressa".
- **Sem prioritário** é permitido pela regra. A tela avisa, sem impedir: "Nenhum prioritário: todos os atributos treinam no ritmo menor".

**Bloqueios**, de `blockedBy`:

| Motivo | O que a tela faz |
| --- | --- |
| `no_vacancy`, sem centro | "Construa um Centro de treinamento", com atalho. Já em obra: a data (§4.2) |
| `no_vacancy`, centro cheio | "Todas as vagas estão ocupadas". Com `isMaximum` falso, "Melhorar o centro abre mais uma vaga", com atalho. Já em obra: a data (§4.2) |
| `cash_unavailable` | Mostra os dois números, o total até 31/12 e o caixa livre |

Sem vaga e sem caixa ao mesmo tempo, a consulta já responde primeiro a vaga.

**31/12 (T-08; D-01).** Com `evolvesThisSeason` falso, o jovem não treina mais nesta versão. A tela pede confirmação: "O próximo treino seria em 1/1, e esta versão para em 31/12. A entrada de US$ 15.000 é cobrada agora. Financiar mesmo assim?". Nos outros casos **não há diálogo** (V-06), porque o painel já mostra custo e efeito. O texto comum "Termina em {data}" não serve: financiamento não tem data de fim. A DEV-030A §4.9 mandava usá-lo aqui; a **D-01 é posterior e prevalece**, e a DEV-030A foi corrigida na rev. 1.4, neste mesmo PR.

**Quem já é financiado**
- "Financiado desde 16/1", "Pago até hoje: US$ X" e prioritários, com [Trocar].
- Mês corrente: "Mensalidade de março: nada em aberto" ou **"Mensalidade de março vencida: sem treino neste mês"**. A segunda diz também que pagar depois não recupera o treino.
- **Limitação:** paga a vencida, `monthPaid` volta a verdadeiro, embora o treino daquele mês tenha sido perdido, e nenhuma consulta distingue os dois casos. Por isso o texto fala só do dinheiro e nunca diz "paga" nem "treinou neste mês".
- "Vencido: US$ X", se houver, com atalho para Empresa / Finanças. Pode haver vencida antiga com o mês atual pago; as duas linhas são independentes.
- **Trocar prioritários** é imediato e sem custo: "O que já foi ganho continua".

**Encerrar financiamento** sempre confirma (VISUAL-020 §4.4):

| O diálogo diz | Quando |
| --- | --- |
| "Não há multa, e o que já foi pago não volta" | Sempre |
| "US$ X em mensalidades até 31/12 deixam de ser cobrados" | `pendingCents` maior que zero |
| "US$ X vencidos continuam devidos" | `overdueCents` maior que zero |
| "O jovem continua com o que evoluiu, e a vaga fica livre" | Sempre |
| "Financiar de novo cobra outra entrada, mesmo neste mês" | Sempre. No ensaio, encerrar e refinanciar no mesmo dia cobrou a entrada duas vezes |

Cancelar tem o foco inicial. O botão repete a ação: "Encerrar financiamento".

**`attribute_choice_view.gd`:** os 16 atributos em `ui_touch_list`, na ordem do catálogo, com a estimativa. Tocar marca ou desmarca; o estado diz "Escolhido". No alto, "2 de 3 escolhidos". O toque que passaria do limite não marca e mostra o motivo no lugar. Nada muda no jogo até "Usar estes", bloqueado acima do limite; voltar descarta. A mesma tela, com uma escolha só, serve ao filtro.

### 4.5 Filtro e observação (T-14)

**Filtro.** Até três linhas, cada uma com atributo e mínimo, e [Acrescentar], bloqueado no limite com o motivo.
- Atributo pela tela de escolha; o já usado aparece bloqueado. Mínimo no seletor de valor, com os limites de `academy:filter`, passo de 5 e digitação livre.
- Texto fixo: "Compara com a estimativa de hoje, não com o potencial. O jovem precisa atender a todos".
- **Aplicar** envia `academy:set_filter` uma vez, com o filtro inteiro, e volta à lista. Antes, chama `commit()` do seletor, para valer o número que ainda está sendo digitado. **Limpar** envia a lista vazia. Voltar descarta.
- **Aplicar fica bloqueado se nada mudou.** O filtro fica no save (T-14), e o ensaio mostrou que reenviar o mesmo filtro já deixa a carreira como não salva.
- **Está sempre ligado** (D-02): o gravado vale em Jovens até ser mudado, também depois de carregar o save. A linha do topo sempre o mostra, para ninguém pensar que faltam jovens.
- O filtro **não** esconde financiado nem observado nas seções deles.

**Save acima do limite do catálogo** (DEV-023+024 §4.1, D2). O save aceita até 3 mínimos e 24 observados mesmo que um catálogo futuro baixe os máximos. A tela **mostra o gravado inteiro** e nunca corta sozinha:

| Caso | Tela |
| --- | --- |
| Mais mínimos que `maxMinimums` | Todas as linhas aparecem e o filtro continua valendo. Acrescentar e Aplicar ficam bloqueados, com o motivo, até tirar o excesso; Limpar é livre. O motivo é texto próprio, com o número de `maxMinimums`, e não o "três" fixo de `filter_too_many` (N2) |
| Mais observados que `maxWatched` | "24 de 10" e a lista inteira. Observar bloqueado; Deixar de observar livre |

Prioritários não passam por isso: o código atual recusa na abertura o save com mais do que o catálogo permite.

**Observação.** Botão no detalhe. Lista cheia bloqueia com `watchlist_full` e o limite. Quem assina sai da lista sozinho.

Filtro e observação marcam a carreira como não salva, como todo comando. Continuam livres em crise; carreira encerrada bloqueia.

### 4.6 Comparação de dois jovens (T-12)

Usa `ui_comparison.gd` e **todas as proibições** da DEV-028B §4.6: sem vencedor, cor, símbolo, diferença, soma, ordem nem sugestão. Muda:

| Parte | Conteúdo |
| --- | --- |
| Com quem | Qualquer outro jovem, sem o filtro. Piloto não entra |
| Situação | Idade; "Financiado" ou "Não financiado" |
| Dinheiro | Com 18 anos ou mais, faixa salarial e os dois pedidos; antes, "A partir dos 18 anos" |
| Atributos | 16 linhas, com estimativa e potencial. **Sem** pontos ganhos, que só existem para quem treinou e pareceriam vantagem |

- Voltar: comparação → escolha → detalhe de onde se partiu, na mesma posição.
- Os dois nomes se repetem no começo de cada parte e no meio dos 16 atributos, como na DEV-028B §4.6: no máximo oito linhas entre uma repetição e outra.
- **"Ver"** abre o detalhe do jovem **só para leitura** e volta à comparação, na mesma posição. Ali somem todas as ações: o botão principal, financiar, prioritários, encerrar, observar, comparar, propor e os atalhos. Ficam os dados e as estimativas.

### 4.7 Proposta ao jovem (DEV-023+024 §4.5)

É o formulário da DEV-028B §4.5, aberto **pela Academia**: o jovem não aparece no Mercado, nem com 18 anos. Papel, limites, cotação e pendentes são os mesmos. Acrescenta:

- **"Ao assinar, ele deixa a academia: o financiamento termina e o treino para. Pilotos contratados não evoluem nesta versão."** É a consequência mais importante e fica junto do botão. Sem financiamento, só a segunda frase.
- **Mensalidades reservadas** (C6): "US$ X em mensalidades até 31/12 continuam reservados até a resposta. Se faltar caixa livre, você pode encerrar o financiamento antes". Só com `pendingCents` maior que zero.
- "Vale a faixa salarial de hoje, mesmo que ele evolua até a resposta."
- **Proposta pendente** vem de `market:offers`, porque `academy:list` não a informa. O formulário dá lugar a "Proposta enviada". Enquanto espera, o financiamento e o treino continuam.
- **Respostas:** ficam na lista do Mercado. **O papel não diz quem é jovem:** titular e reserva valem também para piloto, `people:identify` devolve `functionId` vazio para os dois, e a resposta não guarda a faixa do envio. Quem responde é `academy:list`, que `offers_view.gd` lê uma vez ao montar a lista:

| Resposta com papel | Destino |
| --- | --- |
| Aceita, ainda na equipe | Pessoas / Pilotos, `personId` |
| Recusada, `personId` em `academy:list` | **Pessoas / Academia**, `personId` |
| Recusada, fora dela | Como na DEV-028B: o detalhe no Mercado, se ainda livre; senão, só o texto |

  Vale a situação de hoje, e não a do envio: quem foi jovem, assinou e depois foi rescindido é piloto livre e está no Mercado. Se `academy:list` falhar, a lista mostra o erro com "Tentar novamente" e não adivinha o destino. Nenhuma consulta nem save novo.
- Recusa `underage` não é provocada pela tela, porque o botão só existe com 18 anos ou mais; o texto continua por segurança.

### 4.8 Consultas

Só leitura; nenhum comando novo.

**`academy:filter`**, sem parâmetros (PEND-023-03):

```
{minimums: [{attributeId, minEstimate}],          o filtro gravado, na ordem em que foi salvo
 maxMinimums, lowestEstimate, highestEstimate,    limites do filtro
 maxPriorities, watched, maxWatched,              limites das outras duas escolhas
 attributeIds: [16]}                              na ordem do catálogo
```

- Os limites vêm do catálogo, pelo mesmo recorte que os comandos usam. Assim a tela não escreve 3, 24, 0 nem 100.
- `attributeIds` existe para as escolhas terem ordem e lista próprias, sem depender de haver um jovem à vista.
- Devolve **cópia:** mexer na resposta não muda o save. Sem equipe, `career_not_created`; com parâmetro, `unexpected_params`.
- `academy:list` não muda de comportamento: `onlyFilter` continua aplicando o gravado. A tela pede a lista completa e a filtrada, para dizer "9 de 12", e **não repete a regra do filtro**.

**Campos em `funding`,** de `academy:list`: `overdueCents`, soma das mensalidades vencidas do financiamento, e `pendingCents`, das que ainda vão vencer até 31/12. Hoje a linha não traz o código do financiamento, e a tela não teria como achá-las em `economy:obligations`.

**Campo `gain`** em cada atributo de `people:youths` e, por ela, de `academy:list`: a função da DEV-028B §4.8, que dá a variação da **estimativa** na temporada. `gainsThisSeason`, `progress` e valores internos continuam sem sair (D-02 da DEV-028B, aprovada).

**Usadas como estão:** `academy:capacity`, `academy:quote`, `market:offers`, `people:drivers`, `calendar:now`, `facilities:works`, `economy:delinquency`; e `market:quote`, ampliada pela DEV-028A.

### 4.9 Pendências, atalhos e estados

Assuntos novos em `pending_items.gd`, uma linha por assunto (VISUAL-020 §5.4: "Vaga ou mensalidade de jovem"):

| Assunto | Aparece quando | Nível | Leva a |
| --- | --- | --- | --- |
| Jovem sem treino | Financiado com a mensalidade do mês vencida | Importante | O jovem; vários, Financiados |
| Vaga livre na academia | Centro com vaga, jovem não financiado e treino ainda nesta temporada | Informação | Jovens (`youths`) |
| Jovem financiado pode assinar (D-03) | 18 anos ou mais, sem proposta pendente | Informação | O jovem; vários, Financiados |

- **"Treino ainda nesta temporada"** vem de `evolvesThisSeason`, em `academy:quote` de **um** jovem não financiado, o primeiro de `academy:list`. O campo não depende de qual: é da temporada. A cotação só é pedida com vaga livre e jovem disponível, e custa 1 ms. Nem a tela nem `pending_items.gd` deduzem pelo mês, e `academy:capacity` não muda (O-03).

- A conta vencida continua com a linha crítica da DEV-030A. A daqui diz a consequência, e não repete valor nem dias.
- **Atalhos:** contrato único da DEV-030A §4.5. O menu e o toque na aba chamam só `open_tab` e voltam à última seção; o atalho chama sempre `open_item`.

| `open_item`, em Pessoas / Academia | Abre |
| --- | --- |
| `""` | **Jovens**, na lista, sem detalhe |
| `youths` | O mesmo que `""` |
| `funded` | Financiados, na lista |
| `watched` | Observados, na lista |
| `personId` de jovem | O detalhe dele. Voltar leva a Jovens, ou a Financiados se for financiado |
| Pessoa que não é mais jovem, ou que não existe | `false`: Jovens, com "Este item não está mais disponível" |

- **Destinos reservados novos em Pessoas:** `youths`, `funded` e `watched`. A DEV-030A dizia que Pessoas não tinha nenhum; corrigido na rev. 1.4.
- **Atalhos que saem daqui:** o centro é `facility:training_center`, em Empresa / Instalações, com ou sem obra; "Vencido", Empresa / Finanças, `""`; "Agora é piloto da equipe", Pessoas / Pilotos, `personId`.
- **DIV-28C-01, na DEV-027B §4.3.** A recusa por vaga ocupada manda encerrar um financiamento, mas leva a `""`, que abre Jovens. O destino certo é **`funded`**. Se o código da DEV-027B sair antes, esta entrega troca o destino (§3); se sair depois, já deve usar `funded`.
- **Voltar:** diálogo → escolha de atributo ou filtro → detalhe → lista, na mesma posição e seção → Início.
- **Carreira encerrada:** tudo se consulta, todo comando fica bloqueado com o motivo. O bloqueio vem de `endedAt`, em `economy:delinquency`, como na DEV-027B e na DEV-028A, porque as cotações não olham a fase. `career:get_state` não é usada: o parecer do nº 195 mediu 47 ms contra 1 ms num save pesado.
- **Depois de comando ou avanço:** o painel relê e emite `state_changed`, no caso de comando. Recusa depois do toque: motivo no mesmo lugar, com "Nada foi cobrado", e as escolhas ficam.
- **Textos:** os 17 motivos, inclusive `underage`, já estão em `localization/modules/academy/`, com a chave `academy.reason.*`. Nenhum muda de lugar nem de texto; aqui entram só os das telas.

## 5. Aceite

| ID | Critério |
| --- | --- |
| A01 | Aba Academia aberta; as três abas de Pessoas funcionam; nenhuma marca de bloqueio sobra |
| A02 | Ciclo completo pela tela: construir o centro, filtrar, observar, comparar, financiar, avançar, ver os pontos ganhos, trocar prioritários, propor aos 18, achá-lo em Pilotos |
| A03 | `academy:filter` devolve o gravado, igual depois de salvar e reabrir; os limites são os do catálogo |
| A04 | Jovens mostra exatamente `academy:list {onlyFilter: true}`; Financiados e Observados ignoram o filtro |
| A05 | Entrada, mensalidade e total iguais à cotação e ao que o comando cobra; vencido e pendente iguais às obrigações |
| A06 | Todo bloqueio com motivo: sem centro, cheio, sem caixa, lista cheia, filtro no limite, encerrada |
| A07 | Encerrar e financiar sem treino restante pedem confirmação; o financiamento comum, não |
| A08 | Nenhum valor interno, média, progresso ou ganho bruto em consulta ou tela |
| A09 | Comparação só entre jovens, com as proibições da DEV-028B; ordem trocada mostra os mesmos dados |
| A10 | Consequências de assinar à vista antes do envio; financiamento e observação somem ao assinar |
| A11 | Pendências e atalhos da §4.9: `""`, os três destinos, jovem e item que não existe mais; a resposta recusada leva o jovem à Academia e o piloto ao Mercado |
| A12 | Vazio, erro, bloqueado, encerrado e 31/12, nos dois idiomas e nos tamanhos da VISUAL-020 §8, sem corte nem rolagem horizontal; nenhum código interno |
| A13 | Telas não importam `core/domain`, `modules/` nem `persistence/`; arquivos proibidos sem diferença; save igual ao dos mesmos comandos sem a tela |
| A14 | Suíte completa no CI do GitHub, registrada no PR (OPS-CI-03) |

## 6. Testes

| ID | Tipo | Conteúdo |
| --- | --- | --- |
| T01 | Integração | `academy:filter`: vazio, um e três mínimos, ordem, salvo e reaberto, catálogo de teste com limites menores, cópia, sem equipe, parâmetro errado |
| T02 | Unidade e integração | `overdueCents` e `pendingCents`: sem vencida, uma, várias, vencida antiga com o mês pago, dezembro, encerrado e refinanciado; soma igual a `economy:obligations` |
| T03 | Integração | `gain` do jovem igual à variação da estimativa vista mês a mês; conservado ao assinar; varredura atrás de valor interno |
| T04 | Integração | Ciclo do A02, por toque e por teclado, com save no meio |
| T05 | Integração | Financiar: entrada no dia 1, no meio do mês e em dezembro; sem centro, cheio, sem caixa; sem prioritário; toque duplo; confirmação só sem treino restante; centro em primeira obra e em melhoria com as vagas cheias, terminando antes e depois de 31/12; vencida paga no mesmo mês: o texto não diz que treinou |
| T06 | Integração | Escolha de atributos: limite, desmarcar, voltar descarta; trocar prioritários preserva ganhos |
| T07 | Integração | Filtro: aplicar, limpar, sem mudança, número ainda digitado, sem resultado, depois de um treino que faz o jovem entrar; financiado e observado fora do filtro continuam nas seções deles; catálogo de teste com máximo menor que o gravado: tudo à vista, Aplicar bloqueado até tirar o excesso, Limpar livre |
| T08 | Integração | Observação: pôr, tirar, cheia; acima do máximo do catálogo, tirar é livre; assinatura tira |
| T09 | Integração | Proposta: titular e reserva, financiado e não financiado, caixa preso por mensalidades, resposta no dia 1, aceita, recusada; 17 anos sem formulário. **Um jovem e um piloto recusados no mesmo dia,** cada um no seu destino; jovem que assinou e foi rescindido; falha de `academy:list` |
| T10 | Integração | Pendências: cada assunto aparece e some; um e vários; ordem com as da DEV-030A; cada linha da tabela de `open_item`; última seção em Financiados: o menu volta a ela, e `""` abre Jovens; vários que podem assinar: Financiados diz quais; vaga livre em 30/11, 1/12 e 2/12 |
| T11 | Layout | Tamanhos, idiomas, margens e nomes longos da VISUAL-020 §8; primeira dobra; alvos de 48 e 64; `missing()` vazio. `ui_attributes` na vitrine: só `mark`, só ganho, os dois e nenhum, que fica igual ao da DEV-028B; "Prioritário · +2 nesta temporada" inteiro nos dois idiomas e com texto grande |
| T12 | Integração | Comparação: ordem trocada, "Ver" sem nenhuma ação, "Trocar", um assina enquanto a tela está aberta; itens proibidos conferidos por propriedade |
| T13 | Integração | Falha injetada em cada consulta e comando: sem dado antigo como atual; encerrada; save antigo sem jovens |
| T14 | Desempenho | Abrir cada seção, detalhe e comparação até 100 ms, no contêiner, menor de até 5. Referência atual, com quatro financiados: `academy:list` 2,6 ms; `academy:quote` 1,1 ms; `academy:capacity` 0,1 ms |

**Adaptações previstas:** os testes da DEV-028A e da DEV-028B que esperam Academia bloqueada ou a academia sem `gain`; em `test_dev023_t11_filter_watchlist.gd`, as colunas exatas de `funding`; a lista de consultas conhecidas de `test_dev007_t09_architecture.gd`; a tabela de motivos da DEV-027A §4.7, cuja execução passa a incluir os seis comandos `academy:*` e `academy:quote`. Nenhuma verificação é removida.

**Mutações,** todas devem ser detectadas: M1 `academy:filter` devolve o próprio save, e não cópia; M2 limite escrito na tela; M3 filtro sobre o potencial; M4 filtro aplicado em Financiados; M5 contagem "9 de 12" trocada; M6 filtro igual reenviado; M7 mínimo digitado perdido ao aplicar; M8 entrada mostrada como mensalidade cheia; M9 total sem a entrada; M10 vencida somada às pendentes; M11 vencida antiga dita como mês sem treino; M12 financiar em dezembro sem confirmar; M13 encerrar sem confirmar; M14 quarto prioritário aceito na escolha; M15 `gain` bruto; M16 média ou faixa exibida como nota; M17 piloto na comparação; M18 pontos ganhos na comparação; M19 proposta aos 17; M20 aviso de fim do treino ausente; M21 aceita leva à Academia; M22 pendência de vaga em dezembro; M23 dado antigo depois de avançar; M24 `""` abre a última seção; M25 jovem recusado leva ao Mercado; M26 piloto recusado leva à Academia; M27 `mark` ausente muda a linha do piloto; M28 "Financiado" na frente de "Pode assinar" em Financiados; M29 centro em obra pede para construir; M30 excesso do save cortado em silêncio; M31 ação à vista em "Ver".

**Capturas** em `docs/entregas/evidencias/DEV-028C/`: Jovens com e sem filtro, filtro sem resultado, Financiados sem centro e com gente, detalhe antes e depois de financiar, mensalidade vencida, escolha de atributos, encerramento, proposta aos 18, comparação, encerrada e erro, em 960 × 540 com texto normal e grande, nos dois idiomas.

## 7. Riscos

| Risco | Tratamento |
| --- | --- |
| Assinar cedo e parar a evolução sem perceber | Aviso junto do botão (M20) |
| Ganho pequeno frustrar | A tela não promete números. No ensaio, de 16/1 a 1/12, os prioritários subiram 3 ou 4 pontos e os demais, 2 |
| Filtro esquecido parecer falta de jovens | Linha sempre à vista, com "9 de 12" |
| Faixa do jovem lida como nota | Sempre "Faixa salarial" (M16) |
| Vaga livre virar aviso eterno | Nível informação; some ao financiar ou quando não há mais treino na temporada |
| DEV-028B ou DEV-028A mudarem um contrato no código | Revisão desta especificação antes de começar |

## 8. Pendências

- **PEND-028C-01:** financiadora rival. A DEV-025B rev. 1.2 (§4.10), integrada, prevê mostrar quem financia, a recusa `funded_by_other_team` e a resposta do jogador em sete dias, com `academy:release`. A tela disso não tem entrega definida. Junta-se à PEND-028B-02 e à PEND-025B-03, para decisão do criador.
- **PEND-028C-02:** início da temporada, atual e variação por atributo, em histórico (GDD §13D.4). Aqui só a variação, como na PEND-028B-04.
- **PEND-023-01:** relatório trimestral e destaque continuam na 0.4.0; a parte das telas fecha aqui.
- **PEND-023-03:** resolvida por esta entrega.
- **DIV-28C-01:** destino da recusa por vaga ocupada, na DEV-027B (§4.9).
- **PEND-030A-03:** a parte da academia fecha aqui; a das rivais segue na DEV-030B.

## 9. Decisões do criador e pontos resolvidos

**Decisões do criador,** 26/12/2026 22:03, como recomendadas

| ID | Pergunta | Decisão |
| --- | --- | --- |
| **D-01** | A T-08 manda confirmar financiamento que passa de 31/12. Como ele não tem data de fim, quando perguntar? | **Só quando não houver mais treino na temporada,** isto é, depois do treino de 1/12. É quando o jogador paga sem receber nada nesta versão. Prevalece sobre o texto anterior da DEV-030A §4.9 |
| **D-02** | O filtro gravado fica sempre ligado na lista de jovens? | **Sim,** com a linha "9 de 12" sempre à vista e o botão Limpar |
| **D-03** | Avisar no Início que um jovem financiado já pode assinar? | **Sim, como informação.** Não é o destaque do filtro, que a T-14 deixou para a 0.4.0 |

**Pontos técnicos,** resolvidos com o Code 6

| ID | Pergunta | Resultado |
| --- | --- | --- |
| **O-01** | Contrato dos atalhos | **`open_item(item_id)`,** da DEV-030A rev. 1.4, com os destinos da §4.9 |
| **O-02** | Jovem em `people:identify` | **Já está no código,** com `functionId` vazio e teste. Resolve o nome. Para saber se é jovem, `academy:list` (§4.7): o papel não distingue, ao contrário do que a rev. 1.0 dizia |
| **O-03** | Onde ficam os limites das escolhas | **Em `academy:filter`.** Aceita; `academy:capacity` não muda |

## 10. Revisão

- **Revisão documental** por FEM-CCD. `code-review` não aplicado, por não haver alteração de código. Suíte não executada, pelo mesmo motivo; CI não disparado (OPS-CI-02).
- **CCGS 1.3.0:** nenhum arquivo do pacote lido, porque o zip está indisponível nesta sessão (limitação registrada).
- **Ensaio:** scripts em cópia descartável da `main` `425d496`, Godot 4.7.2-stable, em contêiner, sem rivais, com a carreira de teste. A cópia foi removida.

| Conferido | Resultado |
| --- | --- |
| Começo da carreira | Sem centro: 0 vagas, e a cotação responde `no_vacancy`. O centro custa US$ 200.000, leva 15 dias e tem manutenção de US$ 4.000 por mês |
| Custo em 1/1 e em 16/1 | US$ 180.000 e US$ 172.741,94 até 31/12; entrada de US$ 15.000 e de US$ 7.741,94 |
| Filtro em Velocidade | Mínimo 35: 9 de 12; 45: 3 de 12. O mesmo mínimo em três atributos: 2 e 0 |
| Jovens que fazem 18 no ano | 5 de 12, nesta semente |
| Depois do treino de 1/12 | `evolvesThisSeason` falso, com entrada de US$ 15.000 |
| Sem caixa | `cash_unavailable`, com a causa `insufficient_free_cash` |
| Alturas, texto normal e grande | Seletor 48 e 50; linha 67 e 77; seletor de valor 91 e 95 |

- **Rev. 1.1:** nenhum ensaio novo. Conferidos por leitura, na `main` `bdbc3cd`: `people:identify`, `market:offers`, `academy:quote`, as consultas de obra, os textos da academia, o registro das áreas, `pending_items.gd` e os limites do save em `academy_section.gd`. A reprodução do jovem recusado e os 47 ms são de pareceres e não foram repetidos.
- **Não ensaiados:** as consultas novas, as pendências, a mensalidade vencida e as telas.
