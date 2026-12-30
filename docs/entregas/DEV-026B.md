# DEV-026B — Persistência, parte B: saves antigos com rivais, Rodada 22 e medição final

**Revisão 1.1 · 30/12/2026 · FEM-CCD · Motorsport Empire · Fórmula Empire (en: Formula Empire)**

**Especificado, não implementado.** Fecha a persistência da 0.2.0 e a **PEND-026B-01**. Ordem aprovada: CONT-003 → DEV-026A → DEV-025A → DEV-025B → **DEV-026B**.

**O que mudou na 1.1:** parecer do Code 2 no PR nº 203 (B1, B2 e C1 a C11) e decisões S-01 a S-04 do criador. A §9 traz uma pergunta nova, a S-05.

**Em uma frase:** provar com arquivos reais que toda carreira antiga entra no mundo das 41 rivais, deixar pronta a regra de salvar antes e depois da corrida e medir o jogo completo, no contêiner e no aparelho.

| Condição para virar código | Situação em 30/12/2026 |
| --- | --- |
| Auditoria desta especificação | Parecer de 27/12/2026 aplicado; falta conferir o diff |
| DEV-026A na `main` | **Atendida** (PR nº 193, `762e878`) |
| DEV-025A na `main` | Pendente: PR nº 202 aberto, `ef562b2` |
| DEV-025B na `main` | Pendente: especificação rev. 1.2 no PR nº 196, `f274261`, com R-01 a R-17 aprovadas; código não iniciado. Bloqueia só o segundo PR desta entrega |
| DEV-030A na `main`, para medir "carregar até a tela" (PEND-026A-04) | Pendente. Não bloqueia o resto (§4.6) |
| Decisões S-01 a S-04 (§9) | **Aprovadas** em 27/12/2026 |
| Decisão S-05 (§9) | Pendente. Não bloqueia o código, só o APK |
| Autorização do criador para implementar | Pendente. O build para o aparelho exige **outra**, no momento |

## 0. Fontes

| Fonte | Uso |
| --- | --- |
| [`LEV-026.md`](../analises/LEV-026.md) §§5, 6 e 8 | D-06, D-07 e D-09, aprovadas em 25/12/2026 21:19 como recomendadas |
| [`DEV-026A.md`](DEV-026A.md) rev. 1.3 e [relatório](DEV-026A-RELATORIO.md) | Formato 2, índice, outro slot, amostras, medidor, PEND-026A-01 a 07 |
| [`DEV-025A.md`](DEV-025A.md) rev. 1.1 (§§4.5, 4.8, 4.10, E-03 a E-05); código e relatório no PR nº 202 | Nascimento nas carreiras antigas, tetos e medições |
| DEV-025B rev. 1.2 (PR nº 196, `f274261`, §§4.2, 4.10, 4.13 e 4.14) | Migração, conferências e metas com as decisões das rivais |
| GDD-CONSOLIDADO §13A.7; REGISTRO, linha "Saves" | Rodada 22, que substitui 028.05 e 031A.29 |
| GDD-MESTRE 028.07, 028.09, 028.15, 028.16, 029F.01 a 029F.09, 029F.20 | Sem salvar durante a corrida, sem reinício, sorteio preservado, metas e aparelhos |
| [`SALVAMENTOS.md`](../SALVAMENTOS.md) §§2, 4 e 5 | Contrato a atualizar |
| Código da `main` `17943c8` e da branch `dev/025a-rivais` `ef562b2` | Lido; a branch foi executada em cópia descartável nos ensaios da §4.7 |

## 1. Objetivo

1. Carreira de qualquer versão anterior abre, recebe as rivais e chega a 31/12 salvando e reabrindo.
2. A regra da Rodada 22 fica pronta e testada com eventos simulados. As corridas chegam na 0.4.0.
3. As metas de tempo e memória da 029F têm resposta medida, com o jogo completo da 0.2.0.

## 2. Escopo

**Inclui**
- amostras reais novas e a matriz de carreiras antigas (§§4.1 e 4.2; D-09);
- política de salvamento automático antes e depois da corrida (§§4.3 e 4.4; D-06, D-07; TD-19);
- medição final no contêiner e preparo da medição no aparelho (§§4.5 e 4.6; D-04, PEND-026A-01);
- resumo do save no índice, para listar os slots depressa (§4.8). Ampliação de escopo **autorizada pela S-02**.

