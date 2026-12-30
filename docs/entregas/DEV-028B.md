# DEV-028B — Pilotos

**Revisão 1.2 · 27/12/2026 · FEM-CCD** — registra as decisões do criador de 26/12/2026 22:03: D-01 e D-02 aprovadas como recomendadas; **D-03: o teto do reserva é 150% do pedido de reserva**, e não do de titular. Mudam as §§3, 4.5, 4.8, 5, 6, 7 e 9.

**Revisão 1.1 · 27/12/2026 · FEM-CCD** — aplica o parecer do Code 2 no PR nº 197 (B1, B2, C1 a C10) e passa a partir da DEV-028A rev. 1.1 e da DEV-030A rev. 1.3 (PR nº 200).

**Revisão 1.0 · 27/12/2026 · FEM-CCD · Motorsport Empire · Fórmula Empire (en: Formula Empire)**

**Especificado, não implementado.** Entrega 4 da ordem do [`LEV-027-030.md`](../analises/LEV-027-030.md) §7. Pela T-02, absorve a parte de pilotos da antiga DEV-029. Parte da [`DEV-027A`](DEV-027A.md) rev. 1.1, da [`DEV-030A`](DEV-030A.md) rev. 1.3 (PR nº 200) e da **DEV-028A** rev. 1.1 (PR nº 194) e não repete o que é delas: painéis, voltar, proposta, cotação com pendentes, respostas, rescisão, histórico e motivos.

| Condição para virar código | Situação em 27/12/2026 |
| --- | --- |
| Auditoria desta especificação | Parecer do Code 2 aplicado na rev. 1.1; falta a conferência |
| DEV-028A e DEV-030A rev. 1.3 integradas | **Pendente.** Em PR aberto (nº 194 e nº 200); as D-01 a D-04 da DEV-028A já foram aprovadas pelo criador. Se mudar um contrato usado aqui, esta recebe revisão |
| Código da DEV-026A, DEV-027A, DEV-030A e DEV-028A na `main` | **Pendente.** Só a parte 1 da DEV-027A já está (PR nº 192) |
| Código da DEV-021+022 | **Na `main`** |
| Código da DEV-021C | Não bloqueia (DEV-028A §4.6) |
| Código da DEV-025A | Só para a §4.7 (pilotos das rivais) |
| Decisões D-01 a D-03 (§9) | **Decididas** pelo criador em 26/12/2026 22:03 |
| Autorização do criador para implementar | Pendente |

## 0. Fontes

| Fonte | Uso |
| --- | --- |
| [`LEV-027-030.md`](../analises/LEV-027-030.md) §§3 a 9 | T-02, T-09, T-11, T-12, T-13 e T-17; lacunas L-08, L-10 e L-11 |
| [`VISUAL-020.md`](../VISUAL-020.md) §§3.4, 4.3, 4.4, 5, 6 e 8 | Comparação, atributos, abas, estados e tamanhos |
| [`GDD-CONSOLIDADO.md`](../GDD-CONSOLIDADO.md) UX-05, §§13D.3 e 13D.4; registro 017.01, 026.04, 026.12 | Sem nota geral; comparação lado a lado; histórico por atributo; proibição nas Análises |
| [`DEV-021-022.md`](DEV-021-022.md) §§4.1 a 4.4, 4.7, 10 | Estimativas, elenco 2 + 2, salário por papel, rescisão, K1 |
| [`DEV-021C.md`](DEV-021C.md) §4.5 e PEND-021C-01 | Multa adiada |
| [`DEV-023-024.md`](DEV-023-024.md) §4 | `gainsThisSeason`; pilotos contratados não evoluem na 0.2.0 |
| [`DEV-025A.md`](DEV-025A.md) §4.9; DEV-025B rev. 1.0 (PR nº 196) | Perfil das rivais; contratação de quem tem equipe, que fica fora |
| Código da `main` `425d496` (com a parte 1 da DEV-027A) para componentes; `c296537` para os módulos: `modules/people/`, `modules/market/`, `core/domain/people/`, `core/domain/market/` | Lido e, no ensaio da §10, executado em cópia descartável |

## 1. Objetivo

Deixar o jogador **montar o elenco de quatro pilotos**: ver os seus, procurar os livres, comparar dois lado a lado, propor vaga de titular ou de reserva e rescindir. Tudo por estimativas, sem nota geral nem sugestão de quem é melhor.

## 2. Escopo

