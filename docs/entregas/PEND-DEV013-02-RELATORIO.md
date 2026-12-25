# PEND-DEV013-02 — Relatório de entrega: oscilação do teste de itens guardados nas seções

Status: **aguardando auditoria (FEM-CCH)** | Alvo: v0.2.0 | Data: 24/12/2026
Branch: `dev/pend-dev013-02` | Base: `main` @ `6f9b0a2` | Executor: FEM-CCD (Claude Code)
Autorização: criador, 24/12/2026 | Origem: auditoria do PR nº 144 (1.023 ms contra a meta de 1.000 ms, uma vez)

**Sobre o ID.** O [DEV-013-RELATORIO](DEV-013-RELATORIO.md) já usa PEND-DEV013-02 para outro assunto, um ajuste documental. Aqui o ID é o da auditoria do PR nº 144. Do ajuste original, só falta citar `sim_instant.gd` e `application/time/` em `core/README.md`; não foi tratado nesta entrega.

## 1. Resultado

A oscilação vem da máquina, não do jogo. O teste passa a valer pela **menor de até cinco medições**, e a meta continua em **1.000 ms**. Só o arquivo do teste mudou; nenhum código do jogo.

A mediana, sugerida na auditoria, foi medida e quase não ajuda (§3).

## 2. Causa

Dez execuções antes da mudança, um processo por vez, sempre com 7 passos e 420 itens:

| | Medições (ms) | Mínimo | Mediana | Máximo |
| --- | --- | ---: | ---: | ---: |
| Contêiner | 691, 372, 439, 580, 550, 539, 614, 331, 330, 493 | 330 | 516 | 691 |
| CI, 20 execuções recentes de PRs e `main` | — | 215 | 306 | 398 |

Os 1.023 ms não se repetiram: o máximo em todas as medições desta entrega, sem alterar o núcleo, foi 893 ms, com quatro processos juntos.

1. **Mesmo processo, mesmo trabalho:** seis repetições deram de 329 a 827 ms.
2. **Não é fila nem disputa visível:** o tempo de CPU é igual ao de parede, sem espera e sem `steal`. A CPU virtual executa mais devagar por alguns segundos. Por isso medir tempo de CPU não resolveria.
3. **Uma carga fixa oscila junto:** copiar sempre os mesmos dados, sem passar pelo núcleo, tem correlação de 0,95 com o tempo do turno (25 medições; 0,91 em 60 com quatro processos).

A margem é pequena porque o cenário é quase todo cópia e comparação das listas guardadas: 42 cópias e 21 comparações por turno.

## 3. Alternativas

Janelas seguidas sobre 85 medições, com a máquina livre e com quatro processos:

| Regra | Máximo (ms) | Passa de 1,2 × a mediana geral |
| --- | ---: | ---: |
| Uma medição (como era) | 821 | 11% |
| Mediana de 5 | 806 | 9% |
| Mediana de 9 | 765 | 11% |
| **Menor de 5** | **738** | **0%** |

A mediana falha porque a fase lenta dura vários segundos e cobre a maioria das medições seguidas.

| Outra opção | Por que não |
| --- | --- |
| Aumentar a meta | Afrouxa sem motivo: o custo do código não subiu |
| Guardar os bytes já comparados no núcleo | Protótipo: cerca de 14% de ganho; não compensa o estado a mais |
| Consulta recebe a seção por referência | Protótipo, somada à anterior: cerca de 37% de ganho, mas **muda contrato**. Ver PEND-DEV013-04 |

Ganhos medidos em 15 turnos por versão, intercaladas, e divididos pela carga fixa da §2 para descontar a oscilação.

## 4. A mudança e por que não afrouxa a meta

O trabalho é idêntico em toda medição, e a máquina só soma tempo. A menor medição é, então, a mais próxima do custo do código, que é o que a meta limita. O teste reprova quando **nenhuma** das cinco cabe em 1.000 ms.

Ele para na primeira que couber, porque as seguintes não mudariam o resultado: no caso normal, continua sendo uma medição só. Cada uma sai no log, inclusive as que passaram da meta.

**O que se perde:** um custo muito perto da meta, que antes reprovava às vezes, agora tende a passar. Mutações no núcleo, em cópia descartável, com cópias extras da seção a cada visão:

| Cópias extras | Medições (ms) | Resultado em duas rodadas |
| ---: | --- | --- |
| 0 | 335 e 339 | aprova, aprova |
| 4 | 894 a 1.218 | reprova, aprova |
| 8 | 1.500 a 2.515 | reprova, reprova |
| 16 | 2.250 a 3.087 | reprova, reprova |

## 5. Verificação

Dez execuções depois da mudança: 322, 364, 339, 332, 510, 445, 351, 538, 332 e 323 ms. Todas passaram na primeira medição. Os tempos menores que os da §2 são da máquina, não da mudança.

| Verificação | `main` @ `6f9b0a2` | Entrega |
| --- | --- | --- |
| Arquivos de teste | 123 | 123 |
| Testes | 731, todos aprovados | 731, todos aprovados |
| Asserções | 19.929 | 19.929 |
| Erros fora de testes / avisos | 0 / 0 | 0 / 0 |

Localmente, a suíte rodou em três partes paralelas; importação, smoke, catálogos, PCK e validador de arte também passaram. Os testes das ferramentas Android ficam para o CI.

## 6. Revisão complementar

CCGS 1.3.0: nenhum arquivo do pacote lido, porque o zip está indisponível nesta sessão (limitação registrada). Revisão própria nos eixos do CLAUDE.md:

| Eixo | Resultado |
| --- | --- |
| `code-review` | Conteúdo do turno conferido em toda medição, não só na que vale; carreira nova a cada uma |
| `godot-gdscript-specialist` | Tipos explícitos; nenhuma API nova |
| `perf-profile` | §§2 e 3 |
| `engine-reference/godot` | Não aplicável: nenhuma API do motor nova |

## 7. Pendências

| ID | Achado | Proposta |
| --- | --- | --- |
| PEND-DEV013-04 | Cada consulta entre módulos recebe uma cópia da seção inteira. Entregar por referência, somente leitura, como a PERF-014 fez com o razão, reduz bastante este turno (37% no protótipo da §3, que inclui também a outra mudança) | Decisão do criador: quem escrever na seção dentro de uma consulta passa a ter erro do motor |
| PEND-DEV013-05 | `test_perf014_t01` e `test_dev014_t11` também decidem por uma medição só. Hoje têm folga (até 239 ms no CI no primeiro; 286 e 419 ms em contêineres no segundo) | Aplicar a mesma regra se algum oscilar |