**Dois PRs (S-01):**
1. Logo depois da DEV-025A: política da corrida, resumo no índice, amostras `d26a_*` e `d25a_*`.
2. Depois da DEV-025B: amostras `d25b_*`, matriz completa, medição final e preparo do aparelho.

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
| `docs/SALVAMENTOS.md` §§2, 4.1, **4.2** e 5, `docs/CONTRATOS-TECNICOS.md`, `docs/REFERENCIAS-EXTERNAS.md`; relatório | Contrato e registro |
| `persistence/saves/save_file_format.gd`, `local_slot_store.gd`; `core/domain/career/career_snapshot.gd` | Resumo no índice (§4.8) |
| `ui/composition/career_composition.gd`; `app_root.gd`, **só** a linha que monta o serviço de slots | Nome da categoria para o cartão (§4.8) |
| `ui/composition/career_flow.gd` | Atualizar o menu ou a lista depois de carga recusada (§4.8) |

**Proibido:** `simulation/`, `modules/`, `data/`, o resto de `core/` e de `persistence/`, telas, `project.godot`, `export_presets.cfg` e **regravar amostra existente**. `app_root.gd` e os `*_flow.gd` não passam a salvar sozinhos. O `app_root.gd` só muda na linha da tabela.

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
| `d25b_first` | Commit de integração do primeiro PR da DEV-025B (R-17) | Campos do segundo PR ainda vazios | O segundo PR abre o que o primeiro gravou |
| `d25b_year` | DEV-025B completa | Dezembro, com proposta pendente, pessoa transferida, obra de rival e jovem disputado | Referência da 0.2.0 e da medição (§4.5) |

- As três `d26a_*` podem ser geradas já. As outras, quando cada entrega integrar.
- As `d26a_*` e `d25a_*` **não têm** o resumo no índice; as `d25b_*` **têm**, porque o primeiro PR vem antes delas (§4.8).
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
| Nascimento no dia 1 (a `V5_TEAM`, de 31/1 às 20h, cai aqui) | Manutenção daquele dia registrada. As rivais **não** revisam no próprio dia: a primeira revisão é no **dia 1 do mês seguinte** |
| Nascimento no dia 1 junto com a primeira reposição do mercado | Os dois acontecem à 0h, uma vez cada; ninguém recém-nascido como rival aparece entre os livres; salva e reabre |
| `d26a_late`, com jovem financiado disputado por rival | O pedido de prioridade é salvo **no meio do prazo** de 168 horas, reabre com o mesmo prazo e a mesma resposta possível, e se resolve igual ao de quem não salvou |
| Nascimento em dezembro | Rivais nascem; próxima revisão nula depois de 1/12 |
| 31/12 e carreira encerrada | Sem rivais, sem nascimento marcado; abre e salva |
| Equipe com nome igual ao de uma rival (E-05) | Abre e joga, sem recusa |
| Conta vencida ou multa adiada (DEV-021C) no save antigo | Segue o próprio curso; o nascimento não a altera |
| Pessoa que respondeu ao jogador e depois assinou com rival (PEND-025A-09) | Salva e reabre |
| Slot com cópias de três versões | Rotação sem perder nenhuma antes da terceira gravação |

**Equivalente** se confere por contas, e não por igualdade: mesmo número de equipes por categoria, mesmo quadro por perfil e mesmo capital que uma carreira nova; parcelas só dos meses que faltam.

**Mesmo arquivo, mesmos comandos, mesmo resultado:** duas aberturas do mesmo save geram o mesmo mundo e chegam a 31/12 iguais, com ou sem salvar no caminho (028.16).

### 4.3 Política: antes e depois da corrida

`SavePolicy` continua pura: recebe o evento, o último salvamento e o contexto, e responde. Dois momentos, por corrida:

| Momento | `kind` | Condição do evento |
| --- | --- | --- |
| **Antes:** estratégia e configurações confirmadas, antes do primeiro sorteio da corrida | `race_start_confirmed` | `planConfirmed` verdadeiro |
| **Depois:** resultado confirmado | `race_result_confirmed` | `consequencesApplied` verdadeiro, como hoje |

Nos dois, a sessão não pode estar bloqueada nem ter sessão esportiva ativa ou pausada.