**Inclui**
- Pessoas / Pilotos: elenco, folha, detalhe com os 16 atributos, contrato e histórico (§§4.2 e 4.3; T-11, T-13);
- Mercado / Contratações, opção Pilotos: livres, detalhe e proposta com papel (§§4.4 e 4.5; T-09);
- **comparação de dois pilotos lado a lado** (§4.6; T-12, UX-05);
- rescisão de piloto (§4.3; resto da PEND-021C-01);
- pilotos no perfil das rivais, se a DEV-025A estiver no código (§4.7; T-17);
- pontos ganhos na temporada por atributo e consulta das vagas do elenco (§4.8).

**Exclui**
- jovens, inclusive a comparação de dois jovens, que usará o componente daqui (DEV-028C);
- trocar o papel de um piloto contratado: a regra não existe (K1);
- contratar piloto de outra equipe e aviso de perda (DEV-025B; PEND-028B-02);
- renovação, virada, experiência em circuito, adaptação, conhecimento de acerto e fadiga;
- comparação nas Análises, que continua proibida (026.04, 026.12);
- ordenar ou filtrar por atributo; busca por nome;
- qualquer regra, save, catálogo ou APK.

## 3. Arquivos

| Pode alterar ou criar | Motivo |
| --- | --- |
| `ui/components/ui_attributes.gd`, `ui_comparison.gd` (novos) | Lista dos 16 atributos e comparação (VISUAL-020 §4.3), sem conhecer sessão nem regra |
| `ui/screens/people/drivers_view.gd`, `driver_detail.gd`, `driver_compare_view.gd`, `termination_block.gd` (novos) | Telas de piloto. `termination_block.gd` sai de `staff_detail.gd`, sem mudar o comportamento |
| `ui/screens/people/people_panel.gd`, `staff_detail.gd` | Aba Pilotos; uso do bloco comum |
| `ui/screens/market/market_panel.gd`, `hiring_view.gd`, `offer_form.gd`, `offers_view.gd`, `rival_view.gd` | Seletor funcionários/pilotos, papel, respostas e pilotos das rivais |
| Registro das áreas da DEV-027A | Só a linha da aba Pilotos |
| `core/domain/people/driver_estimate.gd` | **Só** a função dos pontos ganhos (§4.8) |
| `modules/people/people_queries.gd`, `people_module.gd` | Campo `gain` e consultas `people:roster` e `people:driver_bands` (§4.8) |
| `modules/market/market_queries.gd` | **Só** a conta de `topMonthlyCents` para a proposta de reserva (§4.8) |
| `localization/modules/people/`, `localization/modules/market/` | Textos novos, pt-BR e en |
| `tests/…/test_dev028b_*`, vitrine e fixtures de `tests/`, adaptações da §6 | Testes |
| `docs/SISTEMA-VISUAL.md`, `docs/NAVEGACAO.md`, `docs/CONTRATOS-TECNICOS.md` §18, `modules/README.md`, `docs/REFERENCIAS-EXTERNAS.md`; relatório e capturas em `docs/entregas/` | Contratos e registro |

**Proibido:** o resto de `core/`, `simulation/`, `persistence/`, `data/`, os demais arquivos de `modules/`, os componentes que já existem, a moldura, `time_flow.gd`, `project.godot` e `export_presets.cfg`. Nenhuma versão de save, seção ou catálogo muda.

## 4. Projeto

### 4.1 Regras de toda tela de piloto

1. **Só estimativas.** Todo número de atributo vem com o rótulo "Estimativa", e a tela explica uma vez: "O valor real pode ser até 5 pontos maior ou menor". O teste confere esse 5 com o catálogo.
2. **Sem nota geral**, média, soma, contagem de "vantagens", estrela, posição ou gráfico de radar.
3. **Ordem dos atributos:** sempre a do catálogo. Nunca por valor.
4. **Faixa salarial** é preço. As faixas têm nomes como "Elite" e "Excepcional", que sozinhos parecem nota. A tela sempre escreve "Faixa salarial: Elite" e "Define o salário pedido".
5. **Sem promessa:** nenhum texto diz que o piloto melhora resultado, porque a 0.2.0 não tem corrida.
6. **Piloto não conta no teto.** A tela diz isso no lugar da margem, em vez de mostrar um número que não se aplica.

### 4.2 Pessoas / Pilotos

A aba abre; Academia continua bloqueada até a DEV-028C. Seletor de seção: **Elenco** e **Histórico**.

**Elenco**, nesta ordem:

