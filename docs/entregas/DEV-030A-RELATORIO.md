# DEV-030A — Relatório: Início e avanço do tempo

Status: **aguarda auditoria** | Alvo: v0.2.0 | Data: 27/12/2026
Branch: `dev/030a-inicio` | Base: `main` @ `17943c8` | Executor: FEM-CCD (Claude Code)
Autorização: criador, 27/12/2026, com a PEND-026A-04 | Especificação: [`DEV-030A.md`](DEV-030A.md) rev. 1.3

## 1. Resultado

O tempo agora avança pela tela: "Avançar 3 dias" e "Até o fim do mês", com um painel que mostra a data e, no mês, o botão "Parar". No fim, o Início diz por que parou, o que entrou e saiu e o que está pendente. Saves, versões de seção e catálogos não mudam.

A **PEND-026A-04 está resolvida:** com 13 mil lançamentos, carregar até o Início aparecer leva **2,03 s** (eram 3,96 s; meta de 3 s).

| Critério | Situação | Prova |
| --- | --- | --- |
| A01 "Avançar 3 dias" igual ao turno | Atendido: estado, sequência e RNG | T01, T06 |
| A02 "Até o fim do mês" | Atendido | T02, T06 |
| A03 parar, fechar e toque duplo | Atendido | T06 |
| A04 tela desenhada antes e entre os passos; trava | Atendido: 17 ações e 3 rotas recusadas durante o avanço | T06 |
| A05 resumo | Atendido: a conta fecha em um ano, com e sem caixa | T03, T06 |
| A06 pendências | Atendido | T04 |
| A07 Início | Atendido: cinco lançamentos, nenhum texto vencido, nenhuma `home.*` em `APP` | T08, `dev007_t05` |
| A08 moldura | Atendido: abas e faixa fixas; as outras cinco telas iguais às da `main` | T08, §5 |
| A09 situação do save | Atendido | T09 |
| A10 31/12 e fim de carreira | Atendido, na sessão e depois de restaurar | T10 |
| A11 estados, idiomas e tamanhos | Atendido | T11, capturas |
| A12 importações, arquivos proibidos e saves | Atendido: nenhum arquivo proibido da §3 tem diferença | Verificador, T01, T06 |
| A13 suíte local | SHA e RESUMO no PR | OPS-CI-02 |

## 2. Avanço

- **Regra do tempo intacta.** `TurnService.advance` passou a repetir `step()`, e a tela usa os mesmos passos, um por quadro. Os testes da DEV-013 não mudaram.
- **Trava única** em `app_context.advancing`. Só `time_flow.gd` a liga e desliga, também na falha.
- **Segundo plano:** o avanço para entre dois passos e continua na volta, sem perder nem repetir passo.
- **Fechar no meio:** o turno termina, e só então aparece a pergunta de saída.

## 3. Escolhas que a auditoria deve conferir

| Ponto | O que fiz | Por quê |
| --- | --- | --- |
| Códigos das abas de destino | `finances`, `contracts`, `facilities`, `staff`, `drivers` e `hiring` | A especificação dá os nomes em português, sem código. Estão em [`NAVEGACAO.md`](../NAVEGACAO.md) §6 para as próximas entregas |
| Linha de aba no registro | Campo novo `label`, a chave do texto | A moldura passou a desenhar as abas |
| Membros opcionais do painel | `tab_counts()`, `last_advance` e `version_of` | Quantidade no título da aba, resumo e "Chega na versão X" sem o painel conhecer a moldura |
| Pendência no Painel | Símbolo, título e nível; o detalhe (valor, dias, data) fica em Notificações | Em 960 × 540, na coluna estreita, o detalhe quebrava em quatro linhas |
| Aba bloqueada | O motivo aparece na faixa da moldura, e não embaixo das abas | `ui_tabs.gd` está fora da §3 |
| Últimas movimentações | Usa o nome do catálogo (instalação, investidor) ou, sem ele, o tipo | Regra da PEND-015-03 |

**Fora da lista da §3:** `ui/composition/localization_setup.gd`, com duas linhas para registrar o fragmento `home`. Sem elas, os textos não entram no jogo.

## 4. Desempenho

Contêiner, em série; vale a menor de até cinco medições.

| Medida | Resultado | Meta |
| --- | ---: | ---: |
| Carregar 13 mil lançamentos até o Início (PEND-026A-04) | 2,03 s | 3 s |
| Só carregar os dados, no mesmo save | 1,64 s | 3 s |
| Reler o Início com 355 lançamentos | 30 ms | 100 ms |
| Três meses em passos, contra `advance` | 375 ms contra 364 ms (+3%) | +10%; desde 31/12/2026, +10% ou +25 ms (decisão do criador, na DEV-025A) |

- `test_dev026a_t09` passa a medir `load_screen` também no save pesado.
- `career:get_overview` continua devolvendo o razão inteiro, porque mudá-la está fora da §3. A tela só usa os cinco últimos.
- **Avanço de um turno só:** as duas fotografias do resumo custam cerca de 3 ms por toque, além do turno.

## 5. Comparação das telas

O roteiro da DEV-027A percorreu a `main` de partida e a branch, em dois idiomas e cinco combinações de tamanho e texto: 120 telas. Compara posição, tamanho, textos, acessibilidade, ordem do foco e imagem.

