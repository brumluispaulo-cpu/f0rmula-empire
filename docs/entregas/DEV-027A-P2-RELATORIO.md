# DEV-027A, parte 2 — Relatório: controlador em partes, áreas, textos por módulo e motivos

Status: **aguarda auditoria** | Alvo: v0.2.0 | Data: 27/12/2026
Branch: `dev/027a-parte2` | Base: `main` @ `762e878` (com a DEV-026A) | Executor: FEM-CCD (Claude Code)
Autorização: criador, 26/12/2026 23:22 | Especificação: [`DEV-027A.md`](DEV-027A.md) rev. 1.1, §§4.1 a 4.3, 4.6, 4.7 e 4.10

## 1. Resultado

O `app_root.gd` foi dividido em sete arquivos, o menu gerencial aceita áreas e abas por uma linha de registro, os textos dos módulos saíram dos dois arquivos únicos, e todo motivo de recusa está classificado. **Nada muda para o jogador:** 120 telas comparadas com as da `main`, sem nenhuma diferença. Saves, sequência, RNG e catálogos não mudam.

| Critério | Situação | Prova |
| --- | --- | --- |
| A01 nada visível | Atendido: 120 telas, 7.100 controles, 120 imagens iguais | §5 e [`comparacao.tsv`](evidencias/DEV-027A/comparacao.tsv) |
| A02 divisão do controlador | Atendido: `app_root.gd` com 287 linhas (eram 785); maior parte nova, 239 | `t03_ownership`; primeiro commit (`071ebf4`) só de movimentação |
| A03 guardas e fluxos anteriores | Atendido: testes da DEV-007, 008, 009 e 026A sem verificação afrouxada | Suíte; adaptações na §6 |
| A04 áreas e abas | Atendido | `t04_area_router`, `t02_t05_shell` |
| A05 painel por uma linha | Atendido: painel de `tests/`, com confirmação, sem mexer no controlador | `t02_t05_shell` |
| A06 fragmentos | Atendido; 80 chaves com o texto idêntico nos dois idiomas | `t06_t07_fragments`, `dev009_t04` |
| A09 motivos | Atendido | `t10_reasons` |
| A10 importações | Atendido | Verificador de dependências |
| A11 saves e arquivos proibidos | Atendido: nenhum arquivo proibido da §3 tem diferença; `pt_br.gd` e `en.gd` só perderam chaves | Diferença da branch |
| A12 suíte local | SHA e RESUMO no PR | OPS-CI-02 |

A07 e A08 são da [parte 1](DEV-027A-P1-RELATORIO.md).

## 2. Controlador

A tabela da §4.1 foi cumprida. Diferenças da lista refeita sobre a `main` nova:

- **São 47 funções, e não 46.** A nova é `_offer_free_slot`, da DEV-026A, que oferece outro slot ao salvar: está em `slots_flow.gd`.
- `_continue` passou a `continue_career`; `_build_screen`, a `screen_factory.build`; `_settings_*` e `_open_dialog*` perderam o prefixo, que o nome do arquivo já dá. Função chamada por outra parte perdeu o `_`.
- O contexto guarda também a tela montada, as margens seguras e o foco das configurações, que mais de uma parte usa.
- A sessão só é trocada por `swap_session`, `restore_session` e `end_session`, do contexto.

## 3. Áreas, abas e painéis

- **Contrato e registro** em `ui/composition/area_panels.gd`; o voltar e a posição, em [`NAVEGACAO.md`](../NAVEGACAO.md) §§4 e 6.
- **A barra de abas é desenhada pelo painel,** e não pela moldura. Assim a moldura não muda quando as áreas entrarem.
- **Confirmação vence também na ida e volta.** Ela compara um contador de trocas, e não a posição: sair da área e voltar monta outro painel no mesmo lugar.
- **Nome da equipe no cabeçalho:** a moldura lê de `career:get_state`, porque o conteúdo do Início agora é de outro arquivo. Se só essa consulta falhar, o título mostra o nome do jogo. Custa uma consulta a mais ao abrir (§5).

## 4. Textos e motivos

**80 chaves migradas, e não 62.** A DEV-023+024 entrou depois da especificação, com um tipo de lançamento e 17 motivos da academia; a regra da §4.9 manda migrá-los. Mais nove textos novos, os da §4.6. Fragmentos: `academy`, `calendar`, `commercial`, `economy`, `facilities`, `market` e `people`. A cópia congelada (`tests/fixtures/ui/migrated_texts.json`) saiu da `main` de partida.

**Classificação dos motivos** (`tests/fixtures/ui/reason_table.gd`):

| Classe | Códigos | Como é provada |
| --- | ---: | --- |
| Do jogador | 38 | Cada par código e comando (ou cotação) é provocado no jogo de produção |
| De resposta | 3 | Rodada de propostas |
| Defensivo | 15 | Regra pura ou comando cru, conforme a tabela |
| Técnico | 121 | Sem texto; a tabela diz por quê |

