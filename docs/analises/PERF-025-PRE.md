# PERF-025-PRE — Save e turno com o mundo de 42 equipes

**25/12/2026 · FEM-CCD · documental** · Autorização: criador, 25/12/2026 15:36, com o recurso `perf-profile`. Insumo para a DEV-025 (41 equipes rivais) e a DEV-026 (persistência). Investiga a PEND-PERF019-01 ([PERF-019](../entregas/PERF-019-RELATORIO.md) §8). Não altera regra, parâmetro nem código: tudo foi medido em protótipo descartável, fora do repositório.

## 1. Resposta

**Com o código atual, o mundo da 0.2.0 não cabe nas metas de tempo.** O tamanho do arquivo não é problema na abertura; o tempo de salvar, carregar e virar o mês é.

Volume médio (2.691 funcionários e 164 pilotos nas 41 rivais), 3 cópias no slot:

| | Meta | Hoje, sem rivais | Folha por pessoa | Folha agregada | Agregada, com as propostas |
| --- | ---: | ---: | ---: | ---: | ---: |
| Salvar | 2 s | 1,2 s | **44,8 s** | **14,8 s** | **3,5 s**; 1,0 a 1,2 s trocando também o formato |
| Carregar | 3 s | 0,8 s | **26,4 s** | **8,9 s** | 2,2 s |
| Avançar sobre o dia 1 | 3 s | 0,03 s | **8,6 s** | 3,0 s | 0,5 s |
| Avançar sem vencimento | 3 s | 0,01 s | 0,7 s | 0,2 s | 0,2 s |
| Memória estática, pico | 600 MB | 63 MB | **783 MB** | 298 MB | 327 MB |
| Arquivo, 1 cópia | — | 0,01 MB | 0,53 MB | 0,23 MB | 0,25 MB |

Em negrito, acima da meta. Os tempos são de um **contêiner Linux, sem tela**. Um Android de 4 GB deve ser mais lento, em proporção que esta análise não mediu; "dentro da meta" aqui não garante o aparelho.

**Recomendações, em ordem de ganho:**

1. **Agregar a folha das rivais** por equipe e classe salarial (§5, R1). Decisão do criador, porque muda o detalhe do atraso parcial.
2. **Parar de restaurar a carreira várias vezes** ao salvar e carregar (§5, S1 e S2), antes da DEV-025. O valor de carregar da última coluna exige, na primeira carga após abrir o jogo, a mudança descrita em S2.
3. **Tratar a PEND-PERF019-01** com as cinco mudanças da §4: o turno de 9 passos da DEV-020 cai de 769 para 277 ms.
4. **Resumir o razão das rivais.** Com retenção completa e folha por pessoa, o save passa do limite de 64 MiB por volta da 12ª temporada (§6).

## 2. Como foi medido

- **Base:** `dev/019-020-pessoas-mercado` @ `024ac88` (PR nº 165), ainda não integrada (hoje em `ce842f5`), porque é onde existem funcionários, folha e mercado. A §3.3 traz também a `main` @ `4b5cc10`.
- **Protótipo:** um módulo sintético `rivals` com as 41 equipes. Ele chama as **regras reais**: pagamento, crédito, obrigações, empréstimos, inadimplência, razão e pessoas. Os pilotos seguem a forma da DEV-021+022 rev. 1.1 §4.1 (PR nº 164).
- **Ambiente:** Godot 4.7.2-stable, `--headless`, 4 CPUs, medições em série. Turnos: mediana de 3 a 7 repetições, salvo o volume cheio com folha por pessoa, medido uma vez. Salvar e carregar: uma medida por número de cópias.
- **Memória:** pico de memória estática do Godot no roteiro de medição, que guarda estruturas auxiliares. Serve para comparar, não é a RAM do jogo.

**O mundo**

- 42 equipes: 16 Bronze (com a do jogador), 14 Silver e 12 Gold.
- Por rival: 2 pilotos titulares e 2 reservas, 7 patrocínios, 1 empréstimo de 36 meses, manutenção mensal e 11 folhas (fevereiro a dezembro).
- Mercado: 105 funcionários e 30 pilotos livres.

**Suposições minhas.** A quantidade de funcionários depende de V2-B08, B10 e B11, ainda em aberto:

| Volume | Instalações das rivais | Funcionários | Obrigações, por pessoa | Obrigações, agregadas |
| --- | --- | ---: | ---: | ---: |
| Enxuto | Nível 1, sem centros | 533 | 8.569 | — |
| Médio | Nível 1, 3 ou 5 conforme a categoria; 2 centros de pesquisa | 2.691 | 32.307 | 2.255 |
| Cheio | O mesmo nível; 7 centros e centro de treinamento, todas as vagas | 5.826 | 66.792 | 2.255 |

**Fora da medida:** academia, decisões da IA administrativa, pesquisa e evolução. O custo real da DEV-025 será maior.

## 3. Resultados com o código atual

### 3.1 Tamanho, na abertura da temporada

| Mundo | Bruto | Comprimido | Obrigações | Pessoas e contratos |
| --- | ---: | ---: | ---: | ---: |
| Sem rivais | 0,09 MB | 0,01 MB | — | — |
| Enxuto, por pessoa | 3,92 MB | 0,22 MB | 2,6 MB | 0,5 MB |
| Médio, por pessoa | 12,87 MB | 0,53 MB | 9,7 MB | 2,2 MB |
| Cheio, por pessoa | 25,86 MB | 0,97 MB | 20,2 MB | 4,7 MB |
| Médio, agregada | 3,79 MB | 0,23 MB | 0,7 MB | 2,2 MB |
| Cheio, agregada | 6,35 MB | 0,34 MB | 0,7 MB | 4,7 MB |

- **As parcelas futuras de folha são três quartos do save** com folha por pessoa.
- Os pilotos pesam pouco: 0,23 MB para os 164.
- O tamanho comprimido é **otimista**: nomes e salários sintéticos se repetem mais que os reais.
- Limites do formato: 64 MiB bruto e 16 MiB comprimido.

### 3.2 Tempos

| Mundo | Salvar, slot vazio | Salvar, 3 cópias | Carregar, 3 cópias | Turno sem vencimento | Turno com o dia 1 |
| --- | ---: | ---: | ---: | ---: | ---: |
| Sem rivais | 0,6 s | 1,2 s | 0,8 s | 0,01 s | 0,03 s |
| Enxuto, por pessoa | não medido | não medido | não medido | 0,2 s | 3,0 s |
| Médio, por pessoa | 25,5 s | 44,8 s | 26,4 s | 0,7 s | 8,6 s |
| Cheio, por pessoa | não medido | não medido | não medido | 1,4 s | 16,8 s |
| Médio, agregada | 7,9 s | 14,8 s | 8,9 s | 0,2 s | 3,0 s |
| Cheio, agregada | 13,0 s | 24,2 s | 14,6 s | 0,4 s | 5,2 s |

Turno sem vencimento: 16/1, sem passos. Turno com o dia 1: de 30/1 a 2/2, com 4 passos. O turno de 9 passos da DEV-020 sobe de 0,77 para **4,4 s** com as rivais no volume médio, folha agregada; com R2 e P1 a P5 (§§4 e 5), fica em 0,45 s.

**Toda tela que mostra se há alterações não salvas também fica lenta.** Hoje ela captura e compara a carreira inteira. No volume médio, só a captura leva 2,4 s com folha por pessoa e 0,8 s com folha agregada, e a comparação custa outro tanto.

### 3.3 Por que salvar demora

Salvar com 3 cópias **restaura a carreira inteira seis vezes**: três para conferir as cópias do slot, uma para validar o candidato e duas para reler o que gravou. Carregar restaura quatro vezes. A contagem vem da leitura de `local_slot_store.gd`. Cada restauração valida tudo, e no volume médio custa 4,7 s (por pessoa) ou 2,2 s (agregada).

Além disso, cada restauração **relê o catálogo do disco**. Na `main`, com o save quase vazio, isso são 80 dos 158 ms; o jogo já gasta 0,9 s para salvar e 0,6 s para carregar com 3 cópias.

## 4. PEND-PERF019-01: o maior custo do turno

A pendência apontava a cópia e a comparação da seção devolvida e a conferência dos empréstimos contra o razão. Os dois custos se confirmam. No turno de 9 passos da DEV-020 (719 ms, sem rivais, instrumentado):

| Onde | Tempo | n |
| --- | ---: | ---: |
| Provar o estado a cada passo (`proves`) | 374 ms | 10 |
| — dos quais, validadores das seções | 285 ms | 70 |
| —— obrigações (`check_section`) | 85 ms | 10 |
| —— empréstimos (`Loans.check`) | 66 ms | 10 |
| —— pessoas e razão | 56 ms | 20 |
| Comparar e copiar a seção devolvida (`_merge_section`) | 149 ms | 46 |