| Bloco | Conteúdo | Consulta |
| --- | --- | --- |
| Vagas | "Titulares: 1 de 2" e "Reservas: 0 de 2" | `people:roster` (§4.8) |
| Folha dos pilotos | Total por mês, "fora do teto" | `people:payroll`, `byKind.salary_driver` |
| Titulares e Reservas | Dois grupos de linhas tocáveis: nome; idade e salário por mês; fim do contrato, com o aviso de 90 e 30 dias da DEV-028A | `people:drivers` |
| Vaga aberta | Uma linha por vaga: "Vaga de titular aberta". Leva a Mercado / Contratações, `drivers` | `people:roster` |

- **Vazio:** "Você ainda não tem pilotos." [Ir ao Mercado]. É a situação de toda carreira nova.
- **Histórico:** `people:history {kind: "driver"}`, como na DEV-028A, com o papel no lugar da função.
- **Dias e nível do vencimento** (T-11): `contract_notice` da DEV-030A rev. 1.3, como na DEV-028A.

**Atalhos.** Contrato único da DEV-030A rev. 1.3 §4.5: menu e toque na aba chamam só `open_tab`; o atalho chama sempre `open_item`.

| `open_item` | Em Pessoas / Pilotos | Em Mercado / Contratações |
| --- | --- | --- |
| `""` | Elenco, na lista | Funcionários, como na DEV-028A |
| `drivers` | — | Pilotos, na lista, com o filtro em Todas |
| `staff`, `offers` | — | Como na DEV-028A |
| `personId` de piloto | Detalhe no elenco | **Passa o seletor para Pilotos** e abre o detalhe do livre |
| `personId` de funcionário | `false` | Passa o seletor para Funcionários e abre o detalhe |
| Pessoa que não está ali | `false`: elenco, com o aviso | `false`: lista da opção que estava aberta, com o aviso |

| Atalho | Destino |
| --- | --- |
| Vaga aberta; "Ir ao Mercado" do elenco vazio | Mercado / Contratações, `drivers` |
| Resposta aceita, piloto ainda na equipe | Pessoas / Pilotos, `personId` |
| Resposta recusada, piloto ainda livre | O próprio painel do Mercado, no detalhe dele |
| Contrato vencendo, um piloto / vários | Pessoas / Pilotos, `personId` / `""` |
| Proposta enviada ou resposta recebida | Mercado / Contratações, `offers` |
| "Ver", na comparação | Nenhum: abre no próprio painel (§4.6) |

### 4.3 Detalhe do piloto

O mesmo para contratado, livre e, só leitura, rival:

1. Nome, idade e país.
2. **Contratado:** papel, salário, início e fim. "Para mudar de papel é preciso rescindir e contratar de novo" (K1). Vencendo: "A renovação chega com a virada de temporada, em versão futura", como na DEV-028A. **Livre:** faixa salarial e os dois pedidos, titular e reserva.
3. **Atributos:** os 16, com estimativa e potencial (abaixo).
4. **Comparar** (§4.6).
5. Histórico na equipe, se houver.
6. "Experiência em circuitos, adaptação e fadiga chegam na versão 0.4.0", numa linha só.
7. **Contratado:** Rescindir. **Livre:** a proposta (§4.5).

Em 960 × 540, a primeira dobra mostra identificação, contrato ou pedido e o botão da ação, que leva ao bloco dela mais abaixo.

**`ui_attributes.gd`:** uma linha por atributo: nome, "72" e "potencial 80", números à direita. Na largura de 772, dois blocos de oito com texto normal, lidos de cima para baixo e depois ao lado; um bloco de dezesseis se não couber. Conta do Code 2: a linha sem ganho usa 338 dos cerca de 378 de cada bloco. O componente aceita linha **sem potencial** (§4.7): o espaço fica vazio, sem "—". Barra opcional, sempre com o número. A mesma cor para todos: valor alto não fica verde, nem baixo, vermelho.

**Pontos ganhos** (T-13): "+2 nesta temporada" numa **segunda linha, embaixo** do atributo que ganhou, porque ao lado não cabe (156 de largura); quem não ganhou não mostra nada. Na 0.2.0, piloto contratado não evolui (DEV-023+024 §2). Só aparece em quem ganhou como jovem e assinou no mesmo ano. A tela diz "Pilotos contratados não evoluem nesta versão".

**Rescisão:** o bloco e o diálogo da DEV-028A §4.6, com a mesma cotação, inclusive a multa adiada. Ficar sem titular é permitido, e o diálogo avisa: "A equipe fica com 1 titular".

