# ECO-003 — D214–D219: patrimônio protegido e escolha das instalações a vender

15/12/2026. Aprovação expressa do criador com ressalva: “Aprovada as regras, ia e jogador que escolhem quais infraestruturas serão vendidas”. Base IND32, auditoria prévia PR #100 @ 87a096625c82859424f4d008f94fbeda790e9c4a. Complementa D160–D167 e D27, prevalecendo sobre D161 quanto à ordem de venda de instalações. Experimental [E], sem promoção ao GDD, merge ou build. A autorização anterior da IND32 permanece sujeita às demais pendências e ao portão integrado.

## D214 — Instalações básicas protegidas
Proteger sede administrativa, fábrica, garagem e almoxarifado existentes no nível 1, independentemente da categoria. Não vender nível 1 nem reconstruir gratuitamente instalação ausente. Não confundir patrimônio protegido com requisitos de elegibilidade esportiva.

## D215 — Centros de desenvolvimento
Proteger nível 1 de todos os centros existentes aplicáveis à categoria. Níveis excedentes podem ser vendidos. Preservar as regras de compatibilidade por categoria; não conceder instalação, tecnologia ou capacidade gratuita.

## D216 — Instalações opcionais e autonomia de liquidação
Supercomputador, túnel de vento, academia e demais instalações opcionais não possuem nível protegido adicional: podem ser liquidados integralmente conforme regras vigentes. Jogador e IA escolhem quais infraestruturas e níveis alienáveis vender; não impor ordem fixa entre instalações opcionais, administrativas, centros, fábrica, garagem e almoxarifado. Esta ressalva expressa substitui D161 itens 4–7 enquanto sequência obrigatória, sem alterar a proteção mínima, avaliação, conservação ou condições de venda. Preservar demais partes de D161 relativas a componentes e materiais; não presumir alteração da ordem entre estoques e instalações além da escolha expressa das infraestruturas. A IA deve avaliar receita realizável, economia de manutenção, capacidade restante, necessidade esportiva/industrial, exigências regulamentares e perfil; registrar candidatos, decisão e consequências. Não impor algoritmo de escolha ou pesos numéricos adicionais como regra já aprovada. O jogador seleciona dentre opções elegíveis; não liquidar automaticamente instalação protegida. Aplicar D162: cessar alienações de recuperação ao cobrir obrigações vencidas, considerando indivisibilidade e saldo real.

## D217 — Requisitos regulamentares distintos
Manter requisitos regulamentares vigentes Bronze 1, Silver 3 e Gold 5 para instalações às quais esses requisitos se aplicam. O piso patrimonial protegido é 1 em todas as categorias e prevalece sobre a proteção de liquidação 1/3/5 usada na IND30. É possível cair abaixo do requisito da categoria e passar pela avaliação de elegibilidade/rebaixamento vigente. Não presumir que todos os tipos de instalação tenham a mesma exigência regulamentar; conferir lista na fonte. Sem isenção ou reconstrução gratuita.

## D218 — Proteção de recursos indispensáveis
Não liquidar componentes compatíveis necessários para completar os dois carros, insumos indispensáveis para necessidades essenciais identificadas, recursos comprometidos em ordens essenciais e projetos válidos da biblioteca. Excedentes continuam elegíveis, conforme D161/D162. Evitar dupla contagem de necessidades e recursos protegidos (D130/D151); não transformar estoque preventivo inteiro automaticamente em intocável. Nenhuma alteração de validade regulamentar ou direito de produção. Não inventar compensação ou cancelar ordens para liberar patrimônio protegido.

## D219 — Consequências financeiras
Preservar regras vigentes: instalações vendidas a 60% do valor aplicável, materiais a 70%, refinanciamento residual em 36 meses com juros mensais de 1%, reputação −10 pontos, insolvência aos 120 dias de atraso. Preservar as regras específicas de elegibilidade, rebaixamento e eventual fim de carreira do jogador onde não substituídas expressamente. Não alterar ordem de pagamento, critérios D163–D166 ou preço de outras alienações. Nenhum perdão automático, dinheiro gratuito ou reconstrução gratuita. 

## Testes e integração
Testar B/S/G, instalações ausentes, piso 1 existente, escolha de diferentes infraestruturas elegíveis por jogador e IA, proibição de venda protegida, escolha sem ordem obrigatória D161 itens 4–7, venda integral opcional, recuperação suficiente, insuficiência de ativos, exigência regulamentar e rebaixamento, estoques comprometidos, juros, avaliação, dívida, conservação e rastreabilidade. Documentar algoritmo técnico de escolha IA sem impor ordem fixa; distinguir opções financeiras e consequências esportivas. Confirmar mapeamento de instalações do GDD e dados antes de integrar. Restam armazenamento dos dados e fórmula exata de normalização D197; não declarar portão integrado aprovado.
