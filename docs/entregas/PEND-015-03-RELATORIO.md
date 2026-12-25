# PEND-015-03 — Relatório de entrega: a tela Início depois do primeiro recebimento

Status: **aguardando auditoria (FEM-CCH)** | Alvo: v0.2.0 | Data: 25/12/2026
Branch: `dev/pend-015-03` | Base: `dev/015-comercial` @ `ccf4877` (PR #150, ainda aberto) | Executor: FEM-CCD (Claude Code)
Origem: [DEV-015-RELATORIO §10](DEV-015-RELATORIO.md)

> Este PR depende do #150 e só pode ser integrado depois dele. Se o criador escolher o #152, que implementa a mesma DEV-015, a correção precisa ser levada para lá.

## 1. Resultado

A tela Início carrega depois da transmissão e do patrocínio, e o livro-caixa mostra os dois: "6. Transmissão — US$ 2.000.000", "7. Patrocínio — US$ 1.160.000" ([captura](evidencias/PEND-015-03-inicio-depois-do-recebimento-1280x720.png)).

**O defeito também atingia o cartão do slot**, que usa a mesma consulta: a partida salva depois do primeiro recebimento aparecia sem nome, categoria e data. Também está corrigido.

Nenhuma regra de jogo, valor, estado ou formato de save muda.

## 2. Causa e correção

`career:get_overview` só dava nome a lançamentos do investidor e das instalações, e recusava a consulta inteira diante de qualquer outro. A transmissão cita a equipe, e o patrocínio cita o contrato.

| Arquivo | Mudança |
| --- | --- |
| `core/domain/career/career_overview.gd` | Referência sem nome no catálogo sai com nome vazio. Só é recusada a que a própria carreira recusaria, pela regra que já existe (`is_ledger_reference`) |
| `ui/screens/manager_home/manager_home_screen.gd` | Sem nome, a linha mostra o tipo do lançamento |
| `localization/pt_br.gd`, `en.gd` | Nome dos dez tipos da tabela `ledger_kinds.gd` |
| `docs/ESTADO-DA-CARREIRA.md` §9 | Contrato da consulta |

Os textos cobrem os dez tipos, e não só os dois de hoje, para a tela não mostrar linha sem nome quando a manutenção ou os salários começarem. São textos novos: peço conferência.

## 3. Provas

`test_pend015_03_overview` (novo, 5 testes), com os módulos e o catálogo de produção: consulta depois de cada recebimento e depois de reabrir o save; tela em pt-BR e en; cartão do slot; toda referência que a carreira aceita e sete que ela recusa; texto para cada tipo.

- **Sem a correção**, os cinco falham, com `unknown_reference` em `state.finance.ledger`.
- **Mutações:** cinco, todas detectadas. Na primeira rodada, "mostrar sempre o tipo" passou, e o teste da tela ganhou a conferência dos nomes da criação.

| Verificação | #150 | Com a correção |
| --- | --- | --- |
| Arquivos de teste | 131 | 132 |
| Testes | 775 | 780, todos aprovados |
| Asserções | 21.115 | 21.173 |
| Erros fora de testes / avisos | 0 / 0 | 0 / 0 |

Importação, smoke, catálogos e PCK também passaram (`tools/run_tests.sh` completo, local). Os números do #150 são os do relatório dele. Nenhum teste existente foi alterado.

## 4. Revisão complementar

CCGS 1.3.0: nenhum arquivo do pacote lido, porque o zip está indisponível nesta sessão (limitação registrada). Revisão própria nos eixos do CLAUDE.md:

| Eixo | Resultado |
| --- | --- |
| `code-review` | Reusa a regra de referência do razão, sem segunda lista para manter |
| `localize`, `ux-review` | Mesmas chaves nos dois idiomas; captura conferida |
| `godot-gdscript-specialist`, `engine-reference/godot` | Função continua pura e tipada; nenhuma API nova do motor |

## 5. Limites e pendências

- **PEND-015-04 (nova, para decisão do criador): textos e lista da tela Início.** "Livro-caixa inicial", "Finanças iniciais" e "Nenhum tempo passa nesta versão" deixam de ser verdade quando o tempo andar, e a lista mostra todos os lançamentos, sem limite. O patrocínio também não diz a marca, só o tipo. Convém resolver na entrega que puser o turno na tela.
- **TD-04** continua aberta só para a categoria: outra categoria ainda devolve `unknown_reference`.