**O `eventId` identifica a corrida e é o mesmo nos dois momentos.** Hoje `autosave_due` compara só ele, e por isso recusaria o salvamento de **depois** como repetido. A comparação passa a ser pelo par `{kind, eventId}`. `autosave_due` dá lugar a:

`autosave_decision(event, last, context) -> {decision, reason}`

- `last`: `null` ou `{kind, eventId}` do último salvamento confirmado.
- `context`: `{sessionBlocked, sportingSessionActive, paused}`. Campo ausente conta como impedimento.

| Último salvamento | Evento | Decisão |
| --- | --- | --- |
| Nenhum | Largada 1 | `due` |
| Largada 1 | Largada 1, de novo (reaberta) | `already_saved`: o arquivo já é esse estado |
| Largada 1 | Resultado 1 | **`due`** |
| Resultado 1 | Resultado 1 | `already_saved` |
| Resultado 1 | Largada 1 | `not_allowed`, `event_out_of_order` |
| Resultado 1 | Largada 2 | `due` |
| Resultado 1 | Resultado 2, porque a largada 2 foi "sem salvar" | `due` |
| Largada 1 | Resultado 2, porque o save do resultado 1 falhou e a largada 2 foi "sem salvar" | `due` |

Motivos de `not_allowed`: `kind_unknown`, `event_invalid` (sem `eventId` ou campo), `plan_not_confirmed`, `consequences_not_applied`, `event_out_of_order`, `session_blocked`, `sporting_session_active`, `sporting_session_paused`.

- **Limite declarado:** `Largada 2 → Resultado 1` é erro de quem chama. A política não o recusa, porque os códigos não têm ordem e o caso é igual, na forma, ao da última linha, que é legítimo.
- `last` só muda com gravação **confirmada**. Falhou, o evento continua devido.
- O **manual** não muda: gerenciamento e entre sessões, nunca em sessão ativa ou pausada.
- Continua sem salvar ao abrir, criar, navegar, ir para segundo plano ou fechar.

### 4.4 Reabrir na largada e falha ao salvar

**Largada travada (D-06).** Reabrir o save de antes da corrida leva direto à largada, com estratégia e configurações travadas. `SavePolicy.start_lock(marker)` recebe a marca `{eventId}` ou `null` e responde:

| Marca | Tela | Estratégia e configurações | Ordens durante a corrida | Avançar o tempo, contratar, salvar manual |
| --- | --- | --- | --- | --- |
| `null` | Gerenciamento | Livres | — | Pelas regras de cada um |
| Presente | Largada | **Travadas** | Livres, inclusive mudar paradas (024.04) | Bloqueados até a corrida acabar |

**Onde a marca fica no save.** Não neste snapshot. A seção do módulo de corridas (0.4.0) a guarda, junto do plano confirmado, e a apaga ao aplicar o resultado. Gravar agora um campo sempre nulo custaria uma versão e uma migração sem uso.

**Salvar pela corrida.** O coordenador ganha:

`autosave(session, event, last, context, target = "") -> Result`

- `context`: `{sportingSessionActive, paused}`, dado por quem conduz a corrida. O coordenador só acrescenta `sessionBlocked`, que lê da própria sessão. O valor fixo de hoje não entra aqui.
- `target`: outro slot, vazio, que o jogador aceitou, como em `save()`.
- Grava pelo **mesmo caminho** de `save()`: captura única, gravação transacional, reentrância recusada, reconciliação.

| Resposta | Quando | A corrida pode começar? |
| --- | --- | --- |
| Sucesso, `{outcome: "saved", last}` | Gravou agora, ou provou que a gravação incerta valeu | Sim |
| Sucesso, `{outcome: "already_saved", last}` | Esse momento já está salvo | Sim |
| Sucesso, `{outcome: "not_allowed", reason, last}` | A política não permite | **Não.** É defeito ou passo faltando: a tela mostra o motivo e fica na largada, sem oferecer "largar sem salvar" |
| Falha, com `reason` | A gravação foi tentada e não se confirmou | **Só** depois de o jogador escolher "largar sem salvar" |