### 4.4 Mercado / Contratações

O seletor da DEV-028A ganha a opção do meio: **Funcionários, Pilotos, Propostas (n)**. A escolha fica guardada enquanto o painel existir. Equipes da categoria continua no fim da opção Funcionários.

**Pilotos**, nesta ordem:
1. o seletor;
2. vagas numa linha só: "Vagas: 1 de titular, 2 de reserva";
3. filtro por **faixa salarial**: Todas e as cinco faixas;
4. lista dos livres: nome; idade e "pede US$ 25.000 como titular"; estado "Proposta enviada", se houver.

**Altura no pior caso**, 960 × 540 com texto grande, 281 úteis: seletor 50, vagas 34, filtro 108 em duas linhas e três espaços de 8 somam **216**. Sobra 65, a primeira linha da lista. Propostas não ocupa mais uma linha própria (eram 77). Seletor e filtro medidos com o componente da `main`; a linha de vagas é medida do Code 2.

- **Ordem, feita na tela:** faixa, da menor para a maior; dentro dela, código da pessoa. `market:list` vem só em ordem de código: os 30 iniciais parecem agrupados por faixa, mas um piloto rescindido volta no fim, depois dos excepcionais.
- **As cinco faixas e a ordem delas** vêm de `people:driver_bands` (§4.8), inclusive a que está sem ninguém. A tela não monta o filtro pelas linhas da lista nem deduz ordem pelo salário.
- O pedido de reserva fica no detalhe: a linha aceita só dois dados.
- São 30 pilotos no começo, seis por faixa; por isso não se repete o nível de funções da DEV-028A.
- **Elenco cheio** não bloqueia a consulta nem a comparação.
- **Vazio:** "Nenhum piloto livre nesta faixa agora". Num save antigo, sem piloto nenhum: "Os pilotos chegam no próximo avanço".

### 4.5 Proposta a piloto (T-09)

O formulário é o da DEV-028A §4.4. Muda:

| Campo | Comportamento |
| --- | --- |
| **Papel**, primeiro | Titular ou Reserva. Começa em Titular se `freeVacanciesWithPending` dele for maior que zero; senão, em Reserva, se o dela for; com os dois cheios, em Titular, bloqueado com o motivo. Contar as pendentes importa: com duas propostas de titular enviadas, `freeVacancies` ainda diz 2. Cada opção mostra as vagas livres e o pedido |
| Salário | Começa no pedido **do papel**. Trocar de papel volta ao pedido do novo papel, com o aviso "Salário ajustado ao papel" |
| Passo dos botões | US$ 100 com pedido abaixo de US$ 10.000; US$ 1.000 a partir dele. Digitação livre |

- Papel sem vaga continua à vista e bloqueia o envio. Vale a ordem de motivos da DEV-028A §4.4, com "Não há vaga de titular" (ou de reserva) no lugar de falta de vaga na função: a **vaga antes do caixa**, e depois as pendentes.
- Em 31/12, o compromisso leva a temporada em que o contrato começa, como na DEV-028A.
- A reserva pede 40% do titular. O valor vem da consulta; a tela não calcula.
- Aviso junto ao papel: "O papel vale até o fim do contrato".
- **Máximo: 150% do pedido do papel escolhido** (D-03, decisão do criador), a mesma regra da D-01 da DEV-028A. Vem em `topMonthlyCents` (§4.8); trocar de papel troca também o máximo. O limite é da tela: o comando continua aceitando mais.

| Faixa salarial | Titular: pedido → máximo | Reserva: pedido → máximo |
| --- | --- | --- |
| Iniciante | US$ 10.000 → 15.000 | US$ 4.000 → 6.000 |
| Promessa | US$ 25.000 → 37.500 | US$ 10.000 → 15.000 |
| Experiente | US$ 60.000 → 90.000 | US$ 24.000 → 36.000 |
| Elite | US$ 150.000 → 225.000 | US$ 60.000 → 90.000 |
| Excepcional | US$ 350.000 → 525.000 | US$ 140.000 → 210.000 |

- **Efeito no escore, que não muda.** Ele compara toda oferta com o pedido de titular (DEV-021+022, C10). No titular, o máximo é o ponto em que pagar mais deixa de contar. No reserva, o máximo equivale a 60% do pedido de titular: o teto é escolha de projeto, e não o limite do escore. Sem disputa, na 0.2.0, não faz diferença.
- **Respostas:** a lista da DEV-028A deixa de filtrar funcionários e mostra o papel no lugar da função. Aceita leva à aba Pilotos.