As linhas com travessão estão contidas na linha de cima. **A causa comum:** cada passo recopia, recompara e revalida a seção inteira, mesmo quando mudou uma parcela.

**Propostas, acumuladas, no mesmo turno** (mediana de 7):

| | Mudança | Turno | Ganho |
| --- | --- | ---: | ---: |
| | Hoje | 769 ms | |
| P1 | O manipulador recebe a seção com cópia rasa. Na volta, o que é a mesma referência passa direto; só o novo é conferido e travado | 461 ms | −40% |
| P2 | O validador recebe a seção travada, sem cópia | 418 ms | −46% |
| P3 | Razão e empréstimos conferem só os lançamentos novos | 354 ms | −54% |
| P4 | Ordenar obrigações por uma chave inteira | 343 ms | −55% |
| P5 | Obrigações: se só saíram itens já aprovados, conferir apenas a data | **277 ms** | **−64%** |

- **O estado final é idêntico** (mesmo hash) em todas as combinações acima.
- **Folha grande do jogador** (248 contratos), turno com o dia 1: de 538 para 131 ms, com hash idêntico.
- **Rivais no volume médio:** de 8,6 para 2,6 s (por pessoa) e de 3,0 para 0,8 s (agregada), com hash idêntico.

**Prova com a suíte do jogo**, na cópia descartável com P1 a P5 ligadas (953 testes da base):

- **Na primeira execução, não passou:** 112 testes falharam e ela parou no limite de 1.200 s. As causas foram módulos fictícios dos testes que editam a seção por dentro, um descuido do protótipo com lançamento sem referência e a referência a um arquivo do protótipo.
- **Depois de ajustar cinco linhas dos módulos de teste** e os dois pontos do protótipo, **950 de 953 passam**, com a suíte dividida em três partes.
- **Os 3 restantes** são de `test_perf019_t01_query_section` e fixam justamente o contrato que P1 e P2 mudam: comando e validador com cópia livre.
- Nenhuma escrita proibida em módulo de produção apareceu.

**Riscos**

- **P1 e P2 mudam o contrato:** alterar um dado aninhado da seção passa a ser erro do motor, em comando e em validador, como a PERF-019 já fez nas consultas. Todo módulo precisa trocar, e não editar, o item.
- **P3 e P5 dependem de memória do que já foi aprovado.** No protótipo, ela é uma variável estática, o que não serve para produção: precisa pertencer à sessão e ser descartada ao carregar.
- **Restaurar um save deve continuar validando tudo.** P3 e P5 valem só durante a sessão; a SEC-020 trata do que hoje passa pela validação.

## 5. Propostas para o mundo e para o save

### Rivais (DEV-025)

| | Proposta | Efeito no volume médio | Risco |
| --- | --- | --- | --- |
| R1 | Folha agregada: uma parcela por mês, por equipe e classe salarial | Obrigações de 32.307 para 2.255; save bruto de 12,9 para 3,8 MB; dia 1 de 8,6 para 3,0 s | O atraso parcial passa a ser da classe, não da pessoa. **Decisão do criador** |
| R2 | Cada equipe em um campo próprio da seção; validar só a que mudou; guardar o próximo vencimento | Com R1 e P1 a P5, dia 1 de 0,8 para 0,5 s; por pessoa, de 2,6 para 1,7 s | Exige provar que equipe intocada é mesmo intocada |
| R3 | Razão das rivais resumido por mês e tipo | §6 | Perde o lançamento individual das rivais. **Decisão do criador** |

R2 muda a forma dos dados, então o hash não é comparável; a equivalência **não foi provada** no protótipo. Se a V2-B11 mantiver a visibilidade do GDD §8, o jogador não vê o detalhe que R1 e R3 eliminam.

### Save (DEV-026)

Volume médio, folha agregada, 3 cópias no slot:

| | Proposta | Salvar | Carregar |
| --- | --- | ---: | ---: |
| | Hoje | 14,8 s | 8,9 s |
| S1 | Abrir o catálogo uma vez só | sem ganho visível aqui; metade de cada restauração com o save quase vazio | idem |
| S2 | Não restaurar de novo cópia já conferida (mesmo SHA-256); reler a gravação por bytes, com uma decodificação | **3,5 s** | **2,2 s** |
| S3 | Trocar o codificador próprio por `var_to_bytes`, nativo do Godot | **1,0 a 1,2 s** | 1,6 a 2,3 s |

