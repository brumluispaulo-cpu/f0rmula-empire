# DEV-026B — Persistência, parte B: saves antigos com rivais, Rodada 22 e medição final

**Revisão 1.0 · 27/12/2026 · FEM-CCD · Motorsport Empire · Fórmula Empire (en: Formula Empire)**

**Especificado, não implementado.** Fecha a persistência da 0.2.0 e a **PEND-026B-01**. Ordem aprovada: CONT-003 → DEV-026A → DEV-025A → DEV-025B → **DEV-026B**.

**Em uma frase:** provar com arquivos reais que toda carreira antiga entra no mundo das 41 rivais, deixar pronta a regra de salvar antes e depois da corrida e medir o jogo completo, no contêiner e no aparelho.

| Condição para virar código | Situação em 27/12/2026 |
| --- | --- |
| Auditoria desta especificação | Pendente |
| DEV-026A na `main` | **Atendida** (PR nº 193, `762e878`) |
| DEV-025A na `main` | Pendente: PR nº 202 aberto, `ef562b2` |
| DEV-025B na `main` | Pendente: especificação no PR nº 196, `380723a`; código não iniciado |
| DEV-030A na `main`, para medir "carregar até a tela" (PEND-026A-04) | Pendente. Não bloqueia o resto (§4.6) |
| Decisões S-01 a S-04 (§9) | Pendentes, com recomendação |
| Autorização do criador para implementar | Pendente. O build para o aparelho exige **outra**, no momento |

## 0. Fontes

| Fonte | Uso |
| --- | --- |
| [`LEV-026.md`](../analises/LEV-026.md) §§5, 6 e 8 | D-06, D-07 e D-09, aprovadas em 25/12/2026 21:19 como recomendadas |
| [`DEV-026A.md`](DEV-026A.md) rev. 1.3 e [relatório](DEV-026A-RELATORIO.md) | Formato 2, índice, outro slot, amostras, medidor, PEND-026A-01 a 07 |
| [`DEV-025A.md`](DEV-025A.md) rev. 1.1 (§§4.5, 4.8, 4.10, E-03 a E-05); código e relatório no PR nº 202 | Nascimento nas carreiras antigas, tetos e medições |
| DEV-025B rev. 1.1 (PR nº 196, §§4.13 e 4.14) | Migração, conferências e metas com as decisões das rivais |
| GDD-CONSOLIDADO §13A.7; REGISTRO, linha "Saves" | Rodada 22, que substitui 028.05 e 031A.29 |
| GDD-MESTRE 028.07, 028.09, 028.15, 028.16, 029F.01 a 029F.09, 029F.20 | Sem salvar durante a corrida, sem reinício, sorteio preservado, metas e aparelhos |
| [`SALVAMENTOS.md`](../SALVAMENTOS.md) §§2, 4 e 5 | Contrato a atualizar |
| Código da `main` `762e878` e da branch `dev/025a-rivais` `ef562b2` | Lido e, nos ensaios da §4.7, executado em cópia descartável |

## 1. Objetivo

1. Carreira de qualquer versão anterior abre, recebe as rivais e chega a 31/12 salvando e reabrindo.
2. A regra da Rodada 22 fica pronta e testada com eventos simulados. As corridas chegam na 0.4.0.
3. As metas de tempo e memória da 029F têm resposta medida, com o jogo completo da 0.2.0.

## 2. Escopo

**Inclui**
- amostras reais novas e a matriz de carreiras antigas (§§4.1 e 4.2; D-09);
- política de salvamento automático antes e depois da corrida (§§4.3 e 4.4; D-06, D-07; TD-19);
- medição final no contêiner e preparo da medição no aparelho (§§4.5 e 4.6; D-04, PEND-026A-01);
- cartão do slot no índice, **só se a S-02 for aprovada** (§4.8).