### 4.6 Comparação lado a lado (T-12)

**Quem se compara:** dois pilotos do elenco ou livres, em qualquer combinação (D-01). O caso útil é o contratado contra o candidato. Rival e jovem não entram.

**Como se chega:** "Comparar" no detalhe → "Comparar com quem?", com duas listas, No elenco e Livres, sem o próprio piloto → a comparação. Em Pessoas e em Mercado é a mesma tela.

| Parte | Conteúdo |
| --- | --- |
| Topo | Os dois nomes, na ordem em que foram escolhidos, cada um com "Ver" e "Trocar" |
| Situação | Idade; papel ou "Livre"; faixa salarial; fim do contrato |
| Dinheiro | Contratado: salário por mês. Livre: pedido de titular e de reserva. Sem diferença calculada |
| Atributos | 16 linhas: nome à esquerda, e a estimativa e o potencial de cada um |

**Os nomes rolam com o conteúdo.** A região fixa da moldura só tem abas e faixa, e a moldura está fora do escopo. Para nunca haver coluna sem dono, a linha com os dois nomes **se repete** no começo de Situação, Dinheiro e Atributos e no meio dos 16, antes do nono. São no máximo oito linhas entre uma repetição e outra.

**Não há:** vencedor, cor, seta, negrito ou símbolo de "melhor"; coluna de diferença; soma, média ou contagem; ordem por diferença; frase de conclusão ou sugestão. Dois valores iguais ou muito diferentes têm a mesma aparência. O texto fixo diz: "Diferenças de até 10 pontos podem não ser reais", porque cada lado tem erro próprio de até 5. O número é o dobro do erro do catálogo, conferido em teste.

- **`ui_comparison.gd`** recebe os dois títulos e as linhas prontas, em três colunas, com as posições em que repetir os títulos, e não conhece piloto: a DEV-028C o usa para dois jovens. Leitor de tela lê a linha inteira, com os dois nomes.
- **Dados:** as linhas de `people:drivers` e `market:list {kind: "driver"}`. Nenhuma consulta nova; nada fica no save.
- **Voltar:** comparação → escolha → detalhe de onde se partiu, na mesma posição. "Ver" abre o detalhe de qualquer um dos dois **no próprio painel, só para leitura**, mesmo que ele seja da outra área, e voltar leva à comparação, na mesma posição. Rescindir e propor continuam na área de cada um.
- **Depois de avançar ou de um comando,** a tela relê os dois. Se um deles saiu do elenco e dos livres, volta à escolha com "Este item não está mais disponível".
- Com menos de dois pilotos à vista, o botão fica bloqueado com o motivo.

### 4.7 Pilotos das rivais (T-17)

**Só com a DEV-025A no código.**
- Se a DEV-028A já fez o perfil curto, os quatro pilotos passam a abrir o detalhe, só leitura, com idade, papel e a **estimativa** dos atributos, de `rivals:team`. **Sem potencial:** a DEV-025A §4.9 proíbe que ele saia.
- Se a DEV-028A saiu sem ele, a §4.7 dela é feita inteira aqui.
- Sem a DEV-025A também agora, a parte passa à DEV-030B, que a tem como dependência (PEND-028B-03).

Potencial, salário, fim de contrato, faixa salarial e pontos ganhos de piloto rival **não** aparecem: `rivals:team` não os traz. Sem botão de proposta nem de comparar.

### 4.8 Consultas

Só leitura; nenhum comando novo.

**`people:roster`**, sem parâmetros: `[{role, capacity, occupied, free}]`, titulares primeiro, só da equipe do jogador. É o `Roster.summary` que já existe. Hoje as vagas de piloto só saem por `people:hiring`, que é de uso entre módulos, ou pela cotação de uma pessoa. Não entra em `people:capacity`, porque lá cada linha é vaga de instalação, e a DEV-028A as mostra assim.

**`people:driver_bands`**, sem parâmetros: `[{bandId, order}]`, as cinco faixas na ordem do catálogo, já lida em `slice.drivers.bandIds`. Não depende da carreira nem diz quantos livres há. O nome vem da fachada da DEV-027A. Serve ao filtro e à ordem da §4.4.

**Campo `gain`** em cada atributo de `people:drivers` e de `market:list {kind: "driver"}`: pontos que a **estimativa** subiu na temporada:

```
gain = estimativa(valor) − estimativa(valor − ganho da temporada)
```

