# SIM-ECO-004 · Diagnóstico da Bronze e das peças extras

**O principal motivo é a perda total de condição por desgaste durante a sessão.** Em A0, 34.198 das 39.034 ausências por sessão (87,6%) ocorreram sem quebra sorteada. Todas começaram a sessão decisiva com alguma peça abaixo de 4,55% de condição. A mediana da pior condição foi 1,27%. As outras 4.836 ausências vieram do risco mecânico de D31. A equipe não consegue substituir a peça entre sessões no fluxo atual.

**Decisão técnica.** D31 e D33 estão coerentes com as regras aprovadas. Não há correção inequívoca a aplicar. A decisão pendente é como administrar o risco de esgotamento e a reposição durante o fim de semana. Não foram alterados critérios de largada, parâmetros, compras, D39 ou regras da IA. O observador não altera resultados.

## O que os 3% medem

A base de 3% vale para 305 km com confiabilidade 50, condição mínima ≥30%, temperatura até 110 °C e agressividade 3. Em 190 km nominais de treino e classificação, a mesma referência dá 1 − 0,97^(190/305) ≈ 1,88%. O risco efetivo é 1 − exp(−h × km) por sessão. A probabilidade é aplicada à distância prevista antes de encurtar a sessão por quebra. A soma das probabilidades condicionais nas sessões iniciadas é a comparação adequada para o sorteio. A coluna base usa as mesmas exposições sem multiplicadores.

| Sessão | Carros que entraram | Quebras na base | Esperadas D31 | Sorteadas | Esgotamento sem sorteio antes da largada |
|---|---:|---:|---:|---:|---:|
| TL1 | 141.039 | 983,53 | 2.142,68 | 2.107 | 18.882 |
| TL2 | 120.050 | 834,44 | 1.666,56 | 1.693 | 10.798 |
| Classificação | 107.559 | 535,71 | 1.042,33 | 1.036 | 4.518 |
| Pré-largada | 368.648 | 2.353,68 | 4.851,56 | 4.836 | 34.198 |
| Corrida, para referência | 102.005 | 3.045,79 | 5.972,16 | 6.063 | — |

Em 266.046 das 368.648 sessões prévias, a condição mínima começou abaixo de 30%. Nesse grupo, 4.162 quebras sorteadas para 4.173,31 esperadas. Nas demais, 674 para 678,25. A diferença total fica em cerca de 0,23 desvio padrão pela soma de p(1−p), indicador descritivo. Em corrida, o número de sorteios positivos inclui possível sobreposição a incidentes. Não representa abandonos exclusivamente mecânicos.

O total de ausências por sessão é **27,68% das entradas no TL1**. Seria incompatível com tratar todas como sorteios de 3%. O código aplica a fórmula do §5.3 em [race.py](race.py), depois subtrai o desgaste do §4.3. Se qualquer unidade zera, interrompe a sessão e retorna sem largada. O GDD torna a unidade zerada inutilizável. A rotina de serviço acontece depois do evento e a D39 não implementa substituição interna. Essa sequência explica o excesso aparente. Não houve incremento do contador de incidentes antes da corrida, como exige D33. Dano novo por acidente, piloto ausente, falta inicial de componente e recusa de reparo tiveram zero casos como gatilho imediato da classe Sessão.

## Distribuição de ausências

Em cada sessão, os pares mostram desgaste / quebra sorteada. As contagens de caixa consideram todas as peças zeradas de cada carro.

| Anos | TL1 | TL2 | Classificação | Desgaste | Quebra | Total | Com caixa |
|---|---:|---:|---:|---:|---:|---:|---:|
| 1–5 | 520 / 105 | 458 / 89 | 268 / 38 | 1.246 | 232 | 1.478 | 1.477 |
| 6–30 | 5.279 / 542 | 2.704 / 438 | 1.072 / 256 | 9.055 | 1.236 | 10.291 | 10.240 |
| 31–100 | 13.083 / 1.460 | 7.636 / 1.166 | 3.178 / 742 | 23.897 | 3.368 | 27.265 | 27.168 |
| Total | 18.882 / 2.107 | 10.798 / 1.693 | 4.518 / 1.036 | 34.198 | 4.836 | 39.034 | 38.885 |