- **S2 no protótipo:** o reaproveitamento vale só para cópias já conferidas na mesma execução. Na **primeira carga após abrir o jogo** ele não ajuda, e o tempo continua o de hoje. Para chegar a 2,2 s também nesse caso, a lista de cópias deve conferir só cabeçalho e SHA-256 e restaurar apenas a escolhida. Consequência: uma cópia íntegra em bytes, mas recusada pela validação, só seria descoberta ao carregar.
- **S3 é uma estimativa:** mediu captura com validação, compressão, SHA-256, gravação e releitura de um arquivo, sem o protocolo de slots e cópias. Muda o formato do save, e a leitura de arquivo não confiável por `bytes_to_var` exige limites próprios de tamanho e profundidade.
- **S4, não medida como solução:** saber se há alterações não salvas por um número de sequência, em vez de capturar e comparar a cada tela.
- **No volume cheio**, mesmo com folha agregada, S2 fica em 5,4 s para salvar e 3,3 s para carregar. S3 fica entre 1,7 e 2,0 s e entre 2,6 e 3,9 s, no limite das metas.

## 6. Trinta temporadas

Extrapolação só do **razão das 41 rivais**, com lançamentos sintéticos no formato do save (cerca de 163 bytes brutos cada, igual ao medido no protótipo):

| Razão das rivais, retenção completa | Lançamentos | Bruto | Comprimido, 1 cópia | 3 cópias |
| --- | ---: | ---: | ---: | ---: |
| Folha por pessoa, médio | 1.033.200 | **161 MB** | 7,8 MB | 23 MB |
| Folha por pessoa, cheio | 2.154.960 | **336 MB** | **16,9 MB** | **51 MB** |
| Folha agregada | 73.800 | 11,5 MB | 0,4 MB | 1,2 MB |

- **O limite que estoura primeiro é o de 64 MiB brutos**, e não a meta de 50 MB: por volta da **12ª temporada** no volume médio e da **6ª** no cheio, só com o razão.
- Com R1, o razão cabe folgado. R3 passa a ser melhoria, e não necessidade.
- Não inclui histórico de pessoas, resultados de corrida nem mercado, que também crescem.

## 7. Decisões para o criador

| ID | Pergunta | Recomendação |
| --- | --- | --- |
| DP-01 | A folha das rivais pode ser uma parcela por equipe e classe salarial? | **Sim.** É a mudança de maior efeito, e o jogador continua com folha por pessoa |
| DP-02 | Autorizar uma entrega de núcleo com P1 a P5? | **Sim, antes da DEV-025**, com teste de equivalência por hash |
| DP-03 | Antecipar S1 e S2, hoje dentro da DEV-026? | **Sim, antes da DEV-025.** Sem isso, cada teste com 42 equipes espera dezenas de segundos |
| DP-04 | Trocar o formato do save (S3)? | **Decidir na DEV-026**, depois de medir S2 num aparelho |
| DP-05 | Quantos funcionários têm as rivais? | Fixar em V2-B08, B10 e B11. O volume médio só cabe nas metas com as propostas; o cheio fica no limite |

## 8. Pendências

| ID | Pendência | Encaminhamento |
| --- | --- | --- |
| PEND-PERF019-01 | Cópia, comparação e revalidação da seção a cada passo | **Investigada**; solução proposta na §4, aguarda DP-02 |
| PEND-PERF025-01 | Salvar restaura a carreira seis vezes, e carregar, quatro, relendo o catálogo em cada uma | DP-03 |
| PEND-PERF025-02 | "Alterações não salvas" captura e compara a carreira a cada tela | DEV-026, com S4 |
| PEND-PERF025-03 | Razão com retenção completa passa de 64 MiB antes de 30 temporadas | DP-01, ou R3 na DEV-025 |
| PEND-PERF025-04 | Nenhum tempo medido em aparelho Android | Próximo APK |

## 9. Revisão complementar

- **`perf-profile`:** recurso autorizado, mas **nenhum arquivo do pacote foi lido**, porque o zip CCGS está indisponível nesta sessão (limitação registrada). Revisão própria nesse eixo: metas da 029F, custo por função, medidas em série e conferência por hash.
- **Revisão documental:** `code-review` não aplicado, por não haver alteração de código. O protótipo não entra no repositório.
- **Correção durante o trabalho:** as primeiras medidas do turno com rivais, até 18,8 s, incluíam uma releitura do catálogo feita pelo próprio protótipo. Foram descartadas e refeitas; nenhuma aparece aqui.