- **Divergência entre fontes.** A T-13, decisão do criador, manda mostrar os pontos ganhos. O `modules/README.md`, escrito com a DEV-023+024, diz que `gainsThisSeason` nunca sai em consulta. A fórmula atende às duas intenções: sai a variação do número que o jogador já vê, e não o campo interno (D-02).
- **Por que não vaza:** o desvio é fixo, então a variação é a mesma que o jogador anotaria comparando duas datas. No limite 0 ou 100, o ganho bruto revelaria parte do desvio; o da estimativa, não.
- Fica em função própria de `driver_estimate.gd`, o único caminho permitido do valor interno. `DriverEstimate.of` não muda, e por isso `rivals:team` e a academia também não. A DEV-028C liga a mesma função aos jovens.
- O `modules/README.md` recebe a exceção por escrito.

**`topMonthlyCents`,** em `market:quote`: o menor salário que chega a 150% do **pedido do papel cotado**. A DEV-028A §4.8 o define pelo limite do escore, que dá esse mesmo valor para funcionário e titular, mas 150% do pedido de titular para o reserva. Aqui muda só o caso do reserva. O 150% continua lido do catálogo (`offerRatioLimitBp`), sem número novo; escore, resposta e comando não mudam.

**Usadas como estão:** `people:drivers`, `people:payroll`, `people:terminate_quote`, `market:list`, `market:offers`; e, da DEV-028A, `people:history` e, fora o campo acima, `market:quote` ampliada, que já aceitam papel e piloto.

## 5. Aceite

| ID | Critério |
| --- | --- |
| A01 | Aba Pilotos e opção Pilotos do seletor de Contratações abertas; Academia continua bloqueada com motivo e versão |
| A02 | Ciclo completo pela tela: comparar, propor titular e reserva, avançar, ver as respostas, achar os dois no elenco, rescindir um e achá-lo livre |
| A03 | Elenco, vagas e folha iguais às consultas; terceiro titular e terceiro reserva bloqueados com o motivo certo, por contrato ou por proposta pendente |
| A04 | Os 16 atributos na ordem do catálogo, sempre como estimativa; nenhum valor interno, desvio, progresso ou ganho bruto em consulta ou tela |
| A05 | Papel muda pedido, limites e cotação; máximo de 150% do pedido do papel, nos dois papéis; nenhum percentual calculado na tela |
| A06 | Comparação com as quatro combinações de elenco e livre; nenhum dos itens proibidos da §4.6 |
| A07 | A comparação dos mesmos dois pilotos, em ordem trocada, mostra os mesmos dados, só com as colunas invertidas |
| A08 | `gain` igual à variação da estimativa em toda a temporada, inclusive encostada em 0 e em 100 |
| A09 | Rescisão de piloto com multa e vencimento iguais à cotação; telas de funcionário iguais às de antes da extração do bloco |
| A10 | Atalho de contrato vencendo abre a aba certa, na pessoa; posição e filtro mantidos ao voltar |
| A11 | Rivais: só os dados de `rivals:team`; ou a §4.7 ausente, sem linha vazia |
| A12 | Vazio, erro, bloqueado, encerrado e 31/12 nos dois idiomas e nos tamanhos da VISUAL-020 §8, sem corte nem rolagem horizontal; nenhum código interno |
| A13 | Telas não importam `core/domain`, `modules/` nem `persistence/`; arquivos proibidos sem diferença; save igual ao dos mesmos comandos sem a tela |
| A14 | Suíte completa local registrada (OPS-CI-02) |

## 6. Testes