**Exclui**
- o nascimento das rivais (DEV-025A) e as decisões delas (DEV-025B). Defeito achado aqui vira pendência ou volta à entrega de origem;
- ligar a política à largada, tela, diálogo e textos da corrida (0.4.0);
- gravação em segundo plano (PEND-026A-02) e PEND-026A-05, cada uma com entrega própria;
- virada de temporada (Q02), chave de assinatura (PROC-APK-01) e o APK da 0.2.0;
- qualquer regra de jogo, catálogo, versão de seção ou snapshot. **O v6 não muda.**

## 3. Arquivos

| Pode alterar ou criar | Motivo |
| --- | --- |
| `core/application/career/save_policy.gd` | Política da §4.3 |
| `ui/composition/save_coordinator.gd` | Salvamento automático pelo mesmo caminho do manual (§4.4) |
| `tests/fixtures/saves/*.f1s` (novos), `pers_lab.gd` | Amostras e SHA-256 |
| `tests/…/test_dev026b_*`; `test_dev008_t05_t07_policy_determinism.gd`, `test_dev026a_t04_real_files.gd` | Testes e adaptações da §6 |
| `tools/diagnostics/*` | Mundos reais na medição e na tela da D-04 (§4.5) |
| `docs/SALVAMENTOS.md` §§2, 4.1 e 5, `docs/CONTRATOS-TECNICOS.md`, `docs/REFERENCIAS-EXTERNAS.md`; relatório | Contrato e registro |
| **Só com a S-02:** `persistence/saves/save_file_format.gd`, `local_slot_store.gd`; `core/domain/career/career_snapshot.gd` | Cartão no índice |

**Proibido:** `simulation/`, `modules/`, `data/`, o resto de `core/` e de `persistence/`, telas, `project.godot`, `export_presets.cfg` e **regravar amostra existente**. `app_root.gd` e os `*_flow.gd` não passam a salvar sozinhos.

## 4. Projeto

### 4.1 Amostras reais

**Regra:** cada arquivo é gravado pelo **código da versão que representa**, numa cópia no commit indicado, e nunca editado à mão. O teste guarda o SHA-256; o relatório, o commit e os passos para refazer.

**O que falta.** São 21 arquivos guardados, da 0.1.x à DEV-026A. **Nenhum passa de 1/6**, está em 31/12, tem carreira encerrada ou tem rivais.

| Amostra | Gravada por | Conteúdo | Para provar |
| --- | --- | --- | --- |
| `d26a_late` | `main` antes da DEV-025A (`762e878`) | Segundo semestre: piloto, funcionário, obra, empréstimo e jovem financiado | Nascimento tarde no ano |
| `d26a_season_end` | A mesma | 31/12 às 23h | Rivais **não** nascem |
| `d26a_ended` | A mesma | Carreira encerrada por insolvência | Rivais não nascem; o save abre |
| `d25a_new` | Commit de integração da DEV-025A | Carreira nova, em março | `rivals` v1 → v2 |
| `d25a_converted` | O mesmo | `V2_TEAM`, da 0.1.x, aberta e jogada até o segundo semestre | Conversão em cima de conversão |
| `d25b_first` | Só se a DEV-025B sair em dois PRs (R-17): commit do primeiro | Campos do segundo PR ainda vazios | O segundo PR abre o que o primeiro gravou |
| `d25b_year` | DEV-025B completa | Dezembro, com proposta pendente, pessoa transferida, obra de rival e jovem disputado | Referência da 0.2.0 e da medição (§4.5) |

- As três `d26a_*` podem ser geradas já. As outras, quando cada entrega integrar.
- Cada arquivo com rivais tem de 0,17 a 0,27 MB; o conjunto fica perto de 1 MB.
- Se um caso de `d25b_year` não ocorrer com a semente escolhida, troca-se a semente ou se usa mais um arquivo. Não se fabrica o conteúdo.

### 4.2 Matriz de carreiras antigas (D-09, V2-B14)

A D-09 pede um mundo **equivalente, não idêntico**, começando no dia seguinte. O nascimento está na DEV-025A §4.5; aqui se prova o conjunto, com a DEV-025B ligada.