Escolhas que a auditoria deve conferir:
- **A academia entrou inteira:** seis comandos e a cotação, que a especificação não listava por ainda não existirem.
- **`academy_section.gd` é lido,** ao contrário dos outros `*_section.gd`: nele estão regras de comando (prioridades e filtro). As funções dele que só conferem save ficam na lista exata.
- **`watchlist_full` é defensivo hoje:** há 12 jovens, e o limite de observação é 24. Quando houver mais de 24, passa a ser do jogador.
- **`max_level`** é provocado no almoxarifado, o único que chega ao nível máximo (5) em uma temporada.

## 5. Comparação das telas e desempenho

**Comparação (T01).** Um roteiro único, fora do repositório, percorreu a `main` de partida e a branch: menu, créditos, slots (carregar e nova), quatro passos da criação, Início (começo e fim da rolagem), menu com carreira e configurações. Dois idiomas, cinco combinações de tamanho e texto. Compara, por controle visível, tipo, posição, tamanho, textos, acessibilidade, habilitado e foco; a ordem inteira do foco; e a imagem, ponto a ponto. Contêiner sem desenho próprio não conta.

- **Diferenças: 0.**
- **Controle negativo:** um ponto a mais no título e um botão deslocado em 1 unidade foram apanhados, cada um como uma diferença, e a imagem acusou o do texto.
- [`comparacao.tsv`](evidencias/DEV-027A/comparacao.tsv) traz as 120 telas, com o SHA-256 de cada imagem. Cinco capturas ficam ao lado, como amostra.

**Abrir o Início (T11).** Dez execuções de cada versão, alternadas, em série, 50 aberturas cada: mediana de 28,3 ms na `main` e 28,6 ms na branch (**+0,9%**); nos 10% mais rápidos, 22,3 e 23,0 ms (+3,3%). O limite é 10%.

**Memória:** abrir o jogo, criar a equipe e fechar, 15 vezes seguidas, não deixa nenhum objeto a mais, como na `main`. As partes se chamam entre si, mas não se prendem umas às outras.

## 6. Testes

28 testes novos, em cinco arquivos `test_dev027a_*`. **Mutações, em cópias descartáveis: 24, todas detectadas.** Cobrem os 21 itens da §6 da especificação que são desta parte (M1 a M11, M19 a M24 e M26 a M29), com duas variantes para o voltar (M6) e para a posição (M7 e M8). As demais são da parte 1.

**Testes adaptados.** Muda só o caminho de acesso ou a lista exata de arquivos; nenhuma verificação saiu:
- acesso às partes: DEV-007 (`c01`, `t02` a `t07`), DEV-008 (`c01_c04`, `c05_c06`), DEV-009 `t06`, DEV-012 `t14`, DEV-026A `t01` e `t08`, e a prévia do aplicativo;
- listas exatas: `dev003_t10`, `dev006_t08`, `dev009_t07`, `t11_scope` (os 15 arquivos de `localization/modules/`) e `dev027a_p1_scope`;
- chaves novas: `dev017_t06`, `dev018_t05`, `dev020_t05`, `dev022_t05`, `dev023_t11` e `pend_015_03`;
- **reforçados:** `dev008_t05` procura salvamento automático em toda a pasta `ui/composition/`, e `dev009_t04` confere a paridade dos fragmentos.

**Fora da lista da §3:** `tools/diagnostics/save_probe.gd`, ferramenta da DEV-026A, monta o Início direto e precisou de duas linhas para a nova assinatura. Sem isso, o teste de desempenho dela não abre.

## 7. Pendências

Nenhuma nova. Seguem abertas:
- **PEND-027A1-01** (nome repetido já é barrado pelo validador): decisão do criador.
- **PEND-027A1-02** (abas fixas dentro da estrutura das telas): nenhuma aba foi ligada aqui. Fica para a primeira entrega com abas.
- PEND-027A-03 a 05, conforme a especificação.

## 8. Revisão complementar

CCGS 1.3.0: nenhum arquivo do pacote lido, porque o zip está indisponível nesta sessão (limitação registrada). Usado o `code-review` próprio do Claude Code sobre a diferença inteira, que apontou dois problemas, **os dois corrigidos:**

| Achado | Correção |
| --- | --- |
| A lista exata de `localization/` em `t11_scope` não tinha os fragmentos, e a suíte reprovava | Os 15 arquivos entraram, um a um |
| Se a leitura dos nomes falhasse ao abrir o Início, "Tentar novamente" não a repetia, e os painéis mostrariam "—" | A moldura lê os nomes também ao tentar de novo; teste novo |

| Eixo (revisão própria) | Resultado |
| --- | --- |
| `code-review` | Diferença relida contra as §§4.1 a 4.3 e 4.7; dono único e ciclos conferidos por teste |
| `godot-gdscript-specialist` | Campos novos com tipo; `RefCounted` só onde os testes injetam dublês |
| `localize` | Paridade, marcadores e dono único conferidos na montagem e por teste |
| `ux-review` | Voltar, foco e confirmação conforme a VISUAL-020 §5.3 |
| `perf-profile` | §5 |
| `engine-reference/godot` | Comportamento conferido por teste no 4.7.2-stable; nenhuma API nova |