**Sem gravar duas vezes o mesmo estado.** Antes de gravar, se havia gravação incerta, o coordenador tenta prová-la. Se o último save confirmado é igual ao estado da sessão, ele não grava outra vez e `last` passa a ser o evento. Responde `saved` se acabou de provar a gravação, `already_saved` nos outros casos. Isso cobre:
- **"tentar de novo"** depois de gravação não confirmada: sem isso, ficariam duas largadas iguais e um só save anterior, que o resultado apagaria;
- **save manual** feito depois do resultado: ele também dá o evento por salvo. Se o jogador já avançou no jogo, a repetição do evento é erro de quem chama e só custa uma gravação a mais.

O atalho não vale com `target` em outro slot nem com save antigo ainda não regravado (`migrated`).

**Falha antes da largada (D-07).** A corrida **não começa em silêncio**. `SavePolicy.start_failure_options(context)` recebe `{reason, freeSlot}`: o motivo da falha e o slot vazio de `free_slot()`, ou `""`. Devolve as opções, nesta ordem:

| Motivo | Opções |
| --- | --- |
| **Pode passar.** Escrita: `make_dir_failed`, `stale_temp_not_removed`, `write_failed`, `verify_read_failed`, `verify_mismatch`, `publish_failed`, `commit_unverified`. Leitura: `slot_unreadable`, `order_uncertain`. Em curso: `save_in_progress`, `store_busy` | `retry`, `start_unsaved` |
| **Slot travado** por cópia de outra versão, com `freeSlot`: `slot_incompatible`, `slot_unknown_copy` | `save_elsewhere`, `start_unsaved` |
| Os mesmos, sem `freeSlot` | `start_unsaved` |
| **Só se resolve fora da largada:** `slot_corrupt`, `slot_mixed_careers`, `slot_belongs_to_other_career`, `career_in_other_slot`, `deletion_pending`, `counter_overflow` | `start_unsaved` |
| **Sem armazenamento:** `no_slot` | `start_unsaved` |
| **O jogo não produz um save válido:** `snapshot_invalid`, `snapshot_not_validated`, `snapshot_of_other_app`, `unknown_slot`, `index_too_large`, `invalid_header_values`, `exceeds_uncompressed_limit`, `exceeds_compressed_limit` | `start_unsaved` |
| Qualquer outro, inclusive outra recusa da captura ou do codec | `retry`, `start_unsaved` |

- A regra padrão oferece tentar de novo porque isso nunca faz mal, e esconder a opção faria. Um teste compara a tabela com os motivos que o código produz: motivo novo exige decisão escrita.
- Voltar do Android mantém o aviso aberto: a escolha é obrigatória.
- Largar sem salvar deixa valendo o último save íntegro. O texto da 0.4.0 terá de dizer que fechar o jogo no meio perde o que veio depois dele.
- Carreira nunca salva não é caso especial: ela já tem slot reservado desde a criação, e a primeira largada grava nele.

**Falha depois da corrida.** O resultado vale e o jogo segue, com a falha visível e o save manual disponível. **Consequência:** se o jogo fechar antes desse save, a carreira reabre no último save válido, normalmente a largada, e **a corrida inteira se perde**. O GDD-MESTRE (F1000-028, conciliação) manda informar essa possibilidade. O aviso na tela de resultado vai para a 0.4.0 (PEND-026B-04).

**Contrato que a 0.4.0 recebe:**

1. O comando que confirma a largada grava plano e marca, **sem** consumir sorteio.
2. `autosave` da largada. A corrida só começa e sorteia com `saved`, `already_saved` ou a escolha de largar sem salvar.
3. O resultado aplica as consequências e apaga a marca no mesmo comando. Depois, `autosave` do resultado.
4. Ao abrir, `last` sai do próprio save: com marca, é a largada dela; sem marca, o último resultado aplicado.

**Limite declarado:** correr de novo depois de fechar o jogo no meio continua possível (028.09). O sorteio é o mesmo; ordens diferentes levam a resultado diferente. Não há botão de reinício (028.15).

**Nenhum código do aplicativo chama `autosave` nesta entrega.**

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
| **S2** Pesado mais as rivais reais | O caso de 2,24 s do PR nº 202 | **Sem meta** (S-03, aprovada) |

**Por que o S2 fica sem meta:** ele tem 13.000 lançamentos do jogador. Um ano da 0.2.0 dá 355 (DEV-030A, T12), ou seja, são mais de 30 temporadas, e a 0.2.0 termina na primeira. Fica como projeção para a 0.4.0, com o número publicado.