Na semente 530001 foram 16.963 por desgaste e 2.458 sorteadas. Na 530002, 17.235 e 2.378. Entre as 34.198 por desgaste, freios foram a peça principal em 7.699, asa dianteira em 4.931 e asa traseira em 3.190. Houve múltiplas peças zeradas em 10.164 ausências. Em 38.885 casos havia caixa para compra externa, em 149 faltava dinheiro. Com a margem do teto, 38.879 caberiam. Dinheiro para comprar não significa peça pronta no circuito.

## Por que o salto antecede as transportadoras

| Versão | Entradas TL1 | Largadas | Ausências por sessão | % das entradas | Caixa logística | Reparos / 14 mil km | Trocas / 14 mil km |
|---|---:|---:|---:|---:|---:|---:|---:|
| 302114e | 97.051 | 94.925 | 2.126 | 2,19% | 52.278 | 38,83 | 72,21 |
| 45ccb7a | 141.258 | 103.681 | 37.577 | 26,60% | 7.068 | 21,81 | 68,17 |
| 6880044 | 141.039 | 102.005 | 39.034 | 27,68% | 7.212 | 21,19 | 68,02 |

Com a taxa antiga de 2,19%, 141.039 entradas dariam cerca de 3.090 ausências. A maior exposição explica apenas uma fração do salto. A revisão 1.5 favoreceu gastos essenciais e passou a exigir caixa livre acima do comprometido para reparar ou substituir preventivamente uma peça ainda utilizável em [engineering.py](engineering.py). O carro pode entrar com condição positiva insuficiente para terminar o treino. A frequência de reparos caiu e a taxa de interrupção subiu antes de existir o estoque D39. A ausência de troca durante o fim de semana impede recuperação. O contraste entre revisões agrega mudanças de crédito, competição, projetos e perfis, sem isolar um efeito causal de D37. O registro antigo não separava quebra e desgaste.

**Mesma chave de ano, mundo, equipe, carro e GP, vista a partir das ausências novas.** Uma mudança de divisão impede comparação direta de risco. A chave identifica o assento, não garante mesmo piloto, peça ou trajetória.

| Destino na Bronze | Já era sessão na Bronze em 302114e | Caixa logística | Largou | Outros motivos Bronze | Outra divisão |
|---|---:|---:|---:|---:|---:|
| 45ccb7a | 700 | 6.551 | 12.204 | 504 | 17.618 |
| 6880044 | 682 | 6.891 | 12.696 | 541 | 18.224 |

Das 20.810 chaves atuais comparáveis na Bronze, 33,1% vieram de caixa logística e 61,0% tinham largado. A classificação de sessão continuou exigindo entrada no evento e interrupção antes da largada. [Transições detalhadas](sessoes/transicoes.csv), inclusive de 45ccb7a para 6880044.

## Hipótese das peças extras

**Há cobertura potencial em parte dos casos.** Em 18.747 ausências (48,0%) havia ao menos um tipo zerado com extra de condição positiva no estoque e em 20.287 nenhum. O componente principal tinha substituto do mesmo tipo em 18.080 e não tinha em 20.954. Para deixar o carro completo, havia todos os tipos em 16.992 (43,5%) e faltava pelo menos um em 22.042. É um limite de disponibilidade física antes de considerar o transporte, o tempo e as regras de substituição.

| Gatilho | Ausências | Algum tipo | Tipo principal | Todos os tipos | Todos com embarque certo |
|---|---:|---:|---:|---:|---:|
| Desgaste | 34.198 | 16.293 | 15.695 | 14.676 | 2.933 |
| Quebra | 4.836 | 2.454 | 2.385 | 2.316 | 922 |
| Total | 39.034 | 18.747 | 18.080 | 16.992 | 3.855 |