**Cada arquivo real, no jogo completo:**
1. abre, com o aviso de conversão, sem gravar nada;
2. mostra o mesmo caixa, pessoas, contratos, obras e razão do jogador de antes de abrir. Só números de versão e campos novos mudam;
3. avança um turno: se há nascimento marcado, 41 rivais, com capital e transmissão inteiros (E-04);
4. salva no formato 2 e reabre igual;
5. segue até 31/12, salvando e **reabrindo** a cada mês, sem recusa.

| Caso | Esperado |
| --- | --- |
| Rascunho sem equipe | Rivais nascem ao criar a equipe |
| Nascimento no dia 1 | Manutenção daquele dia registrada; primeira revisão mensal conforme a DEV-025B §4.13 |
| Nascimento em dezembro | Rivais nascem; próxima revisão nula depois de 1/12 |
| 31/12 e carreira encerrada | Sem rivais, sem nascimento marcado; abre e salva |
| Equipe com nome igual ao de uma rival (E-05) | Abre e joga, sem recusa |
| Conta vencida ou multa adiada (DEV-021C) no save antigo | Segue o próprio curso; o nascimento não a altera |
| Pessoa que respondeu ao jogador e depois assinou com rival (PEND-025A-09) | Salva e reabre |
| Slot com cópias de três versões | Rotação sem perder nenhuma antes da terceira gravação |

**Equivalente** se confere por contas, e não por igualdade: mesmo número de equipes por categoria, mesmo quadro por perfil e mesmo capital que uma carreira nova; parcelas só dos meses que faltam.

**Mesmo arquivo, mesmos comandos, mesmo resultado:** duas aberturas do mesmo save geram o mesmo mundo e chegam a 31/12 iguais, com ou sem salvar no caminho (028.16).

### 4.3 Política: antes e depois da corrida

`SavePolicy` continua pura: recebe o evento e o contexto e responde. Dois momentos, por corrida:

| Momento | `kind` | Condição do evento | Condição da sessão |
| --- | --- | --- | --- |
| **Antes:** estratégia e configurações confirmadas, antes do primeiro sorteio da corrida | `race_start_confirmed` | `planConfirmed` verdadeiro | Não bloqueada, nenhuma sessão esportiva ativa |
| **Depois:** resultado confirmado | `race_result_confirmed` | `consequencesApplied` verdadeiro, como hoje | A mesma |

**Uma vez por momento.** Hoje `autosave_due` compara só o `eventId`. Se a largada e o resultado trouxerem o mesmo código da corrida, o salvamento de **depois seria recusado como repetido**, e o jogador perderia a corrida. A comparação passa a ser pelo par:

`autosave_due(event, last) -> bool`, com `last` = `null` ou `{kind, eventId}`

| Último salvamento | Evento | Salva? |
| --- | --- | --- |
| Nenhum | Largada da corrida 1 | Sim |
| Largada 1 | Largada 1, de novo (reaberta) | Não: o arquivo já é esse estado |
| Largada 1 | Resultado 1 | **Sim** |
| Resultado 1 | Resultado 1 | Não |
| Resultado 1 | Largada 1 | Não: fora de ordem |
| Resultado 1 | Largada 2 | Sim |
| Resultado 1 | Resultado 2, porque a largada 2 foi "sem salvar" | Sim |

- `last` só muda com gravação **confirmada**. Falhou, o evento continua devido.
- Qualquer outro `kind`, `eventId` vazio ou campo ausente: não salva.
- O **manual** não muda: gerenciamento e entre sessões, nunca em sessão ativa ou pausada.
- Continua sem salvar ao abrir, criar, navegar, ir para segundo plano ou fechar.

### 4.4 Reabrir na largada e falha ao salvar

**Largada travada (D-06).** Reabrir o save de antes da corrida leva direto à largada, com estratégia e configurações travadas. `SavePolicy.start_lock(marker)` recebe a marca `{eventId}` ou `null` e responde:

| Marca | Tela | Estratégia e configurações | Ordens durante a corrida | Avançar o tempo, contratar, salvar manual |
| --- | --- | --- | --- | --- |
| `null` | Gerenciamento | Livres | — | Pelas regras de cada um |
| Presente | Largada | **Travadas** | Livres, inclusive mudar paradas (024.04) | Bloqueados até a corrida acabar |

**Onde a marca fica no save.** Não neste snapshot. A seção do módulo de corridas (0.4.0) a guarda, junto do plano confirmado, e a apaga ao aplicar o resultado. Gravar agora um campo sempre nulo custaria uma versão e uma migração sem uso. **Contrato que a 0.4.0 recebe:**

1. O comando que confirma a largada grava plano e marca, **sem** consumir sorteio.
2. Captura e salva. Só então a corrida começa e sorteia.
3. O resultado aplica as consequências e apaga a marca no mesmo comando. Depois, salva.
4. Ao abrir, `last` sai do próprio save: com marca, é a largada dela; sem marca, o último resultado aplicado.

**Limite declarado:** correr de novo depois de fechar o jogo no meio continua possível (028.09). O sorteio é o mesmo; ordens diferentes levam a resultado diferente. Não há botão de reinício (028.15).

**Falha antes da largada (D-07).** A corrida **não começa em silêncio**. `SavePolicy.start_failure_options(context)` devolve as opções, nesta ordem:

| Situação | Opções |
| --- | --- |
| Sem espaço, erro de disco, gravação não confirmada | Tentar de novo; largar sem salvar |
| Slot travado por cópia de outra versão, com slot vazio (DEV-026A §4.8) | Salvar no outro slot; largar sem salvar |
| Slot travado, sem slot vazio | Largar sem salvar |
| Sem armazenamento no aparelho | Largar sem salvar |

- "Tentar de novo" resolve antes a gravação incerta, como o salvamento manual já faz.
- Voltar do Android mantém o aviso aberto: a escolha é obrigatória.
- Largar sem salvar deixa valendo o último save íntegro. O texto da 0.4.0 terá de dizer que fechar o jogo no meio perde o que veio depois dele.
- Carreira nunca salva não é caso especial: ela já tem slot reservado desde a criação, e a primeira largada grava nele.

**Falha depois da corrida.** O resultado vale e o jogo segue. O estado mostra a falha, como hoje, e o jogador salva à mão. Nada é desfeito.

**No coordenador:** `autosave(session, event, last) -> Result` consulta a política e usa **o mesmo caminho** de `save()`: captura única, gravação transacional, reentrância recusada, reconciliação. Resposta: `{saved: bool, last}`. **Nenhum código do aplicativo a chama nesta entrega.**

**Rotação:** a mesma, com três cópias. Depois de uma corrida ficam o resultado, a largada e mais uma. A cópia da largada só abre se a mais recente estiver danificada, porque o jogo sempre oferece a mais nova.

**Para a 0.4.0:** corrida delegada tem meta de 5 s (029F.08). Com dois salvamentos de até 2 s, o jogador pode esperar 9 s. A meta de cada parte se mede separada, e a tela precisa dizer "Salvando…".

### 4.5 Medição final no contêiner

**Mundos.** Os sintéticos da DEV-026A foram feitos quando as rivais não existiam. Agora o que vale é o mundo real:

| Mundo | O que é | Meta vale? |
| --- | --- | --- |
| **R1** Carreira nova | 1/1, com as 41 | Sim |
| **R2** Fim de ano | `d25b_year` | Sim. É o pior caso normal da 0.2.0 |
| **R3** Convertida | `V2_TEAM` levada a dezembro | Sim |
| **R4** Máximo da política | Todas as rivais no mínimo + 2 níveis, com quatro centros (DEV-025A §4.8: 5.122 funcionários, 239 mil valores) | Sim |
| **S1** Leve e pesado sintéticos | Os da DEV-026A, sem as rivais reais | Só comparação com as medidas antigas |
| **S2** Pesado mais as rivais reais | O caso de 2,24 s do PR nº 202 | **Sem meta** (S-03) |