| Operação | Meta | Origem |
| --- | ---: | --- |
| Salvar; primeiro salvamento depois de carregar | 2 s | 029F.06 |
| Carregar, dados prontos; até a tela pronta | 3 s | 029F.06 |
| **Abrir o jogo até o menu, com cinco slots cheios** | **5 s** | 029F.06; nunca medido com rivais (§4.7) |
| O mesmo, com cinco saves de uma versão **anterior** do jogo | Sem meta; registrar | Limite da §4.8 |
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

**Preparar aqui; compilar e instalar só com autorização específica do criador, no momento.** O APK da 0.2.0 só sai **depois** desta medição (S-04).

- A tela de diagnóstico ganha R1, R2 e R4. O R2 vai no pacote como arquivo pronto: o aparelho não precisa jogar o ano para medir.
- Mede as mesmas operações da §4.5, inclusive cinco slots cheios, cada um com uma carreira diferente, com saves da versão atual e da anterior.
- Continua sendo outro aplicativo, com pacote próprio e pasta própria, sem alcançar `user://careers`.
- **Memória:** pico por `adb shell dumpsys meminfo`, com o passo escrito para o criador. Sem cabo, vale o número da tela, declarado como parcial.
- **Roteiro:** aparelho em repouso, bateria acima de 50%, cinco repetições, modelo, versão do Android e memória anotados. Depois, uma rodada com o aparelho quente, só para registro.
- **Aparelhos:** a 029F.20 pede três faixas. Basta o do criador para fechar a D-04; as outras duas ficam em pendência (PEND-026B-02).

| Resultado no aparelho | Consequência |
| --- | --- |
| Tudo dentro da meta | Fecha a PEND-026A-01 e dispensa a PEND-026A-02 |
| Salvar acima de 2 s | Gravação em segundo plano, com aviso, em entrega própria, já decidida na D-04. Se o APK espera por ela é a S-05 |
| Carregar, abrir ou memória fora da meta | Pendência com o número e proposta. O criador decide, com o número na mão, se o APK espera |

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

### 4.8 Resumo do save no índice (S-02)

**O que se guarda.** O índice do formato 2 ganha `card`, tirado do próprio estado:

| Campo | Tipo e regra |
| --- | --- |
| `phase` | Texto: `setup_pending` ou `team_created` |
| `season`, `month`, `day` | Inteiros; temporada a partir de 1, mês de 1 a 12, dia dentro do mês |
| `name` | Texto, ou nulo **só** em `setup_pending` |
| `categoryId` | Texto não vazio |

A modalidade já está no índice, e o cartão a lê de lá.

**Conferência do `card`.** Ao listar, é a única antes da tela:

| Caso | Resposta |
| --- | --- |
| Campo a mais dentro dele, ou `phase` desconhecida | Incompatível (`index_unknown_card`), como campo a mais no índice |
| Campo faltando, tipo errado, data fora da faixa, `name` nulo com equipe criada | Corrompido, `index_invalid` |
| Diferente do estado, na leitura completa | Corrompido, `index_mismatch` |
| `card` ausente (amostras da DEV-026A à DEV-025A) | Aceito, e listado pela validação completa. Só ele pode faltar |

`card` não entra na comparação "índice igual ao do jogo".

**Listar.** Com o índice igual ao do jogo em uso e `card` presente, nada é decodificado. Índice diferente, sem `card` ou formato 1: validação completa, como hoje.

**Nome da categoria.** O índice guarda o ID, e o serviço de slots não conhece o catálogo. `CareerComposition.category_names()` devolve uma consulta `categoryId -> {namePtBr, nameEn}`, com o catálogo aberto uma vez, injetada no serviço como já é o `slot_index()`. ID que ela não conhece: validação completa. O cartão continua recebendo os mesmos campos, e as telas não mudam. A consulta cobre todas as categorias, o que resolve a PEND-026A-07 na listagem; na validação completa ela continua.

**Carregar valida sempre.** A cópia listada pelo índice **não** conta como validada.