Em 3.821 dos 16.992 casos, todo o estoque viajou. Em mais 34, para cada tipo necessário havia mais unidades do tipo em estoque que o total de unidades deixadas em terra. Isso garante pelo menos uma unidade de cada tipo a bordo mesmo sem saber a ordem de carregamento. Nos demais 13.137, o embarque completo é incerto. O campo embarcadas se refere a essa garantia de tipos por carro. Em 175 equipes-GP os dois carros teriam cobertura individual completa, mas disputariam unidades insuficientes para ambos. Não se pode somar coberturas individuais como largadas recuperáveis.

| Situação após carregar | Ausências carro × GP | Equipes × GP distintas |
|---|---:|---:|
| Havia estoque e espaço livre | 3.334 | 2.682 |
| Havia estoque e caminhão cheio | 22.648 | 18.369 |
| Sem estoque e com espaço livre | 13.052 | 10.039 |
| Sem estoque e sem espaço livre | 0 | 0 |
| Total | 39.034 | 31.090 |

Foram 65 equipes distintas pela chave mundo e ID. Destas, 63 tiveram estoque em pelo menos uma ausência e 62 tiveram espaço livre em pelo menos uma. Os conjuntos se sobrepõem. Com estoque e sem nenhum tipo necessário foram 7.235 ausências. Das 16.992 com todos os tipos, 978 tinham vaga livre e 16.014 estavam com o caminhão cheio. Caminhão cheio pode já ter levado a peça necessária. Aumentar capacidade por si só não resolve falta de tipo nem autoriza troca.

Como verificação adicional, em 15.878 casos o melhor exemplar disponível de cada tipo zerado tinha autonomia teórica superior a 305 km em uso normal. Esse corte descritivo usa condição dividida pela taxa de desgaste por km. Não exige vida restante para outras sessões, não considera avaria futura e não foi aplicado como regra. O estoque só guarda peças de condição positiva da categoria e ciclo atuais. Não foram supostas equivalência de desempenho, compatibilidade de revisão, cumprimento de quotas ou autorização de parque fechado.

[Estoque por evento na Bronze](sessoes/cobertura.csv) · [Agregação por empresa, período e causa](sessoes/estoque.csv) · [Conferência](sessoes/comparacao.log). Os arquivos individuais incluem a contagem por tipo, a autonomia mínima entre os melhores exemplares e a lista de componentes zerados.

## Pendência para o criador · possível adendo ao §14

1. **Manter o diagnóstico atual.** O estoque é indicador de logística, sem troca em pista. Não altera nenhum resultado.
2. **Permitir reposição entre sessões.** Registrar antes da viagem o manifesto de unidades individuais, tipo, versão, condição e destino. Após TL1 ou TL2, permitir apenas uma unidade embarcada compatível por componente zerado, respeitando tempo de montagem, quota e equipe disponível. Validar o carro completo para a próxima sessão. Decidir se perder parte de um treino permite continuar. Depois da classificação, aplicar a limitação do GDD a emergência regulamentar ou segurança, sem ganho de desempenho. Definir prioridade estável entre os carros, consumir a unidade uma única vez e registrar o motivo de cada recusa.
3. **Permitir também prevenção no circuito.** Além da opção 2, oferecer troca se a autonomia prevista não cobre a próxima sessão. Definir se a avaliação considera só a próxima sessão ou também a corrida e como a IA escolhe entre conservar estoque e preservar a largada.

Nenhuma opção foi implementada. Não foram inventados prazos, fretes de emergência, descontos ou limites adicionais. A disponibilidade financeira e a cobertura física são indicadores de possibilidade, sem estimativa de largadas recuperadas.

## Método e leitura dos dados

