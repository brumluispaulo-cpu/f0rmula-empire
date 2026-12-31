# DEV-028A — Relatório: funcionários e contratação

Status: **aguarda auditoria** | Alvo: v0.2.0 | Data: 31/12/2026
Branch: `dev/028a-funcionarios` | Base: `main` @ `bdbc3cd`, com a `main` @ `4397127` e depois @ `a9c1b88` mescladas em 31/12/2026 | Executor: FEM-CCD (Claude Code)
Autorização: criador, 30/12/2026 14:00 | Especificação: [`DEV-028A.md`](DEV-028A.md)

## 1. Resultado

Pessoas e Mercado estão abertos. O jogador vê a equipe, a folha e as vagas, procura por função, propõe salário e duração, acompanha as respostas e rescinde. Saves, versões de seção e catálogos não mudam.

**Fora desta entrega:** as equipes rivais (§4.7, T10, M23), porque a DEV-025A não estava na `main` quando ela foi feita; entrou depois. Como a especificação prevê, essa parte passa inteira à DEV-028B, sem linha vazia na tela.

| Critério | Situação | Prova |
| --- | --- | --- |
| A01 abas abertas e bloqueadas | Atendido | T08 |
| A02 ciclo completo pela tela | Atendido, por toque e por teclado, com save no meio | T04 |
| A03 valores iguais aos das consultas | Atendido | T07, T08 |
| A04 cotação muda, custo cotado igual ao cobrado | Atendido | T01, T04, T05 |
| A05 previsão com as pendentes | Atendido: 171 de 171 respostas previstas | T02 |
| A06 salário entre o pedido e 150%, avisos | Atendido | T05 |
| A07 motivo certo, na ordem | Atendido | T05 |
| A08 rescisão só depois de confirmar | Atendido | T06 |
| A09 90 e 30 dias; atalhos | Atendido | T07, T08 |
| A10 histórico, inclusive de quem saiu | Atendido | T03, T07 |
| A11 rivais | §4.7 inteira ausente (segunda opção do critério) | — |
| A12 estados, idiomas e tamanhos | Atendido | T11, T12, capturas |
| A13 importações, arquivos proibidos e saves | Atendido: nenhum arquivo proibido da §3 tem diferença; save igual ao dos mesmos comandos sem a tela | T04, verificador |
| A14 suíte completa | Link, SHA e RESUMO no PR | CI do GitHub, OPS-CI-03 |

## 2. Escolhas que a auditoria deve conferir

| Ponto | O que fiz | Por quê |
| --- | --- | --- |
| Campo do salário sem título | O nome foi para o limite: "Salário pedido, por mês: US$ 5.000" | Com o título, em 960 × 540 e texto grande, o motivo em duas linhas saía da primeira dobra |
| Voltar também na tela | Botão ao lado do nome, no detalhe, na função e na resposta | Quem não tem a tecla Voltar precisa de um caminho |
| Carreira encerrada | Bloqueia também a rescisão | A especificação só fala da proposta, mas o comando recusaria |
| Atalho para `""` com o Histórico aberto | Vai ao Quadro; menu e aba voltam à última seção | Tabela da §4.1 |
| "Este item não está mais disponível" no Mercado, sem atalho | Volta à lista da função da pessoa; por atalho, às funções | §4.1 define só o caso do atalho |
| Faixas 2 e 4 | "Faixa salarial 2", sem adjetivo | Só três tinham nome |
| Textos de faixa e atributos | Chaves novas `people.band_*` e `people.attributes_blocked`; as seis `people.staff.*` antigas ficam iguais e sem uso | A especificação pede "faixa salarial" e a versão 0.3.0, mas a DEV-027A trava os textos migrados |
| Funções comuns às duas áreas | Ficam em `staff_view.gd`, e Mercado as usa | A §3 fecha a lista de arquivos |

**Divergência da especificação:** a §6 prevê acrescentar `people:history` à lista de consultas conhecidas de `test_dev007_t09_architecture.gd`. Essa lista só tem consultas `career:*`; não havia linha a acrescentar, e o teste passa sem mudança.

## 3. Consultas

- `market:quote` aceita salário e duração, e prevê a resposta com as propostas pendentes na frente, usando a mesma regra da resposta. Chamada como antes, devolve os mesmos valores nos campos de antes.
- `people:history` é nova; `people:payroll` ganha `staffMonthlyCents`.
- Contratos em [`CONTRATOS-TECNICOS.md`](../CONTRATOS-TECNICOS.md) §18.4; navegação em [`NAVEGACAO.md`](../NAVEGACAO.md) §6.

## 4. Desempenho

Contêiner; vale a menor de até cinco medições, com dez funcionários e 12 propostas pedidas.

| Medida | Resultado | Meta |
| --- | ---: | ---: |
| Cotação | 3,3 ms | 20 ms |
| Abrir Pessoas | 23 ms | 100 ms |
| Abrir Mercado | 39 ms | 100 ms |

Com as 41 rivais, na carreira de produção (medição à parte, sem teste próprio): cotação 11,3 ms, Pessoas 36 ms e Mercado 58 ms. Na mesma hora, sem elas: 3,3, 30 e 54 ms.