**Quando a carga recusa a cópia mais recente:**
1. O serviço marca aquele arquivo, pela impressão digital, como **"não aceitar pelo índice"**. A marca fica só na memória e dura até fechar o jogo.
2. Enquanto houver marca, listar e gravar validam aquela cópia por inteiro. O slot chega sozinho a `recoverable` ou `incompatible`, com a cópia anterior oferecida.
3. Se numa leitura seguinte a cópia passar, a marca sai. Assim a recusa continua sem ser lembrada, e uma falha passageira do aplicativo se resolve sozinha.
4. `career_flow.gd` **atualiza a tela antes de mostrar o erro:** no menu, Continuar passa a desligado, com o motivo, e Carregar partida mostra a oferta; na lista, o cartão troca "Carregar" por "Recuperar cópia". Recuperar segue com a confirmação de hoje. Nenhum texto novo.

Sem a marca, a lista diria sempre que a cópia está boa, Continuar falharia sempre, e a cópia anterior nunca seria oferecida. Depois de fechar e abrir o jogo a marca não existe, e o primeiro toque falha uma vez antes de chegar à oferta.

**Perda aceita:** uma cópia íntegra nos bytes e inválida no conteúdo aparece como boa até ser aberta. A D-03 aceitou essa perda só para as cópias antigas; a S-02 a estende à mais recente. Arquivo danificado por acidente continua aparecendo na lista, porque o SHA-256 é conferido.

**Limite: depois de atualizar o jogo.** Se o catálogo ou uma seção mudou de versão, os índices antigos não são iguais, e a lista volta à validação completa: cerca de 9 s no contêiner, com cinco carreiras. Repete-se a cada abertura, para cada carreira, **até ela ser salva**. A 0.2.0 não sofre isso com saves dela mesma; a versão seguinte, sim. Fica medido na §4.5 e aberto na PEND-026B-05.

**Por que agora:** jogos da DEV-026A classificam campo a mais no índice como versão desconhecida. Hoje nenhum APK grava o formato 2; depois da 0.2.0, a mudança exigiria um `codec` novo.

**Ganho medido** pelo Code 2, com protótipo próprio sobre a `ef562b2`, cinco carreiras de três cópias, no contêiner: de 8,8 a 9,5 s para **0,48 a 0,61 s**.

## 5. Aceite

| ID | Critério |
| --- | --- |
| A01 | Amostras da §4.1 gravadas pelo código de cada versão, com commit e SHA-256; as antigas intactas |
| A02 | Todo arquivo real passa pelos cinco passos da §4.2, menos a `V4_OVERDUE`, gravada com cliente fictício |
| A03 | Os casos da tabela da §4.2, um a um |
| A04 | Mundo da carreira antiga equivalente ao da nova pelas contas da §4.2; mesmo arquivo, mesmo resultado |
| A05 | Abrir e listar não gravam; nada do jogador muda na conversão |
| A06 | Tabela da §4.3 inteira, com o motivo de cada recusa; o resultado salva com o mesmo `eventId` da largada |
| A07 | Largada travada e opções de falha conforme a §4.4, para **todo** motivo que a gravação pode dar |
| A08 | `autosave` usa o caminho de `save`: uma validação por gravação, reentrância recusada, outro slot aceito, contexto da corrida respeitado; falha mantém o último íntegro e não avança `last`; estado igual ao já salvo não é gravado outra vez |
| A09 | Nenhum código do aplicativo chama `autosave`; snapshot v6, seções e catálogos sem mudança |
| A10 | Metas da §4.5 medidas em R1 a R4, com mediana e pior; o que não cumprir vira pendência com número |
| A11 | Projeto do aparelho preparado e conferido sem APK. Medição no aparelho, ou a falta dela, registrada |
| A12 | Cinco slots com saves **da mesma versão** listados sem decodificar nenhum; arquivo sem `card` aceito; carregar valida |
| A14 | Cópia mais recente recusada ao carregar: por Continuar e por Carregar, o jogador chega à anterior e a abre |
| A13 | Suíte completa local registrada (OPS-CI-02), com o tempo antes e depois |

## 6. Testes

