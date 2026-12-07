# LAB-005 — Motor experimental de calendário e eventos

O protótipo executa turnos gerenciais de 72 horas simuladas e para exatamente no primeiro evento que exige intervenção. Vencimentos, conclusões de atividades e sessões passam pelo mesmo relógio int64 em segundos. Dez trajetórias com cinco sementes pareadas validaram 1.000 temporadas, 456.390 eventos, 120.500 gates e 72.000 GPs sintéticos. O protótipo fica isolado em `tests/experiments/calendar_engine/`.

## Base e escopo

- Base normativa da especificação: `main` em `409c82796ddea0643a30f2da609c22ea7f64e2e1` (DEV-005).
- Base da branch `lab/005-calendar-engine`: `docs/lab-005-spec` em `525943307023b7e5772c02b8f52f833771d59983`.
- `main` na verificação de compatibilidade: `f4955ad62df015ceda039306d88f4cea7e26523b`. A suíte experimental também passou sobre uma cópia destacada dessa base.
- A implementação reutiliza `Result`, a aritmética verificada `Int64` e uma instância semeada do RNG PM48271 por geração de calendário. A geração ocorre fora das transações do motor. Foram usados como referência o GDD, o registro de decisões, o estado da carreira DEV-005, o plano de desenvolvimento e a [especificação do laboratório](LAB-005.md).

## Regras e convenções do experimento

| Requisito da especificação | Implementação e convenção |
| --- | --- |
| Calendário de carreira | Temporada começa em 1º de janeiro. Fevereiro tem 28 dias. A data lógica é calculada a partir do instante inteiro, sem relógio do dispositivo. |
| Pré-temporada e fase esportiva | Janeiro e fevereiro sem GPs. Há 24 GPs de março a dezembro por categoria, em agendas de 48 pistas sintéticas compartilháveis. A cada cinco temporadas a ordem é revista usando o catálogo fixo. |
| Fim de semana | Quinta 09:00 preparação. Sexta 11:00 e 15:00 treinos de 35 min. Sábado 14:00 classificação com fases de 18, 15 e 12 min. Domingo 14:00 corrida. O ano lógico sempre reinicia com 1º de janeiro em uma segunda-feira. A hora local da pista é o mesmo valor numérico no relógio gerencial. Fixtures noturnas usam 20:00, intervalos da quali duram 7 min cada, corrida dura 90 min e preparação é um gate instantâneo. Esses horários noturnos, intervalos e durações são dados de teste. |
| Gates e relógio | As sessões da categoria ativa bloqueiam. Outras categorias registram eventos automáticos. A confirmação é comando separado. Após o gate, a próxima chamada começa um turno novo de 72 h, conforme hipótese do laboratório. O runner usa um intervalo truncado apenas para ler a virada anual sem passar do ponto de medição. |
| Sessões e saves | A fase ativa ou pausada veda save manual. Pausar e retomar mantém o instante. A conclusão recebe a duração explícita da fixture, processa automáticos vencidos nesse intervalo e emite sinal de autosave somente após corrida da categoria ativa. Um gate dentro da janela da sessão inviabiliza sua abertura. Um gate no instante final espera o próximo comando gerencial. |
| Obrigação e anual | O vencimento agenda verificação em exatamente 90 dias. Quitação no mesmo segundo precede essa verificação. Quitação tardia encerra a obrigação, preservando o histórico de supervisão. Obrigações são tokens fictícios. O fechamento ordena classificação, premiações, multas, bônus, envelhecimento, transições, contratos e abertura. Na mesma fronteira o fechamento precede os eventos da nova temporada. O anúncio é no último dia da quinta e a aplicação na abertura da sexta, com repetição quinquenal. |
| Atividades | Implantadas como intervalos de início, conclusão ou cancelamento. Cada recurso sintético admite uma atividade por vez. Montagem prévia é a única atividade aceita antes do calendário e o relógio ainda fica parado. Nenhuma hipótese de capacidade, custos ou ganhos é aplicada à carreira. |

Para resolver coincidências, usa-se `(instante, prioridade, ID)`. Conclusão, vencimento, quitação, recuperação e a sequência anual precedem as demais rotinas e gates. Gates simultâneos são resolvidos um a um; um comando processa o próximo gate ainda no mesmo segundo. A agenda recusa inserção retroativa em relação ao último evento efetivado. O gate anual e os ajustes de volume das cargas são fixtures.

## Algoritmo e integridade

