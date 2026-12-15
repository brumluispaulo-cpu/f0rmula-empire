# ECO-003 — D137–D143: primeira unidade funcional por projeto

15/12/2026. Aprovação expressa do criador: “Aprovada vamos ao próximo ponto”, em resposta às sete propostas D137–D143. Natureza [E], experimental. Base IND30, auditoria fase31 e D126–D136. Sem autorização de execução, promoção ao GDD, merge ou build.

## D137 — Entrega do projeto
Todo novo projeto concluído entrega uma versão tecnológica utilizável e exatamente uma unidade física funcional, condição inicial 100%, com ID e vínculo à versão. A construção faz parte do processo de desenvolvimento; nenhuma unidade nasce sem insumo e capacidade. Uma adaptação automática, revisão de projeto em andamento, teste ou reparo não é um novo projeto concluído para efeitos de geração de unidade. Esta última delimitação é interpretação técnica conservadora para evitar duplicidade e deve ser conferida antes de implementar.

## D138 — Materiais
Adquirir ou reservar na abertura a quantidade integral regulamentar de matéria-prima para a primeira unidade, com composição escolhida e custos vigentes. Consumir uma única vez na construção; não consumir novamente na entrega. Altera D113 quanto à presença de material no fluxo de desenvolvimento, mantendo a separação entre projeto e peça. Contabilizar separadamente empenho, compra, consumo e estoque. Em cancelamentos, respeitar regras vigentes e documentar eventuais lacunas.

## D139 — Custo
Preservar redução de 50% da taxa de desenvolvimento (D113), multiplicadores de categoria, modalidade, inflação e revisão. Acrescentar custo dos materiais necessários à unidade física; não cobrar a taxa normal de fabricação dessa primeira unidade. Material já adquirido não gera nova saída de caixa. Exemplo Bronze normal motor: projeto US$ 175 mil + seis materiais baixos a US$ 8 mil = US$ 223 mil, sem taxa de fabricação de US$ 80 mil. Custos de pessoal e instalações permanecem. Não modificar custo da fabricação adicional.

## D140 — Prazo e capacidade
Acrescentar 50% do prazo normal de fabricação ao desenvolvimento, para construir a primeira unidade, usando multiplicadores vigentes aplicáveis à fabricação. Prazo de desenvolvimento conserva D114–D115 e demais fatores. A fase de construção ocupa capacidade produtiva; aguardar posto disponível em vez de criar capacidade fictícia. Exemplos Bronze normal, sem outros redutores: asa dianteira 9+1=10 dias; traseira 12+1=13; assoalho 15+1,5=16,5; motor 20,4+2,5=22,9; chassi 25,5+3=28,5. Especificar tecnicamente arredondamento, montagem e instante de publicação do projeto e da unidade; não antecipar entrega em caso de bloqueio. Proteger ordens essenciais e não duplicar ocupação.

## D141 — Qualidade
Manter Q de projeto conforme D116; materiais influenciam somente a primeira unidade física, utilizando D119–D122 e precisão dos técnicos. Fixar atributos na conclusão da construção, sem rerrolagem. Preservar piso, teto, condição e exceções aplicáveis; não transformar a primeira unidade em exceção D10 automaticamente. Conciliar divergência temporal D120 apontada na fase31.

## D142 — Unidades adicionais
Segundo carro, reposição e estoque seguem fabricação normal, com custo, prazo, materiais e capacidade vigentes. Pode-se usar outra composição de materiais sem desenvolver nova versão. Preservar D132–D136.

## D143 — Antiexploração e IA
Não iniciar projeto exclusivamente para obter unidade de reposição mais barata. Falta física com versão válida aciona fabricação/estoque conforme D133–D134. Projeto de melhoria exige viabilidade D135. Comparar alternativas e uso previsto, sem limite artificial de projetos e sem restringir a liberdade legítima do jogador. Mesma economia física e financeira para jogador e IA.

## Verificações
Conservar caixa, matéria-prima e IDs físicos; exatamente uma peça por projeto concluído; não duplicar por revisão, cancelamento, teste ou repetição de evento; custo e prazo por categoria; bloqueio de material e capacidade; ausência de taxa extra da primeira unidade; qualidade independente de Q; montagem e estoque sem duplicidade; contabilizar unidade do projeto na cobertura futura, inclusive D130; não induzir desenvolvimento excessivo; regressão com chave desligada, determinismo. Atualizar métricas de produção para distinguir primeira unidade gerada por projeto e fabricação adicional, sem dupla contagem. Registrar interpretações antes da execução. Sem alterar outras regras.