**Por que o S2 fica sem meta:** ele tem 13.000 lançamentos do jogador. Um ano da 0.2.0 dá 355 (DEV-030A, T12), ou seja, são mais de 30 temporadas, e a 0.2.0 termina na primeira. Fica como projeção para a 0.4.0, com o número publicado.

| Operação | Meta | Origem |
| --- | ---: | --- |
| Salvar; primeiro salvamento depois de carregar | 2 s | 029F.06 |
| Carregar, dados prontos; até a tela pronta | 3 s | 029F.06 |
| **Abrir o jogo até o menu, com cinco slots cheios** | **5 s** | 029F.06; nunca medido com rivais (§4.7) |
| Abrir a lista de slots | Sem meta própria; registrar | — |
| Criar a equipe | 3 s | DEV-025A §4.10 |
| Avançar três dias, o pior turno do ano | 3 s | 029F.07 |
| Virar o dia 1 com as decisões; dia 2 com as respostas | 1,5 s; 1 s | DEV-025B §4.14 |
| Memória do processo, no pico | 600 MB | 029F.04 |
| Tamanho das três cópias | Registrar | 029F.09 |
| Primeiro salvamento depois de atualizar o jogo, com três cópias antigas | Sem meta | DEV-026A §4.10 |

- Mediana de 5, em série, com a pior medida ao lado. Meta cumprida pela mediana; pior caso acima dela vai ao relatório como ressalva.
- Contêiner sem outra carga. Os testes automáticos usam a menor de até 5 medições e um mundo por arquivo, para não alongar a suíte.
- **029F.09** (50 MB em 30 temporadas) **não pode ser provada** sem virada de temporada. O relatório publica o crescimento em um ano, sem afirmar a meta.

### 4.6 Medição no aparelho (D-04, PEND-026A-01)

**Preparar aqui; compilar e instalar só com autorização específica do criador.**

- A tela de diagnóstico ganha R1, R2 e R4. O R2 vai no pacote como arquivo pronto: o aparelho não precisa jogar o ano para medir.
- Mede as mesmas operações da §4.5, inclusive cinco slots cheios, cada um com uma carreira diferente.
- Continua sendo outro aplicativo, com pacote próprio e pasta própria, sem alcançar `user://careers`.
- **Memória:** pico por `adb shell dumpsys meminfo`, com o passo escrito para o criador. Sem cabo, vale o número da tela, declarado como parcial.
- **Roteiro:** aparelho em repouso, bateria acima de 50%, cinco repetições, modelo, versão do Android e memória anotados. Depois, uma rodada com o aparelho quente, só para registro.
- **Aparelhos:** a 029F.20 pede três faixas. Basta o do criador para fechar a D-04; as outras duas ficam em pendência (PEND-026B-02).

| Resultado no aparelho | Consequência |
| --- | --- |
| Tudo dentro da meta | Fecha a PEND-026A-01 e dispensa a PEND-026A-02 |
| Salvar acima de 2 s | Gravação em segundo plano, com aviso, em entrega própria, já decidida na D-04 |
| Carregar, abrir ou memória fora da meta | Pendência com o número e proposta. O criador decide se segura o APK |

**Ordem:** se a DEV-030A ainda não estiver na `main`, "carregar até a tela" é medido com a tela atual, sai como provisório e se refaz na DEV-030B. O resto não espera.

### 4.7 Ensaios desta especificação

Cópias descartáveis de `ef562b2` (DEV-025A, sem as decisões da 025B), Godot 4.7.2-stable, em contêiner, sem tela.

**Carreiras antigas.** Três arquivos reais jogados até 31/12, salvando e reabrindo a cada mês:

| Arquivo | Data do save | Rivais nascem em | Até 31/12 |
| --- | --- | --- | --- |
| `V2_TEAM` (0.1.x) | 1/1 | 2/1 | Sem recusa, 41 rivais em dia; três cópias somam 508 KB |
| `d22_team` (formato 1) | 3/3 | 4/3 | Sem recusa, idem; 511 KB |
| `d26a_team` (formato 2) | 3/3 | 4/3 | Sem recusa, idem; 511 KB |

**Achado: abrir o jogo com cinco carreiras passa da meta.** Três rodadas:

| Operação | Meta | Medido |
| --- | ---: | ---: |
| Listar cinco slots, com o jogo recém-aberto | 5 s, com todo o resto da abertura | **6,1 a 8,9 s** |
| Listar de novo, na mesma execução | — | 0,11 a 0,14 s |
| Carregar uma carreira, com o jogo recém-aberto | 3 s | 1,5 a 2,4 s |
| Primeiro salvamento | 2 s | 1,3 a 1,8 s |

O menu precisa da lista para saber o alvo de "Continuar". A lista decodifica e valida a cópia mais recente de cada slot (DEV-026A §4.7), só porque o cartão mostra nome, categoria e data, que não estão no índice. Com o mundo das rivais isso custa mais de 1 s por slot, e **num aparelho será pior**. Ler só cabeçalho e índice de uma cópia levou 6 a 7 ms.

### 4.8 Cartão do slot no índice (S-02)

**Só com a S-02 aprovada.** Sem ela, o achado fica na PEND-026B-03 e esta seção não vira código.

- O índice do formato 2 ganha `card: {phase, season, month, day, name, categoryId}`, tirado do próprio estado. `name` pode ser nulo no rascunho. O nome da categoria sai do catálogo ao mostrar.
- **Listar** usa o índice quando ele é igual ao do jogo em uso; aí nada é decodificado. Índice diferente ou formato 1: validação completa, como hoje.
- **Coerência:** na leitura completa, `card` tem de bater com o estado, como os demais campos; senão, `index_mismatch`. `card` não entra na comparação "índice igual ao do jogo".
- **Arquivo do formato 2 sem `card`** (as amostras da DEV-026A à DEV-025B): aceito, e listado pela validação completa. Só `card` pode faltar.
- A cópia listada pelo índice **não** conta como validada. **Carregar valida sempre.** Se a validação recusar, o slot é reclassificado na hora, com a oferta da cópia anterior, como numa corrompida.
- **Perda:** uma cópia íntegra nos bytes e inválida no conteúdo aparece como boa até ser aberta. A D-03 aceitou essa perda só para as cópias antigas; a S-02 a estende à mais recente. Arquivo danificado por acidente continua aparecendo na lista, porque o SHA-256 é conferido.
- **Por que agora:** jogos da DEV-026A classificam campo a mais no índice como versão desconhecida. Hoje nenhum APK grava o formato 2; depois da 0.2.0, a mudança exigiria um `codec` novo.
- **Ganho esperado:** 15 cópias a 7 ms, cerca de 0,1 s no lugar de 6 a 9 s. É conta, não medida.

## 5. Aceite

| ID | Critério |
| --- | --- |
| A01 | Amostras da §4.1 gravadas pelo código de cada versão, com commit e SHA-256; as antigas intactas |
| A02 | Todo arquivo real passa pelos cinco passos da §4.2, menos a `V4_OVERDUE`, gravada com cliente fictício |
| A03 | Os casos da tabela da §4.2, um a um |
| A04 | Mundo da carreira antiga equivalente ao da nova pelas contas da §4.2; mesmo arquivo, mesmo resultado |
| A05 | Abrir e listar não gravam; nada do jogador muda na conversão |
| A06 | Tabela da §4.3 inteira; o resultado salva mesmo com o `eventId` da largada |
| A07 | Largada travada e opções de falha conforme a §4.4 |
| A08 | `autosave` usa o caminho de `save`: uma validação, reentrância recusada, falha mantém o último íntegro e não avança `last` |
| A09 | Nenhum código do aplicativo chama `autosave`; snapshot v6, seções e catálogos sem mudança |
| A10 | Metas da §4.5 medidas em R1 a R4, com mediana e pior; o que não cumprir vira pendência com número |
| A11 | Projeto do aparelho preparado e conferido sem APK. Medição no aparelho, ou a falta dela, registrada |
| A12 | Com a S-02: cinco slots listados sem decodificar nenhum; arquivo sem `card` aceito; carregar valida |
| A13 | Suíte completa local registrada (OPS-CI-02), com o tempo antes e depois |

