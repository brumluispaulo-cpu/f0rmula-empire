# LAB-001 — Laboratório do motor de corrida

Execução em 7 de dezembro de 2026. Base da branch `lab/001-race-engine` em `e3b5ee0534802e388028bf9e01b0cd9f89689012`.

A decisão **F1000-032B.04** autoriza um protótipo interno para validação técnica. O laboratório usa a seção 7 do [GDD consolidado](../GDD-CONSOLIDADO.md), a seção de simulação e continuidade da [arquitetura técnica](../ARQUITETURA-TECNICA.md), os [contratos técnicos](../CONTRATOS-TECNICOS.md) e o [registro de decisões](../REGISTRO-DE-DECISOES.md). A integração ao jogo depende de especificação definitiva e autorização.

## Decisões experimentais

- O relógio lógico existente avança em lotes de ticks de 500 ms. Dentro de cada lote, cada carro recebe exatamente uma chamada a `next_int` por tick em ordem crescente de ID. A única fonte aleatória é o `pm48271-v1` existente, usado por meio de `RandomSourcePort`. As operações do protótipo devolvem o `Result` do projeto.
- **Dados de teste.** O circuito tem 4.000 m, com limites de setor em 650, 1.550, 2.300, 3.100 e 4.000 m. De 1 a 32 carros partem a zero, com IDs consecutivos. Cada tick acrescenta de 25.000 a 35.000 mm por carro por amostragem uniforme inteira. O deslocamento é sintético e independe do setor, de outros carros e de atributos.
- **Convenções de teste.** A classificação ordena distância acumulada decrescente e usa o menor ID em caso de empate. O limite exato inicia o próximo setor. A linha completa uma volta e inicia o setor 1. Voltas, setor, posição e total de cruzamentos são derivados da distância na consulta. A simulação encerra no total de ticks solicitado.
- O snapshot em memória reúne versão do laboratório, distâncias em ordem de ID, relógio e RNG. A restauração valida os componentes em instâncias temporárias e confirma o conjunto de uma vez. O formato tem escopo local ao LAB-001.

## Reprodução

Da raiz do repositório com Godot 4.7.2:

```sh
godot --headless --path . --script res://tests/experiments/race_engine/run_lab.gd
godot --headless --path . --script res://tests/experiments/race_engine/run_lab.gd -- --benchmark 1
godot --headless --path . --script res://tests/experiments/race_engine/run_lab.gd -- --benchmark 100
```

O benchmark aceita de 1 a 100 corridas e imprime uma linha CSV por semente com tempos, carro líder, distância, voltas e estado final do RNG. No Linux, `XDG_DATA_HOME` e `XDG_CACHE_HOME` podem apontar para diretórios graváveis caso o ambiente restrinja a pasta do usuário.

## Validação automatizada

Cinco testes aprovados com 1.897 asserções. Os testes com 32 carros comparam distâncias, relógio, estado do RNG e classificação em três pontos de controle para a mesma semente e lotes de 1, 2, 4 e 8 ticks, incluindo o lote final incompleto. Também verificam uma semente diferente, retomada em outra instância, cópia defensiva, rejeição atômica de estados inválidos, pausa do relógio, limites exatos dos cinco setores, cruzamentos durante a execução, passagem pela linha e desempate.
A regressão do projeto, executada com `bash tools/run_tests.sh`, passou na importação headless, no smoke e nos 138 testes existentes, com 1.901 asserções e zero avisos no resumo do runner.

## Medições

Ambiente Cloud Linux 6.18.64 x86-64, AMD EPYC 9V74, cgroup com quota de 2 CPUs e limite de 8 GiB de RAM. Godot `4.7.2.stable.official.ed1daf0bf`, headless.

Cada corrida processou 32 carros em 10.800 ticks de 500 ms, ou 90 minutos simulados, em lotes de 8. A bateria foi sequencial em um único processo. O cronômetro monotônico do runner mede o laço de avanço e a consulta final de classificação separadamente. A configuração inicial, geração do snapshot final e impressão ficam fora dessas duas medições. O tempo de processo inclui a inicialização do Godot, a saída e o encerramento.

| Medida | Corrida isolada, semente 1001 | Bateria, sementes 1001–1100 |
| --- | ---: | ---: |
| Corridas concluídas | 1 | 100 |
| Atualizações de carro | 345.600 | 34.560.000 |
| Tempo de processo | 0,902 s | 54,291 s |
| Avanço acumulado | 572,994 ms | 54,040 s |
| Avanço mínimo / mediana / p95 / máximo | 572,994 ms | 504,226 / 529,561 / 607,578 / 847,887 ms |
| Classificação final, acumulada | 0,115 ms | 12,244 ms |
| Memória estática Godot no início / ao final | 25.325.537 / 25.326.009 bytes | 25.325.545 / 25.329.329 bytes |
| Pico de memória estática Godot | 26.984.136 bytes | 26.984.144 bytes |
| Pico de RSS do processo no Linux | 64.924 KiB | ≤ 64.924 KiB |

O p95 usa o posto arredondado para cima. A memória estática é a leitura do alocador do Godot para o processo. O coletor externo usou `getrusage(RUSAGE_CHILDREN)` no mesmo processo Python para as duas execuções. A leitura de RSS permaneceu em 64.924 KiB após a bateria, portanto esse valor é o limite superior para o pico da bateria.

A semente 1001 terminou com o carro 7 na liderança, 324.491.881 mm, 81 voltas e estado RNG 83.260.888 tanto na execução isolada quanto na bateria. Os líderes das 100 corridas percorreram entre 324.285.874 e 325.112.996 mm, todos com 81 voltas completas. Esses números caracterizam exclusivamente o cenário de teste.

## Limitações e recomendações técnicas

- O cenário mede deslocamento sintético e classificação sob consulta. A classificação é consultada uma vez por corrida no benchmark. Para estimar o custo com interface, medir uma cadência representativa de consultas e o custo de entrega dos dados à apresentação.
- O avanço concentrou o tempo medido. O laço combina chamadas ao RNG via `Result` e atualizações do vetor de distâncias. Perfilar esses componentes separadamente em um alvo representativo antes de otimizar. A leitura de memória cobre o processo inteiro e a comparação de início e fim cobre apenas uma execução da bateria.
- A evidência de determinismo é do Godot 4.7.2 neste Linux x86-64, com as sementes, lotes e pontos de controle testados. Repetir com replay de comandos, ordens de aplicação documentadas e alvos Android antes de avaliar o motor definitivo.
- O snapshot é apenas em memória. A geometria fixa, a classificação, os cruzamentos derivados e a variação de movimento são escolhas de laboratório. Temporização dentro do tick, disputa entre carros, regras esportivas, armazenamento e migrações ficam para a especificação definitiva.