Base `e5883718352ef1fc7d7036e79cff22a2a4f8b4f2`, implementação D39 `6880044`. Só A0, sementes 530001 e 530002, anos 1–100. Documento normativo `f12cf76c1e10ed38d6afe67c1152a1efbcf7fb61`, revisão 1.6, §§4.3, 5.3 e 14, GDD consolidado sobre peça zerada e substituições. A unidade é carro × GP. A ausência de um carro não implica ausência da equipe.

[Eventos 530001](sessoes/eventos-530001.csv.gz) · [Eventos 530002](sessoes/eventos-530002.csv.gz) · [Distribuição por categoria, mundo, período, sessão e causa](sessoes/distribuicao.csv) · [Componentes](sessoes/componentes.csv) · [Exposições 530001](sessoes/risco-530001.csv) · [Exposições 530002](sessoes/risco-530002.csv)

- Chave individual `seed,year,id,gp,seat`. Categoria e perfil vigentes no ano. TL1 e TL2 são os treinos, Q é a classificação. Nos arquivos de risco, GP é a corrida. As tabelas individuais incluem as três divisões. O diagnóstico numérico acima usa a Bronze corrente.
- Em [race.py](race.py), o sorteio vem antes da atualização do desgaste. Se positivo, a observação registra a peça sorteada e a fração de km rodada. Se negativo e a condição chega a zero, a causa é desgaste. Quando várias peças esgotam na mesma sessão, o componente principal por desgaste é o de menor autonomia inicial, com desempate pela ordem de iteração. É uma indicação analítica, pois o simulador atualiza o conjunto em bloco. `zeradas` lista todas as peças e `condicoes` suas condições iniciais na mesma ordem. `minima` é o mínimo do carro no início da sessão. Dano anterior pode encurtar a vida restante. O registro distingue o gatilho imediato, sem atribuir toda a história da peça a ele.
- Valores nominais em centavos no instante da falha, depois de viagem e pneus e antes da fatura final de combustível. O GDD declara a peça zerada inutilizável. Assim não existe reparo elegível, ainda que haja caixa. `preco` soma uma reposição externa normal para cada peça zerada, com 1,5 × fabricação mais material médio, inflação e arredondamento por unidade. `caixa_repor` compara dinheiro bruto com esse conjunto, `disponivel_repor` também considera a margem do teto protegida pelo modelo. Cada carro é avaliado isoladamente, sem desembolso hipotético. Não se estimou fabricação própria nem frete expresso. A cotação não implica entrega dentro do GP.
- `extras_mesmo_tipo` conta reservas do tipo principal no estoque da equipe, antes do limite da transportadora. A D39 registra quantidades e não identifica as unidades embarcadas. Não há inferência de que uma substituição fosse possível. O valor `reserva` é o último limite de planejamento, sem dedução da cotação.
- [Observador](session_a0.py) sem consumo de sorteios. [Consolidação](report_sessions.py) e [saída numérica](sessoes/resumo.log). Para reproduzir, na pasta do experimento com Python 3.12.14 e dependências do piloto, executar `python -B session_a0.py`, `python -B report_sessions.py`, `python -B compare_sessions.py` e `python -B -m unittest -v`. [Verificações](sessoes/execucao.log) e [testes locais](sessoes/testes.log). Os SHA-256 constam em [SHA256SUMS](SHA256SUMS).

As duas execuções instrumentadas finais reproduziram byte a byte os arquivos anuais e de ausências de ambas as sementes, com 106.086 ausências de sessão nas três categorias. [Reexecução com estoque](sessoes/extras.log). Uma tentativa preliminar usou a serialização do pandas, que escreve valores como 0.0 onde o original escreve 0. A comparação final usa o mesmo gravador CSV do piloto. Os 69 testes locais passaram. Como não houve correção de regra, a suíte #99 não foi reexecutada. O commit de entrega e o hash do relatório constam no PR #100.
