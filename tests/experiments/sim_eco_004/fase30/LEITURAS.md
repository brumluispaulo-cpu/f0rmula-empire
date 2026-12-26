# SIM-ECO-004 · Continuação 30

## Escopo do portão

Base documental no PR 98, commit 0baf943c90300addae268b890e565a930decb58f. O controle publicado é T3, 78b952b. A referência imediata é EXP-AB da continuação 29, publicada em c19c7a2. O novo braço IND30 mantém o mercado de componentes fechado e a carga adicional por carro de 14, 19, 24, 29 e 34 peças. As demais regras seguem a T3. Sementes 530001 e 530002, 100 temporadas, 42 equipes, A0 V2.

## Leituras técnicas identificadas antes do portão

- D113 mantém o cálculo da verba. O menor custo-base da T3 cai de US$ 48 mil para US$ 24 mil, inclusive na verificação que antecede a seleção. Não se reserva material para desenvolvimento. D114 e D115 multiplicam os prazos.
- A T3 usa a mesma função para o quadro inicial e o alvo de contratação. D115 separa abertura a 60% da soma de vagas, com arredondamento e mínimo de dois, do limite de contratação conforme capacidade total. A equipe compartilha engenheiros, com verificação dos postos por centro no início de cada projeto. O identificador de um profissional permanece ocupado até a conclusão ou o fim da temporada, mesmo que ele mude de equipe.
- D116 preserva o grupo de maior competência de área escolhido pela T3. O mais competente pela fórmula área e inovação lidera. A sua identificação ocupa a primeira posição do grupo. A chefia substitui a parcela de material em Q. D117 preserva níveis maiores sem novo débito por construção. A despesa de abertura preexistente permanece. D118 conserva modalidades e as demais regras.
- O estoque físico na T3 é um contador de material médio. Mantém-se seu uso prioritário, o lote contratado e a possibilidade de completar faltas com compras avulsas nos fluxos que já as aceitam. A reserva que exige material em mãos continua exigindo. O simulador não contém estoque desconhecido ou análise de material desconhecido. Não se cria oferta para suprir essa lacuna.
- D119–D122 substituem a variação de fabricação da T3 nas peças novas. Cada atributo tem um sorteio próprio no fluxo determinístico da peça. A simulação registra a peça na ordem com data futura de entrega. O sorteio fica pré-calculado para a unidade que será entregue, sem rerrolagem. A precisão usada é a dos técnicos na encomenda. O piso D104 permanece após a variação com as exceções D10 e D54. A complexidade continua sem multiplicador adicional de prazo ou custo. A escolha expressa do criador foi Beta(2m, 2(1−m)), com inversão para complexidade.
- D123 compara todas as composições inteiras viáveis do saldo a comprar. O custo inclui fabricação e valor de todos os materiais. A saída de caixa desconta o material já disponível uma vez. O perfil protege seus meses de folha e manutenção nas ordens obrigatórias, sem subtrair duas vezes o orçamento que já inclui a ordem. Nas demais, a reserva corrente continua protegida. Caixa, teto, capacidade e prazo seguem o fluxo de compra próprio da T3.
- A comparação estima atributos pela média da faixa ponderada deslocada pela precisão e depois aplica os limites. Essa aproximação não integra a distribuição truncada. O custo é dividido por vida útil até a próxima mudança regulamentar, sobrevivência mecânica e desempenho médio normalizado. A projeção usa 495 km por GP, condição 100, temperatura neutra de 98 e agressividade 3. O horizonte depende da data de fabricação. Quando não resta GP, usa-se a menor despesa viável. Empate segue custo crescente e ordem estável das composições.
- O diagnóstico do piso repete o cálculo de escolha sem o mínimo de 40, mantendo as demais entradas. Não muda a produção nem constitui uma terceira simulação. Os interruptores desligados em conjunto recuperam EXP-AB. D118 e D122 também codificam garantias herdadas da base. O ensaio avalia o conjunto e não estima efeitos isolados de cada decisão.

## Reprodução

A partir de tests/experiments/sim_eco_004, usar os catálogos de model e os controles locais da continuação 29. Executar bash fase30/portao.sh com Python 3.12, numpy, pandas, zstandard, pytest e a suíte do PR 99 em sim_eco_004_contract. A publicação inclui o código experimental e os hashes. Os dados brutos de controle e os checkpoints permanecem no ambiente experimental.

## Complemento D124 e D125

O commit ca228c1b37915eac09057041190ca463903134b8 do PR 98 acrescenta o interruptor hierarquia. O IND30 publicado liga as treze decisões. Com apenas a hierarquia desligada, a comparação D113–D123 é de uma temporada. A execução anterior, incompleta e sem o complemento, não fornece um par de mundos de 100 anos.

A biblioteca inteira entra na fila. Por falta de limiar numérico em D124, baixa confiabilidade e baixa durabilidade significam abaixo da média estimada da própria biblioteca válida. Risco usa a projeção da base para três GPs e desconta estoque e pedidos. A prioridade 6 vale enquanto há margem de desempenho, a 7 quando o desempenho já chegou ao limite. A escolha de tipo usa o ganho estimado por custo dentro do nível, com desempate por nome. Os pesos e o índice complementar do projeto continuam os de D30. A prioridade 1 não coloca assoalho à frente de outras faltas de mesma classe.

A avaliação ocorre na abertura mensal, nas conclusões e semanalmente enquanto há lacuna. Uma opção inferior preserva verba de prioridades superiores sem posto. A IA dispensa testes e revisões opcionais quando completa a biblioteca ou protege essa verba. A liberação de fábrica e conclusão de projeto acionam serviço antes do próximo GP. Ordens por carro e estoque para troca descontam necessidades. A fila opcional espera as faltas e prioriza projeção sobre reserva. A reserva mínima, verba, teto, bloqueios, janela até o próximo GP e contrato de material da base continuam vigentes.

O teste curto verifica as duas sementes e sua repetição, inclusive biblioteca, motivos de bloqueio e conservação. Os modos curto123 e curto123_reg usam somente D113–D123. O primeiro foi obtido com o núcleo anterior à inclusão da hierarquia. O segundo verifica o interruptor desligado. A regressão completa de EXP-AB usa as saídas já validadas na implantação de D113–D123. Não repetir as referências da 29.

No registro auxiliar de custo por utilidade, uma peça com confiabilidade zero sob D54 ou D10 não tem razão definida. O simulador conserva a peça, a despesa e seus atributos e registra os casos e desembolsos separadamente. A exceção não se estende a peças sem dispensa do piso.