| ID | Tipo | Conteúdo |
| --- | --- | --- |
| T01 | Integração | Amostras: hash, versão de cada seção e do catálogo, conteúdo que a tabela da §4.1 promete, e `card` ausente nas `d26a_*` e `d25a_*` e presente nas `d25b_*` |
| T02 | Integração | Matriz: cada arquivo real até 31/12, com save e reabertura por mês. Dividida em arquivos de teste independentes, para rodar em paralelo |
| T03 | Integração | Todos os casos da tabela da §4.2 |
| T04 | Integração | Equivalência com a carreira nova; duas aberturas iguais; com e sem salvar no caminho |
| T05 | Unidade | `autosave_decision`: a tabela da §4.3 e cada motivo de `not_allowed`, com contexto incompleto |
| T06 | Unidade | `start_lock`; `start_failure_options` para cada motivo da §4.4, um a um, com e sem `freeSlot`, e motivo desconhecido. Varredura do serviço, do formato e do coordenador: motivo de gravação fora da tabela reprova |
| T07 | Integração | `autosave` com eventos simulados: três corridas seguidas; cópias e ordem; mesma sequência de sorteio depois de reabrir a largada; carreira nunca salva; slot travado e gravação no outro slot; sessão esportiva ativa e pausada pelo contexto; save manual antes da repetição do evento; duas chamadas ao mesmo tempo |
| T08 | Integração | Falha injetada em cada etapa da gravação, antes e depois da corrida; gravação incerta e nova tentativa **sem segunda largada**, com as duas cópias anteriores no lugar; `last` parado |
| T09 | Integração | Varredura: só o coordenador conhece `autosave_decision`, e ninguém chama `autosave` |
| T10 | Desempenho | Metas em R1 e R2; R3, R4 e S2 no medidor, fora da suíte |
| T11 | Integração | Projeto do aparelho: preparo, pasta própria, mundos novos |
| T12 | Unidade e integração | Cada linha da tabela de conferência do `card`; nome de 160 caracteres de 4 bytes dentro do limite do índice; contador de decodificações em zero; índice de outra versão com validação completa; categoria desconhecida. **Na tela:** cópia recente inválida, por Continuar e por Carregar, recusa, oferta e cópia anterior aberta, nos casos corrompido e incompatível; falha passageira que se resolve na leitura seguinte; gravar depois da recusa |

**Adaptações previstas:** `test_dev008_t05_t07_policy_determinism.gd`: `autosave_due` vira `autosave_decision`, com as mesmas respostas para os casos de hoje, e a varredura que o procura no coordenador vira a do T09. `test_dev026a_t04_real_files.gd`: lista de amostras. `test_dev026a_t02_format.gd` e `test_dev026a_t05_index.gd`, onde fixam os campos do índice ou a decodificação da candidata; e os que montam o serviço de slots à mão, pelo argumento novo. Nenhuma trava é removida.

**Mutações,** todas devem ser detectadas: M1 comparação só por `eventId`; M2 resultado sem consequências salvo; M3 largada salva sem plano confirmado; M4 largada salva depois do resultado da mesma corrida; M5 `last` avança com falha; M6 largada em silêncio depois da falha; M7 "tentar de novo" oferecido sem armazenamento; M8 estratégia livre com a marca; M9 ordens da corrida travadas; M10 `autosave` valida duas vezes; M11 aplicativo chama `autosave`; M12 rivais nascem em 31/12; M13 nascimento muda o caixa do jogador; M14 amostra regravada; M15 abrir grava; M16 nome igual ao de rival recusado ao abrir. M17 `card` divergente aceito; M18 falta de outro campo aceita; M19 cópia listada pelo índice conta como validada; M20 carregar sem validar; M21 `card` na comparação com o índice do jogo; M22 a marca não é feita quando a carga recusa; M23 a marca não sai quando a cópia passa; M24 a tela não se atualiza depois da recusa; M25 contexto da corrida ignorado; M26 `target` ignorado; M27 `not_allowed` respondido como `already_saved`; M28 gravação incerta provada e gravada de novo; M29 campo a mais no `card` aceito.

## 7. Riscos

| Risco | Tratamento |
| --- | --- |
| Política pronta e sem uso até a 0.4.0 se afastar da corrida real | Contrato em quatro passos e respostas explícitas na §4.4; T07 simula a ordem completa |
| Save com conteúdo inválido listado como bom | Marca da §4.8, T12 na tela, M22 a M24 |
| DEV-025B mudar seções depois desta especificação | Versões não são fixadas aqui; revisão se mudar a §4.13 dela |
| Suíte já lenta (PEND-025A-10: 2.270 s) crescer mais | T02 dividido; R3, R4 e S2 fora da suíte; tempo antes e depois no relatório |
| Amostra gerada com ajuda de teste, e não pelo jogo | A01 exige commit e passos reproduzíveis |
| Medida do contêiner tomada como prova do aparelho | Relatório separa as duas; sem aparelho, a PEND-026A-01 continua aberta |