## 5. Testes

62 testes novos, em 13 arquivos `test_dev028a_*`, e a fixture `tests/fixtures/ui/staff_lab.gd`.

**Mutações, em cópias descartáveis: 35, todas detectadas.** Cobrem M1 a M29, algumas com duas variantes; a M23 não se aplica, porque não há perfil de rival. Uma (M18, em Pessoas) estava mal escrita na primeira rodada; refeita, foi detectada sem mudar teste.

**Testes adaptados:**

| Teste | Mudança |
| --- | --- |
| `dev007_t04_t06`, `dev030a_t08`, `dev030a_t11` | Pessoas e Mercado saem da lista de áreas bloqueadas |
| `dev027a_t02_t05` | O painel dublê de Mercado declara que não tem abas |
| `dev027a_p1_scope` | **Reforçado na mescla:** a trava volta com a lista exata das telas que usam o seletor de seções e o de valor (Empresa, Pessoas e Mercado) |
| `dev027a_t10`, `reason_table.gd` | **Reforçado:** `amount_not_positive` e `salary_out_of_range` também provocados pela cotação |

**Mescla da `main` (DEV-027B e OPS-CI-03), 31/12/2026:** sete arquivos em conflito, resolvidos com Empresa, Pessoas e Mercado abertos ao mesmo tempo. Nenhum código de tela mudou, só o registro de áreas. Dois testes, sem conflito de texto, contavam com a outra área fechada:

| Teste | Mudança |
| --- | --- |
| `dev030a_t08`, faixa de área bloqueada | Usa Garagem, que continua fechada, no lugar de Pessoas |
| `dev028a_t08`, função sem vaga | **Reforçado:** o atalho agora é seguido até Empresa / Instalações, e abre a instalação certa; o caso de destino fechado continua coberto |

**Mescla da `main` com a DEV-025A, 31/12/2026:** três arquivos em conflito, com as duas partes mantidas. A seção `people` passou a guardar também os contratos das 41 rivais, e por isso `people:payroll` percorre só `_own(view)`. O teste novo `test_dev028a_t14_rivals.gd`, com a produção inteira e as rivais nascidas, prova:

- `monthlyCents`, `staffMonthlyCents`, `byKind` e departamentos só com os contratos do jogador;
- `people:history` sem linha das rivais, por tipo e por pessoa contratada por elas;
- pessoa de rival fora dos livres e da cotação.

Duas mutações, ambas detectadas: a folha percorrendo a seção inteira e o histórico sem o filtro de equipe. As montagens de teste desta entrega usam `people_lab.gd`, que já traz `P.alone(...)` da `main`; não havia outra a trocar.

**Suíte completa local, antes das mesclas:** a primeira rodada, no commit `046d2b1`, teve 1 reprovação em 1.388 testes. Esta entrega havia reescrito os seis textos acima. Os originais voltaram, e a trava não mudou. A rodada depois das mesclas é a do CI do GitHub, no PR.

## 6. Capturas

[`evidencias/DEV-028A/`](evidencias/DEV-028A/): 16 imagens por combinação, em 960 × 540, com texto normal e grande, nos dois idiomas (64 no total). Carreiras sintéticas dos testes. O perfil de rival não tem captura, porque não existe.

## 7. Pendências

| ID | Situação |
| --- | --- |
| PEND-028A-01 | **Resolvida:** as três bases estavam na `main` |
| PEND-021C-01 | **Parte de funcionários resolvida;** a de pilotos fica na DEV-028B |
| PEND-028A-02 | Aberta: aviso "nenhuma outra equipe disputa esta pessoa" sai com a DEV-025B |
| PEND-028A-03 | Aberta: troca de uma pessoa por outra numa confirmação só |
| PEND-028A-04 | Aberta: o comando aceita mais propostas do que vagas; a tela evita o caso |
| **PEND-028A-05** | **Nova:** seis textos `people.staff.*` ficaram sem uso; retirá-los muda a trava de `test_dev027a_t06_t07_fragments.gd`, e isso pede autorização |
| §4.7, equipes rivais | Passa à DEV-028B |

## 8. Revisão complementar

CCGS 1.3.0: nenhum arquivo do pacote lido, porque o zip está indisponível nesta sessão (limitação registrada). Revisão própria, relendo a diferença inteira:

| Eixo | Resultado |
| --- | --- |
| `code-review` | Relida contra as §§4.1 a 4.8. Corrigido: rescindir ficava liberado com a carreira encerrada, e o comando recusava |
| `ux-review` | Capturas vistas nos dois idiomas. Corrigidos: motivo longo fora da primeira dobra com texto grande; o atalho para Propostas punha o foco em Funcionários |
| `localize` | Mesmas chaves e marcadores nos dois idiomas; nenhum código interno à vista (T12) |
| `perf-profile` | §4 |
| `godot-gdscript-specialist` | Tipos nos campos novos; constantes sem uso retiradas |
| `engine-reference/godot` | Comportamento conferido por teste no 4.7.2-stable |