## 6. Testes

| ID | Tipo | Conteúdo |
| --- | --- | --- |
| T01 | Integração | Amostras: hash, versão de cada seção e do catálogo, e o conteúdo que a tabela da §4.1 promete |
| T02 | Integração | Matriz: cada arquivo real até 31/12, com save e reabertura por mês. Dividida em arquivos de teste independentes, para rodar em paralelo |
| T03 | Integração | Os oito casos da §4.2 |
| T04 | Integração | Equivalência com a carreira nova; duas aberturas iguais; com e sem salvar no caminho |
| T05 | Unidade | `autosave_due`: a tabela da §4.3, mais `kind` desconhecido, `eventId` vazio, condição falsa e campo ausente |
| T06 | Unidade | `start_lock` e `start_failure_options`: cada linha da §4.4 |
| T07 | Integração | `autosave` com eventos simulados: três corridas seguidas; cópias e ordem; mesma sequência de sorteio depois de reabrir a largada; carreira nunca salva; slot travado; duas chamadas ao mesmo tempo |
| T08 | Integração | Falha injetada em cada etapa da gravação, antes e depois da corrida; gravação incerta e nova tentativa; `last` parado |
| T09 | Integração | Varredura: só o coordenador conhece `autosave_due`, e ninguém chama `autosave` |
| T10 | Desempenho | Metas em R1 e R2; R3, R4 e S2 no medidor, fora da suíte |
| T11 | Integração | Projeto do aparelho: preparo, pasta própria, mundos novos |
| T12 | Unidade e integração | Só com a S-02: índice com e sem `card`, `card` divergente, nome nulo, nome no limite dos 4 KiB, contador de decodificações em zero, conteúdo inválido descoberto ao carregar, Continuar com a mais recente inválida |

**Adaptações previstas:** `test_dev008_t05_t07_policy_determinism.gd`: o segundo argumento de `autosave_due` passa ao par, e a varredura que procura `autosave_due` no coordenador vira a do T09. `test_dev026a_t04_real_files.gd`: lista de amostras. Com a S-02, `test_dev026a_t02_format.gd` e `test_dev026a_t05_index.gd`, onde fixam os campos do índice ou a decodificação da candidata. Nenhuma trava é removida.

**Mutações,** todas devem ser detectadas: M1 comparação só por `eventId`; M2 resultado sem consequências salvo; M3 largada salva sem plano confirmado; M4 largada salva depois do resultado da mesma corrida; M5 `last` avança com falha; M6 largada em silêncio depois da falha; M7 "tentar de novo" oferecido sem armazenamento; M8 estratégia livre com a marca; M9 ordens da corrida travadas; M10 `autosave` valida duas vezes; M11 aplicativo chama `autosave`; M12 rivais nascem em 31/12; M13 nascimento muda o caixa do jogador; M14 amostra regravada; M15 abrir grava; M16 nome igual ao de rival recusado ao abrir. **Com a S-02:** M17 `card` divergente aceito; M18 falta de outro campo aceita; M19 cópia listada pelo índice conta como validada; M20 carregar sem validar; M21 `card` na comparação com o índice do jogo.

## 7. Riscos