- **100 telas iguais, sem nenhuma diferença:** menu (com e sem carreira), créditos, slots, quatro passos da criação e configurações.
- **20 diferentes, todas do Início,** que é a mudança pedida.
- Diferença interna, sem efeito na tela: a moldura comum tem dois contêineres novos para a região fixa.

## 6. Testes

74 testes novos, em 12 arquivos `test_dev030a_*`.

**Mutações, em cópias descartáveis: 54, todas detectadas.** Cobrem os 44 itens da especificação, alguns com mais de uma variante, e as duas correções da revisão. Na primeira rodada, oito passaram, e os testes foram reforçados:

| Item | O que faltava |
| --- | --- |
| M8, salvar durante o avanço | O teste lia um arquivo de save que não existe, e a comparação era vazia. Agora lê as duas cópias |
| M8, carregar durante o avanço | A navegação também recusava, e a troca desfeita não aparecia. Agora o teste vê a troca |
| M8, navegar durante o avanço | O defeito travava o teste em vez de reprovar |
| M12, M17 e M28 | Nada conferia na tela o motivo da recusa, caixa e teto separados e todos os motivos da parada |
| M35 | O teste não olhava nenhum item, porque nenhum estava desabilitado naquele passo |
| M30 | A mutação estava mal escrita; refeita, foi detectada sem mudar teste |

**Testes adaptados,** só no que a tela deixou de mostrar ou mudou de lugar:

| Teste | Mudança |
| --- | --- |
| `dev007_t04_t06`, `t05`, `t07` | Ordem do menu, bloqueado que responde, cinco lançamentos, linha do que falta |
| `dev008_t04_ui` | Forma curta da situação do save; o número da cópia é conferido no coordenador |
| `dev008_t05_t07` | **Reforçado:** lê também `time_flow.gd` e `advance_run.gd` |
| `dev009_t04` | Moeda no formato do idioma, sem prender o primeiro dígito |
| `pend_015_03` | Os cinco últimos lançamentos, do mais novo ao mais antigo |
| `dev026a_t09` | **Reforçado:** mede a tela no save pesado |
| `dev027a_t02_t05`, `t03` | Atalho com três argumentos, Início com aba, dono da trava e do resultado |
| `dev027a_p1_scope` | Saem da lista de "ainda não usados" abas, lista, carregamento e ícones |
| `dev003_t10`, `t11_scope`, `reason_table.gd` | Arquivos novos e o motivo técnico `unknown_mode` |

`dev007_t08_ui`, `dev007_c01_c03`, `dev008_t08_layout` e o T06 da DEV-027A, que a especificação previa mudar, passaram sem alteração.

## 7. Capturas

[`evidencias/DEV-030A/`](evidencias/DEV-030A/): nove estados em 960 × 540, com texto normal e grande, nos dois idiomas (36 imagens). Crise e encerrada usam a carreira sintética sem caixa da §4.3.

## 8. Pendências

| ID | Situação |
| --- | --- |
| PEND-015-04, PEND-026A-04, PEND-027A-01, PEND-027A-04 | **Resolvidas** |
| PEND-027A1-02 (abas fixas) | **Resolvida** pela região fixa |
| PEND-030A-02 | Aberta: tempo do turno no aparelho com rivais, DEV-030B |
| PEND-030A-03 | Aberta: pendências da academia (DEV-028C) e das rivais (DEV-030B) |
| PEND-030A-04 | Aberta: aviso de contrato "uma vez", quando houver notificação lida |
| **PEND-030A-05** | **Nova, para decisão do criador:** a suíte está perto do limite de 1.200 s da etapa de testes |

**PEND-030A-05.** Medidas lado a lado, a etapa de testes leva 1.021 s na `main` e 1.137 s nesta branch. Os testes que já existiam custam o mesmo nas duas (1.021 s e 1.024 s); a diferença são os 74 novos. Uma rodada oficial desta entrega foi cortada aos 1.200 s, sem nenhum teste reprovado. As próximas entregas vão estourar o limite. Saídas: aumentar `RUN_TIMEOUT_TESTS` no script ou rodar a etapa em partes paralelas. O script não foi alterado aqui, por estar fora da §3.

## 9. Revisão complementar

CCGS 1.3.0: nenhum arquivo do pacote lido, porque o zip está indisponível nesta sessão (limitação registrada). Usado o `code-review` próprio do Claude Code sobre a diferença inteira, que apontou dois problemas, **os dois corrigidos,** com teste:

| Achado | Correção |
| --- | --- |
| "Ver tudo" abria Notificações só com linhas bloqueadas, e o foco do teclado sumia | O foco vai para a aba aberta ou, sem abas, para o menu |
| Com a carreira bloqueada e o último save incerto, a pergunta de saída escondia a incerteza | A pergunta lê a incerteza direto, e não a situação mais forte |

| Eixo (revisão própria) | Resultado |
| --- | --- |
| `code-review` | Diferença relida contra as §§4.1 a 4.10; dono único da trava conferido por teste |
| `ux-review` | 36 capturas vistas; em 960 × 540 a pendência passou à forma compacta |
| `localize` | Paridade e dono único do fragmento `home` conferidos na montagem e por teste |
| `perf-profile` | §4 |
| `godot-gdscript-specialist` | Tipos nos campos novos; a espera do quadro só em `time_flow.gd` |
| `engine-reference/godot` | Comportamento conferido por teste no 4.7.2-stable |