## 8. Pendências

- **PEND-026B-01:** encerrada por esta entrega, salvo a parte do aparelho, que segue na PEND-026A-01 até haver medição.
- **PEND-026B-02 (nova):** medir em aparelhos básico e avançado (029F.20).
- **PEND-026B-03 (nova):** abrir o jogo com cinco carreiras cheias passa de 5 s (§4.7). Resolvida aqui **para saves da mesma versão** (§4.8), se a medição confirmar.
- **PEND-026B-04 (nova, para a 0.4.0):** ligar a política à corrida, com o contexto real também no save manual; guardar a marca; diálogo e textos da falha; **aviso na tela de resultado** de que a corrida se perde se o jogo fechar sem salvar; tempo da corrida delegada com dois salvamentos.
- **PEND-026B-05 (nova):** depois de atualizar o jogo, a lista de slots volta a ser lenta até cada carreira ser salva (§4.8). Decidir com a medida da §4.5, antes da primeira versão que suceder a 0.2.0.
- **PEND-026A-07:** resolvida na listagem; continua na validação completa.
- **PEND-026A-02, 03, 05 e 06:** continuam como estão.

## 9. Decisões

**Já aprovadas e aplicadas:** D-04, D-06, D-07 e D-09 (LEV-026, 25/12/2026 21:19); E-03 a E-05 (DEV-025A, 26/12/2026).

**S-01 a S-04, aprovadas pelo criador em 27/12/2026,** conforme o registro no PR nº 203:

| ID | Decisão |
| --- | --- |
| **S-01** | Dois PRs, o primeiro logo depois da DEV-025A |
| **S-02** | Resumo do save, com nome, categoria e data, no índice. **Ampliação de escopo autorizada** |
| **S-03** | O caso sintético somado às rivais reais **não** conta na meta de 2 s |
| **S-04** | APK da 0.2.0 só depois da medição no aparelho. O build do APK de teste depende de autorização no momento |

**Para o criador, nova**

| ID | Pergunta | Recomendação |
| --- | --- | --- |
| **S-05** | A S-04 manda **medir** antes do APK. E se salvar passar de 2 s no aparelho: o APK espera a gravação em segundo plano? | **Não automaticamente.** O número vai ao criador, que decide naquele momento. Até a resposta, resultado fora da meta segura o APK |

**Para a auditoria**

| ID | Ponto | Proposta |
| --- | --- | --- |
| **O-01** | A marca da largada fica fora do snapshot atual | Seção do módulo de corridas, na 0.4.0 (§4.4). **De acordo** no parecer, como a O-02 |
| **O-02** | `start_lock` e `start_failure_options` sem uso no aplicativo | Manter: são a D-06 e a D-07 em forma testável, como o LEV-026 §6 pede. Sem textos nem tela |

## 10. Revisão

- **Revisão documental** por FEM-CCD. `code-review` não aplicado, por não haver alteração de código. Suíte não executada, pelo mesmo motivo; CI não disparado (OPS-CI-02).
- **CCGS 1.3.0:** nenhum arquivo do pacote lido, porque o zip está indisponível nesta sessão (limitação registrada). Eixos `perf-profile` e `security-audit` por leitura própria.
- **Ensaios da §4.7:** scripts próprios em cópia da `ef562b2`, já removida. Os cinco slots foram medidos em série, sem outra carga; as três carreiras antigas rodaram em paralelo, e por isso não têm tempo publicado. A DEV-025A ainda está em auditoria, e a DEV-025B não existe em código: os tempos finais serão outros.
- **Rev. 1.1:** parecer do Code 2 (27/12/2026) aplicado, com os pontos conferidos no código da `main` `17943c8`. Nenhum ensaio novo; os tempos do `card` são do Code 2.
- **Não ensaiados:** a política, a marca da §4.8, a memória do processo e o aparelho.
- A auditoria deve ser feita por outra pessoa que não o FEM-CCD, autor deste texto.