| Risco | Tratamento |
| --- | --- |
| Política pronta e sem uso até a 0.4.0 se afastar da corrida real | Contrato em quatro passos na §4.4; T07 simula a ordem completa |
| DEV-025B mudar seções depois desta especificação | Versões não são fixadas aqui; revisão se mudar a §4.13 dela |
| Suíte já lenta (PEND-025A-10: 2.270 s) crescer mais | T02 dividido; R3, R4 e S2 fora da suíte; tempo antes e depois no relatório |
| Amostra gerada com ajuda de teste, e não pelo jogo | A01 exige commit e passos reproduzíveis |
| Medida do contêiner tomada como prova do aparelho | Relatório separa as duas; sem aparelho, a PEND-026A-01 continua aberta |

## 8. Pendências

- **PEND-026B-01:** encerrada por esta entrega, salvo a parte do aparelho, que segue na PEND-026A-01 até haver medição.
- **PEND-026B-02 (nova):** medir em aparelhos básico e avançado (029F.20).
- **PEND-026B-03 (nova):** abrir o jogo com cinco carreiras cheias passa de 5 s (§4.7). Resolvida aqui se a S-02 for aprovada.
- **PEND-026B-04 (nova, para a 0.4.0):** ligar a política à corrida, guardar a marca, diálogo e textos da falha, e o tempo da corrida delegada com dois salvamentos.
- **PEND-026A-02, 03, 05, 06 e 07:** continuam como estão.

## 9. Decisões

**Já aprovadas e aplicadas:** D-04, D-06, D-07 e D-09 (LEV-026, 25/12/2026 21:19); E-03 a E-05 (DEV-025A, 26/12/2026).

**Para o criador**

| ID | Pergunta | Recomendação |
| --- | --- | --- |
| **S-01** | Implementar em dois PRs? | **Sim.** 1) política da corrida, amostras `d26a_*` e, se aprovada, a S-02, logo depois da DEV-025A; 2) amostras das rivais, matriz completa e medição, depois da DEV-025B. Assim a mudança do índice não espera. **Antecipa parte da entrega em relação à ordem aprovada** |
| **S-02** | Guardar nome, categoria e data no índice, para o menu abrir rápido com cinco carreiras? | **Sim, antes do APK da 0.2.0.** É ampliação de escopo: a DEV-026A decidiu decodificar a cópia de cada slot antes de o mundo das rivais existir. Depois do APK, a mudança fica mais cara |
| **S-03** | O caso "pesado sintético mais rivais reais", de 2,24 s, conta na meta de 2 s? | **Não.** Equivale a mais de 30 temporadas de lançamentos. O número sai no relatório, como aviso para a 0.4.0 |
| **S-04** | A medição no aparelho segura o APK da 0.2.0? | **Sim.** O diagnóstico vem antes, com autorização própria e chave descartável, como o PROC-APK-01 já prevê. Sem ela, salvar e abrir ficam sem prova no Android |

**Para a auditoria**

| ID | Ponto | Proposta |
| --- | --- | --- |
| **O-01** | A marca da largada fica fora do snapshot atual | Seção do módulo de corridas, na 0.4.0 (§4.4) |
| **O-02** | `start_lock` e `start_failure_options` sem uso no aplicativo | Manter: são a D-06 e a D-07 em forma testável, como o LEV-026 §6 pede. Sem textos nem tela |

## 10. Revisão

- **Revisão documental** por FEM-CCD. `code-review` não aplicado, por não haver alteração de código. Suíte não executada, pelo mesmo motivo; CI não disparado (OPS-CI-02).
- **CCGS 1.3.0:** nenhum arquivo do pacote lido, porque o zip está indisponível nesta sessão (limitação registrada). Eixos `perf-profile` e `security-audit` por leitura própria.
- **Ensaios da §4.7:** scripts próprios em cópia da `ef562b2`, já removida. Os cinco slots foram medidos em série, sem outra carga; as três carreiras antigas rodaram em paralelo, e por isso não têm tempo publicado. A DEV-025A ainda está em auditoria, e a DEV-025B não existe em código: os tempos finais serão outros.
- **Não ensaiados:** a política, o `card` no índice, a memória do processo e o aparelho.
- A auditoria deve ser feita por outra pessoa que não o FEM-CCD, autor deste texto.
