# PERF-TESTS-01 — Relatório de entrega: testes de desempenho que decidiam com uma medição só

Status: **parecer favorável (FEM-CCH) em `9506adf`; aguarda autorização do criador** | Alvo: v0.2.0 | Data: 25/12/2026
Branch: `dev/perf-tests-01` | Base: `main` @ `7eac39c` | Executor: FEM-CCD (Claude Code)
Autorização: criador, 25/12/2026 | Origem: conferência do PR nº 154 e PEND-DEV013-05 ([PEND-DEV013-02-RELATORIO](PEND-DEV013-02-RELATORIO.md) §7), encerrada aqui

## 1. Resultado

Quatro testes passam a valer pela **menor de até cinco medições**, com a meta de **1.000 ms** mantida. É a regra da PEND-DEV013-02, pela mesma causa: a máquina fica mais lenta por alguns segundos, e isso só soma tempo. Só arquivos de teste mudaram; nenhum código do jogo e nenhum teste a mais ou a menos.

| Teste | Uma medição é | Sem atraso |
| --- | --- | ---: |
| `test_dev014_t11`, turno de 9 passos | o turno, numa carreira nova | 329 ms |
| `test_perf014_t01`, razão de 5.000 | o turno, numa carreira nova | 241 ms |
| `test_dev013_t13`, itens espalhados no ano | o pior turno de uma temporada inteira | 55 ms |
| `test_dev013_t13`, itens no dia 1 de cada mês | o pior turno de uma temporada inteira | 25 ms |

- O teste para na primeira medição que couber na meta, então o caso normal continua com uma só.
- O conteúdo do turno é conferido em toda medição, e todas saem no log.
- O turno de 47 passos da DEV-014 continua só registrado, sem meta.
- `test_dev015_t11` só registra tempos. `test_dev017_t11` já usa a regra desde o PR nº 154.

## 2. Mutações

Em cópias descartáveis:

| Atraso acrescentado | Teste | Medições (ms) | Resultado |
| --- | --- | --- | --- |
| 900 ms em todo turno (`turn_service.gd`) | `dev014_t11` | 1.222 a 1.260, cinco | **reprovado** |
| | `perf014_t01` | 1.143 a 1.153, cinco | **reprovado** |
| 1.100 ms no turno de 1º de janeiro (`turn_service.gd`) | `dev013_t13`, espalhada | 1.112 a 1.116, cinco | **reprovado** |
| | `dev013_t13`, dia 1 | 1.126 a 1.131, cinco | **reprovado** |
| | `dev013_t13`, itens na seção | 1.544 a 1.593, cinco | **reprovado** |
| 1.100 ms só na primeira medição, como a oscilação | os cinco acima | a primeira acima de 1.100, a segunda de 26 a 441 | aprovados; a medição única reprovaria |

Na temporada inteira, o atraso fica num turno só, que se repete em toda medição: atrasar os 503 turnos levaria dezenas de minutos e mediria o mesmo.

**O que se perde**, como na PEND-DEV013-02: um custo muito perto da meta, que antes reprovava às vezes, tende a passar.

## 3. Verificação

CI do GitHub suspenso por custo (OPS-CI-02). A suíte local é rodada no último commit, e o SHA e o resumo ficam no PR.

## 4. Revisão complementar

CCGS 1.3.0: nenhum arquivo do pacote lido, porque o zip está indisponível nesta sessão (limitação registrada). Revisão própria nos eixos do CLAUDE.md:

| Eixo | Resultado |
| --- | --- |
| `code-review` | Carreira nova a cada medição, preparada fora do tempo medido; erro na temporada interrompe as repetições e reprova |
| `godot-gdscript-specialist` | Tipos explícitos; nenhuma API nova |
| `perf-profile` | §§1 e 2 |
| `engine-reference/godot` | Não aplicável: nenhuma API do motor nova |