A agenda é um vetor ordenado com cursor. Inserir um lote de `M` eventos reordena os `P` pendentes e o lote em O((P + M) log(P + M)); a travessia de `K` eventos custa O(K), além da cópia de trabalho das obrigações pendentes, limitada a 1.024. O progresso de uma atividade é calculado em O(1) pela diferença inteira entre início e o menor dos limites pertinentes. O custo por comando independe do número de atividades que apenas continuam em andamento.

O motor prepara o consumo da fila, as conclusões, as obrigações e as entradas de histórico antes do commit. Vencimento agenda uma verificação única, salvo se o lote trouxer explicitamente o prazo válido. Erros deixam relógio, atividades, fila, histórico e sinais intactos. O callback sintético cíclico e o limite de 2.048 eventos por segundo simulado exercitam a proteção transacional. A restauração reconstrói IDs, recursos, prazos, sinais e a fase a partir do histórico, valida a fila e copia o estado aceito. O snapshot cresce com o histórico; restaurar ou copiar seu conteúdo é linear no número de entradas, além do processamento de estruturas auxiliares. O SHA-256 nos CSVs é calculado sobre o JSON canônico de medição, enquanto a interface de restauração recebe um `Dictionary` com tipos inteiros preservados.

## Resultados

Cinco sementes (`91037`, `91039`, `91043`, `91049`, `91057`) usam as categorias ativas 1, 2, 3, 1 e 2, respectivamente. Cada par usa a mesma agenda esportiva nas duas cargas. A carga normal tem duas atividades e um automático adicional por mês; a de estresse, doze atividades, oito automáticos adicionais por mês e um gate anual. Todos os cenários executam as três agendas em cada temporada. Os cinco horizontes são checkpoints das mesmas dez trajetórias.

| Temporadas | Eventos normal / estresse | Gates normal / estresse | Turnos normal / estresse | Progresso acumulado (s) normal / estresse |
| ---: | ---: | ---: | ---: | ---: |
| 1 | 408 / 503 | 120 / 121 | 204 / 205 | 353.171 / 2.141.286 |
| 5 | 2.043 / 2.518 | 600 / 605 | 1.020 / 1.025 | 1.765.855 / 10.706.430 |
| 10 | 4.088 / 5.038 | 1.200 / 1.210 | 2.040 / 2.050 | 3.531.710 / 21.412.860 |
| 30 | 12.266 / 15.116 | 3.600 / 3.630 | 6.120 / 6.150 | 10.595.130 / 64.238.580 |
| 100 | 40.889 / 50.389 | 12.000 / 12.100 | 20.400 / 20.500 | 35.317.100 / 214.128.600 |

As contagens da tabela valem para cada semente. O progresso soma segundos de atividades, inclusive concorrentes. O conjunto tem 50 checkpoints, 204.500 turnos e zero falhas de contagem ou de integridade. Cada temporada tem 24 corridas por categoria e cada cenário restaurou seu snapshot final integralmente. Os maiores snapshots após 100 temporadas ficaram entre 6.517.390 e 6.517.515 bytes na carga normal e entre 7.600.962 e 7.601.087 bytes na carga de estresse.

### Medições de execução

- Ambiente: Linux 6.18.64 x86_64, AMD EPYC 9V74, 3 CPUs visíveis, cota cgroup de 2 CPUs e 8 GiB de memória, Godot headless 4.7.2 estável (`ed1daf0bf`), Python 3.12.14. Foram usadas somente a biblioteca padrão do Python e as ferramentas e APIs já disponíveis.
- A bateria levou 58,580 s de parede, com RSS máximo de 471.812 KiB medido no processo filho via `resource.getrusage`. O pico inclui snapshots, restauração, serialização, proteção de erros e buffers do Godot.
- A mediana dos percentis por temporada (p50/p95/p99), em microssegundos por comando, foi 19/30/63 no normal e 19/35/73 no estresse. Os máximos observados foram 3.990 e 2.760 µs. Mediu-se o avanço gerencial ou, separadamente, a resolução de um gate junto à conclusão da sessão quando aplicável. Fixture, serialização, escrita dos CSVs e restauração ficam fora dos percentis.
- Na comparação de um ano e 404 eventos, o cursor levou 9.679 µs. A referência por varredura levou 242.566 µs e visitou 396.964 posições candidatas. As contagens de eventos, os instantes, os sinais e o histórico coincidiram. Os métodos usam partições diferentes (72 h e 6 h), o que muda o número de chamadas. A referência usa a agenda normal sem obrigações e atividades para essa medição; os testes de partição cobrem vencimento e duração em separado.