| ID | Tipo | Conteúdo |
| --- | --- | --- |
| T01 | Integração | `people:roster`: vazio, 1 + 0, 2 + 2, depois de rescindir, parâmetro errado; funcionários não contam; **com equipes rivais e os pilotos delas**, só os do jogador (se a DEV-025A estiver no código). `people:driver_bands`: as cinco em ordem, também com uma faixa sem livres |
| T02 | Unidade e integração | `gain`: zero, ganho comum, valor mais desvio abaixo de 0 e acima de 100, jovem que assina no mesmo ano; soma das variações vistas mês a mês igual ao campo |
| T03 | Integração | Varredura das consultas e dos textos de tela atrás de `values`, `potentials`, desvios, `progress` e `gainsThisSeason`; `rivals:team` e academia sem campo novo |
| T04 | Integração | Ciclo do A02, por toque e por teclado, com save no meio. O piloto rescindido volta à faixa dele na lista, e não ao fim; filtro com faixa vazia |
| T05 | Integração | Formulário: troca de papel, limites iguais à tabela da §4.5, nas cinco faixas e nos dois papéis; trocar de Titular no máximo para Reserva volta ao pedido, com o novo máximo; `topMonthlyCents` com pedido que não divide exato; funcionário e titular com o mesmo valor de antes; passo, com o último toque parando no máximo; digitação; papel inicial sem vaga por contrato, por pendente e nos dois papéis; falta de vaga e de caixa juntas mostra a vaga; toque duplo; 31/12 com a temporada do compromisso |
| T06 | Componente | `ui_attributes` e `ui_comparison` na vitrine: nomes longos, 0 e 100, iguais e opostos; mesma cor, peso e símbolo em toda célula, conferidos por propriedade e não só por imagem; descrição de acessibilidade |
| T07 | Integração | Comparação: as quatro combinações, ordem trocada, "Ver" da própria área e da outra, com volta à comparação, "Trocar", voltar passo a passo, um dos dois contratado ou rescindido enquanto a tela está aberta, menos de dois pilotos |
| T08 | Integração | Rescisão de titular e de reserva: à vista, sem caixa, adiada, na temporada seguinte; telas de funcionário iguais antes e depois da extração |
| T09 | Integração | Elenco: vazio, parcial, cheio; 31, 30, 91 e 90 dias; cada linha das tabelas de atalho da §4.2, com o seletor do Mercado antes em outra opção; histórico de quem saiu; respostas com papel |
| T10 | Integração | Rivais: perfil com os quatro pilotos, sem proposta nem comparação; sem a DEV-025A, nada aparece |
| T11 | Integração | Falha injetada em cada consulta e comando: sem dado antigo como atual; na comparação, falha de uma das duas consultas não mostra metade; carreira encerrada; save sem pilotos |
| T12 | Layout | Tamanhos, idiomas, margens e nomes longos da VISUAL-020 §8; na comparação, uma linha com os dois nomes sempre à vista ou a no máximo oito linhas acima; em 960 × 540 com texto grande, a primeira linha de livres dentro da tela; `ui_attributes` com e sem ganho e sem potencial; alvos de 48 e 64; `missing()` vazio |
| T13 | Desempenho | Abrir elenco, lista de 30, detalhe e comparação até 100 ms cada, no contêiner, menor de até 5. Referência atual, sem rivais: `people:drivers` com quatro pilotos 0,3 ms; `market:list` de pilotos 2,4 ms |

**Adaptações previstas:** os testes da DEV-028A que esperam Pilotos bloqueado e o seletor oculto; a lista de consultas conhecidas de `test_dev007_t09_architecture.gd` recebe `people:roster` e `people:driver_bands`; os testes que comparam a linha inteira do atributo recebem `gain`. Nenhuma trava é removida: a T02 da DEV-022 continua provando que valor e potencial não saem.

**Mutações,** todas devem ser detectadas: M1 valor interno na linha do atributo; M2 `gain` bruto no lugar do estimado; M3 `gain` incluído em `DriverEstimate.of`; M4 atributos em ordem de valor; M5 média ou soma na comparação; M6 valor maior com cor ou peso diferente; M7 colunas trocadas de dono; M8 potencial de um com o valor do outro; M9 piloto comparado consigo mesmo; M10 rival na lista de comparação; M11 papel trocado sem refazer a cotação; M12 reserva com o pedido de titular; M13 máximo da reserva em 150% do pedido de titular; M14 vaga de reserva conferida no lugar da de titular; M15 margem do teto mostrada para piloto; M16 folha dos funcionários somada à dos pilotos; M17 faixa sem a palavra "salarial"; M18 rescisão sem confirmar; M19 comparação com dado antigo depois de avançar; M20 atalho abre a aba Funcionários; M21 filtro perdido ao voltar; M22 lista na ordem de `market:list`; M23 faixa vazia some do filtro; M24 papel inicial pelas vagas sem as pendentes; M25 `personId` de piloto abre a opção Funcionários; M26 potencial mostrado no piloto rival; M27 nomes da comparação só no topo; M28 "Ver" sai do painel.

**Capturas** em `docs/entregas/evidencias/DEV-028B/`: elenco vazio e cheio, detalhe de contratado e de livre, livres com filtro, proposta de titular e de reserva, vaga cheia, escolha e comparação, rescisão, perfil de rival, erro e encerrada, em 960 × 540 com texto normal e grande, nos dois idiomas.

## 7. Riscos

| Risco | Tratamento |
| --- | --- |
| Comparação virar ranking aos poucos | Lista fechada do que não pode aparecer; T06 confere cor, peso e símbolo |
| Jogador ler diferença pequena como certa | Aviso fixo do erro de até 5 pontos |
| Faixa "Elite" lida como nota | Sempre "Faixa salarial" (M17) |
| Vazamento do valor real por um campo novo | Uma função só, T02 nos limites e T03 por varredura |
| 16 linhas em dois lados não cabem na altura | Rola, com os nomes repetidos a cada oito linhas (§4.6); T12 confere |
| Reserva muito mais cara que o pedido, por engano | O valor começa no pedido, o máximo é 150% dele (D-03) e o aviso da DEV-028A diz que pagar mais não traz vantagem sem disputa |
| DEV-028A mudar na auditoria | Revisão desta especificação |

## 8. Pendências

- **PEND-028B-01:** DEV-028A integrada e no código. Bloqueia a implementação.
- **PEND-028B-02:** contratar piloto ou funcionário de rival, com a multa na cotação, e o aviso de quem foi perdido. A DEV-025B (PR nº 196) cria as consultas e registra na PEND-025B-03 que a tela não tem lugar escrito. **Não entra aqui,** porque a DEV-025B vem depois; precisa de entrega própria ou da DEV-030B. Decisão do criador quando a DEV-025B for aprovada.
- **PEND-028B-03:** se a DEV-025A não estiver no código, a §4.7 passa à DEV-030B.
- **PEND-028B-04:** início da temporada, atual e variação por atributo (GDD §13D.4), para pilotos que evoluem: 0.4.0. O `gain` já dá a base.
- **PEND-028B-05:** ordenar ou filtrar livres por atributo. A T-12 não pede e esbarra em "sem sugestão"; só com decisão do criador.
- **PEND-021C-01:** resolvida por completo com esta entrega.

## 9. Decisões do criador e pontos resolvidos

**Decisões do criador,** 26/12/2026 22:03

| ID | Pergunta | Decisão |
| --- | --- | --- |
| **D-01** | Comparar um piloto do elenco com um livre, e não só dois da mesma lista? | **Sim.** É a comparação que ajuda a decidir. Rivais ficam fora, porque ainda não se pode contratá-los |
| **D-02** | Mostrar os pontos ganhos, apesar da regra técnica que os escondia? | **Sim, pela variação da estimativa.** Cumpre a T-13 sem revelar o valor real. A exceção escrita em `modules/README.md` dirá que sai a variação da estimativa e que `gainsThisSeason` continua sem sair |
| **D-03** | Até quanto oferecer a um reserva? | **Até 150% do próprio pedido de reserva,** a mesma regra da D-01 da DEV-028A. Substitui a recomendação das revisões anteriores, de 150% do pedido de titular |

**Pontos técnicos**, resolvidos com o Code 2

| ID | Pergunta | Resultado |
| --- | --- | --- |
| **O-01** | Como o código da pessoa chega ao painel? | **`open_item(item_id)`,** contrato único da DEV-030A rev. 1.3 §4.5. A minha proposta da rev. 1.0, `open_tab(id, item_id)`, foi recusada: não distinguia o atalho sem item da entrada pelo menu |
| **O-02** | `people:roster` ou mais linhas em `people:capacity`? | **Consulta própria** (§4.8). Aceita |

## 10. Revisão

- **Revisão documental** por FEM-CCD. `code-review` não aplicado, por não haver alteração de código. Suíte não executada, pelo mesmo motivo; CI não disparado (OPS-CI-02).
- **CCGS 1.3.0:** nenhum arquivo do pacote lido, porque o zip está indisponível nesta sessão (limitação registrada).
- **Ensaio:** um script em cópia descartável da `main` `c296537`, Godot 4.7.2-stable, em contêiner, sem rivais. Conferiu os 30 livres e a ordem deles, os pedidos por papel, a cotação com e sem papel, três titulares e três reservas propostos no mesmo dia (dois de cada aceitos, o resto `roster_full`), a rescisão e os tempos do T13. A cópia foi removida.
- **Medidas da rev. 1.1:** larguras do seletor e do filtro com o componente da `main` `425d496`, em cópia descartável. As demais alturas e larguras citadas são do parecer do Code 2.
- **Não ensaiados:** a fórmula do `gain` e as telas. A primeira é conta sobre a regra lida; larguras e primeira dobra são metas, não medidas.