[Evidência por cenário e horizonte](../../tests/experiments/calendar_engine/evidence/charts/horizontes.csv) · [Distribuição dos eventos](../../tests/experiments/calendar_engine/evidence/charts/eventos.svg) · [Latência](../../tests/experiments/calendar_engine/evidence/charts/latencia.svg) · [CSV de benchmark](../../tests/experiments/calendar_engine/evidence/full/timing.csv)

## Testes e reprodução

| Teste | Evidência |
| --- | --- |
| T01–T04 | Conversão, fevereiro, limites int64, gates, automáticos, ordem, ciclo, montagem prévia, concorrência, cancelamento e duração atravessando mês e ano. |
| T05–T08 | Fim de semana, agendas, saves, fechamento, 90 dias, quitações, conflitos, rollback, snapshots e isolamento. |
| T09 | Estado idêntico com partições de 72 h e 61 s no mesmo horizonte, referência de seleção independente e sete resultados adulterados deliberadamente (omissão de vencimento, avanço além de gate, duplicação, prioridade, overflow, pausa e progresso). O número de comandos e as medições de parede ficam fora da equivalência. |
| T10 | Cinco pares, cargas normal/estresse, todos os horizontes e as três categorias; restauração dos dez estados finais. O analista reconstruiu e conferiu cada linha de evento por receita independente. |
| T11 | Falha de criação, simulação de falha de escrita, arquivo de staging ausente e colisão no destino. O analista rejeitou sete adulterações de integridade e cobertura. Replay da semente 91037, nas duas cargas até a quinta temporada, produziu linhas idênticas byte a byte de `runs`, `seasons` e `events`. |
| T12 | Suíte oficial local: 298/298 testes e 4.801 asserções, smoke, 9 catálogos com 92 registros, dois PCKs Android e controle negativo do teto detectado pelo motivo esperado. Suíte experimental na branch e na `main` indicada: 10 métodos, 305 asserções e zero falhas em cada checkout. O resultado remoto do SHA do PR é publicado pelo [workflow tests](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/actions?query=branch%3Alab%2F005-calendar-engine). |

Na raiz do repositório, com Godot 4.7.2 no PATH, execute os comandos abaixo. Use um diretório pai novo para reproduzir a publicação.

```sh
lab=tests/experiments/calendar_engine
destino="$(mktemp -d)"
godot --headless --path . --script "$lab/run_lab.gd"
godot --headless --path . --script "$lab/run_lab.gd" -- --run "$destino/full"
godot --headless --path . --script "$lab/run_lab.gd" -- --replay "$destino/replay"
python3 "$lab/analyze.py" "$destino/full" --replay "$destino/replay" --graphs "$destino/charts"
tools/run_tests.sh
```

Os conjuntos `full` e `replay` foram publicados por renomeação do staging em seu diretório pai após fechar os CSVs e gerar `complete.json`. O manifesto verifica os bytes descomprimidos. Os logs integrais, CSVs brutos e gráficos ficam em [evidence](../../tests/experiments/calendar_engine/evidence/).

## Limitações e recomendações para 0.2.0

- O benchmark Linux cobre relógio, agenda, fixtures e histórico. As medições não estabelecem orçamento de CPU nem memória para Android. O crescimento do snapshot e o custo de ordenação por inserção devem ser medidos com volume real antes de escolher retenção de histórico ou outra estrutura de fila.
- Sessões são tratadas como um intervalo integral simulado no comando de conclusão. Pausa e retomada ocorrem no limite do comando. Uma integração futura com o motor esportivo pode receber durações confirmadas de cada trecho de sessão e deduplicar a emissão de sinais pelo ID.
- Recomenda-se explicitar no contrato de carreira as coincidências de gates e quitações, o limite do turno após confirmação, o tratamento de fins de ano, os horários locais e o significado do encerramento de uma obrigação sob supervisão. As fixtures atuais servem para testar essas escolhas.
- O snapshot é uma estrutura em memória e o JSON é somente representação de evidência. Projetar uma versão persistida exige codec int64, migração, política de armazenamento e recuperação próprios. O publicador cobre falhas de escrita e destinos preexistentes em execução de escritor único, sem garantias de durabilidade contra perda de energia ou coordenação entre processos concorrentes.
- O motor recebe eventos registrados pelo chamador e expõe avanço, confirmação, pausa, retomada, conclusão, consulta e snapshot. Definir portas de calendário, atividades, economia e sessões antes de integrar a lógica à carreira. A prova de conceito mantém decisões financeiras, desempenho de carros e regras oficiais fora da execução.
