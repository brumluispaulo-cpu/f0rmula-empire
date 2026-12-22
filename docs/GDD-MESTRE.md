# Motorsport Empire — Game Design Document (GDD) mestre

> [NOME-001](NOME-001.md) · 22/12/2026. **Motorsport Empire** é o jogo e **Fórmula Empire** é a modalidade. Empire Bronze, Empire Silver e Empire Gold correspondem às categorias de entrada, intermediária e elite. As decisões 030.01–02 e o histórico de revisões preservam os termos da época. Os códigos das rodadas permanecem inalterados.
**Versão 1.2.0 | 06/12/2026 | Fase: design e planejamento aprovados / preparação técnica**

## 0. Governança do projeto
- Design integral aprovado em F1000-031C. Autorizado planejamento F1000-032; iniciar programação somente após aprovação do plano técnico e especificação do módulo.
- Estados: DEFINIDO (decisão expressa do criador); PROPOSTA (aguarda aprovação); ABERTO (a discutir).
- O GDD é cumulativo e versionado. Cada alteração deverá preservar o histórico de decisões. A versão 1.2.0 acumula o design aprovado em F1000-031C, arquitetura em F1000-032A e planejamento em F1000-032B. Linha de base de design aprovada; documentação técnica, catálogos e validação ainda pendentes.
- A primeira versão jogável será delimitada em F1000-032, sem excluir funcionalidades do escopo integral.

## F1000-001 — Visão e identidade [DEFINIDO]
Manager de automobilismo combinado com simulador estratégico de corridas. O jogador gerencia a equipe, não pilota diretamente. Ênfase em decisões, engenharia, dados, comparação e consequências. Desenvolvimento visualizado com carros e peças 3D low-poly; corrida em mapa 2D da pista com pontos coloridos para os carros. Interface estilizada de videogame, leve e analítica, tema escuro; plataforma inicial Android, paisagem prioritária (F1000-027).

## F1000-002 — Universo esportivo [DEFINIDO/PENDENTE]
- Categorias: Empire Gold, Empire Silver, Empire Bronze. Hierarquia APROVADA: Empire Bronze (entrada) -> Empire Silver (intermediária) -> Empire Gold (elite).
- Equipes e pilotos fictícios inspirados nos reais, com nomes e identidades suficientemente distintos. O criador delegou a criação dos nomes. Não há nomes definitivos aprovados. Não tratar pequenas alterações de nomes como garantia jurídica; marcas, símbolos, pinturas, circuitos e demais identidades requerem avaliação de originalidade/licenças. Não há liberação jurídica.
- Calendário semelhante ao da Fórmula 1; regras inspiradas nela, sem obrigação de reproduzir cada edição.
- Quantidade aprovada: Empire Gold = 12 equipes; Empire Silver = 14; Empire Bronze = 16; total 42. Projeção, assumindo dois titulares e um reserva em todas as equipes: 84 carros e 126 pilotos contratados (não inclui promessas e desempregados).
- F1000-013 define pontuação, 24 corridas por categoria, condições de acesso, teto de gastos, ciclos regulamentares e liberação automática de componentes. Circuitos, calendário, premiações, limites numéricos e detalhes de implementação conceitual continuam abertos.

### Acesso esportivo entre categorias [DEFINIDO]
- Ao final de cada temporada: campeão de construtores recebe 25 pontos de acesso; segundo lugar recebe 15; terceiro recebe 5; demais recebem zero (inferência direta da tabela fornecida).
- Pontos de acesso independentes dos pontos das corridas e acumulados entre temporadas. Somente após atingir 50 pontos a equipe pode subir para a próxima categoria.
- Hierarquia aprovada: Empire Bronze -> Empire Silver -> Empire Gold. Mínimo de duas temporadas por categoria, se campeã em ambas.
- Promoção opcional: o jogador decide quando subir após atingir o requisito de 50 pontos. Ao subir, a pontuação da nova categoria começa em zero, inclusive sem transferência de excedentes. A equipe encerra sua participação na categoria anterior; não mantém equipe secundária nessa categoria.
- Rebaixamento por problemas financeiros ou esportivos; critérios objetivos ainda a definir.
- Equipes adversárias controladas pela IA seguem as mesmas regras de promoção.
- A carreira começa obrigatoriamente na Empire Bronze, com temporadas ilimitadas. Regulamentos técnicos e esportivos mudam periodicamente.
- F1000-013 complementa as regras de acesso: promoção opcional com pontos, vaga (inclusive aberta por rebaixamento), capacidade financeira e infraestrutura mínima; prioridade pela maior pontuação acumulada; último colocado pode descer; rebaixamento financeiro com prazo de recuperação e requisitos mínimos; pontos zerados ao descer. A proposta anterior de depender exclusivamente de uma vaga já aberta foi superada.

## F1000-003 — Calendário e progressão [DEFINIDO]
- No manager, avanço de três dias por turno, interrompido automaticamente ao alcançar evento obrigatório (021.07).
- Começar o ano meses antes da primeira corrida para contratar, decidir e desenvolver o carro.
- Projetos levam tempo; durante o ano é possível desenvolver peças para a temporada atual ou a próxima.
- Na corrida, tempo real pausável.
- DEFINIDO (F1000-014): pré-temporada inicia em 1º de janeiro; campeonato de março a dezembro, 24 corridas por categoria. Datas individuais ainda a definir.
- ABERTO: tratamento de eventos dentro de turnos de três dias, pausas por eventos, aceleração de tempo nas sessões, calendário anual, transição de temporada, limites regulatórios de desenvolvimento antecipado.

## F1000-004 — Corridas e estratégia [DEFINIDO/PENDENTE]
### Controles individuais
F1000-018C e F1000-022 aprovam cinco níveis independentes de agressividade, pneus, combustível e energia por piloto (energia somente onde aplicável), prioridade de ultrapassagem agressiva/conservadora e comandos imediatos, inclusive em pausa.
### Modo ultrapassagem
Quando o carro estiver até um segundo atrás do carro da frente, habilitar modo de ultrapassagem com energia adicional disponível para acelerar. O jogador poderá configurar aumento de agressividade, uso de pneus e combustível quando o modo entrar em ação; uso de energia também é um parâmetro estratégico. Não confundir capacidade de liberar energia com recarga ilimitada: origem, capacidade, recuperação, condições de ativação e encerramento ainda serão decididas.
PROPOSTA: perfil normal e perfil de ultrapassagem separados por piloto, com retorno automático ao perfil normal quando o modo encerrar.
F1000-022/023 aprovam ativação automática até 1 segundo, até 15 segundos por ativação, no máximo uma por volta, encerramento antecipado por falta de recurso/conclusão/perda de elegibilidade, retorno automático ao perfil normal, defesa automática, sem vácuo, ar sujo com redução fixa de 2% até 1 segundo. Equações pendentes.
### Pneus
F1000-023 aprova cinco compostos, dois secos obrigatórios salvo uso de intermediário/chuva, reutilização dentro do evento, descarte ao final, sem devolução entre sessões, perda progressiva de desempenho, temperatura ideal por composto, aquecimento progressivo, sem pressão, troca dos quatro pneus e risco de falha. Distribuição de pneus secos pelo jogador e quotas fixas de chuva/intermediários (interpretação da observação), quantidades confirmadas em F1000-024.01–02.
### Clima
DEFINIDO: clima regional/sazonal, aderência, temperatura, água e secagem dinâmicas. F1000-023 exclui emborrachamento, aprova previsão exata de 15/30/60 minutos e água global 0–100%, secagem por clima, temperatura e passagem de carros. Cinco setores sem subdivisões e abrasividade uniforme. Fórmulas e efeitos na direção de prova pendentes.
### Desgaste
DEFINIDO: pneus, peças e piloto desgastam; agressividade contínua aumenta fadiga; confiabilidade determinada durante desenvolvimento. PROPOSTA: separar condição física da peça de sua confiabilidade intrínseca, condição do piloto de suas habilidades; associar fadiga a consistência, reação e risco de erro. F1000-017 define fadiga influenciada por agressividade, resistência física, clima e circuito, recuperação progressiva conforme descanso/treino; F1000-024 remove lesões por acidentes. ABERTO: fórmulas, vida útil das peças, substituições, penalidades e balanceamento.
### Fim de semana e direção de prova [ABERTO]
Treinos livres, classificação, grid, voltas, largada, bandeiras, safety car/virtual, bandeira vermelha, acidentes, punições, limites de pista, pit lane, boxes, reabastecimento permitido ou não, encerramento, classificação e resultados. Regras específicas de cada categoria.

## F1000-005 — Carros e componentes [DEFINIDO]
### Aerodinâmica e carroceria
Asa dianteira (bico); asa traseira; assoalho (fundo plano); sidepods (laterais); cobertura do motor (tampa).
### Unidade de potência e transmissão
Motor de combustão; sistema híbrido/bateria (ERS); turbo; câmbio; escapamento.
### Chassi e suspensão
Chassi (monocoque); suspensão dianteira e traseira; freios; refrigeração (radiadores).
São 14 grupos funcionais, ou 15 tipos caso suspensões dianteira e traseira sejam cadastradas separadamente (PROPOSTA). Quantidade física e slots ainda não definidos.

### O que são atributos de peças [PROPOSTA — discussão exclusiva futura]
O criador solicitou uma rodada separada para definir componentes e atributos. A tabela abaixo permanece apenas como referência, sem aprovação.
Atributos são medidas que descrevem o efeito técnico de cada projeto, e não a qualidade genérica do material. Uma asa pode gerar mais pressão aerodinâmica e também mais arrasto; uma peça confiável pode ser pesada. O jogador deverá escolher compromissos conforme circuito, orçamento e conceito do carro.
| Componente | Exemplos de atributos específicos (propostas) |
| --- | --- |
| Asa dianteira | 5 atributos oficiais em F1000-018B: pressão em baixa/média/alta velocidade, eficiência, arrasto |
| Asa traseira | 6 atributos oficiais em F1000-018B: pressão em baixa/média/alta velocidade, estabilidade traseira, eficiência, arrasto |
| Assoalho | 6 atributos oficiais em F1000-018B: efeito solo, pressão em média/alta velocidade, estabilidade, difusor, arrasto |
| Sidepods | 4 atributos oficiais em F1000-018B: refrigeração, direcionamento do fluxo, eficiência, arrasto |
| Cobertura do motor | 4 atributos oficiais em F1000-018B: dissipação térmica, fluxo traseiro, eficiência, arrasto |
| Motor | 7 atributos oficiais em F1000-018C: potência, torque, RPM, eficiência de combustível, resposta do acelerador, resistência térmica, geração de calor |
| ERS/bateria | 7 atributos oficiais em F1000-018C: potência elétrica, capacidade, potência de recuperação, eficiência de recuperação e descarga, resistência térmica, geração de calor |
| Turbo | 5 atributos oficiais em F1000-018C: pressão, eficiência de compressão, tempo de resposta, resistência térmica, geração de calor |
| Câmbio | 6 atributos oficiais em F1000-018C: tempo de troca, eficiência de transmissão, capacidade de torque, precisão, resistência térmica, geração de calor |
| Escapamento | 4 atributos oficiais em F1000-018C: fluxo de gases, contrapressão, dissipação e resistência térmicas |
| Chassi | 3 atributos oficiais em F1000-018D: distribuição de peso, estabilidade estrutural, absorção de vibrações |
| Suspensão dianteira | 6 atributos oficiais em F1000-018D: aderência mecânica, estabilidade em frenagens, precisão de direção, absorção de irregularidades, conservação dos pneus, controle da altura dianteira |
| Suspensão traseira | 6 atributos oficiais em F1000-018D: aderência mecânica, eficiência de tração, estabilidade traseira, absorção de irregularidades, conservação dos pneus, controle da altura traseira |
| Freios | 4 atributos oficiais em F1000-018D: eficiência e precisão de frenagem, resistência térmica, geração de calor |
| Radiadores | 4 atributos oficiais em F1000-018D: eficiência de refrigeração, capacidade de dissipação térmica, eficiência de circulação, resistência térmica |
Atributos comuns aprovados em F1000-018A.1: confiabilidade, durabilidade, peso, condição física, complexidade, custo individual e quilometragem; sem nota geral, qualidade construtiva ou geração tecnológica. Escala 0–100 para atributos qualitativos e unidades físicas reais. Distinguir projeto/versão, unidade fabricada, condição atual e homologação. Escalas e fórmulas ainda abertas. Proposta: desempenho final emerge da combinação de peças, acerto, piloto, pista e condições ambientais, não apenas de uma nota média.

## F1000-006 — Pesquisa, engenharia e fabricação [DEFINIDO/PENDENTE]
- Pesquisa própria só com centro de pesquisa habilitado para a peça.
- Sem centro, adquirir peças no mercado de fabricantes, inferiores às de referência do desenvolvimento próprio (critérios e limites a definir).
- Testes limitados (F1000-018E): supercomputador 50/60/70 e túnel de vento 10/15/20 por temporada (Empire Bronze/Empire Silver/Empire Gold), cinco testes de pista na pré-temporada em cada categoria; externos compartilham quota interna. Capacidade própria, custo, duração e efeitos pendentes.
- Atributos da peça dependem dos atributos relevantes dos engenheiros e da qualidade dos materiais; F1000-018F exclui efeito direto do nível da fábrica e do centro de pesquisa sobre qualidade/prazo, mantendo seus efeitos de capacidade.
- Projetos levam tempo e destinam-se à temporada vigente ou seguinte.
- PROPOSTA: pesquisa -> definição do objetivo técnico -> projeto -> simulação/testes -> revisão -> liberação -> fabricação -> controle de qualidade -> estoque -> instalação -> avaliação em pista. Não é fluxo aprovado.
- DEFINIDO (F1000-016): sete centros especializados (aerodinâmica, carroceria, unidade de potência, híbrido, transmissão, chassi e suspensão, sistemas auxiliares); engenheiros generalistas e especialistas; capacidade simultânea por nível de instalação. PROPOSTA: testes reduzirem incerteza sem garantir sucesso.
- ABERTO: custos, prazos, níveis de centros, capacidade, dependências, estoques, unidades sobressalentes, reparos, falhas de fabricação, terceirização, mercado de fornecedores e contratos, efeitos de testes e detalhes de validação automática de compatibilidade regulamentar (sem homologação manual, conforme F1000-013).

### Destinação de peças fabricadas [DEFINIDO]
- Vender para gerar receita.
- Desmontar e estudar: dedicar tempo dos engenheiros em troca de experiência. Enquanto estudam, não estão disponíveis para desenvolvimento concorrente que exija seu tempo. Desmontagem consome a unidade, sem recuperar materiais, e só se aplica a peças fabricadas pela própria equipe; experiência nos atributos técnicos relacionados (F1000-018A).
- Guardar no estoque para substituição de peças desgastadas. Instalar no carro é a destinação operacional implícita.
- ABERTO: preços, compradores, duração de estudo, especialidade e quantidade de engenheiros, experiência adquirida, elegibilidade de peças próprias usadas/danificadas, rastreabilidade, estoque mínimo.
- O criador solicitou discussão exclusiva posterior das estruturas de pesquisa e da equipe; níveis, especialidades e custos não foram aprovados.

## F1000-007 — Materiais e compósitos [DEFINIDO]
Classes: sem qualidade mensurada (resultado pode ser bom ou ruim, fator sorte), baixa, média, alta, altíssima, raros (melhores). Não interpretar material desconhecido como automaticamente inferior.
### Abastecimento [DEFINIDO]
Três canais: mercado de compósitos para compras; ofertas esporádicas de fornecedores dirigidas à empresa; fornecedor principal contratado, que entrega uma quantidade específica anualmente, no início do ano conforme exemplo. Exemplo de contrato, não quantidade fixa: 10 de alta qualidade, 30 de média, 40 de qualidade desconhecida e 1 raro (81 unidades). A equipe escolhe como alocar os materiais. 
### Mistura de qualidades na fabricação [DEFINIDO]
Cada peça consome uma quantidade específica de unidades de compósitos; o jogador pode combinar classes diferentes na mesma fabricação. Exemplo: uma peça que exige seis unidades pode receber seis médias ou cinco médias e uma rara. A mistura com material superior aumenta a chance de obter um resultado superior, sem garantia. Os atributos relevantes dos engenheiros continuam influenciando os resultados; F1000-018F exclui efeito direto dos níveis da fábrica/centro de pesquisa sobre qualidade. Material desconhecido conserva seu caráter aleatório. Quantidade exigida por componente, fórmula, distribuição de resultados, escala e influência relativa dos fatores não definidas. Não assumir média aritmética simples nem bônus fixos.
F1000-019 aprovou materiais genéricos, análise prévia dos desconhecidos, capacidade compartilhada, débito imediato no início da fabricação, seleção de mistura a cada fabricação e relatórios de quantidades atuais. Conciliação de débito com devolução parcial no cancelamento aprovada em F1000-020.03.
ABERTO: escalas, probabilidades, disponibilidade, raridade, compra, inspeção, efeitos no desempenho/confiabilidade e relação entre materiais e engenharia.

## F1000-008 — Pilotos e formação [DEFINIDO; detalhado em F1000-017]
- Dois titulares e um reserva; jovens promessas acompanhados ou financiados para futuras contratações.
- F1000-017 aprova 16 atributos de 0 a 100 sem nível geral, potencial por atributo estimado, experiência, treinamento, envelhecimento, aposentadoria, contratos, recuperação de fadiga e formação juvenil; lesões removidas por F1000-024. Consultar a seção específica para regras atuais e pendências.

## F1000-009 — Empresa e pessoas [DEFINIDO/PENDENTE]
Telas de estrutura empresarial e quadro de funcionários definidas. Engenheiros influenciam qualidade das peças.
F1000-016 aprovou seis departamentos, contratação por setor, distribuição automática, atributos de 0 a 100 sem nível geral, contratos de 1 a 5 temporadas, evolução, mercado e ausência de moral/satisfação. Cargos, salários, atributos específicos e capacidades numéricas ainda em aberto.

## F1000-010 — Interface [DEFINIDO/PENDENTE]
Menu principal; durante a partida: estrutura da empresa; quadro de funcionários; pilotos titulares/reserva/jovens; desenvolvimento de peças; carros; estratégia de corrida. Visual low-poly no desenvolvimento e mapa 2D na corrida.
PROPOSTA: painel inicial e calendário, caixa de mensagens, campeonato, finanças, mercado, estoque, telemetria e relatórios, configurações, ajuda. Corrida: mapa, classificação, gaps, voltas, clima, alertas, pneus, condição das peças, energia, combustível, fadiga e comandos.
ABERTO: navegação, hierarquia, filtros, acessibilidade, resoluções, idiomas, controle de tempo e alertas.

## F1000-012 — Modo carreira [APROVADO]
Decisões expressas do criador:
- 012.01: criar uma equipe do zero; entrada obrigatória na Empire Bronze.
- 012.02: jogador é proprietário e diretor.
- 012.03: escolher diferentes investidores iniciais.
- 012.04: infraestrutura inicial variável conforme investimento inicial.
- 012.05: personalização de nome, país, cores, logotipo e pintura dos carros.
- 012.06: escolher país da sede. A parte de vantagens/desvantagens foi revogada expressamente no F1000-016; escolha apenas identitária, sede fixa.
- 012.07: dificuldade única, com alta competitividade expressamente solicitada em F1000-025, sem bônus artificiais.
- 012.08: reputação dinâmica conforme resultados e histórico.
- 012.09: crise financeira permite empréstimos, venda de ativos e recuperação financeira.
- 012.10: falência definitiva do jogador implica game over quando não houver possibilidade de recuperação. F1000-025.17 impede falência definitiva das equipes adversárias; recuperação a detalhar.
- 012.11: objetivos livres com metas de investidores e patrocinadores.
- 012.12: pilotos e funcionários envelhecem, evoluem e se aposentam; novos profissionais surgem.
- 012.13: tutorial interativo opcional.
- 012.14: histórico completo de temporadas, pilotos, peças, resultados e finanças.
- Carreira com temporadas ilimitadas (F1000-011).
### Metas contratuais [DEFINIDO]
Investidores e patrocinadores oferecem investimentos maiores de acordo com a posição que o jogador se compromete a alcançar no campeonato. Não cumprir a meta gera multa progressiva. F1000-015 aprovou meta exclusivamente por posição de construtores, multa percentual progressiva com teto, bônus por superar a meta, um investidor sem participação societária e ofertas comerciais somente aceitas ou recusadas. Fórmulas, percentuais, vencimentos e contrapartidas ainda pendentes. Não tratar exemplos de valores ou percentuais como definitivos.
### Propostas ainda não aprovadas
- Fluxo inicial: identidade, sede, investidores, infraestrutura, funcionários, pilotos, fornecimento, preparação do carro e pré-temporada.
- Dificuldade emergente das condições iniciais e decisões, sem seletor de níveis.
- Multa baseada na diferença entre posição prometida e alcançada, podendo também repercutir na reputação e nas ofertas futuras.
- Modelo meramente ilustrativo de multa: min(80%, 2,5% × d × (d+1)), onde d = max(0, posição final - meta). Não aprovado; base e parâmetros sujeitos a discussão. 
- Estados de saúde financeira, crise, insolvência e recuperação, com eventual rebaixamento antes de falência quando aplicável; gatilhos não definidos.
- Escolher país/nacionalidade da equipe e localização da sede; decidir se são campos independentes em rodada futura.
- ABERTO: valores e condições dos investidores, custos de aquisição de instalações próprias (F1000-016), critérios de reputação, limites de empréstimos, insolvência e falência, escopo do tutorial e formato do histórico. Definições detalhadas nos módulos correspondentes.

## F1000-013 — Regulamentos esportivos e técnicos [APROVADO]
### Decisões expressas do criador
- 013.01: mesmos componentes básicos nas três categorias, com tecnologias adicionais nas categorias superiores.
- 013.02: 24 corridas por temporada em cada categoria (72 corridas anuais no universo).
- 013.03: pontuação por corrida para as posições 1 a 10: 25, 18, 15, 12, 10, 8, 6, 4, 2, 1.
- 013.04: 1 ponto adicional por volta mais rápida independentemente da posição final.
- 013.05: campeonatos de pilotos e construtores independentes em cada categoria.
- 013.06: equipe habilitada pode subir, provocando rebaixamento esportivo de outra equipe.
- 013.07: prioridade entre equipes que alcançarem 50 pontos: maior pontuação de acesso acumulada.
- 013.08: último colocado poderá ser rebaixado quando houver equipe elegível à promoção.
- 013.09: rebaixamento financeiro combina prazo de recuperação e requisitos financeiros mínimos.
- 013.10: pontos de acesso zeram após rebaixamento à categoria inferior.
- 013.11: cada categoria possui teto de gastos regulamentar.
- 013.12: grandes mudanças regulamentares em intervalos fixos de cinco temporadas.
- 013.13: mudanças técnicas anunciadas com uma temporada de antecedência.
- 013.14: peças incompatíveis poderão ser adaptadas mediante novos projetos ou impedidas de competir e destinadas à venda/estudo quando aplicável, conforme mudança regulamentar.
- 013.15: promoção exige pontos, vaga, capacidade financeira e infraestrutura mínima. A vaga poderá ser aberta pela troca com equipe rebaixada, conforme 013.06 e 013.08.
- 013.16: equipes que encerram atividades são substituídas prioritariamente por equipes existentes; novas equipes surgem quando necessário.
- 013.17: componentes fabricados são automaticamente liberados; não há etapa separada de homologação manual.
- 013.18: não permitir infrações regulamentares. Exceção expressa posterior (018E.17): unidades emergenciais acima da quota são permitidas com penalidade esportiva, sem autorizar outras infrações.
- Observações adicionais do criador: nenhuma.
### Interpretações e propostas não aprovadas
- Contabilizar o ponto de volta mais rápida também para o campeonato de construtores. Com essa hipótese e sem pontos adicionais, máximos de 624 pontos por piloto e 1.056 por equipe em 24 corridas; 102 pontos distribuídos por corrida.
- Manter quantitativos aprovados (Empire Bronze: 16; Empire Silver: 14; Empire Gold: 12) mediante trocas de vagas. Avaliar as promoções/rebaixamentos na transição de temporada; não está definida a quantidade máxima de trocas nem o tratamento de várias promoções simultâneas.
- Primeiro ciclo: temporadas 1–5 com o regulamento inicial; anúncio na temporada 5 e novo regulamento na temporada 6; próximo anúncio na 10 e mudança na 11. Marco inicial confirmado em 031A.24.
- Validar automaticamente projetos, instalações e despesas sujeitas ao teto antes de executar operações incompatíveis. Componente legal fabricado fica imediatamente liberado. Não confundir liberação automática com permissão de usar peças incompatíveis. Não há sistema de trapaça regulamentar planejado. Alcance da proibição sobre incidentes, erros de pilotos, limites de pista e penalidades esportivas deverá ser confirmado em F1000-024.
### Pendências de implementação conceitual
- Diferenças tecnológicas concretas, limites e peças por categoria (F1000-018/020).
- Valores e escopo do teto, requisitos de solvência, prazo para recuperação, ativos/infraestrutura mínimos por categoria (F1000-015/016).
- Desempate em pontos de acesso, número de vagas/trocas por transição, prioridade entre rebaixamentos financeiros e esportivos, reposição no último nível e procedimento quando nenhuma equipe cumprir os requisitos.
- Pontuação em empates, abandono, desclassificação, corrida interrompida, volta rápida por piloto não classificado, critérios de desempate de campeonatos; formato de fins de semana e eventuais sprints (F1000-021/024). Premiações financeiras (F1000-015).
- Escopo e início dos ciclos regulatórios; regras para adaptação, venda e estudo de componentes incompatíveis.
- Não reabrir decisões aprovadas sem solicitação do criador.

## F1000-014 — Circuitos, calendário, setores e logística [APROVADO]
### Decisões expressas do criador
- 014.01: circuitos fictícios inspirados em circuitos reais.
- 014.02: categorias compartilham alguns circuitos, mas possuem calendários diferentes.
- 014.03: 48 circuitos no universo inicial.
- 014.04: alterações do calendário somente a cada cinco temporadas.
- 014.05: campeonato de março a dezembro.
- 014.06: pré-temporada começa em 1º de janeiro.
- 014.07: distância aproximada de 305 km em todas as categorias, com exceções por circuito.
- 014.08: **cinco setores visíveis, sem trechos/subdivisões internos em todos os circuitos**. A observação final expressa do criador substitui a opção selecionada anteriormente (três setores e múltiplos segmentos internos); esta opção está superada e não deverá orientar o design.
- 014.09: atributos individuais detalhados por circuito.
- 014.10: clima baseado na localização geográfica e época do ano.
- 014.11: aderência, temperatura, água e secagem dinâmicas. Emborrachamento originalmente aprovado, removido por 023.30.
- 014.12: corridas noturnas permitidas, com diferenças térmicas e climáticas.
- 014.13: todos os circuitos possuem a mesma abrasividade do asfalto. Não criar índice de abrasividade variável por circuito; outras condições podem causar diferenças de desgaste.
- 014.14: logística e transporte simulados exclusivamente por custos fixos por corrida; não simular transporte, prazos ou rotas dependentes da sede/circuito.
- 014.15: apenas pilotos acumulam experiência individual por circuito; não atribuir essa progressão a engenheiros.
- 014.16: originalmente previa novos circuitos; substituída por 030.15, que fixa permanentemente os 48 circuitos iniciais. Revisão quinquenal pode trocar pistas no calendário dentro desse catálogo.
- 014.17: corridas sempre realizadas nas datas previstas; não adiar ou cancelar provas.
- 014.18: relatório técnico pré-corrida completo com características, histórico, clima e componentes recomendados.
- Mantêm-se as 24 corridas anuais por categoria, aprovadas em F1000-013.
### Interpretações e propostas (não são decisões adicionais aprovadas)
- Introduzir novos circuitos no calendário nas revisões quinquenais, preservando 24 corridas por categoria. A quantidade de 48 é tratada como catálogo inicial; confirmar se constitui limite permanente ou se catálogo pode crescer.
- A ficha técnica pode incluir extensão, voltas, curvas, exigência de potência/aerodinâmica/frenagem/suspensão/refrigeração, facilidade de ultrapassagem, risco climático e esforço físico; não incluir abrasividade diferenciada. Atribuir características e exigências a cada um dos cinco setores, sem entidades de segmentos internos; o desenho pode conter curvas e retas, mas não são subdivisões adicionais do modelo de setores.
- Relatórios individuais de tempos por volta e setor; F1000-026 exclui referências comparativas de adversários e comparação entre pilotos. Resultados públicos de corrida permanecem. A experiência do piloto influencia seu desempenho conforme mecânica a discutir.
- Datas e calendário não sofrem alterações por clima extremo. Definir posteriormente como neutralizações ou interrupções de sessão funcionam sem cancelamento/adiamento de corrida (F1000-024); não presumir que correr em condições extremas é obrigatório em tempo integral.
### Pendências
- Catálogo dos 48 circuitos (nomes, países, traçados originais, comprimentos e atributos dos cinco setores), critérios de originalidade e avaliação de direitos.
- Distribuição dos 24 eventos por categoria, datas, sobreposição de circuitos, janela de revisões e critérios para introduzir novos circuitos.
- Critérios para número de voltas, arredondamento da distância e exceções; horários locais, corridas diurnas/noturnas.
- Escala dos atributos dos circuitos/setores; modelo de clima regional e evolução das condições; experiência dos pilotos por pista (F1000-017/023).
- Custo fixo de logística por corrida, diferente por categoria (F1000-015); valores pendentes. Não há benefícios/desvantagens econômicas por país da sede (F1000-016).
- Conciliar avanço gerencial de três dias com datas obrigatórias de eventos; regras de fim de semana (F1000-021).

## F1000-015 — Economia e gestão financeira [APROVADO]
### Decisões expressas do criador
- 015.01: moeda do jogo — dólar ($).
- 015.02: um investidor principal.
- 015.03: investidores oferecem financiamento mediante metas contratuais, sem participação societária ou dividendos.
- 015.04: número de patrocinadores simultâneos limitado pelos espaços disponíveis no carro e na equipe.
- 015.05: contratos negociáveis de uma a cinco temporadas.
- 015.06: pagamento dos patrocinadores depende das condições de cada contrato.
- 015.07: metas contratuais baseadas exclusivamente na posição no campeonato de construtores.
- 015.08: multas progressivas com percentual crescente conforme a distância da meta, com limite máximo.
- 015.09: bônus financeiros ao superar expectativas.
- 015.10: premiação financeira por corrida conforme posição dos pilotos.
- 015.11: todas as equipes recebem premiação do campeonato proporcional à classificação.
- 015.12: distribuição anual de receitas dos direitos de transmissão entre as equipes.
- 015.13: permitir venda de componentes físicos, não venda/licenciamento de projetos tecnológicos.
- 015.14: permitir comercializar materiais excedentes.
- 015.15: pagamento mensal de salários.
- 015.16: empréstimo padronizado para todas as equipes.
- 015.17: concessão de empréstimos baseada somente em reputação e capacidade financeira, sem ativos como garantia.
- 015.18: teto orçamentário incide sobre desenvolvimento, fabricação, engenharia e operação esportiva.
- 015.19: tetos anuais de referência: Empire Bronze = $25.000.000; Empire Silver = $75.000.000; Empire Gold = $200.000.000. Substituem exemplos anteriores.
- 015.20: todo saldo financeiro não utilizado permanece para a temporada seguinte.
- 015.21: preços, salários e tetos podem variar ao longo das temporadas (inflação).
- 015.22: logística tem custo fixo por corrida, diferente por categoria; não depende de rota ou distância.
- 015.23: não simular impostos.
- 015.24: relatórios financeiros de fluxo de caixa, receitas, despesas, patrimônio, dívidas e projeções.
- 015.25: alertas de vencimentos, risco de insolvência, multas e aproximação do teto.
- 015.26: negociação comercial consiste apenas em aceitar ou recusar propostas recebidas; não há contrapropostas. Prazos, metas e valores podem variar entre ofertas, mas não são editados pelo jogador.
### Encerramento de contratos na promoção [REGRA ATUALIZADA F1000-016]
A observação original F1000-015 dizia todos os contratos; a decisão posterior 016.26 restringiu a regra aos contratos comerciais (investidor e patrocinadores) e de fornecedores. Estes terminam sem multas de rescisão e exigem novas contratações; pilotos e funcionários mantêm seus contratos. Não presumir extinção de dívidas ou multas já constituídas. Rebaixamento segue mesma regra de encerramento conforme 029A.32; pagamentos antecipados e acertos de metas encerradas ainda a detalhar.
### Regras complementares de coerência
- Um investidor principal é escolhido no início da carreira; ofertas de investimento/patrocínio maiores vinculam-se a posições mais ambiciosas. As ofertas apresentam condições previamente estabelecidas; aceitar ou recusar.
- A duração de uma a cinco temporadas é variável entre propostas; a palavra "negociáveis" não autoriza contrapropostas, conforme 015.26.
- Distinguir caixa disponível de teto regulamentar. O saldo de caixa é carregado; o teto é anual. F1000-029A.25: não transportar margem de teto não utilizada e bloquear automaticamente novas despesas sujeitas ao limite, conforme proibição de infrações. Definir como tratar compromissos assumidos e despesas obrigatórias.
- A venda de ativos para recuperação financeira (F1000-012) permanece permitida, mas ativos não são garantias de empréstimos.
- País da sede não influencia vantagens/desvantagens econômicas ou operacionais (regra posterior F1000-016).
### Parâmetros pendentes
- Tabelas de capital inicial, valores de patrocínio, prêmios por posição individual e por campeonato, distribuição de transmissão, preços de venda de materiais/peças, custos fixos de logística por categoria e curva de inflação.
- Fórmulas de multa progressiva, teto da multa, bônus por superação, base de cálculo, datas de pagamento, regras de múltiplos contratos e de encerramento; exemplos matemáticos anteriores não são aprovados.
- Espaços e classes de exposição comercial, regras de exclusividade, calendário de ofertas e disponibilidade por reputação.
- Empréstimo padronizado: juros, prazo, parcelas, limite, requisitos, inadimplência e recuperação. Critérios de falência e requisitos financeiros mínimos de promoção/rebaixamento.
- Classificação de despesas do teto, momento de contabilização, gastos com carro do próximo ano, infraestrutura e folha, tratamento de compromissos e transição de categoria. Valores de referência aprovados não são garantia de balanceamento final.
- Datas mensais de folha e conciliação com turnos de três dias; detalhes dos relatórios, projeções e alertas.
- F1000-016 delimitou o encerramento na promoção aos contratos comerciais e de fornecedores, mantendo pilotos e funcionários; confirmar obrigações financeiras já constituídas e regras de rebaixamento.

## F1000-016 — Estrutura empresarial, instalações e funcionários [APROVADO]
### Decisões expressas do criador
- 016.01: oito grupos de instalações: sede administrativa, fábrica de componentes, centros de pesquisa, túnel de vento, centro de supercomputação, almoxarifado, garagem/montagem e centro de treinamento.
- 016.02: sete centros especializados: aerodinâmica (asas e assoalho); carroceria (sidepods e cobertura do motor); unidade de potência (motor, turbo, escapamento); híbrido (ERS/bateria); transmissão (câmbio); chassi e suspensão (monocoque e suspensões); sistemas auxiliares (freios e radiadores).
- 016.03: dez níveis de instalações, exceto o almoxarifado, limitado a cinco níveis por decisão posterior expressa do criador.
- 016.04: sem limite de nível por categoria, respeitando demais requisitos e limites regulamentares.
- 016.05: construções e melhorias exigem dinheiro e tempo.
- 016.06: várias construções simultâneas permitidas.
- 016.07: manutenção mensal fixa conforme nível.
- 016.08: todas as instalações são próprias, sem aluguel.
- 016.09: permitir venda de instalações para recuperar capital.
- 016.10: nível do centro determina capacidade de engenheiros e projetos simultâneos.
- 016.11: nível da fábrica limita componentes em produção simultânea.
- 016.12: nível do almoxarifado determina capacidade de armazenamento.
- 016.13: supercomputação combina capacidade da instalação e limite regulamentar.
- 016.14: túnel de vento combina capacidade da instalação e limite regulamentar.
- 016.15: equipes sem supercomputador/túnel de vento podem contratar testes externos mediante pagamento.
- 016.16: seis departamentos: engenharia, fabricação, operação esportiva, administração, comercial e desenvolvimento de pilotos.
- 016.17: cadastro individual com nome, idade, salário, atributos e histórico.
- 016.18: atributos individuais de 0 a 100, sem nível geral de funcionário. Referências anteriores a nível do engenheiro passam a significar seus atributos relevantes.
- 016.19: engenheiros generalistas e especialistas.
- 016.20: distribuição automática de atividades. Observação do criador: funcionário é contratado para um setor específico; a distribuição automática respeita esse setor e a disponibilidade do profissional.
- 016.21: experiência por trabalho, estudos e treinamentos.
- 016.22: mercado de profissionais disponíveis e possibilidade de contratar de equipes rivais.
- 016.23: contratos de funcionários de uma a cinco temporadas.
- 016.24: demissão permitida com multa quando houver quebra contratual.
- 016.25: não simular moral ou satisfação profissional.
- 016.26: na promoção, encerrar somente contratos comerciais e de fornecedores sem multa, mantendo pilotos e funcionários. Esta decisão específica substitui a redação ampla do F1000-015.
- 016.27: permitir novas propostas aos mesmos profissionais após promoção, quando necessário, sem obrigar rescisão de contratos ativos.
- 016.28: manter todo patrimônio após promoção ou rebaixamento, respeitando requisitos da nova categoria.
- 016.29: **não há vantagens/desvantagens associadas ao país da sede**, por observação final expressa do criador, que substitui a opção selecionada de influência em custos de construção e a regra 012.06 anterior. País continua elemento de identidade, sem efeito econômico ou de disponibilidade.
- 016.30: não permitir mudar sede durante a carreira.
### Propostas e pendências
- Os oito grupos correspondem a 14 unidades evolutivas se os sete centros forem tratados individualmente; nomenclatura e estrutura de telas a detalhar.
- Capacidade interna efetiva de testes pode ser o mínimo entre capacidade instalada e quota regulamentar (fórmula proposta); quotas e compartilhamento com testes externos aprovados em F1000-018E. Definir capacidade por nível, acesso externo após esgotar capacidade própria, custos, duração e elegibilidade.
- Tabelas de custos, prazos, manutenção, capacidades e efeitos para cada nível de cada instalação; requisitos mínimos por categoria e dependências de venda/upgrade; tratamento de estoque acima da capacidade após venda e de projetos já em execução.
- Definir cargos e atributos por setor, especialidades, regras de alocação automática, prioridades quando faltar mão de obra, quantidade mínima de funcionários, salários, evolução e aposentadoria. Sem moral/satisfação ou nota geral.
- Engenharia ocupada no estudo de peça não está disponível para desenvolvimento concorrente que exija seu tempo. Definir impacto de generalistas/especialistas nos projetos, capacidade e qualidade em F1000-018.
- Confirmar efeitos da promoção e rebaixamento sobre obrigações anteriores, empréstimos, contratos já vencidos e propostas de recontratação; não extinguir dívidas por inferência.
- País da sede e nacionalidade são elementos de identidade, não vantagens econômicas, e sede não pode mudar. Nenhum sistema de custo de construção por país.

## F1000-017 — Pilotos, contratos e formação de talentos [APROVADO]
### Decisões expressas do criador
- 017.01: aprovar os 16 atributos: velocidade (ritmo), classificação (volta rápida), consistência, ultrapassagem, defesa, frenagem, reflexos, controle de pneus, gestão de combustível, gestão de energia, desempenho na chuva, resistência física, concentração, feedback técnico, adaptabilidade e aprendizado.
- 017.02: escala de 0 a 100 sem nível geral.
- 017.03: potencial individual por atributo.
- 017.04: potencial apresentado como estimativa.
- 017.05: evolução mediante experiência em corridas, treinos e treinamento especializado.
- 017.06: idade mínima de 18 anos para pilotos das categorias principais, sem idade máxima obrigatória; jovens promessas têm faixa específica conforme 017.23.
- 017.07: aposentadoria individual influenciada por idade e desempenho.
- 017.08: declínio progressivo dos atributos físicos com envelhecimento.
- 017.09: não simular personalidade, moral ou satisfação.
- 017.10: contratos de uma a cinco temporadas.
- 017.11: apenas aceitar ou recusar propostas, sem contrapropostas.
- 017.12: salário mensal e bônus por desempenho.
- 017.13: rescisão antecipada mediante multa.
- 017.14: contratar pilotos de equipes rivais mediante rescisão quando aplicável.
- 017.15: reserva pode substituir titulares; F1000-021.12 restringe treinos livres oficiais aos titulares e F1000-022 confirma substituição para todo o final de semana, assumindo temporariamente posição titular. Reserva permitido em testes de pré-temporada (024.20); substituição antes do primeiro treino, sem troca durante evento (024.19).
- 017.16: lesões por acidentes e períodos de recuperação originalmente aprovados; revogados por F1000-024.17–18 e observação final. Sem lesões ou mortes.
- 017.17: fadiga durante corrida influenciada por agressividade, resistência física, clima e circuito.
- 017.18: recuperação progressiva entre corridas conforme descanso e treinamento.
- 017.19: experiência individual de cada piloto em cada um dos 48 circuitos permanentes conforme 030.15.
- 017.20: adaptação a novos carros e configurações.
- 017.21: academia permite acompanhar e financiar jovens.
- 017.22: quantidade de jovens financiados limitada pelo nível do centro de treinamento.
- 017.23: jovens promessas de 16 a 23 anos.
- 017.24: categorias juvenis simplificadas simuladas abaixo da Empire Bronze.
- 017.25: prioridade contratual de contratação de pilotos financiados.
- 017.26: compensação financeira pela transferência de pilotos financiados.
- 017.27: jogador escolhe atributos prioritários do treinamento.
- 017.28: novos pilotos fictícios gerados a cada temporada, com nacionalidades e características variadas.
- 017.29: atributos dos adversários estimados com base em observação e dados históricos.
- 017.30: histórico completo de equipes, corridas, vitórias, títulos, contratos e evolução.
- Sem observações adicionais.
### Regras consolidadas
Dois titulares e um reserva por equipe do jogador; contratos de pilotos permanecem ativos na promoção (F1000-016). A faixa juvenil não autoriza ingresso nas três categorias principais antes dos 18 anos. A idade de 23 é o limite da faixa de jovens promessas, não de pilotos contratados; tratamento de financiados que ultrapassam essa idade ainda a definir. Somente pilotos acumulam experiência específica por circuito (F1000-014). A simulação juvenil é simplificada e não cria nova categoria jogável de gestão por inferência. Metas de investidores/patrocinadores exclusivamente de construtores não impedem bônus individuais de pilotos previstos em contrato.
### Propostas e pendências
- Separar atributos permanentes, potencial estimado por atributo, experiência por circuito, adaptação ao carro e fadiga como dados distintos; sem lesões. Curvas de evolução ilustrativas anteriores não são fórmulas aprovadas.
- Definir atributos observáveis com precisão para pilotos próprios e incerteza dos adversários/potencial, mecanismos de observação, evolução, declínio, aposentadoria e geração de profissionais.
- Definir custos de academia, vagas por nível do centro de treinamento, competições juvenis, regras de preferência, compensação, duração e encerramento de financiamento, inclusive ao atingir 24 anos.
- Definir elegibilidade e momento da substituição de titulares/reserva, treinamento em sessões, substituições durante fim de semana, pontuação individual e histórico.
- Definir prazos de recuperação da fadiga, prevenção de sobrecarga e interação entre descanso e treino. Fadiga não é moral/satisfação.
- Salários, bônus, multas, critérios de propostas e transferências; não presumir renovação automática, quantidade de sessões de treinamento ou limites por atributo além de 0–100.
- Atributos de pilotos detalhados no motor de corrida em F1000-022/023; tabelas de custos e capacidades em F1000-015/016 e balanceamento F1000-029.

## F1000-018A — Regras gerais de engenharia [APROVADO COM PENDÊNCIAS]
### Decisões expressas do criador
- 018A.01: cada desenvolvimento gera somente uma peça física.
- 018A.02: permitir fabricar novas unidades de projetos existentes.
- 018A.03: unidades do mesmo projeto podem apresentar atributos diferentes.
- 018A.04: discutir cada atributo comum separadamente; discussão concluída em F1000-018A.1, que define os atributos oficiais.
- 018A.05: atributos qualitativos de 0 a 100 e unidades reais para peso, potência e demais grandezas físicas.
- 018A.06: não possuir nota geral de qualidade; avaliar atributos individuais.
- 018A.07: distribuir 100 pontos entre objetivos técnicos.
- 018A.08: permitir novas versões de projetos anteriores, respeitando a biblioteca anual.
- 018A.09: código de projeto, revisão e número de série individual. F1000-020.07 simplifica a montagem para modelo/versão; manutenção de identificador interno único para regras por unidade é interpretação explicitada.
- 018A.10: desenvolvimento para temporada atual ou seguinte.
- 018A.11: testes opcionais, melhorando conhecimento e possibilidade de revisão.
- 018A.12: resultados combinam conhecimento técnico e possibilidade de melhoria.
- 018A.13: permitir revisar antes da fabricação, consumindo tempo e recursos.
- 018A.14: projetos podem apresentar resultados inferiores aos esperados.
- 018A.15: cancelamento com recuperação parcial de recursos.
- 018A.16: simultaneidade limitada pela capacidade dos centros e engenheiros disponíveis.
- 018A.17: especialistas têm vantagens nos componentes de sua área.
- 018A.18: desmontagem para estudo concede experiência nos atributos técnicos relacionados à peça.
- 018A.19: apenas componentes fabricados pela própria equipe podem ser estudados; componentes comprados de fabricantes externos não são elegíveis.
- 018A.20: desmontagem não recupera materiais, somente experiência.
- 018A.21: permitir fabricação em lotes de várias unidades do mesmo projeto.
- 018A.22: observação final "Projetos antigos - manter só do ano" substitui a alternativa selecionada de biblioteca completa de projetos reproduzíveis. Biblioteca de produção limitada ao ano e aos projetos destinados à temporada seguinte, conforme F1000-018A.1.20.
- 018A.23: preservar experiência dos engenheiros mesmo quando projetos se tornam obsoletos.
- 018A.24: reparação de determinadas peças mediante custo e tempo; observação final "Reparação de componentes - permitido, mas repara só 15 a 20". F1000-018A.1 esclareceu: 15–20% da condição perdida, até duas reparações por unidade e redução permanente de confiabilidade.
- 018A.25: dados técnicos de componentes adversários estimados por observação e desempenho.
### Interpretações propostas, a confirmar
- Cada desenvolvimento concluído gera um registro de projeto e uma unidade física inicial; reproduções posteriores usam o projeto sem reiniciar o desenvolvimento. Definir momento e custo da primeira fabricação, consumo de materiais e capacidade fabril. Não confundir unidade inicial com lote.
- Biblioteca da temporada atual e seguinte confirmada em 018A.1.20; anteriores apenas no histórico. Peças físicas de temporadas anteriores não utilizáveis, com desvalorização na venda/estudo.
- Interpretação anterior de pontos percentuais fixos foi superada: reparar 15–20% da condição perdida, máximo duas vezes, com redução permanente de confiabilidade. Ver 018A.1.
- Cancelamento: definir percentuais e quais recursos ainda podem ser recuperados; tempo decorrido não é restituível (proposta).
- Não impor nota geral, qualidade construtiva ou geração tecnológica; atributos comuns definidos em 018A.1. Objetivos elegíveis serão definidos por componente; 100 pontos podem ser concentrados em um único atributo.
### Próximas sub-rodadas
- F1000-018A.1: atributos comuns, prioridades e regras de reparação/biblioteca — concluído.
- F1000-018B: aerodinâmica e carroceria (5 tipos) — concluído.
- F1000-018C: unidade de potência e transmissão (5 tipos) — concluído.
- F1000-018D: chassi, suspensões, freios e radiadores (5 tipos) — concluído.
- F1000-018E: tecnologias adicionais por categoria — concluído.
- F1000-018F: capacidades, testes, fabricação e evolução tecnológica — concluído.

## F1000-018A.1 — Atributos comuns e vida útil [APROVADO]
- 018A.1.01: excluir qualidade construtiva; efeitos dos materiais diretamente nos atributos individuais.
- 018A.1.02: confiabilidade 0–100 influencia risco de falhas.
- 018A.1.03: durabilidade 0–100 influencia velocidade do desgaste.
- 018A.1.04: peso individual em kg.
- 018A.1.05: condição física individual de 0 a 100%.
- 018A.1.06: complexidade de fabricação 0–100 influencia custo e prazo.
- 018A.1.07: custo registrado individualmente por unidade.
- 018A.1.08: identificar projeto por ano, código e revisão; sem atributo de geração tecnológica. Identificador individual interno proposto para conciliar as regras por unidade com a interface simplificada de F1000-020.07.
- 018A.1.09: registrar quilômetros percorridos por cada unidade física.
- 018A.1.10: desempenho permanece igual até ocorrer uma falha; não reduzir desempenho gradualmente por desgaste. Falhas e indisponibilidade a detalhar.
- 018A.1.11: desgaste influenciado pelo circuito, configurações, condução, clima e durabilidade. Abrasividade do asfalto continua uniforme entre circuitos.
- 018A.1.12: toda peça nova começa com 100% de condição.
- 018A.1.13: cada reparação recupera entre 15% e 20% da condição perdida, não pontos percentuais fixos. Fórmula: condição posterior = condição anterior + (100 - condição anterior) × taxa de recuperação, taxa entre 0,15 e 0,20.
- 018A.1.14: máximo de duas reparações por unidade.
- 018A.1.15: reparação reduz permanentemente a confiabilidade, além de recuperar condição. Penalidade de 5 pontos por reparação confirmada em 029C.27.
- 018A.1.16: condição zerada impede utilização; estudo permitido quando elegível. Não recuperar peça zerada por reparação (interpretação da opção selecionada em oposição à alternativa de reparação).
- 018A.1.17: venda de componentes usados permitida, valor proporcional ao desgaste.
- 018A.1.18: estudo de peças próprias independentemente da condição; peças compradas de fabricantes continuam inelegíveis ao estudo.
- 018A.1.19: experiência de estudo depende da tecnologia da peça e do conhecimento atual do engenheiro.
- 018A.1.20: biblioteca ativa conserva projetos da temporada atual e destinados à próxima; demais apenas no histórico, sem reprodução.
- 018A.1.21: peças físicas de temporadas anteriores não podem ser utilizadas, apenas vendidas ou estudadas quando elegíveis, mesmo se tecnicamente compatíveis.
- 018A.1.22: distribuir 100 pontos entre atributos específicos e comuns elegíveis de cada componente.
- 018A.1.23: permitir concentrar todos os 100 pontos em um único atributo.
- 018A.1.24: escolher desenvolvimento rápido, normal ou prolongado, com diferenças de custo e potencial técnico.
- 018A.1.25: apresentar estimativas antes da fabricação; revelar atributos reais após fabricar.
### Observação adicional aprovada
Peças físicas de temporadas anteriores perdem de 30 a 50% do retorno financeiro na venda ou do bônus de experiência no estudo após a temporada. Aplicar somente a ações elegíveis; a fórmula de definição do percentual, relação com desgaste e eventual acúmulo por vários anos estão em aberto. Preservar projetos destinados à temporada seguinte; não invalidar prematuramente componentes destinados à próxima temporada (interpretação a confirmar quanto à fabricação antecipada).
### Pendências
- Fórmula de falha e relação entre condição, confiabilidade e utilização; proposta de risco crescente com desgaste, sem redução progressiva de desempenho. Definir consequências de falhas parciais/total.
- Peças reparáveis, duração, custo, escolha da recuperação dentro de 15–20% e penalidade permanente de confiabilidade; sem confundir recuperação com restauração integral.
- Preços de venda, curva de desgaste, regras de experiência e de desvalorização sazonal.
- Atributos elegíveis por componente, efeito de prioridades e prazos, estimativas/testes e revelação pós-fabricação.
- Não criar nota geral, atributo de qualidade construtiva nem de geração tecnológica. Tecnologia da peça para cálculo de estudo pode ser inferida de projeto/atributos, sem novo atributo de geração.

## F1000-018B — Aerodinâmica e carroceria [APROVADO]
### Atributos específicos oficiais (25; todos em escala 0–100)
| Componente | Atributos |
| --- | --- |
| Asa dianteira (5) | Pressão aerodinâmica em baixa, média e alta velocidade (três atributos separados); eficiência aerodinâmica; arrasto aerodinâmico |
| Asa traseira (6) | Pressão aerodinâmica em baixa, média e alta velocidade (três atributos separados); estabilidade traseira; eficiência aerodinâmica; arrasto aerodinâmico |
| Assoalho (6) | Eficiência do efeito solo; pressão aerodinâmica em média e alta velocidade (dois atributos separados); estabilidade aerodinâmica; eficiência do difusor; arrasto aerodinâmico |
| Sidepods (4) | Eficiência de refrigeração; direcionamento do fluxo de ar; eficiência aerodinâmica; arrasto aerodinâmico |
| Cobertura do motor (4) | Dissipação térmica; direcionamento do fluxo traseiro; eficiência aerodinâmica; arrasto aerodinâmico |
As listas finais expressas pelo criador substituem as alternativas de sete atributos em 018B.01 e 018B.03. Não criar atributos próprios de resistência ao ar sujo, direcionamento do fluxo da asa dianteira ou tolerância à variação de altura do assoalho. Isso não elimina os efeitos de ar sujo e altura aprovados separadamente. Aplicar os atributos comuns de F1000-018A.1.
### Decisões expressas do criador
- 018B.01: cinco atributos da asa dianteira conforme observação final, em substituição aos sete originalmente propostos.
- 018B.02: seis atributos da asa traseira.
- 018B.03: seis atributos do assoalho conforme observação final, em substituição aos sete originalmente propostos.
- 018B.04: quatro atributos dos sidepods.
- 018B.05: quatro atributos da cobertura do motor.
- 018B.06: cada componente influencia o carro independentemente; não simular bônus/penalidades de compatibilidade entre as cinco peças.
- 018B.07: índices de pressão aerodinâmica de 0 a 100, separados por faixa de velocidade quando definidos para a peça.
- 018B.08: arrasto aerodinâmico 0–100, quanto menor melhor.
- 018B.09: melhorar determinados atributos pode prejudicar outros.
- 018B.10: uma versão ativa por tipo de componente, sem alternância por circuito. F1000-018C.29–30 confirmou substituição definitiva por versão nova durante temporada, aplicável a todos os componentes.
- 018B.11: permitir ajustar inclinação das asas dianteira e traseira antes das corridas.
- 018B.12: ar sujo reduz eficiência aerodinâmica ao acompanhar outros carros.
- 018B.13: vento influencia estabilidade, arrasto e desempenho aerodinâmico.
- 018B.14: altura do carro influencia efeito solo e estabilidade.
- 018B.15: túnel de vento testa apenas carro completo, não componentes isolados.
- 018B.16: supercomputador permite simular componentes e integração aerodinâmica.
- 018B.17: sidepods e cobertura influenciam conjuntamente a eficiência dos radiadores. Interpretar como contribuições ao sistema térmico, sem índice de compatibilidade.
- 018B.18: falhas ou danos podem reduzir desempenho aerodinâmico ou inutilizar peça. Desgaste normal não reduz progressivamente desempenho (018A.1.10).
- 018B.19: nenhuma das cinco peças aerodinâmicas/carroceria pode ser reparada; esta regra específica prevalece sobre regras gerais de reparação.
- 018B.20: geometria visual low-poly varia conforme características e evolução do projeto.
- 018B.21: relatórios individuais das peças e integrado do carro; F1000-026 restringe apresentação técnica aos atributos individuais, sem nota geral ou indicadores derivados, mantendo cálculos internos.
- 018B.22: não apresentar índice de compatibilidade; apresentar apenas efeitos nos atributos do carro.
### Pendências e propostas
- Definir faixas de velocidade, equações de contribuição de cada atributo, influência de arrasto, vento, ar sujo, altura e ajustes das asas, limites e resolução dos controles, compromissos entre prioridades e diferenças tecnológicas por categoria.
- Evitar duplicidade de efeitos entre eficiência, pressão e arrasto. Simular contribuições independentes e agregar para relatório/teste do carro completo; integração no supercomputador não cria bônus de compatibilidade. Refrigeração recebe efeitos dos componentes aprovados.
- Substituição definitiva de versão confirmada em F1000-018C.29–30; F1000-018D.27–28 aprova introdução gradual por carro e reposição emergencial com versões substituídas da temporada atual. Critérios de emergência pendentes.
- Definir condições, efeitos e substituição após dano ou falha; não permitir reparação dessas peças. Manter elegibilidade de venda/estudo conforme regras anteriores.
- Definir quotas e custos de testes em F1000-018F; geometria low-poly é representação visual, não obrigação de executar simulação CFD real (proposta).

## F1000-018C — Unidade de potência e transmissão [APROVADO]
### Atributos específicos oficiais (29)
| Componente | Atributos |
| --- | --- |
| Motor (7) | Potência máxima (cv); torque máximo (Nm); rotação máxima (RPM); eficiência de combustível (0–100); resposta do acelerador (0–100); resistência térmica (0–100); geração de calor (0–100) |
| ERS e bateria (7) | Potência elétrica máxima (kW); capacidade de armazenamento (kWh); potência de recuperação (kW); eficiência de recuperação (0–100); eficiência de descarga (0–100); resistência térmica (0–100); geração de calor (0–100) |
| Turbo (5) | Pressão de sobrealimentação (bar); eficiência de compressão (0–100); tempo de resposta (ms); resistência térmica (0–100); geração de calor (0–100) |
| Câmbio (6) | Tempo de troca de marcha (ms); eficiência de transmissão (0–100); capacidade máxima de torque (Nm); precisão das trocas (0–100); resistência térmica (0–100); geração de calor (0–100) |
| Escapamento (4) | Eficiência do fluxo de gases (0–100); contrapressão (0–100); dissipação térmica (0–100); resistência térmica (0–100) |
Aplicar atributos comuns de F1000-018A.1, sem nota geral. ERS e bateria constituem um único tipo de componente para o catálogo básico.
### Decisões expressas do criador
- 018C.01: sete atributos do motor aprovados.
- 018C.02: sete atributos do ERS e bateria aprovados.
- 018C.03: cinco atributos do turbo aprovados.
- 018C.04: seis atributos do câmbio aprovados.
- 018C.05: quatro atributos do escapamento aprovados.
- 018C.06: configuração do motor determinada pelo regulamento de cada categoria.
- 018C.07: componentes contribuem independentemente para os atributos finais, sem índice de compatibilidade.
- 018C.08: número de marchas definido pelo regulamento da categoria.
- 018C.09: relações de marcha fixas, determinadas durante o desenvolvimento.
- 018C.10: limite de rotações fixo, definido pelo motor.
- 018C.11: cinco níveis de utilização de combustível durante a corrida.
- 018C.12: cinco níveis independentes de utilização de energia durante a corrida.
- 018C.13: recuperação automática de energia em frenagens e condições favoráveis.
- 018C.14: modo ultrapassagem concede energia adicional específica para ultrapassagem, dentro do limite regulamentar. Manter a condição previamente aprovada de distância de até 1 segundo do carro à frente e controles estratégicos associados; detalhes da energia adicional e elegibilidade em F1000-022/023.
- 018C.15: bateria inicia corrida com 100% de carga.
- 018C.16: jogador determina combustível inicial antes da corrida.
- 018C.17: não permitir reabastecimento durante corrida.
- 018C.18: peso do combustível diminui conforme consumo, influenciando desempenho.
- 018C.19: simular somente uma temperatura geral da unidade de potência; não criar temperaturas individuais por componente. Atributos térmicos individuais contribuem para o comportamento térmico do conjunto.
- 018C.20: superaquecimento pode reduzir temporariamente potência e provocar falhas. Isso não altera regra de que desgaste normal não reduz progressivamente desempenho.
- 018C.21: falhas mecânicas parciais e totais conforme componente.
- 018C.22: motor reparável.
- 018C.23: ERS/bateria não reparável.
- 018C.24: turbo reparável.
- 018C.25: câmbio reparável.
- 018C.26: escapamento não reparável.
- 018C.27: limitar quantidade de unidades por piloto/posição no carro por temporada; tabela e regras de substituição, reparação e penalidade aprovadas em F1000-018E.
- 018C.28: testes da unidade de potência via supercomputador; não criar instalação específica adicional para testes de motores.
- 018C.29: permitir substituir definitivamente versão ativa por projeto novo durante a temporada, sem alternar versões por circuito. F1000-018D.27–28 permite atualização gradual por carro e exceção de reposição emergencial.
- 018C.30: aplicar regra de atualização definitiva a todos os componentes do carro. Resolve pendência de F1000-018B.10.
- 018C.31: geometria low-poly varia conforme evolução e características do projeto.
- Sem observações adicionais.
### Consolidação e pendências
- Reparáveis seguem F1000-018A.1: máximo duas reparações por unidade, recuperação de 15–20% da condição perdida, redução permanente de confiabilidade, custo e tempo. Não reparar ERS/bateria, escapamento nem as cinco peças aerodinâmicas.
- Uma versão ativa por tipo de componente em cada carro, com atualização gradual entre os dois carros e reposição emergencial de versão substituída (F1000-018D.27–28). Definir emergência, retorno à versão atual, estoques, projetos e fabricação em curso. Não limitar quantidade de atualizações por inferência.
- Definir configurações, marchas, valores físicos e limites regulamentares por categoria (F1000-018E), incluindo presença de turbo/híbrido, quotas de unidades por piloto, contagem de primeira utilização e troca em caso de dano, reparos, regras preventivas quando quota esgotada. Não presumir punição ou permitir infração.
- Definir equações de potência, torque, combustível, energia, temperatura geral e falhas, evitando dupla contagem entre motor, turbo, câmbio e escapamento. Energia adicional de ultrapassagem deve respeitar limites e regras ainda a detalhar (origem, consumo, duração, recarga, frequência e disponibilidade por categoria); não pressupor energia ilimitada.
- Definir capacidade de tanque, reserva inicial, efeitos de combustível, cinco níveis de controle, limites térmicos e efeitos de superaquecimento, comportamento de falhas e consequências, em F1000-020/022/023/024. Quotas e custos de simulação em F1000-018F.
- Interface e valores apresentados na rodada são meramente conceituais, não parâmetros técnicos aprovados.

## F1000-018D — Chassi, suspensões, freios e radiadores [APROVADO]
### Atributos específicos oficiais (23; escala 0–100)
| Componente | Atributos |
| --- | --- |
| Chassi (3) | Distribuição de peso; estabilidade estrutural; absorção de vibrações |
| Suspensão dianteira (6) | Aderência mecânica; estabilidade em frenagens; precisão de direção; absorção de irregularidades; conservação dos pneus; controle da altura dianteira |
| Suspensão traseira (6) | Aderência mecânica; eficiência de tração; estabilidade traseira; absorção de irregularidades; conservação dos pneus; controle da altura traseira |
| Freios (4) | Eficiência de frenagem; precisão de frenagem; resistência térmica; geração de calor |
| Radiadores (4) | Eficiência de refrigeração; capacidade de dissipação térmica; eficiência de circulação; resistência térmica |
As observações finais do criador substituem as listas de cinco atributos do chassi e freios originalmente selecionadas em 018D.01 e 018D.04. Não criar rigidez estrutural ou resistência a impactos como atributos específicos do chassi, nem dissipação térmica dos freios. Atributos comuns permanecem aplicáveis. Total consolidado de atributos específicos dos 15 tipos básicos: 25 aerodinâmica/carroceria + 29 unidade de potência/transmissão + 23 estrutura = 77.
### Decisões expressas do criador
- 018D.01: três atributos de chassi, conforme observação final.
- 018D.02: seis atributos da suspensão dianteira.
- 018D.03: seis atributos da suspensão traseira.
- 018D.04: quatro atributos dos freios, conforme observação final.
- 018D.05: quatro atributos dos radiadores.
- 018D.06: contribuições independentes ao desempenho final, sem compatibilidade entre componentes.
- 018D.07: não estabelecer peso mínimo.
- 018D.08: não permitir lastro. A parte da alternativa que menciona atender a peso mínimo fica superada pela observação expressa "Não terá peso mínimo". Peso continua influenciando desempenho, mas não existe piso regulamentar.
- 018D.09: distribuição de peso fixa conforme componentes instalados.
- 018D.10: rigidez das suspensões fixa após fabricação; não criar controle de acerto de rigidez.
- 018D.11: somente um ajuste geral de altura do carro.
- 018D.12: distribuição de frenagem ajustável somente antes da corrida.
- 018D.13: abertura de refrigeração ajustável antes da corrida, afetando refrigeração e arrasto.
- 018D.14: não simular temperatura dos freios.
- 018D.15: monitorar temperaturas dos pneus dianteiros e traseiros separadamente.
- 018D.16: registrar desgaste dos pneus dianteiros e traseiros separadamente.
- 018D.17: superaquecimento dos freios reduz eficiência de frenagem e aumenta risco de falhas. F1000-018E.21 aprovou cálculo de sobrecarga térmica sem temperatura em graus.
- 018D.18: falhas de suspensão parciais e totais.
- 018D.19: falhas dos freios podem reduzir eficiência ou causar falha total.
- 018D.20: falhas dos radiadores reduzem refrigeração e elevam temperatura geral da unidade de potência.
- 018D.21: chassi não reparável.
- 018D.22: suspensão dianteira reparável conforme regras gerais.
- 018D.23: suspensão traseira reparável conforme regras gerais.
- 018D.24: freios não reparáveis.
- 018D.25: radiadores reparáveis conforme regras gerais.
- 018D.26: atributos do chassi não influenciam lesões de pilotos; F1000-024 exclui completamente lesões.
- 018D.27: introdução gradual da nova versão nos dois carros, sem retorno voluntário a versões substituídas em cada carro.
- 018D.28: unidades de versões substituídas podem ser utilizadas como reposição emergencial; exceção específica à regra geral de não retornar a versões antigas (018C.29–30), sem autorizar alternância por circuito.
- 018D.29: salvar configurações específicas por circuito e piloto.
- 018D.30: engenheiros e pilotos fornecem recomendações de configuração baseadas em atributos e treinos.
- 018D.31: geometria low-poly varia conforme características e evolução de projetos.
### Consolidação e pendências
- Seis tipos reparáveis: motor, turbo, câmbio, suspensão dianteira, suspensão traseira e radiadores. Nove não reparáveis: cinco aerodinâmicos/carroceria, ERS/bateria, escapamento, chassi e freios. Aplicar a regra geral de até duas reparações, recuperar 15–20% da condição perdida e reduzir confiabilidade permanentemente.
- Acertos aprovados: inclinação das asas dianteira/traseira, altura geral, distribuição de frenagem e abertura de refrigeração antes da corrida; não ajustar distribuição de peso, rigidez de suspensão, relações de marcha nem limite de rotações. Definir limites, unidades, efeitos, tempos e momento de bloqueio. Não criar atributo novo de rigidez de suspensão sem aprovação.
- F1000-018E.19–20 definiu emergência como ausência de unidade operacional da versão atual, podendo manter versão emergencial até fim da temporada. Registro e aplicação das quotas pendentes. Peças de temporadas anteriores continuam proibidas.
- Definir equações dos 23 atributos, cálculo de sobrecarga térmica dos freios sem simular temperatura, efeitos de falhas, desgaste/temperatura de pneus por eixo, parâmetros de refrigeração, configurações salvas e recomendações. Valores e interfaces ilustrativos não constituem decisões aprovadas.

## F1000-018E — Tecnologias e limites regulamentares por categoria [APROVADO]
### Configurações iniciais oficiais
| Parâmetro | Empire Bronze | Empire Silver | Empire Gold |
| --- | --- | --- | --- |
| Motor | 4 cilindros aspirado 2.0 L | V6 turbo 2.5 L | V8 turbo 2.4 L |
| Potência de referência (cv) | 450 | 700 | 1000 |
| Marchas | 6 | 7 | 8 |
| ERS | Ausente | Básico | Avançado |
| Potência elétrica de referência (kW) | Não aplicável | 75 | 150 |
| Teto anual de referência ($) | 25.000.000 | 75.000.000 | 200.000.000 |
Potência de referência não equivale ao teto regulamentar. F1000-018F definiu máximos de combustão 500/800/1150 cv, elétricos 100/200 kW (Empire Silver/Empire Gold) e baterias 5/10 kWh.
### Quotas aprovadas de unidades por temporada
| Componente | Empire Bronze | Empire Silver | Empire Gold |
| --- | --- | --- | --- |
| Motor | 5 | 5 | 4 |
| Turbo | Não aplicável | 5 | 4 |
| ERS/bateria | Não aplicável | 5 | 4 |
| Câmbio | 6 | 5 | 4 |
| Escapamento | 8 | 8 | 8 |
| Chassi | 4 | 4 | 4 |
| Demais componentes | Sem limite | Sem limite | Sem limite |
A tabela original aprovada incluía seis turbos para Empire Bronze, mas o motor aspirado escolhido em 018E.01 torna esse item inaplicável; ajuste de coerência registrado explicitamente. Não utilizar essa quota para outro componente.
### Limites oficiais de testes (observação final do criador)
| Recurso | Empire Bronze | Empire Silver | Empire Gold |
| --- | --- | --- | --- |
| Supercomputador | 50 | 60 | 70 |
| Túnel de vento | 10 | 15 | 20 |
| Teste de pista na pré-temporada | 5 | 5 | 5 |
Os limites de supercomputador e túnel de vento são por temporada conforme a rodada; os cinco testes de pista são restritos à pré-temporada. Interpretar inicialmente como quotas de equipe, a confirmar escopo, duração e contabilização de testes de pista (um ou dois carros por teste). Não confundir com sessões oficiais de treino livre, nem criar testes adicionais automaticamente. Testes externos consomem a mesma quota que os internos.
### Decisões expressas
- 018E.01: Empire Bronze, quatro cilindros aspirado 2.0 L.
- 018E.02: Empire Silver, V6 turbo 2.5 L.
- 018E.03: Empire Gold, V8 turbo 2.4 L, reforçado pela observação final.
- 018E.04: potências de referência 450/700/1000 cv.
- 018E.05: limite máximo regulamentar de potência por categoria; números pendentes.
- 018E.06: 6/7/8 marchas.
- 018E.07: Empire Bronze sem ERS, Empire Silver básico, Empire Gold avançado.
- 018E.08: em carros sem ERS, modo ultrapassagem concede potência temporária adicional do motor com aumento de consumo e desgaste; manter elegibilidade previamente definida.
- 018E.09: potências elétricas de referência 75/150 kW.
- 018E.10: limite de capacidade da bateria diferente por categoria; F1000-018F aprovou 5 kWh na Empire Silver e 10 kWh na Empire Gold.
- 018E.11: mesmos cinco componentes aerodinâmicos, com possibilidades tecnológicas distintas por categoria.
- 018E.12: não implementar aerodinâmica ativa.
- 018E.13: escala qualitativa 0–100 igual em todas as categorias, sem teto artificial distinto; limites físicos regulamentares permanecem.
- 018E.14: aprovar tabela de unidades apresentada, com ajuste de turbo Empire Bronze descrito acima.
- 018E.15: contabilizar unidade na primeira utilização em sessão oficial.
- 018E.16: reparação não consome nova quota de unidade.
- 018E.17: esgotada quota, permitir unidade emergencial mediante penalidade esportiva. Exceção regulamentada à proibição geral de infrações de 013.18; não autoriza outras infrações nem dispensa demais requisitos. Penalidade definida em F1000-018F: largada do final do grid, uma por corrida; aplicação e registro detalhados pendentes.
- 018E.18: piloto substituto assume quota restante do carro; não reiniciar quota por troca de piloto. Tratar como quota da posição esportiva do carro, embora a nomenclatura original seja por piloto.
- 018E.19: reposição emergencial de versão substituída apenas quando não houver unidade operacional da versão atual disponível.
- 018E.20: versão emergencial pode permanecer até fim da temporada; não obrigar retorno imediato. Não autoriza versões de temporadas anteriores ou alternância voluntária por circuito.
- 018E.21: calcular sobrecarga térmica dos freios sem simular temperatura em graus, preservando redução de eficiência e risco de falhas.
- 018E.22: observação final define quota do supercomputador em 50/60/70, substituindo alternativa de definição posterior.
- 018E.23: observação final define quota do túnel de vento em 10/15/20, substituindo alternativa de definição posterior.
- 018E.24: testes externos e internos compartilham mesma quota regulamentar.
- 018E.25: fabricantes externos oferecem componentes específicos por categoria.
- 018E.26: reduzir parte do conhecimento ao subir de categoria; F1000-018F definiu redução de 20% dos atributos técnicos; detalhes de cálculo e arredondamento e atributos elegíveis pendentes; percentual de rebaixamento aprovado em 020.04. Não confundir com perda por obsolescência de projetos, que permanece proibida pela regra 018A.23.
- 018E.27: mesmos níveis de instalações em todas as categorias, respeitando limites de uso; patrimônio mantido na promoção.
- 018E.28: mudanças quinquenais alteram somente parâmetros de desempenho; manter tecnologias e quotas. Preservar anúncio antecipado aprovado em F1000-013. Não alterar arquiteturas, componentes permitidos ou quotas em revisões regulares por inferência.
- Observação adicional: cinco testes de pista na pré-temporada em todos os campeonatos.
### Pendências
- Máximos de potência e bateria aprovados em F1000-018F; definir validação automática e demais parâmetros técnicos.
- Definir penalidade esportiva por unidade emergencial acima da quota, momento da aplicação e se cada unidade adicional gera penalidade; interação com pilotos reservas e sessões oficiais, registro por número de série, sem contagem duplicada de reparação. Definir se testes de pré-temporada contam como sessões oficiais para quota de componentes.
- Promoção reduz 20% dos atributos técnicos; rebaixamento também reduz 20% dos atributos técnicos (F1000-020.04). Definir arredondamento e atributos elegíveis; não reduzir experiência por mera alteração quinquenal.
- Definir capacidade interna por nível, duração/custos/efeitos de testes, acesso externo quando própria capacidade se esgota, organização dos cinco testes de pista e efeitos sobre conhecimento, desgaste e desenvolvimento em F1000-018F/021.
- Definir quais parâmetros de desempenho podem mudar em ciclo quinquenal, como peças podem se tornar incompatíveis sem alteração de tecnologia ou quotas, e relação com calendário de revisões.

## F1000-018F — Capacidades, testes, fabricação e evolução tecnológica [APROVADO]
### Capacidades oficiais por nível
| Nível | Engenheiros por centro | Projetos simultâneos por centro | Unidades simultâneas na fábrica | Jovens financiados |
| --- | --- | --- | --- | --- |
| 1 | 5 | 1 | 1 | 1 |
| 2 | 10 | 1 | 1 | 2 |
| 3 | 15 | 1 | 1 | 3 |
| 4 | 20 | 3 | 3 | 4 |
| 5 | 25 | 3 | 3 | 4 |
| 6 | 30 | 3 | 3 | 4 |
| 7 | 35 | 4 | 4 | 4 |
| 8 | 40 | 4 | 4 | 4 |
| 9 | 45 | 4 | 4 | 4 |
| 10 | 50 | 5 | 5 | 4 |
As observações finais substituem a progressão linear inicialmente selecionada em 018F.02–04. Interpretar "Peças por fabricação mesma lógica" como mesma tabela numérica de projetos (1/3/4/5, sem multiplicador de dois); "Jovens financiados até 4 no máximo" como mínimo entre nível do centro de treinamento e quatro. Interpretações explicitadas ao criador. Com sete centros no nível 10, capacidade agregada de 350 engenheiros e 35 projetos, e fábrica nível 10 com cinco unidades simultâneas.
### Decisões expressas
- 018F.01: cinco engenheiros por nível de cada centro.
- 018F.02: capacidade de projetos conforme tabela corrigida pelas observações.
- 018F.03: capacidade de fabricação conforme mesma lógica da tabela corrigida pelas observações.
- 018F.04: um jovem por nível do centro de treinamento, máximo de quatro pela observação final.
- 018F.05: sete testes internos de supercomputador por nível por temporada, respeitando quota regulamentar.
- 018F.06: dois testes internos de túnel de vento por nível por temporada, respeitando quota regulamentar.
- 018F.07: permitir testes externos após esgotamento de capacidade própria enquanto houver quota regulamentar; externos e internos consomem quota comum.
- 018F.08: cinco sessões de pista por equipe na pré-temporada, podendo usar os dois carros.
- 018F.09: um dia por sessão.
- 018F.10: circuitos definidos pelo calendário de pré-temporada.
- 018F.11: desgaste normal de componentes e pneus durante testes.
- 018F.12: não contabilizar unidades utilizadas exclusivamente na pré-temporada na quota anual; se utilizadas posteriormente em sessão oficial, contabilizar então.
- 018F.13: precisão das simulações melhora conforme nível da instalação e atributos dos engenheiros.
- 018F.14: testes internos exigem tempo e dinheiro.
- 018F.15: um teste simultâneo por instalação.
- 018F.16: nível do centro de pesquisa influencia apenas quantidade de engenheiros e projetos, não diretamente prazo ou potencial técnico. Qualificação e quantidade de engenheiros efetivamente envolvidos podem ter efeitos a definir.
- 018F.17: nível da fábrica influencia somente capacidade de fabricação, não diretamente prazo nem atributos da peça. Esta regra posterior substitui influência direta do nível fabril na qualidade, prevista inicialmente em F1000-006/007.
- 018F.18: impedir criação de projeto quando não houver engenheiros disponíveis; não criar fila de projetos nessa situação.
- 018F.19: produzir somente quando houver vaga imediata; sem fila de fabricação. Lotes respeitam capacidade disponível.
- 018F.20: cancelamento de fabricação permite recuperar parcialmente dinheiro e materiais ainda não consumidos.
- 018F.21: desenvolvimento rápido tem menor prazo e menor potencial técnico.
- 018F.22: desenvolvimento prolongado tem maior prazo, custo e potencial técnico.
- 018F.23: evolução de engenheiros direcionada aos atributos relacionados às atividades executadas.
- 018F.24: promoção reduz atributos técnicos em 20% relativos ao valor original (multiplicar por 0,8); arredondamento, atributos elegíveis e frequência a definir. Não reduzir atributos de pilotos ou demais funcionários por inferência.
- 018F.25: rebaixamento reduz conhecimento técnico; 020.04 aprovou 20% relativos, como na promoção.
- 018F.26: potência máxima de combustão Empire Bronze 500 cv, Empire Silver 800 cv, Empire Gold 1150 cv.
- 018F.27: potência elétrica máxima Empire Silver 100 kW, Empire Gold 200 kW; Empire Bronze não aplicável.
- 018F.28: capacidade máxima de bateria Empire Silver 5 kWh, Empire Gold 10 kWh; Empire Bronze não aplicável.
- 018F.29: ultrapassar quota de componentes mediante unidade adicional emergencial gera largada no final do grid.
- 018F.30: apenas uma penalidade por corrida, independentemente de quantas unidades adicionais a gerem.
- 018F.31: elaborar tabelas individuais de custos e prazos das instalações no balanceamento econômico.
- 018F.32: relatórios de engenharia incluem histórico de projetos, custos, testes, produção, evolução de atributos e produtividade.
### Pendências de implementação conceitual e balanceamento
- Quantificar custos, tempos, quantidade de engenheiros por projeto, duração de testes, efeitos dos testes e níveis dos profissionais, critérios de prioridade e cálculo de atributos; níveis dos centros e fábrica não conferem bônus diretos.
- Definir fórmula de consumo de materiais, capacidade do almoxarifado, lotes, reserva e cancelamento em F1000-019; definir como lidar com lotes maiores que vagas livres sem fila (proposta: limitar pedido às vagas livres).
- Definir escopo e arredondamento da redução técnica na promoção/rebaixamento, tratamento de engenheiros recém-contratados e transição de projetos.
- Definir aplicação de penalidade se troca ocorrer após classificação/largada, ordenação entre múltiplos penalizados, registro e momento de consumo de quota, evitando penalizar repetidamente unidade já contabilizada sem nova infração (proposta).
- Definir calendário e operação de testes de pista e sessões oficiais em F1000-021, critérios de adaptação e aquisição de dados.
- Definir em balanceamento as tabelas econômicas/operacionais ainda pendentes e a validação dos limites físicos. Nenhuma programação iniciada.

## F1000-019 — Materiais, almoxarifado e fornecedores [APROVADO]
### Decisões expressas do criador
- 019.01: seis classes: desconhecida, baixa, média, alta, altíssima e rara.
- 019.02: materiais genéricos classificados por qualidade, sem separar matérias-primas industriais.
- 019.03: reduzir aproximadamente pela metade o consumo originalmente proposto de 120 unidades por carro completo.
- 019.04: categorias superiores consomem mais materiais por componente.
- 019.05: qualquer combinação de classes, respeitando quantidade necessária.
- 019.06: qualidade influencia potencial dos atributos individuais, sem garantir melhoria nem bônus fixo.
- 019.07: permitir analisar previamente materiais desconhecidos mediante custo e tempo.
- 019.08: raros disponíveis em ofertas limitadas, contratos especiais e oportunidades esporádicas.
- 019.09: um fornecedor principal de materiais por equipe.
- 019.10: contratos de fornecimento exclusivamente anuais.
- 019.11: entrega contratual integral no início da temporada.
- 019.12: quantidades variáveis por fornecedor, reputação e valor contratual.
- 019.13: pagamento integral no início da temporada.
- 019.14: aceitar ou recusar propostas, sem contrapropostas.
- 019.15: mercado atualizado mensalmente.
- 019.16: preços fixos por classe, sujeitos apenas à inflação.
- 019.17: compras avulsas com entrega imediata.
- 019.18: materiais sem validade, preservados entre temporadas.
- 019.19: preservar estoque de materiais na promoção.
- 019.20: capacidade de armazenamento única compartilhada por materiais e componentes.
- 019.21: capacidade compartilhada reduzida pela metade; decisão complementar expressa: almoxarifado possui apenas cinco níveis, com capacidade máxima de 725 vagas no nível 5.
- 019.22: peças instaladas nos carros não ocupam almoxarifado.
- 019.23: bloquear novas compras e fabricação quando não houver espaço suficiente.
- 019.24: excedente de entregas contratuais aguarda espaço no fornecedor.
- 019.25: consumir todos os materiais imediatamente ao iniciar fabricação.
- 019.26: cancelamento devolve parcialmente materiais ainda não consumidos conforme regra anterior; conciliação operacional com 019.25 aprovada em 020.03.
- 019.27: selecionar materiais novamente em cada fabricação, sem reutilização de receita salva.
- 019.28: permitir vender qualquer classe disponível em estoque.
- 019.29: vários fabricantes externos com preços e atributos distintos por categoria.
- 019.30: componentes comprados geralmente inferiores ao potencial de desenvolvimento próprio, com variações entre fabricantes; não garantir que qualquer peça própria seja melhor.
- 019.31: compras individuais de componentes externos sem contrato obrigatório.
- 019.32: exibir atributos reais dos componentes externos antes da compra.
- 019.33: relatórios de estoque apresentam apenas quantidades atuais; não exigir histórico de movimentações na interface. Preservar registros mínimos necessários a custos, rastreabilidade e regras do jogo sem impor relatório adicional.
- 019.34: alertas de estoque mínimo, capacidade máxima e falta de sobressalentes.
### Tabelas quantitativas aprovadas em F1000-020.01–02
| Componente | Empire Bronze | Empire Silver | Empire Gold |
| --- | --- | --- | --- |
| Asa dianteira | 2 | 3 | 4 |
| Asa traseira | 2 | 3 | 4 |
| Assoalho | 4 | 5 | 6 |
| Sidepods | 3 | 4 | 5 |
| Cobertura do motor | 2 | 3 | 4 |
| Motor | 6 | 8 | 10 |
| ERS/bateria | N/A | 5 | 6 |
| Turbo | N/A | 3 | 4 |
| Câmbio | 4 | 5 | 6 |
| Escapamento | 1 | 2 | 3 |
| Chassi | 8 | 10 | 12 |
| Suspensão dianteira | 2 | 3 | 4 |
| Suspensão traseira | 2 | 3 | 4 |
| Freios | 2 | 3 | 4 |
| Radiadores | 1 | 2 | 3 |
| Total por carro | 39 | 62 | 79 |
| Total dois carros | 78 | 124 | 158 |
- Capacidade compartilhada aprovada em 020.02: 145 vagas por nível, níveis 1–5 (145, 290, 435, 580, 725). Uma unidade de material ou uma peça física ocupa uma vaga. Peças instaladas não ocupam vagas. Demais instalações mantêm dez níveis.
- Conciliação 019.25/26 aprovada em 020.03: debitar todos os materiais do estoque disponível no início; acompanhar utilização física na ordem e recuperar parcialmente os ainda não utilizados ao cancelar. Percentuais pendentes.
### Pendências
- Definir custo/tempo/quantidade por análise de materiais desconhecidos, método de revelação, probabilidades, efeito de misturas e classes, preços e venda.
- Definir critério de espaço livre considerando insumos debitados e vaga de saída reservada para produto acabado; não exceder capacidade em compras, fabricação ou cancelamento. Entregas contratuais pendentes permanecem no fornecedor; definir liberação e encerramento contratual, incluindo mudança de categoria.
- Definir devolução parcial em cancelamento e momento de consumo físico; lote não ultrapassa vagas imediatas de fabricação (F1000-018F).
- Determinar disponibilidade mensal, ofertas raras, fornecedores e fabricantes fictícios, valores e contratos. Compras avulsas externas não autorizam estudo de peças compradas, nem uso de versões ou peças de temporada proibidas.

## F1000-020 — Montagem, configuração e manutenção [APROVADO]
### Decisões expressas do criador
- 020.01: aprovar tabela de consumo de materiais de F1000-019, total 39/62/79 unidades por carro Empire Bronze/Empire Silver/Empire Gold.
- 020.02: 145 vagas compartilhadas por nível; cada unidade de material ou componente ocupa uma vaga; máximo cinco níveis e 725 vagas (revisão v0.18).
- 020.03: debitar todos os materiais no início de fabricação e recuperar parcialmente os ainda não utilizados no cancelamento. Controlar consumo físico interno sem disponibilizar insumos comprometidos.
- 020.04: rebaixamento reduz 20% dos atributos técnicos dos engenheiros, assim como promoção (redução relativa).
- 020.05: dois carros permanentes vinculados às posições dos pilotos titulares; não construir carros completos adicionais.
- 020.06: jogador escolhe individualmente os componentes de cada carro; sem montagem automática.
- 020.07: registrar somente modelo e versão dos componentes na montagem. Para conciliar com regras aprovadas de condição, quilometragem, reparações e quotas por unidade, manter identificador interno único da peça sem exigir administração de número de série na interface de montagem (interpretação explicitada, confirmado em 031A.16).
- 020.08: jogador autoriza cada substituição.
- 020.09: substituições exigem tempo conforme tipo de componente.
- 020.10: montagem/substituição sem custo adicional, considerando salários; reparação mantém custo e tempo aprovados anteriormente.
- 020.11: garagem níveis 1–3: 1 serviço simultâneo; 4–6: 3; 7–9: 4; 10: 5.
- 020.12: funcionários da fabricação também realizam montagem e manutenção; exceção expressa de atuação transversal à contratação por setor, sem duplicar disponibilidade.
- 020.13: distribuição automática entre profissionais disponíveis do setor.
- 020.14: atributos dos mecânicos influenciam prazo e eficiência.
- 020.15: somente iniciar serviços com capacidade imediata; sem fila de manutenção.
- 020.16: recomendações de manutenção preventiva, decisão do jogador.
- 020.17: reparações na garagem, conforme elegibilidade, máximo de duas reparações por unidade, recuperação de 15–20% da condição perdida, perda permanente de confiabilidade e custo/tempo.
- 020.18: transferir componentes entre carros respeitando versão, condição e quotas.
- 020.19: peso total soma componentes, estruturas fixas, piloto e combustível; sem peso mínimo e lastro.
- 020.20: validação regulamentar automática antes de sessões oficiais; sem homologação manual.
- 020.21: carro sem componente obrigatório não pode participar.
- 020.22: diagnóstico apresenta componente afetado, tipo de falha e consequências.
- 020.23: danos individuais nos componentes envolvidos em acidentes.
- 020.24: substituições entre sessões oficiais permitidas respeitando prazos, estoque e regulamento.
- 020.25: engenheiros recomendam configuração inicial, jogador pode alterar.
- 020.26: bloquear configurações após classificação, salvo exceções regulamentares.
- 020.27: durante corrida somente controles estratégicos de condução, combustível, energia e pneus.
- 020.28: exibir dados de cada carro separadamente, sem painel comparativo obrigatório.
- 020.29: retirar automaticamente peças das temporadas encerradas e encaminhá-las ao estoque respeitando capacidade; permanecem inelegíveis para uso conforme 018A.1.21 e desvalorizadas na venda/estudo.
- 020.30: relatório de manutenção apresenta somente condição atual dos componentes; registros internos necessários a outras regras não são um relatório histórico de manutenção.
- Sem observações adicionais.
### Pendências
- Capacidade e prioridade ao retirar peças de temporada encerrada quando não houver espaço (não descartar nem vender automaticamente sem aprovação).
- Definir prazos, atributos de mecânicos e técnicos, ocupação simultânea de fabricação e garagem, condições de reparo e perda de confiabilidade; identificar unidades internamente para evitar dupla contagem de quota em transferências, sem expor número de série na interface de montagem.
- Definir como a transferência entre carros consome quotas das respectivas posições, serviços entre sessões, exceções de configuração após classificação e penalidades.
- Definir peso de estruturas fixas, tanque/combustível, acertos e diagnóstico de falhas; montagem, manutenção e relatórios simplificados não eliminam requisitos internos de consistência.

## F1000-021 — Treinos livres, classificação e preparação [APROVADO]
### Formato oficial
- Mesmo formato nas três categorias, sem sprint.
- Dois treinos livres de 35 minutos (70 minutos totais), conforme observação final do criador, substituindo a seleção original de três sessões de 60 minutos.
- Classificação Q1/Q2/Q3 de 18/15/12 minutos; Empire Bronze: 32/22/10 pilotos; Empire Silver: 28/20/10; Empire Gold: 24/18/10. Eliminações respectivas entre Q1/Q2 e Q2/Q3: 10/12, 8/10, 6/8. Quantidades nominais com grid completo; tratamento de ausências pendente.
- Proposta de distribuição semanal mantida: quinta preparação, sexta dois treinos, sábado classificação, domingo corrida. Horários exatos e exceções noturnas pendentes. Não confundir treinos livres com cinco testes de pista de pré-temporada.
### Decisões expressas
- 021.01: mesmo formato nas três categorias.
- 021.02: dois treinos livres de 35 minutos conforme observação final.
- 021.03: três fases eliminatórias Q1/Q2/Q3.
- 021.04: quantidades apresentadas aprovadas, dez pilotos na Q3.
- 021.05: durações 18/15/12 minutos.
- 021.06: sem sprint.
- 021.07: avanço gerencial de três dias, interrompido automaticamente ao alcançar evento obrigatório.
- 021.08: treino em tempo real pausável, aceleração ou simulação completa.
- 021.09: classificação em tempo real pausável, aceleração ou simulação completa.
- 021.10: velocidades 1x, 2x, 4x, 8x.
- 021.11: somente três programas de treino: configuração, classificação e corrida; coleta de dados de pneus, combustível, energia e componentes integrada a esses programas, sem programas adicionais.
- 021.12: somente titulares nos treinos livres; F1000-022 esclarece que reserva inscrito como substituto para o final de semana inteiro assume posição titular, sem alternância por sessão. Testes de pré-temporada pendentes.
- 021.13: alterações de configuração durante treinos permitidas com carro nos boxes.
- 021.14: apresentar estimativa percentual de conhecimento do acerto.
- 021.15: acerto ideal varia por piloto, carro, circuito e clima.
- 021.16: experiência específica por circuito em treinos, classificação e corrida.
- 021.17: desgaste normal de componentes, pneus e pilotos em treinos e classificação.
- 021.18: jogador define quantidade de combustível e programa de utilização nos treinos.
- 021.19: pneus de treinos/classificação consomem jogos da quota regulamentar do fim de semana.
- 021.20: jogador define saída, pneus, combustível e tentativa de volta rápida na classificação.
- 021.21: tráfego pode prejudicar volta rápida.
- 021.22: clima dinâmico em todas as sessões.
- 021.23: não simular acidentes em treinos e classificação; desgaste permanece. Falhas mecânicas nessas sessões e acidentes em testes de pré-temporada não foram decididos expressamente.
- 021.24: ausência de tempo válido permite largada nas últimas posições se elegível.
- 021.25: penalidades de grid aplicadas depois da classificação.
- 021.26: voltas limitadas por duração da sessão, combustível e condição do carro, sem teto numérico separado.
- 021.27: relatórios de voltas, cinco setores, pneus, combustível, energia quando aplicável e ocorrências.
- 021.28: recomendações de acerto e estratégia após treinos.
- 021.29: permitir delegação individual de sessões à equipe.
- 021.30: preservar histórico de resultados de todas as sessões oficiais.
### Pendências
- Horários, intervalos, dias de testes de pré-temporada, participação do reserva nesses testes, critérios para ausência de tempo válido e desempate, tratamento de pilotos ausentes, ordenação de penalizados, finalização de volta quando cronômetro zerar.
- Definir efeitos e precisão do conhecimento de acerto, programas de treino, desgaste, fadiga, falhas mecânicas e simulação delegada; manter a mesma lógica de simulação sem vantagens artificiais por delegação (proposta).
- Definir quotas de pneus e regras de devolução/uso em F1000-023; lock de acerto após classificação conforme 020.26.
- Definir operação de avanço de três dias em interrupções, progresso de projetos por tempo transcorrido, eventos simultâneos e calendário.

## F1000-022 — Motor de simulação das corridas [APROVADO]
### Decisões expressas do criador
- 022.01: calcular continuamente desempenho e posição de todos os carros.
- 022.02: cada um dos cinco setores tem exigências técnicas próprias; sem subdivisões internas adicionais.
- 022.03: ritmo combina atributos do carro e piloto, configuração, clima, estratégia e condições atuais.
- 022.04: pequenas variações controladas entre voltas, influenciadas pela consistência.
- 022.05: velocidades 1x, 2x, 4x e 8x.
- 022.06: permitir pausar a qualquer momento e alterar estratégias.
- 022.07: permitir delegar corrida inteira à equipe.
- 022.08: cinco níveis independentes de agressividade por piloto.
- 022.09: cinco níveis independentes de utilização de pneus por piloto.
- 022.10: largada depende de reflexos, tração, pneus e condições da pista.
- 022.11: modo ultrapassagem disponível até um segundo do carro à frente, respeitando recursos e condições.
- 022.12: ativação automática quando elegível, conforme estratégia definida pelo jogador; não exigir acionamento manual.
- 022.13: prioridade agressiva ou conservadora por piloto.
- 022.14: configurar agressividade, pneus, combustível e energia durante o modo; energia somente nas categorias que possuem ERS.
- 022.15: ultrapassagem possível em qualquer setor, dificuldade variável por características.
- 022.16: duração fixa; F1000-023 define máximo 15 segundos, uma ativação por volta e encerramento antecipado nas condições aprovadas.
- 022.17: defesa automática pelo piloto.
- 022.18: não simular vácuo aerodinâmico.
- 022.19: ar sujo aplica redução fixa de desempenho ao seguir outro carro, 2% até um segundo conforme 023.24–25; sem atributo próprio de resistência.
- 022.20: erros influenciados por concentração, consistência, agressividade, fadiga e clima.
- 022.21: erros podem causar perda de tempo, posições, desgaste adicional ou acidentes.
- 022.22: fadiga acumulada progressivamente conforme esforço reduz desempenho.
- 022.23: recuperação parcial da fadiga durante condução conservadora.
- 022.24: retardatários facilitam passagem de carros que estejam dando volta.
- 022.25: ordens de equipe para trocar posições, preservar posição ou liberar disputa.
- 022.26: pilotos executam automaticamente ordens válidas.
- 022.27: adversários seguem mesmas regras, recursos, atributos e controles estratégicos; F1000-025 aprova simplificação de estoque/material, administração mensal, outras categorias estatísticas e proteção contra falência definitiva.
- 022.28: sem bônus artificiais para aproximar adversários do jogador.
- 022.29: comandos estratégicos aplicados imediatamente.
- 022.30: informações de posições, diferenças, tempos, setores, pneus, combustível, energia e ocorrências.
- 022.31: permitir configurar pausa automática em ocorrências importantes.
- 022.32: carros representados por pontos coloridos identificados no mapa 2D.
- 022.33: mostrar cinco setores, boxes, posições e sentido da corrida.
- 022.34: destacar somente a volta mais rápida geral; manter dados de tempos pessoais e setores nos relatórios aprovados, sem exigir destaques individuais na corrida.
### Observação adicional aprovada
Substituição pelo reserva vale para todo o final de semana, não apenas uma sessão. O reserva assume temporariamente a posição titular e quota restante do carro; pode participar dos treinos como substituto inscrito para o final de semana inteiro, sem alternância por sessão. F1000-024.19–20 confirma substituição antes do primeiro treino, proíbe troca após início do fim de semana e permite reserva nos testes de pré-temporada. Pontos individuais do substituto seguem resultados próprios; detalhar elegibilidade.
### Pendências
- Equações, pesos dos atributos por setor, frequência de atualização, variabilidade controlada, posição contínua e conflitos entre carros. Velocidade de reprodução não altera resultados físicos (proposta).
- Duração, frequência e encerramento do modo definidos em F1000-023; definir limite adicional de energia/potência, recarga e consumo; Empire Bronze usa potência extra do motor, Empire Silver/Empire Gold ERS.
- Definir percentual e alcance do ar sujo, probabilidade de disputa, defesa, fadiga/recuperação, largada, erros e acidentes; sem vácuo nem bônus artificiais.
- Definir ordens válidas e execução quando segura, pausas configuráveis, comportamento de retardatários, controle de boxes, penalidades e falhas; detalhar em F1000-023/024/025.
- Dados e protótipos ilustrativos não aprovam equações ou interface final.

## F1000-023 — Pneus, combustível, energia, clima, desgaste e fadiga [APROVADO]
### Decisões expressas do criador
- 023.01: cinco compostos em todas as categorias: macio (vermelho), médio (amarelo), duro (branco), intermediário (verde), chuva intensa (azul).
- 023.02: observação final sobre escolha de pneus; F1000-024.01–02 confirma dez jogos secos distribuídos livremente, quatro intermediários e três de chuva por piloto/evento.
- 023.03: fornecedor único regulamentar de pneus por categoria.
- 023.04: custo dos pneus regulamentares incluído no custo operacional do evento.
- 023.05: utilizar pelo menos dois compostos distintos de pista seca durante corrida, salvo uso de intermediários ou pneus de chuva. Definir aplicação e consequências em 024.
- 023.06: reutilizar jogos usados no mesmo final de semana.
- 023.07: descartar jogos restantes no encerramento do evento, nova quota no próximo.
- 023.08: sem devoluções obrigatórias entre sessões.
- 023.09: pneus perdem desempenho progressivamente com desgaste, exceção à regra de desempenho constante até falha de componentes físicos.
- 023.10: faixa ideal de temperatura por composto.
- 023.11: aquecimento progressivo após instalação.
- 023.12: não simular pressão dos pneus.
- 023.13: trocar os quatro pneus pelo mesmo composto; desgaste e temperaturas continuam registrados por eixo conforme 018D.15–16.
- 023.14: furos e falhas relacionados a desgaste, danos e condução.
- 023.15: unidade de combustível em litros.
- 023.16: limites inicialmente selecionados em kg; F1000-024.03 substitui por 90/110/130 litros. Densidade de 0,75 kg/L confirmada em 029E.2.14.
- 023.17: falta de combustível causa abandono.
- 023.18: autonomia estimada e saldo projetado ao fim da corrida.
- 023.19: com bateria descarregada, continuar apenas com combustão até recuperar energia.
- 023.20: modo ultrapassagem dura até 15 segundos simulados por ativação.
- 023.21: no máximo uma ativação por volta por piloto.
- 023.22: encerrar antecipadamente por falta de recurso, conclusão da ultrapassagem ou perda de elegibilidade.
- 023.23: retorno automático à estratégia normal.
- 023.24: ar sujo incide até um segundo atrás do carro à frente.
- 023.25: redução fixa de 2% no desempenho efetivo por ar sujo; definir grandeza exata de desempenho afetada sem duplicar penalidades.
- 023.26: previsão meteorológica para próximos 15, 30 e 60 minutos.
- 023.27: previsão sempre exata no horizonte informado.
- 023.28: índice geral de água na pista de 0 a 100% para o circuito inteiro, sem água por setor.
- 023.29: temperatura do asfalto dinâmica conforme horário e clima.
- 023.30: não simular emborrachamento da pista. Substitui a parte correspondente de 014.11; manter aderência dinâmica por clima, água, temperatura e demais efeitos aprovados.
- 023.31: secagem influenciada por clima, temperatura e passagem dos carros.
- 023.32: fadiga 0–100, maior valor significa maior cansaço.
- 023.33: recuperação entre sessões progressiva conforme descanso e resistência física.
- 023.34: alertas de desgaste crítico, combustível insuficiente, bateria baixa, superaquecimento e mudanças climáticas.
- 023.35: engenheiros recomendam mudanças e paradas, não as executam automaticamente quando sob controle do jogador.
- 023.36: tabelas e fórmulas detalhadas no balanceamento.
### Pendências
- Quotas confirmadas em F1000-024; definir momento de escolha e eventual mínimo de compostos secos.
- Unidade e limites de combustível confirmados em F1000-024; densidade de 0,75 kg/L confirmada em 029E.2.14; manter influência da massa de combustível e ausência de reabastecimento durante corrida.
- Definir curvas de aderência, desgaste, temperatura, furos, efeitos de água e secagem, consumo e recuperação de ERS, potência adicional, fadiga, alertas, cálculo de desempenho efetivo e elegibilidade para ultrapassagem; respeitar limites físicos de categoria e uma ativação por volta.
- Definir pneus disponíveis para testes de pré-temporada sem confundir com quota de evento.
- Valores de gráficos e controles apresentados são ilustrações, não parâmetros aprovados.

## F1000-024 — Pit stops, acidentes, direção de prova e penalidades [APROVADO]
### Decisões expressas do criador
- 024.01: dez jogos secos por piloto por evento, distribuição livre entre macios, médios e duros.
- 024.02: quatro intermediários e três de chuva intensa por piloto/evento. Total de 17 jogos por piloto e 34 por equipe com dois carros. Confirmam 023.02; momento da escolha e restrições de distribuição ainda a definir.
- 024.03: capacidade máxima de combustível Empire Bronze 90 L, Empire Silver 110 L, Empire Gold 130 L. Substitui limites em kg de 023.16. Densidade de 0,75 kg/L confirmada posteriormente em 029E.2.14.
- 024.04: planejamento de pit stops antes da corrida, alterável durante prova.
- 024.05: jogador confirma cada parada planejada. Interpretação: quando corrida delegada, equipe decide/autoriza paradas pela IA, sem exigir confirmação do jogador.
- 024.06: tempo de troca de pneus variável conforme atributos dos mecânicos e condições operacionais.
- 024.07: atrasos e erros de pit stop conforme habilidade dos mecânicos.
- 024.08: permitir entrada simultânea dos dois carros, segundo aguarda atendimento; não há dois atendimentos simultâneos.
- 024.09: substituir asa dianteira durante corrida por unidade disponível e regulamentar.
- 024.10: somente trocas de pneus e asa dianteira durante pit stops; sem reparação geral de componentes.
- 024.11: sem reabastecimento durante corrida.
- 024.12: limite de velocidade nos boxes de 80 km/h em todos os circuitos.
- 024.13: falhas mecânicas consideram confiabilidade, condição, esforço e temperatura aplicável, respeitando ausência de temperatura dos freios.
- 024.14: falhas parciais permitem continuar se carro operacional.
- 024.15: danos individuais por componente atingido e gravidade.
- 024.16: colisões envolvendo dois ou mais carros.
- 024.17: não implementar lesões; substitui 017.16 e qualquer regra anterior de recuperação de lesões.
- 024.18: não implementar mortes de pilotos.
- 024.19: reserva assume antes do primeiro treino livre e por todo o final de semana; não permitir substituição após início do evento.
- 024.20: reserva pode participar dos cinco testes de pista da pré-temporada.
- 024.21: não simular acidentes em testes de pré-temporada, mantendo desgaste e falhas.
- 024.22: permitir falhas mecânicas em treinos e classificação, sem acidentes.
- 024.23: seis bandeiras: verde (normal), amarela (perigo e proibição de ultrapassagem no setor), azul (facilitar passagem de carros dando volta), vermelha (interrupção temporária), preta (desclassificação), quadriculada (encerramento).
- 024.24: Safety Car com agrupamento de carros.
- 024.25: Virtual Safety Car reduz ritmo preservando aproximadamente diferenças.
- 024.26: bandeira vermelha interrompe temporariamente, com retomada no mesmo evento; manter proibição de cancelamento/adiamento.
- 024.27: voltas sob Safety Car contam normalmente na distância.
- 024.28: boxes abertos durante Safety Car e Virtual Safety Car.
- 024.29: direção de prova totalmente automática.
- 024.30: aprovar tabela de penalidades abaixo.
- 024.31: cumprir penalidades de tempo durante pit stop ou adicionar ao tempo final.
- 024.32: não simular infrações de limites de pista.
- 024.33: abandonos classificados se completarem pelo menos 90% da distância percorrida pelo vencedor.
- 024.34: desempate por precisão interna de tempo.
- 024.35: um ponto por volta mais rápida independentemente da posição, desde que piloto classificado; não conceder a não classificados.
- 024.36: relatório pós-corrida com resultado, tempos, setores, estratégias, paradas, incidentes, penalidades e abandonos.
### Observação final
"Colisão grave Abandono e possíveis lesões vamos tirar". Interpretação comunicada: excluir a categoria específica de colisão grave e suas consequências de lesões/abandono automático; manter colisões leves, danos individualizados, falhas parciais/totais e abandono por impossibilidade de continuar (incluindo falta de combustível). Não implementar lesões, recuperação médica ou mortes; fadiga e recuperação física normal permanecem. Não eliminar colisões múltiplas aprovadas em 024.16.
### Tabela oficial de penalidades
| Ocorrência | Penalidade |
| --- | --- |
| Excesso de velocidade nos boxes | 5 segundos |
| Largada antecipada | 5 segundos |
| Colisão com responsabilidade | 5 ou 10 segundos |
| Ultrapassagem sob bandeira amarela | 10 segundos |
| Saída insegura dos boxes | 5 segundos |
| Descumprimento da regra de compostos | Desclassificação |
| Exceder quota de componentes | Final do grid, uma penalidade por corrida |
### Pendências
- Definir durações e variações de pit stop, momento de confirmação, previsão de perda efetiva, erros, filas e execução delegada; sem reabastecimento ou reparo geral.
- Definir critérios de acionamento e encerramento de SC/VSC/bandeiras, reinício após bandeira vermelha, ordem de relargada, procedimentos durante neutralizações, regras de segurança e clima extremo sem cancelamento.
- Definir responsabilidade e gravidade da colisão leve para penalidades de 5/10 s; abandono por dano que torne carro inoperante permanece, sem categoria de colisão grave.
- Definir procedimentos de penalidades após classificação/largada, ordenação de múltiplos penalizados, cumprimento no box, classificação com distância de 90%, desempate se precisão interna idêntica, elegibilidade de volta rápida e pontos de construtores.
- Parâmetros de densidade, consumo, distribuição dos jogos secos e quota de pré-temporada aprovados em 029E.2; equações de desgaste e divisão de compostos nos testes pendentes. 

## F1000-025 — Inteligência artificial, estratégia e evolução do universo [APROVADO]
### Decisões expressas do criador
- 025.01: equipes adversárias seguem as regras econômicas, técnicas e esportivas do jogador, com exceções de simplificação expressamente aprovadas abaixo.
- 025.02: somente categoria atual recebe simulação detalhada; outras categorias recebem resultados estatísticos simplificados conforme 025.26.
- 025.03: seis perfis administrativos de empresas: inovadora (pesquisa e tecnologia), conservadora (confiabilidade/finanças), agressiva (investimento e resultados imediatos), formadora (jovens e profissionais), comercial (receitas e contratos), equilibrada (distribuição de recursos). Não criar personalidades ou satisfação de profissionais.
- 025.04: perfis podem mudar conforme situação financeira e resultados.
- 025.05: investimentos variam por perfil, necessidades, metas e recursos; exemplos de percentuais não aprovados como regras.
- 025.06: desenvolvimento de componentes individuais dos adversários seguindo mesmos processos do jogador.
- 025.07: não simular estoques individuais dos adversários; simplificar fabricação/estoque sem eliminar desenvolvimento individual.
- 025.08: adversários constroem, melhoram e vendem instalações conforme necessidades.
- 025.09: mesmo mercado de funcionários do jogador.
- 025.10: contratação de pilotos considera desempenho, atributos, potencial, salário, reputação e orçamento.
- 025.11: adversários podem acompanhar, financiar e contratar jovens promessas.
- 025.12: propostas concorrentes de várias equipes.
- 025.13: profissionais consideram salário, duração contratual e reputação da equipe para escolher propostas.
- 025.14: mesmas regras de investidores/patrocinadores, metas, multas e bônus.
- 025.15: materiais dos adversários gerados automaticamente conforme orçamento; não exigir simulação individual de contratos de materiais, estoques ou compras. Preservar custos e limites econômicos.
- 025.16: dificuldades financeiras, empréstimos, venda de ativos e tentativa de recuperação.
- 025.17: impedir falência definitiva de adversários para preservar equipes existentes; exceção à falência definitiva do jogador (012.10). Mecanismo de recuperação quando insolvente ainda a definir; não presumir recursos ilimitados.
- 025.18: criar empresas novas quando necessário para preencher vagas regulamentares; não gerar empresas sem vaga.
- 025.19: mesmas regras de promoção e rebaixamento.
- 025.20: aceitar promoção conforme capacidade financeira, infraestrutura e competitividade prevista.
- 025.21: ascensão, decadência e recuperação natural ao longo da carreira.
- 025.22: estratégias dinâmicas conforme pneus, combustível, energia, clima e situação de corrida.
- 025.23: adversários reagem apenas a informações observáveis, sem acesso antecipado a estratégia do jogador.
- 025.24: mesmas ordens de equipe disponíveis ao jogador.
- 025.25: decisões imperfeitas conforme competência dos profissionais; não tornar adversários artificialmente fracos.
- 025.26: corridas das outras categorias calculadas por modelo estatístico simplificado, sem motor contínuo.
- 025.27: visualizar somente informações da categoria atual; não oferecer telas de acompanhamento das outras categorias. Dados necessários ao mercado compartilhado, transições e histórico preservados internamente.
- 025.28: tabela de visibilidade aprovada: nome/identidade, resultados/títulos, pilotos e funcionários contratados, instalações e níveis, pneus em corrida são públicos; atributos de pilotos/componentes e situação financeira estimados; projetos em desenvolvimento e estratégia futura ocultos.
- 025.29: preservar identidade original durante carreira, salvo encerramento definitivo; 025.17 impede falência adversária, portanto não presumir encerramentos como evento rotineiro.
- 025.30: não comprar ou assumir outras equipes.
- 025.31: decisões administrativas da IA somente uma vez por mês. Execução de compromissos, vencimentos, eventos esportivos, estratégias em corrida e processamento de consequências não devem esperar decisão administrativa mensal (conciliação operacional proposta).
- 025.32: preservar histórico das empresas: resultados, títulos, pilotos, promoções, rebaixamentos e encerramentos quando aplicáveis.
### Observação final e diretriz de projeto
"Simplificar um pouco para diminuir consumo do hardware, sem atrapalhar competitividade, o jogo não deve ser fácil para o jogador, quero um de alta competitividade".
- Alta competitividade como objetivo explícito da dificuldade única (012.07), sem vantagens artificiais, acesso a dados privados ou manipulação de resultados (022.28 e 025.23). Competência adversária deve decorrer de regras, atributos, recursos e decisões estratégicas.
- Categoria atual: motor detalhado em sessões oficiais, componentes individuais, gestão econômica, mercado, infraestrutura, estratégias dinâmicas. Outras categorias: resultados e estados mínimos por modelo estatístico, sem posições contínuas, estoque detalhado ou visualização dedicada.
- Proposta operacional: ao mudar de categoria, ativar simulação detalhada da nova categoria a partir de estado agregado coerente, preservando histórico e regras de acesso; desativar nível detalhado da anterior. Definir reconstrução consistente de componentes, quotas, orçamento e profissionais, sem vantagens ao jogador ou IA.
- Proposta de controles agregados de materiais, custos e disponibilidade para adversários, mantendo limites de orçamento, capacidade fabril, desenvolvimento, utilização de componentes e reparações/quotas quando aplicáveis. Não conceder recursos ilimitados.
### Pendências
- Definir modelo agregado de recursos e fabricação, geração de estados e resultados estatísticos, frequência de processamento das outras categorias e transição sem incoerências.
- Definir mecanismo de recuperação de adversários insolventes sem falência e sem financiamento ilimitado; tratamento de vagas, contratos, propostas e eventos entre decisões administrativas mensais.
- Definir critérios objetivos de desempenho da IA, avaliação de promoção, escolha de contratos, pesos dos perfis, estratégias e calibração de alta competitividade.
- Definir metas de desempenho, consumo de RAM/processamento, dispositivos alvo, testes de longo prazo e equivalência entre simulação delegada e assistida em F1000-029/032. Otimização é diretriz; não há medições ou implementação nesta fase.

## F1000-026 — Dados, telemetria, estatísticas e relatórios [APROVADO]
### Decisões expressas
- 026.01: oito áreas de informação aprovadas: desempenho do carro, desempenho dos pilotos, telemetria, engenharia, financeiro, campeonatos, infraestrutura e histórico.
- 026.02: apresentar somente atributos individuais dos componentes, sem indicadores técnicos derivados do carro na interface. Não eliminar cálculos internos necessários ao motor de corrida.
- 026.03: sem nota geral de desempenho do carro.
- 026.04: sem referências comparativas dos adversários.
- 026.05: identificar deficiências e sugerir componentes prioritários, sem depender de referência adversária exibida.
- 026.06: registrar telemetria por volta e cinco setores, sem armazenamento por segundo.
- 026.07: temperatura e condição dos pneus por eixo dianteiro/traseiro.
- 026.08: combustível restante, consumo por volta e autonomia.
- 026.09: carga, consumo e recuperação de energia por volta nas categorias híbridas.
- 026.10: ritmo, fadiga, erros, ultrapassagens e desempenho por setor de cada piloto.
- 026.11: condição dos componentes, temperatura geral da unidade de potência e ocorrências de falhas.
- 026.12: somente relatórios individuais de pilotos, sem comparação direta.
- 026.13: comparar resultados obtidos com diferentes acertos.
- 026.14: registrar compostos, paradas, ritmo e consumo por trecho entre paradas.
- 026.15: comparar evolução de atributos entre versões de projetos.
- 026.16: aprovar tabela de retenção apresentada, resumindo dados antigos.
- 026.17: resumir automaticamente ao encerrar cada temporada.
- 026.18: preservar resultados e classificações de todas as corridas.
- 026.19: recordes de vitórias, poles, pódios, voltas rápidas, títulos e pontos.
- 026.20: melhores voltas oficiais por categoria e circuito.
- 026.21: relatórios financeiros mensais da temporada atual, resumos anuais anteriores.
- 026.22: relatórios de engenharia com custos, prazos, testes, produtividade e evolução dos atributos.
- 026.23: produtividade dos funcionários: atividades concluídas, tempo utilizado e experiência adquirida.
- 026.24: infraestrutura: níveis, capacidade, utilização e custos de manutenção.
- 026.25: estatísticas dos adversários limitadas aos resultados de corrida. Interpretação: restringir relatórios analíticos, sem revogar dados de mercado/contratação necessários de F1000-025.28; não apresentar estimativas comparativas em análise.
- 026.26: filtros básicos por temporada.
- 026.27: consulta somente no jogo, sem exportação CSV ou PDF.
- 026.28: gráficos e tabelas com filtros e ordenação; filtros limitados conforme 026.26.
- 026.29: calcular relatórios detalhados sob demanda quando possível.
- 026.30: armazenamento compacto, resumos e carregamento sob demanda.
### Retenção aprovada
| Informação | Temporada atual | Temporadas anteriores |
| --- | --- | --- |
| Resultados e títulos | Completo | Completo |
| Classificações | Completo | Completo |
| Tempos por volta | Completo | Resumido |
| Telemetria por setor | Completo | Resumido |
| Projetos de engenharia | Completo | Ficha histórica |
| Dados financeiros | Completo | Resumo anual |
| Evolução dos pilotos | Completo | Histórico anual |
| Ocorrências de corrida | Completo | Resumo |
### Observação final do criador
"Reduzir Relatórios para diminuir escopo, deixar só essencial".
Diretriz aprovada: simplificar relatórios e eliminar duplicidades sem comprometer informações essenciais ao gerenciamento e à corrida. Organização confirmada em F1000-027.05: agrupar as oito áreas em quatro módulos de consulta, preferencialmente reutilizando telas existentes:
- Desempenho esportivo: dados individuais dos pilotos, telemetria, estratégia e resultados.
- Engenharia: atributos individuais, comparação de versões, testes, custos e recomendações técnicas.
- Gestão empresarial: finanças, infraestrutura e produtividade essencial.
- Campeonato e histórico: classificações, resultados, recordes e resumos.
Almoxarifado permanece restrito às quantidades atuais e manutenção à condição atual das peças; alertas aprovados mantidos. Não criar relatórios autônomos duplicando telas, nem introduzir exportações. Preservar relatório técnico pré-corrida, relatório pós-corrida e dados internos necessários a regras já aprovadas; apresentar de forma compacta. Gráficos/tabelas apenas onde úteis.
### Pendências
- Organização simplificada das quatro áreas confirmada em F1000-027.05; definir campos mínimos e agregações de histórico, sem ampliar o escopo por inferência.
- Definir granularidade exata por volta/setor, tratamento de dados ausentes, resumos e retenção de recordes; preservar fichas históricas sem reativar projetos obsoletos.
- Definir critérios de recomendações técnicas sem notas gerais, indicadores derivados apresentados ou comparações adversárias; respeitar distinção entre análise e dados necessários ao mercado.
- Definir metas mensuráveis de desempenho e armazenamento em balanceamento/planejamento técnico, ainda sem implementação.

## F1000-027 — Identidade visual, interfaces, navegação e áudio [APROVADO]
### Decisões expressas do criador
- 027.01: interface estilizada de videogame, mantendo legibilidade e foco em gestão esportiva.
- 027.02: tema escuro como padrão.
- 027.03: paleta aprovada: fundo #111827, painéis #1f2937, destaque #2563eb, textos #e2e8f0, positivo #16a34a, crítico #dc2626.
- 027.04: oito menus principais: Início (dashboard, calendário, notificações), Empresa (finanças, instalações, contratos), Pessoas (funcionários, pilotos, jovens), Engenharia (desenvolvimento, testes, fabricação), Garagem (montagem, acertos, manutenção), Mercado (materiais, componentes, contratações), Competição (sessões e campeonato), Análises (relatórios essenciais e histórico).
- 027.05: agrupar oito áreas de análise em quatro módulos essenciais, confirmando proposta F1000-026: desempenho esportivo; engenharia; gestão empresarial; campeonato e histórico. Reutilizar telas, evitar relatórios duplicados.
- 027.06: almoxarifado dentro de Engenharia.
- 027.07: dashboard apresenta finanças, campeonato, próximo evento, pontos de acesso e pendências.
- 027.08: menu lateral em telas largas e navegação compacta em telas menores.
- 027.09: priorizar paisagem em dispositivos móveis.
- 027.10: componentes low-poly com evolução visual conforme desenvolvimento.
- 027.11: carro completo em modelo low-poly montado com componentes disponíveis.
- 027.12: câmera fixa na visualização dos componentes; não exigir rotação/zoom interativo dos modelos.
- 027.13: personalizar nome, logotipo, cores principais/secundárias e pintura simplificada.
- 027.14: modelos de pintura predefinidos com cores personalizáveis.
- 027.15: biblioteca de símbolos personalizáveis para logotipos, sem exigir importação de imagens.
- 027.16: retratos estilizados e reutilizáveis de pilotos e funcionários.
- 027.17: mapa de corrida em visão superior 2D fixa com aproximação (zoom).
- 027.18: identificar carros na pista por cor da equipe e número do piloto.
- 027.19: controles da corrida distribuídos em várias telas.
- 027.20: animações mínimas, priorizando desempenho.
- 027.21: central de notificações com prioridades.
- 027.22: comunicação textual dos engenheiros durante corrida, sem áudio de rádio obrigatório.
- 027.23: sons de motores simplificados por categoria.
- 027.24: sons discretos de interface e alertas.
- 027.25: não implementar música de fundo.
- 027.26: textos e símbolos complementam cores nos indicadores.
- 027.27: idiomas português brasileiro e inglês.
- 027.28: baixo consumo de hardware, sem efeitos gráficos desnecessários.
### Observação final
"Inicialmente para Android". Android é a plataforma inicial expressamente aprovada; priorizar navegação por toque, paisagem e desempenho. Não presumir que outras plataformas estejam proibidas definitivamente. Versão mínima do Android, requisitos de hardware, tecnologia, publicação e escopo de versões serão definidos nas etapas próprias, sem iniciar programação.
### Propostas e pendências
- Proposta de abas Pista, Estratégia, Boxes e Telemetria na corrida, mantendo volta, posições dos pilotos próprios e alertas essenciais acessíveis entre telas. Confirmar organização, comportamento durante navegação/pausa e evitar esconder decisões urgentes. Protótipo visual não constitui interface final.
- Definir biblioteca de logotipos, pinturas, retratos, modelos low-poly, representação visual por versões, identidade fictícia e critérios de licenciamento. Não pressupor uso de marcas, imagens ou sons reais.
- Definir legibilidade em telas pequenas, responsividade, dimensionamento de alvos de toque, acessibilidade, localização dos textos/unidades, opções de áudio e desempenho.
- Funcionamento offline, saves locais, interrupções do Android e preferências aprovados em F1000-028; requisitos mensuráveis de hardware e testes em F1000-029/032.

## F1000-028 — Salvamento, continuidade, configurações e gerenciamento de partidas [APROVADO]
### Decisões expressas do criador
- 028.01: seis opções no menu inicial: Continuar carreira, Nova carreira, Carregar partida, Configurações, Tutorial e Créditos.
- 028.02: funcionamento integralmente offline.
- 028.03: sem conta ou cadastro obrigatório.
- 028.04: até cinco carreiras independentes.
- 028.05: salvamento automático somente após cada corrida.
- 028.06: salvamento manual em momentos seguros da partida.
- 028.07: não salvar durante corridas; permitir antes e depois. Definir pontos seguros fora das corridas e durante demais sessões.
- 028.08: pausar automaticamente a simulação quando aplicativo estiver em segundo plano.
- 028.09: fechamento inesperado recupera último estado salvo válido.
- 028.10: duas cópias automáticas de recuperação por carreira, além do estado principal.
- 028.11: partidas exclusivamente dentro do aplicativo, sem importação/exportação de saves.
- 028.12: salvamento local, sem sincronização em nuvem.
- 028.13: preservar compatibilidade das carreiras existentes em atualizações sempre que possível.
- 028.14: confirmar exclusão definitiva de carreira.
- 028.15: não oferecer reinício de corrida em andamento.
- 028.16: preservar estado de aleatoriedade ao salvar/carregar; repetir decisões e estados equivalentes não deve sortear novamente eventos por mero carregamento.
- 028.17: um único nível gráfico otimizado.
- 028.18: escolha de limite visual de 30 ou 60 FPS; frequência visual não deve alterar resultados da simulação.
- 028.19: sem modo específico de economia de bateria.
- 028.20: volumes independentes para motores, interface e alertas.
- 028.21: alterar português brasileiro/inglês sem perder progresso.
- 028.22: tamanho de texto pequeno, normal ou grande.
- 028.23: somente notificações internas.
- 028.24: tutorial interativo opcional, consultável novamente.
- 028.25: confirmação de vendas, demissões, cancelamentos e exclusões irreversíveis.
- 028.26: sem coleta de dados pessoais ou telemetria externa de utilização.
- Observações: nenhuma.
### Conciliação e pendências
- A pausa em segundo plano mantém a sessão em memória enquanto o processo sobreviver. Se Android encerrar o processo ou ocorrer falha durante corrida, retornar ao último save válido; não criar autosave durante corrida para contornar 028.07. Sem botão de reinício. Informar possibilidade de perder progresso desde o último save, incluindo corrida inteira.
- Proposta técnica: gravar atomicamente em armazenamento privado do aplicativo e rotacionar duas cópias de recuperação apenas em salvamentos válidos, com verificação de integridade e migração de esquema. Não pressupor checkpoint automático antes de cada corrida; recomendar salvamento manual antes da largada. Implementação e formato pendentes.
- Saves locais sem exportação/nuvem não garantem recuperação após perda do dispositivo/desinstalação. Avaliar comportamento de backup automático do Android em conformidade com armazenamento exclusivamente local.
- Definir pontos seguros para salvamento manual, tratamento de interrupções em treinos/classificação, recuperação de save inválido, configurações globais/por carreira e escopo do tutorial.
- Definir metas mensuráveis de desempenho Android, requisitos mínimos, equilíbrio entre consumo e frequência visual, compatibilidade e testes de corrupção/migração em F1000-029/032. Nenhuma programação iniciada.

## F1000-029A — Balanceamento econômico [APROVADO]
### Decisões expressas do criador
- 029A.01: manter tetos anuais iniciais Empire Bronze $25 milhões, Empire Silver $75 milhões, Empire Gold $200 milhões.
- 029A.02: cinco opções de investidores iniciais na Empire Bronze, tabela abaixo.
- 029A.03: investimento inicial recebido integralmente.
- 029A.04: novas ofertas nas temporadas seguintes conforme categoria, reputação e resultados, respeitando contratos vigentes de 1–5 temporadas e um investidor principal.
- 029A.05: multa progressiva conforme posições abaixo da meta: 1=5%, 2=10%, 3=20%, 4=30%, 5=40%, 6 ou mais=50%.
- 029A.06: bônus de 5% por posição acima da meta, máximo 25%.
- 029A.07: multas e bônus acertados ao final de cada temporada; utilizar valor anual do contrato como base, conforme apresentação do simulador. Metas por posição de construtores.
- 029A.08: sete espaços de patrocínio, conforme observação final que reduz de dois para um os sidepods: principal, asa dianteira, asa traseira, sidepods, cobertura do motor, uniformes, capacetes. Um contrato por espaço. Seis secundários e um principal.
- 029A.09: valores anuais de referência de patrocínio conforme tabela.
- 029A.10: ofertas variáveis por reputação, metas e duração.
- 029A.11: ofertas preveem pagamento anual ou mensal.
- 029A.12: premiação por corrida conforme tabela aprovada, por piloto classificado nas posições 1–10; receita da equipe, bônus de pilotos são despesas separadas.
- 029A.13: premiação por corrida creditada imediatamente após resultado oficial.
- 029A.14: premiação anual de construtores, extremos da tabela abaixo.
- 029A.15: distribuição linear entre campeão e último, P(p)=Pmax-(p-1)*(Pmax-Pmin)/(N-1), N=quantidade de equipes da categoria (16/14/12).
- 029A.16: transmissão anual por equipe $2/6/16 milhões.
- 029A.17: transmissão paga integralmente no início de cada temporada.
- 029A.18: custos operacionais por corrida $75/225/600 mil, incluem logística e pneus regulamentares.
- 029A.19: inflação fixa 3% anual; preços, salários e tetos conforme 015.21. Aplicação a contratos vigentes, receitas e arredondamentos a definir.
- 029A.20: juros de empréstimos 1% ao mês sobre saldo devedor, parcelas fixas conforme simulador apresentado: parcela=P*i/(1-(1+i)^(-n)).
- 029A.21: prazos de 12/24/36 meses.
- 029A.22: endividamento total até 30% da receita anual projetada, sujeito a reputação e capacidade financeira. Proposta: considerar principal devedor agregado, não valor originalmente tomado; definir receita elegível e teste de capacidade.
- 029A.23: vários empréstimos simultâneos respeitando limite total.
- 029A.24: quitação antecipada com redução de juros futuros.
- 029A.25: margem de teto não usada não acumula; caixa não utilizado permanece.
- 029A.26: construção, melhorias e manutenção das instalações fora do teto.
- 029A.27: salários de engenharia, fabricação e operação esportiva dentro do teto; pilotos e demais setores fora.
- 029A.28: logística, pneus e demais despesas operacionais de corrida dentro do teto.
- 029A.29: desenvolvimento para temporada seguinte conta no teto da temporada da despesa.
- 029A.30: 90 dias para regularizar insolvência do jogador antes de consequências; rebaixamento/falência seguem regras anteriores. Gatilhos e critérios a definir.
- 029A.31: adversários insolventes reestruturam dívidas, reduzem despesas e vendem ativos, sem injeção gratuita de capital; não falem definitivamente (025.17). Tratamento de insolvência persistente pendente.
- 029A.32: rebaixamento encerra contratos comerciais e de fornecedores sem multa de rescisão, preservando profissionais e pilotos, como na promoção. Não extinguir dívidas ou multas constituídas por inferência.
### Tabelas econômicas iniciais aprovadas
Todos os valores em dólares do jogo, base da primeira temporada.
| Investidor inicial Empire Bronze | Capital | Meta de construtores |
| --- | ---: | ---: |
| Conservador | 10.000.000 | 12º |
| Moderado | 15.000.000 | 9º |
| Competitivo | 20.000.000 | 6º |
| Ambicioso | 25.000.000 | 3º |
| Elite | 30.000.000 | 1º |

| Receita/despesa | Empire Bronze | Empire Silver | Empire Gold |
| --- | ---: | ---: | ---: |
| Patrocínio principal anual | 3.000.000 | 9.000.000 | 25.000.000 |
| Cada patrocínio secundário anual | 600.000 | 1.800.000 | 5.000.000 |
| Total de referência dos sete espaços | 6.600.000 | 19.800.000 | 55.000.000 |
| Transmissão anual por equipe | 2.000.000 | 6.000.000 | 16.000.000 |
| Total de patrocínio + transmissão | 8.600.000 | 25.800.000 | 71.000.000 |
| Prêmio anual campeão | 4.000.000 | 12.000.000 | 32.000.000 |
| Prêmio anual último colocado | 500.000 | 1.500.000 | 4.000.000 |
| Operação por GP | 75.000 | 225.000 | 600.000 |
| Operação anual 24 GPs | 1.800.000 | 5.400.000 | 14.400.000 |
| Teto regulamentar anual | 25.000.000 | 75.000.000 | 200.000.000 |

| Posição piloto | Empire Bronze | Empire Silver | Empire Gold |
| --- | ---: | ---: | ---: |
| 1 | 150.000 | 450.000 | 1.200.000 |
| 2 | 120.000 | 360.000 | 960.000 |
| 3 | 100.000 | 300.000 | 800.000 |
| 4 | 80.000 | 240.000 | 640.000 |
| 5 | 65.000 | 195.000 | 520.000 |
| 6 | 50.000 | 150.000 | 400.000 |
| 7 | 40.000 | 120.000 | 320.000 |
| 8 | 30.000 | 90.000 | 240.000 |
| 9 | 20.000 | 60.000 | 160.000 |
| 10 | 10.000 | 30.000 | 80.000 |
### Pendências e conciliação
- F1000-029B.24 confirma referência de investidores multiplicada por 3 na Empire Silver e por 8 na Empire Gold, adaptando metas aos grids. Metas superiores confirmadas em 031A.03; fórmula de ofertas pendente.
- Receita bruta inicial Empire Bronze com todos os sete espaços preenchidos e transmissão: $18,6/23,6/28,6/33,6/38,6 milhões conforme investidor, antes de custos, multas e premiações; calendário de pagamento pode variar. Capacidade efetiva de atingir teto depende de despesas fora do teto e compromissos. Validar no balanceamento integrado.
- Definir ofertas, multiplicadores, pagamentos e metas de contratos multianuais, acertos proporcionais em transições, indexação de receitas/contratos, juros de mora, projeção de receita e solvência.
- Definir contabilização de compromissos e despesas obrigatórias para prevenir ultrapassagem de teto, classificação de despesas não listadas, custos de instalações, salários, desenvolvimento, fabricação, materiais, testes e reparações. Não reduzir arbitrariamente despesas obrigatórias já assumidas.
- Confirmar valores após testes de viabilidade/competitividade; nenhuma programação iniciada.

## F1000-029B — Infraestrutura, funcionários e salários [APROVADO]
### Decisões expressas
- 029B.01–02: aprovar custos iniciais de instalações e centros de pesquisa conforme tabela.
- 029B.03–04: aprovar multiplicadores incrementais e prazos por nível conforme tabela.
- 029B.05: manutenção mensal = valor base vezes nível operacional.
- 029B.06: estrutura inicial obrigatória: sede, fábrica, garagem e almoxarifado nível 1.
- 029B.07: adquirir estrutura inicial com investimento recebido, disponível imediatamente antes do início do calendário.
- 029B.08: jogador escolhe centros de pesquisa iniciais conforme orçamento.
- 029B.09: novas construções pagas integralmente no início.
- 029B.10: venda recupera 60% do investimento acumulado corrigido pela inflação; proposta operacional de correção de cada desembolso pela inflação desde sua data, sem dupla correção.
- 029B.11: cancelamento recupera 50% da parcela de investimento correspondente à obra ainda não executada; critério de avanço físico pendente.
- 029B.12: durante melhoria, manter capacidade e funcionamento do nível anterior.
- 029B.13: promoção exige sede, fábrica, garagem e almoxarifado pelo menos nível 2 na Empire Silver e nível 3 na Empire Gold.
- 029B.14: quatro profissionais por nível da sede, compartilhados entre administração e comercial.
- 029B.15: três funcionários por nível da fábrica.
- 029B.16: seis profissionais por nível da garagem (operação esportiva).
- 029B.17: dois profissionais por nível do centro de treinamento, máximo oito; limite separado de quatro jovens financiados.
- 029B.18: salários mensais de referência conforme tabela.
- 029B.19: cinco faixas calculadas a partir dos atributos relevantes à função, salários variáveis nas ofertas, sem nota geral exibida. Duas faixas adicionais interpoladas entre inicial/intermediário/especialista conforme proposta.
- 029B.20: mesma referência salarial para habilidades equivalentes em qualquer categoria.
- 029B.21: salários no primeiro dia de cada mês, proporcionais ao período contratado quando necessário.
- 029B.22: multa de demissão antecipada = 25% dos salários restantes.
- 029B.23: contratação de profissionais livres sem taxa, somente salário contratual.
- 029B.24: capital de referência de investidores Empire Bronze multiplicado por 3 na Empire Silver e por 8 na Empire Gold; adaptar metas ao grid.
- 029B.25: impedir venda de instalação obrigatória ou com atividades em andamento.
- Observações: nenhuma.
### Tabela inicial de instalações
Valores em dólares, base da primeira temporada.
| Instalação | Construção nível 1 | Manutenção mensal nível 1 |
| --- | ---: | ---: |
| Sede administrativa | 250.000 | 5.000 |
| Fábrica | 650.000 | 12.000 |
| Garagem | 350.000 | 8.000 |
| Almoxarifado | 150.000 | 3.000 |
| Túnel de vento | 1.200.000 | 20.000 |
| Supercomputador | 900.000 | 15.000 |
| Centro de treinamento | 200.000 | 4.000 |
| Pesquisa: aerodinâmica | 350.000 | 6.000 |
| Pesquisa: carroceria | 300.000 | 5.000 |
| Pesquisa: unidade de potência | 500.000 | 8.000 |
| Pesquisa: sistemas híbridos | 450.000 | 7.000 |
| Pesquisa: transmissão | 300.000 | 5.000 |
| Pesquisa: chassi e suspensão | 350.000 | 6.000 |
| Pesquisa: sistemas auxiliares | 250.000 | 4.000 |
| Nível | Custo incremental como percentual do preço base de nível 1 | Prazo em dias |
| --- | ---: | ---: |
| 1 | 100% | 15 |
| 2 | 75% | 20 |
| 3 | 100% | 25 |
| 4 | 125% | 30 |
| 5 | 150% | 40 |
| 6 | 200% | 50 |
| 7 | 250% | 60 |
| 8 | 300% | 75 |
| 9 | 400% | 90 |
| 10 | 500% | 120 |

Almoxarifado limitado a nível 5. Demais instalações até nível 10. Melhorias sequenciais, não preço total do nível; preço acumulado é soma das etapas. Construção inicial obrigatória imediata antes do calendário. Estrutura mínima (base sem inflação): Empire Bronze $1,4 mi e $28 mil/mês; Empire Silver $2,45 mi e $56 mil/mês; Empire Gold $3,85 mi e $84 mil/mês. Capacidades máximas: sede 40, fábrica 30, garagem 60, 50 engenheiros por centro, 350 no conjunto de sete, oito profissionais de formação, quatro jovens, 725 vagas. Capacidades de serviços/projetos/testes permanecem conforme 018F/020 e quotas. Não obrigar contratação até o máximo.
### Salários mensais de referência
| Função | Inicial | Intermediário | Especialista |
| --- | ---: | ---: | ---: |
| Engenheiro | 4.000 | 10.000 | 25.000 |
| Técnico de fabricação | 2.500 | 6.000 | 12.000 |
| Mecânico | 2.500 | 6.000 | 12.000 |
| Engenheiro de corrida | 5.000 | 12.000 | 30.000 |
| Administrativo | 2.000 | 4.000 | 8.000 |
| Comercial | 3.000 | 7.000 | 15.000 |
| Desenvolvimento de pilotos | 3.000 | 8.000 | 18.000 |
### Investidores de referência
| Perfil | Empire Bronze | Empire Silver | Empire Gold |
| --- | ---: | ---: | ---: |
| Conservador | 10.000.000 | 30.000.000 | 80.000.000 |
| Moderado | 15.000.000 | 45.000.000 | 120.000.000 |
| Competitivo | 20.000.000 | 60.000.000 | 160.000.000 |
| Ambicioso | 25.000.000 | 75.000.000 | 200.000.000 |
| Elite | 30.000.000 | 90.000.000 | 240.000.000 |
### Pendências
- Adaptar metas ao tamanho dos grids superiores, fórmula de variação por reputação/resultados, indexação e renovação de contratos.
- Definir limiares dos atributos por faixa salarial, funções mínimas e alocação de pessoal por serviço/projeto, custo de contratar profissional de equipe rival, cálculo de salários proporcionais, multas e teto.
- Definir se centros opcionais adquiridos na preparação inicial ficam disponíveis imediatamente, aquisição de níveis superiores e fluxo de montagem dos primeiros carros. Evitar desenvolvimento ilimitado antes de calendário.
- Definir progresso da construção, manutenção durante melhoria, regras de venda quando há funcionários/estoque dependentes e conciliação de recuperação financeira com instalações obrigatórias.
- Validar viabilidade financeira, capacidades e prazos no balanceamento integrado; não iniciar programação.

## F1000-029C — Balanceamento de engenharia, materiais e fabricação [APROVADO]
### Decisões expressas
- 029C.01: seis preços de materiais conforme tabela.
- 029C.02: análise de desconhecido custa $5.000 por unidade e dura 3 dias.
- 029C.03: análise revela qualidade definitiva antes da fabricação.
- 029C.04: contratos anuais de materiais até 20% abaixo do preço de mercado, conforme oferta.
- 029C.05: quantidades/qualidades variadas conforme fornecedor, reputação e valor contratado.
- 029C.06: raros limitados a ofertas especiais e contratos específicos.
- 029C.07–08: custos de desenvolvimento e fabricação conforme tabela, materiais cobrados separadamente.
- 029C.09: multiplicadores de custos de desenvolvimento e fabricação Empire Bronze 1x, Empire Silver 3x, Empire Gold 8x.
- 029C.10: preço unitário de material igual entre categorias; consumo conforme tabela aprovada em 019/020.
- 029C.11–12: prazos de desenvolvimento/fabricação conforme tabela.
- 029C.13: mesmos prazos-base entre categorias, variáveis por profissionais e complexidade.
- 029C.14: desenvolvimento rápido 60% do prazo e 80% do custo de desenvolvimento normal, menor potencial.
- 029C.15: prolongado 160% do prazo e 150% do custo de desenvolvimento normal, maior potencial.
- 029C.16: desenvolvimento entrega projeto e primeira unidade; cobrar desenvolvimento, fabricação e materiais separadamente.
- 029C.17: reprodução cobra somente fabricação e materiais, sem novo desenvolvimento.
- 029C.18: pagamento integral no início de cada etapa.
- 029C.19: cancelar desenvolvimento recupera 50% do valor correspondente à etapa ainda não executada.
- 029C.20: cancelar fabricação recupera 50% do custo ainda não executado e dos materiais ainda não utilizados; conciliar débito integral inicial, devolução parcial e arredondamento das unidades discretas.
- 029C.21: custos de testes conforme tabela.
- 029C.22: supercomputador e túnel de vento 3 dias por teste; pista 1 dia conforme 018F.
- 029C.23: preço externo de referência 150% do equivalente de fabricação + materiais médios da categoria, variável conforme atributos.
- 029C.24: permitir compra imediata de componentes externos para montar primeiros carros antes do calendário.
- 029C.25: reparação custa 25% do custo original de fabricação e materiais.
- 029C.26: reparação dura 50% do prazo-base de fabricação, mínimo 1 dia.
- 029C.27: perda permanente de cinco pontos de confiabilidade por reparação (limite inferior 0 pela escala aprovada).
- 029C.28: venda de materiais a 70% do preço de mercado.
- 029C.29: venda de componentes a 60% do custo de fabricação e materiais, multiplicado pela condição/100.
- 029C.30: redução por obsolescência de 30% após primeira temporada encerrada, 40% após segunda, 50% a partir da terceira; faixas não cumulativas por interpretação. Conciliar com 018A.1, que também prevê redução de bônus de experiência no estudo; aplicação da mesma tabela ao estudo confirmada em 029E.1.19.
- 029C.31: estudo de componentes próprios dura 50% do prazo-base de desenvolvimento, consumindo definitivamente a unidade, sem recuperação de materiais.
- 029C.32: estudo sem custo adicional, usando engenheiros contratados.
- Observações: nenhuma.
### Tabela de materiais (dólares, primeira temporada)
| Classe | Preço unitário |
| --- | ---: |
| Desconhecido | 5.000 |
| Baixa | 8.000 |
| Média | 15.000 |
| Alta | 25.000 |
| Muito alta | 40.000 |
| Raro | 70.000 |
### Custos e prazos-base por componente
Custos em dólares da primeira temporada, base 1x. ERS e turbo não disponíveis na Empire Bronze; seus valores-base servem para multiplicação nas categorias superiores. Materiais e salários não incluídos nos custos por etapa; salários são pagos pela folha, sem dupla cobrança.
| Componente | Desenvolvimento normal | Fabricação unitária | Prazo desenvolvimento (dias) | Prazo fabricação (dias) |
| --- | ---: | ---: | ---: | ---: |
| Asa dianteira | 100.000 | 20.000 | 9 | 2 |
| Asa traseira | 120.000 | 25.000 | 12 | 2 |
| Assoalho | 200.000 | 40.000 | 15 | 3 |
| Sidepods | 100.000 | 25.000 | 9 | 2 |
| Cobertura do motor | 80.000 | 15.000 | 9 | 2 |
| Motor | 350.000 | 80.000 | 24 | 5 |
| ERS | 300.000 | 70.000 | 21 | 4 |
| Turbo | 180.000 | 40.000 | 15 | 3 |
| Câmbio | 200.000 | 50.000 | 18 | 4 |
| Escapamento | 60.000 | 15.000 | 6 | 1 |
| Chassi | 400.000 | 100.000 | 30 | 6 |
| Suspensão dianteira | 120.000 | 25.000 | 12 | 2 |
| Suspensão traseira | 120.000 | 25.000 | 12 | 2 |
| Freios | 100.000 | 20.000 | 9 | 2 |
| Radiador | 80.000 | 15.000 | 6 | 1 |
### Testes técnicos
| Teste | Empire Bronze | Empire Silver | Empire Gold |
| --- | ---: | ---: | ---: |
| Supercomputador próprio | 10.000 | 30.000 | 80.000 |
| Supercomputador externo | 25.000 | 75.000 | 200.000 |
| Túnel de vento próprio | 20.000 | 60.000 | 160.000 |
| Túnel de vento externo | 50.000 | 150.000 | 400.000 |
| Pista | 40.000 | 120.000 | 320.000 |
### Referências derivadas e pendências
- Materiais médios por carro: 39/62/79 unidades, $585.000/$930.000/$1.185.000. Fabricação base por carro na categoria: $455.000/$1.695.000/$4.520.000. Compra externa de referência por carro: $1.560.000/$3.937.500/$8.557.500; dois carros $3.120.000/$7.875.000/$17.115.000. Não inclui sobressalentes, projetos, testes ou folha. Preços efetivos variam.
- Estrutura obrigatória Empire Bronze $1.400.000 + dois carros externos $3.120.000 = $4.520.000 de desembolso inicial de referência; saldo dos investidores $5,48/10,48/15,48/20,48/25,48 mi antes de demais receitas/despesas. Não comprova sustentabilidade anual.
- Uma fábrica nível 1, sem modificadores, utiliza 34 dias de capacidade para conjunto Empire Bronze e 68 para dois conjuntos, sem desenvolvimento. Compra externa inicial permite evitar esse gargalo; montagem e condições de preparação inicial ainda a definir.
- Reparação mantém recuperação de 15–20% da condição perdida, máximo 2 por unidade e seis tipos elegíveis conforme 018A.1/018D. Não aplicar reparo a peças não autorizadas. Definir referência de custo para peças externas sem custo histórico próprio de fabricação.
- Definir distribuição de qualidade de desconhecidos, influência de materiais e atributos dos engenheiros, potencial por modalidade, variações de atributos/complexidade e pesos por prioridade, custos de revisão antes da fabricação, disponibilidade de profissionais, tempos de montagem e substituição, análise simultânea e arredondamento de prazos. Não pressupor qualidade superior garantida.
- Definir recuperação de materiais discretos, percentual de progresso e cancelamento, validade de peças de próxima temporada, desvalorização no estudo, orçamento e comprometimento de custos. Conciliar saldo/estoque/quotas antes de iniciar projetos, sem filas.
- Testar viabilidade do orçamento e cronograma de uma temporada completa no balanceamento integrado. Nenhuma programação iniciada.

## F1000-029D — Pilotos, reputação e progressão [APROVADO]
### Decisões expressas do criador
- 029D.01: cinco referências salariais de pilotos conforme tabela abaixo, sem nota geral de habilidade exibida.
- 029D.02: mesmas referências salariais para habilidades equivalentes em todas as categorias.
- 029D.03: reserva recebe referência de 40% do salário equivalente de titular.
- 029D.04: bônus contratuais por desempenho conforme tabela abaixo; bônus de posições de pódio não cumulativos na mesma corrida.
- 029D.05: bônus pagos após confirmação oficial do resultado correspondente.
- 029D.06: rescisão antecipada de pilotos custa 25% dos salários restantes do contrato.
- 029D.07: contratação de piloto de adversário paga à equipe anterior multa de rescisão aplicável.
- 029D.08: contratação de funcionário de adversário paga à equipe anterior multa de rescisão aplicável.
- 029D.09: limites anuais de evolução por atributo conforme faixa etária, tabela abaixo; ganhos dependem de atividades, aprendizado e potencial restante, não são automáticos.
- 029D.10: evolução não ultrapassa potencial real individual de cada atributo.
- 029D.11: potencial apresentado com margem de incerteza de até cinco pontos por atributo.
- 029D.12: declínio físico a partir dos 33 anos, com variação individual.
- 029D.13: perda de 1–3 pontos anuais nos atributos físicos elegíveis.
- 029D.14: aposentadoria com probabilidade crescente a partir dos 35 anos, considerando idade/desempenho, sem idade máxima obrigatória.
- 029D.15: experiência específica por circuito: treino livre +2, classificação +1, corrida +4, teste de pré-temporada +3 pontos-base por atividade concluída. Dois treinos + classificação + corrida = 9 pontos-base por fim de semana. Modificador de aprendizado pendente.
- 029D.16: experiência por circuito até 100, preservada na carreira.
- 029D.17: adaptação ao carro 0–100, cresce com sessões e reduz parcialmente após mudanças relevantes de componentes.
- 029D.18: conhecimento do acerto separado da adaptação ao carro.
- 029D.19: financiamento juvenil $15.000/mês por jovem, $180.000/ano por jovem, até quatro financiados conforme instalação.
- 029D.20: compensação por transferência de jovem financiado = 150% do investimento acumulado.
- 029D.21: até três atributos prioritários de treinamento simultaneamente.
- 029D.22: aos 24 anos, encerrar financiamento juvenil e disponibilizar para contratação profissional; preservar idade mínima de 18 para categorias principais.
- 029D.23: reputação de equipe 0–100, cinco faixas conforme tabela.
- 029D.24: reputação inicial do jogador 10, independente de investidor.
- 029D.25: ganhos/perdas de reputação conforme tabela.
- 029D.26: multiplicador comercial linear de 0,75x a 1,25x conforme reputação R: M=0,75+0,005R. Valores de referência continuam influenciados por metas, duração, categoria, resultados e condições contratuais. Não presumir multiplicador aplicado duas vezes, nem alterar capital inicial fixo escolhido por inferência.
- 029D.27: confirmar pontos de acesso de construtores: campeão 25, vice 15, terceiro 5, demais 0; acumular 50 para elegibilidade.
- 029D.28: reserva financeira própria mínima para promoção: Empire Silver $5 milhões, Empire Gold $15 milhões, corrigidos pela inflação.
- 029D.29: até uma promoção por transição entre categorias por temporada.
- 029D.30: empate em pontos de acesso prioriza melhor posição de construtores na última temporada; desempate residual pendente.
- 029D.31: rebaixar última equipe da categoria superior quando promoção confirmada, preservando regras de rebaixamento financeiro.
- 029D.32: sem promoção elegível, manter equipes nas categorias, ressalvadas consequências financeiras aprovadas.
- 029D.33: reduzir em 20% relativos os atributos técnicos dos engenheiros a cada promoção e rebaixamento (multiplicar por 0,8); não reduzir atributos dos pilotos.
- 029D.34: transição somente após fim da temporada e acerto financeiro dos contratos. Preservar opção de recusar promoção, requisitos de vaga, finanças e infraestrutura, reinício dos pontos de acesso e regras contratuais já aprovadas.
- Observações: nenhuma.
### Tabelas aprovadas
Valores salariais de referência em dólares da primeira temporada.
| Faixa | Titular/mês | Reserva/mês |
| --- | ---: | ---: |
| Iniciante | 10.000 | 4.000 |
| Promessa | 25.000 | 10.000 |
| Experiente | 60.000 | 24.000 |
| Elite | 150.000 | 60.000 |
| Excepcional | 350.000 | 140.000 |
| Resultado | Bônus sobre salário mensal |
| --- | ---: |
| Pole position | 10% |
| Vitória | 30% |
| Segundo lugar | 20% |
| Terceiro lugar | 10% |
| Título de pilotos | 200% |
| Título de construtores | 100% |
| Idade | Ganho anual máximo por atributo |
| --- | ---: |
| 16–20 | 6 |
| 21–25 | 4 |
| 26–30 | 3 |
| 31–35 | 2 |
| 36+ | 1 |
| Faixa de reputação | Pontos |
| --- | --- |
| Desconhecida | 0–19 |
| Emergente | 20–39 |
| Reconhecida | 40–59 |
| Prestigiada | 60–79 |
| Referência mundial | 80–100 |
| Evento | Variação de reputação |
| --- | ---: |
| Vitória em corrida | +0,5 |
| Pódio sem vitória | +0,2 |
| Cumprir meta do investidor | +2 |
| Superar meta do investidor | +4 |
| Título de construtores | +5 |
| Promoção | +5 |
| Descumprir meta do investidor | -3 |
| Rebaixamento | -5 |
| Insolvência não regularizada | -10 |
### Pendências
- Definir fórmula de referência salarial/ofertas, limiares internos, geração de pilotos e potenciais, variação de estimativas persistentes, critérios de contratação e bônus (incluindo elegibilidade do reserva, títulos e composição de resultados); salários dos pilotos fora do teto. Não inferir que reserva recebe promoção salarial automática ao substituir.
- Definir experiência por atividade, evolução por atributo e aprendizado, declínio elegível, probabilidade de aposentadoria, treinamento e adaptação/feedback sem duplicar efeitos no ritmo.
- Definir encerramento/transferência do financiamento juvenil e prioridade contratual, sem exigir contratação antes dos 18 anos.
- Definir reputação com valores fracionários (faixas propostas interpretadas como intervalos contíguos), saturação em 0–100, cumulação de eventos independentes, tratamento de dois pódios na mesma corrida, meta cumprida versus superada mutuamente exclusivas, base de ofertas e metas adaptadas aos grids; não impor novos efeitos sem confirmação.
- Definir capacidade financeira além da reserva, prioridade de rebaixamento financeiro, desempates residuais, reposição de vagas, regras na categoria inferior e limites de transição simultânea. Reserva própria não equivale a garantia de solvência.
- Testar equilíbrio integrado e progressão sem vantagens artificiais. Nenhuma programação iniciada.

## F1000-029E.1 — Balanceamento técnico da engenharia [APROVADO]
### Decisões expressas
- 029E.1.01: índices internos de qualidade: baixa 20, média 45, alta 65, muito alta 85, rara 100.
- 029E.1.02: desconhecidos revelam baixa 40%, média 30%, alta 20%, muito alta 9%, rara 1%.
- 029E.1.03: permitir uso sem análise, qualidade oculta até fabricação. Proposta de consistência: sortear qualidade latente uma vez por unidade, não repetir sorteio ao analisar/fabricar/carregar.
- 029E.1.04: média de qualidade ponderada pela quantidade de unidades de cada classe, como um fator do potencial, não garantia de qualidade final.
- 029E.1.05: pesos de potencial técnico: conhecimento dos engenheiros 40%, qualidade de materiais 25%, conhecimento do projeto 15%, modalidade de desenvolvimento 10%, variabilidade técnica 10%.
- 029E.1.06: distribuição livre de 100 pontos de prioridade entre atributos.
- 029E.1.07: atributos sem prioridade podem melhorar, manter-se ou piorar.
- 029E.1.08: multiplicadores do potencial de melhoria rápido 75%, normal 100%, prolongado 125%. Aplicar ao potencial de melhoria, não ao valor total de atributos. Conciliar com o peso de modalidade em 029E.1.05, sem duplicar efeitos inadvertidamente; equação a validar.
- 029E.1.09: variação até 3% entre unidades do mesmo projeto nos atributos elegíveis, influenciada por materiais e profissionais; definir referência e distribuição da variação.
- 029E.1.10: ajustar automaticamente atributos excedentes ao máximo regulamentar antes de concluir projeto; garantir também conformidade das unidades físicas após variação de fabricação (conciliação com 013.18 e 018F).
- 029E.1.11: 1–5 engenheiros por projeto, respeitando disponibilidade e capacidade.
- 029E.1.12: atributos de engenheiros relevantes à peça e atividade, sem nota geral exibida.
- 029E.1.13: mais engenheiros reduzem prazos com retornos decrescentes.
- 029E.1.14: redução máxima de 30% do prazo-base ajustado por equipe de engenheiros.
- 029E.1.15: prazo de fabricação varia até +/-20% conforme profissionais e complexidade.
- 029E.1.16: XP por atividade conforme tabela.
- 029E.1.17: XP por ponto de atributo conforme tabela.
- 029E.1.18: distribuir XP entre atributos relevantes e contribuição de cada engenheiro, não conceder XP integral a todos.
- 029E.1.19: estudo de componentes antigos sofre mesma redução não cumulativa de 30/40/50% da desvalorização (029C.30), confirmando 018A.1.
- 029E.1.20: precisão de testes melhora com nível da instalação e conhecimento dos engenheiros.
- 029E.1.21: revisão após testes custa 20% do custo-base de desenvolvimento e 25% do prazo-base; custo-base da categoria, antes de modalidade, como interpretação a validar.
- 029E.1.22: prazos de montagem/substituição conforme tabela abaixo, fora de corrida.
- 029E.1.23: variação de montagem/substituição até +/-20% por habilidade dos profissionais.
- 029E.1.24: reparação recupera 15–20% da condição perdida conforme habilidades. Manter limite de duas reparações, seis tipos elegíveis, redução de 5 pontos de confiabilidade por reparação.
- 029E.1.25: arredondar para baixo quantidade recuperável de materiais ainda não usados no cancelamento; aplicar percentual de 50% de 029C.20 antes de arredondar.
- 029E.1.26: prazos internos em horas, sem arredondamento geral para dias inteiros.
- 029E.1.27: novas versões podem ser inferiores, sem progresso garantido.
- 029E.1.28: parâmetros ajustáveis e fórmulas validadas em simulações antes de finalizar balanceamento.
- Observações: nenhuma.
### XP de engenheiros
| Atividade | XP-base |
| --- | ---: |
| Desenvolvimento rápido | 8 |
| Desenvolvimento normal | 12 |
| Desenvolvimento prolongado | 18 |
| Estudo de componente próprio | 8 |
| Teste de supercomputador | 3 |
| Teste de túnel de vento | 5 |
| Teste de pista | 5 |
| Faixa de atributo atual | XP necessário por ponto |
| --- | ---: |
| 0–39 | 20 |
| 40–59 | 40 |
| 60–79 | 60 |
| 80–89 | 100 |
| 90–99 | 150 |
### Prazos de montagem/substituição fora da corrida
| Componente | Prazo-base (horas) |
| --- | ---: |
| Asa dianteira | 0,5 |
| Asa traseira | 0,75 |
| Assoalho | 2 |
| Sidepods | 1 |
| Cobertura do motor | 0,5 |
| Motor | 4 |
| ERS | 3 |
| Turbo | 2 |
| Câmbio | 3 |
| Escapamento | 1 |
| Chassi | 8 |
| Suspensão dianteira | 2 |
| Suspensão traseira | 2 |
| Freios | 1 |
| Radiador | 1 |
### Pendências
- Equação por atributo, sentido de melhoria (ex.: arrasto/peso menores), conversão de atributos físicos e qualitativos, influência de prioridades e conhecimento do projeto, primeira versão, contribuição de materiais na primeira fabricação e reproduções, variação de até 3%, limites e precisão de estimativas. Não converter pesos de potencial em nota geral exibida.
- Definir curva decrescente de redução de prazo, disponibilidade/contribuição de engenheiros, progressão XP, especialização de demais profissionais, variações de fabricação e montagem, precisão dos testes e reparos. Nível de pesquisa/fábrica não altera diretamente qualidade ou prazo.
- Definir avanço e cancelamento de cada etapa, uso de horas no turno de três dias e sessões, análise de materiais, consistência de estoque/caixa/teto, custos de peças externas para venda/reparação.
- Validar equações e desempenho em 029F/032; parâmetros aprovados são referência inicial, não resultados de testes nem implementação.

## F1000-029E.2 — Balanceamento da simulação esportiva [APROVADO]
### Decisões expressas
- 029E.2.01: pesos internos por setor: componentes 50%, habilidades do piloto 25%, acerto 10%, estratégia de condução 10%, experiência/adaptação 5%. Condições atuais (pneus, clima, combustível, fadiga e danos) são modificadores; sem nota geral exibida.
- 029E.2.02: cada um dos cinco setores de cada circuito recebe distribuição própria de 100 pontos entre potência/velocidade, aceleração, aerodinâmica, frenagem e aderência mecânica. Distribuições do exemplo visual não são valores definitivos dos circuitos.
- 029E.2.03: posições e condições atualizadas a cada 0,5 segundo simulado, independentemente do FPS; velocidades 1/2/4/8x mantidas.
- 029E.2.04: variação natural de ritmo até 1% por volta, reduzida pela consistência.
- 029E.2.05: tabela de agressividade aprovada abaixo; risco relativo, não probabilidade absoluta.
- 029E.2.06–07: durabilidade-base em km e temperaturas ideais dos cinco compostos conforme tabela abaixo.
- 029E.2.08: multiplicadores de desgaste por nível de utilização dos pneus 70/85/100/120/145%.
- 029E.2.09: desempenho relativo em condição ideal de pista seca: macio 100%, médio 98,5%, duro 97%.
- 029E.2.10: perda progressiva de desempenho dos pneus usados, mais acentuada abaixo de 30% de condição.
- 029E.2.11: risco de furo aumenta significativamente abaixo de 20%; danos podem provocar furos em outras condições.
- 029E.2.12: consumo-base Empire Bronze 24, Empire Silver 30, Empire Gold 35 L/100 km.
- 029E.2.13: modos de combustível 80/90/100/110/118% de consumo-base.
- 029E.2.14: densidade fictícia padronizada 0,75 kg/L para massa interna do combustível; unidade de gestão permanece litros.
- 029E.2.15: ERS em cinco níveis 0/25/50/75/100% da potência disponível, respeitando carga e condições.
- 029E.2.16: recuperação de energia conforme frenagem, atributos do ERS e eficiência de recuperação, limitada pela capacidade da bateria e potência de recuperação.
- 029E.2.17: modo ultrapassagem Empire Bronze até 3% de potência adicional do motor, dentro do teto regulamentar, com consumo/desgaste adicional.
- 029E.2.18: Empire Silver/Empire Gold liberam potência adicional disponível de ERS, dentro de limites regulamentares e carga existente; sem criação de energia. Manter duração, elegibilidade e frequência aprovadas em 022/023.
- 029E.2.19: probabilidade de ultrapassagem considera diferença de ritmo, ataque, defesa e dificuldade do setor.
- 029E.2.20: tabela de redução de desempenho por fadiga aprovada abaixo.
- 029E.2.21: desgaste de componentes por distância, durabilidade, esforço, temperatura e condições de uso. Desgaste normal não reduz desempenho de peças progressivamente, preservando 018A.1; pneus são exceção.
- 029E.2.22: falhas mecânicas com probabilidade variável por confiabilidade, condição, esforço e temperatura, calibrada por distância percorrida.
- 029E.2.23: temperatura geral da unidade de potência 90–110 °C como faixa de referência, efeitos progressivos de superaquecimento acima da faixa. Sem simulação separada da temperatura de freios.
- 029E.2.24: água global na pista: secos abaixo de 20%, intermediários de 20 a 65%, chuva intensa acima de 65%; transições graduais, não bloqueios rígidos.
- 029E.2.25: distribuição dos dez jogos secos antes do primeiro treino livre; manter distribuição durante evento. Quotas fixas de quatro intermediários/três de chuva mantidas.
- 029E.2.26: quota independente de cinco jogos por carro em cada teste de pista de pré-temporada; divisão de compostos e custo/abastecimento a detalhar.
- 029E.2.27–28: intervalos de pit stop, neutralizações e interrupções conforme tabela abaixo.
- 029E.2.29: relargada após bandeira vermelha atrás do Safety Car, preservando ordem oficial.
- 029E.2.30: cumprir penalidade de tempo integralmente antes de iniciar troca de pneus ou asa dianteira.
- 029E.2.31: permitir conclusão de volta rápida iniciada antes de cronômetro zerar na classificação.
- 029E.2.32: pausa automática para confirmação de parada quando configurada; decisão automática somente em corrida delegada.
- 029E.2.33: calibrar probabilidades de falhas e acidentes em simulações; sem lesões, mortes ou categoria de colisões graves.
- 029E.2.34: parâmetros internos ajustáveis durante desenvolvimento; sem controles de dificuldade para jogador.
- Observações: nenhuma.
### Tabelas aprovadas
| Agressividade | Ritmo relativo | Desgaste de referência | Risco relativo de erro |
| --- | ---: | ---: | ---: |
| 1 | 97% | 75% | 60% |
| 2 | 98,5% | 90% | 80% |
| 3 | 100% | 100% | 100% |
| 4 | 101% | 120% | 140% |
| 5 | 102% | 145% | 190% |
| Composto | Durabilidade-base (km) | Temperatura ideal (°C) |
| --- | ---: | --- |
| Macio | 75 | 90–105 |
| Médio | 120 | 85–100 |
| Duro | 170 | 80–95 |
| Intermediário | 110 | 60–85 |
| Chuva intensa | 150 | 45–75 |
| Fadiga | Redução de desempenho |
| --- | --- |
| 0–20 | Nenhuma |
| 21–40 | Até 0,5% |
| 41–60 | Até 1,5% |
| 61–80 | Até 3% |
| 81–100 | Até 5% |
| Operação | Intervalo de referência |
| --- | --- |
| Troca dos quatro pneus | 2,5–5 s |
| Troca de asa dianteira | 8–15 s |
| Erro de mecânicos | +1–8 s |
| Safety Car | 2–5 voltas |
| Virtual Safety Car | 30–120 s |
| Bandeira vermelha | 5–20 minutos simulados |
### Derivações e pendências
- Consumo-base a 305 km: 73,2/91,5/106,75 L; no modo 118%: 86,376/107,97/125,965 L, sem modificadores. Tanques 90/110/130 L; massas de tanque cheio 67,5/82,5/97,5 kg. Não garantir conclusão com tanque cheio em todas as condições.
- Intervalo 0,5 s implica 2 ciclos/s simulado, 16 ciclos/s real a 8x se dispositivo sustentar ritmo; com 32 carros, 512 atualizações individuais/s real. Não equivale a benchmark. Separar interpolação visual e motor de simulação; FPS não influencia resultado.
- Definir equações finais de desempenho por setor, tempos/distâncias de referência, normalização de atributos físicos, acerto, experiência, consumo, ERS e potência, desgaste, temperatura, chuva/secagem, fadiga, largada, ultrapassagem, erros e falhas; não duplicar efeitos de agressividade e uso de pneus, componentes e estratégia, ou ar sujo. Ar sujo permanece -2% até 1 s, sem vácuo.
- Definir curvas contínuas de degradação e fadiga, probabilidades por distância e não por FPS, distribuição de pneus em testes, limites de recursos e comportamento em sessões. Manter condições iguais para IA/jogador.
- Definir pit lane por circuito, tempo total perdido, serviço combinado de asa/pneus, erros, fila, confirmações, casos críticos, direção de prova, segurança, condições de encerramento das neutralizações, bandeira vermelha sem cancelamento de corrida, penalidades e classificação final. Intervalos aprovados são referências, não justificam relargada insegura.
- Validar parâmetros em simulações e testes Android em 029F/032; não são medições nem implementação. Nenhuma programação iniciada.

## F1000-029F — Validação, competitividade e otimização [APROVADO]
### Decisões expressas
- 029F.01: Android 10 como versão mínima.
- 029F.02: aparelho com no mínimo 4 GB de RAM.
- 029F.03: meta de APK de até 250 MB.
- 029F.04: meta de consumo de RAM do aplicativo de até 600 MB em uso normal.
- 029F.05: estabilidade prioritária em 30 FPS, opção de 60 FPS.
- 029F.06: metas de inicialização até 5 s, carregamento de carreira até 3 s e salvamento até 2 s.
- 029F.07: avanço gerencial de três dias em até 3 s como meta.
- 029F.08: corrida delegada em até 5 s como meta, sem perda de precisão.
- 029F.09: meta de até 50 MB por carreira de 30 temporadas, incluindo cópias de recuperação.
- 029F.10: cinco perfis de teste: inexperiente, conservador, intermediário, experiente e especialista. Não são níveis selecionáveis de dificuldade.
- 029F.11: alta competitividade sem níveis selecionáveis nem ajustes artificiais durante carreira.
- 029F.12: testar os cinco investidores iniciais e estratégias de gastos variadas.
- 029F.13: todos os investidores devem permitir iniciar equipe funcional, sem garantia de sucesso financeiro.
- 029F.14: diferenças reais entre equipes, sem garantir vitórias ao jogador.
- 029F.15: testes de 1, 5, 10, 30 e 100 temporadas.
- 029F.16: pelo menos 100 simulações de temporadas completas, com condições iniciais variadas.
- 029F.17: sementes reproduzíveis para investigar erros e resultados.
- 029F.18: preservar passo de 0,5 segundo simulado, desacelerando apresentação quando necessário; não degradar precisão automaticamente.
- 029F.19: corridas assistidas e delegadas da categoria atual utilizam mesmo motor e regras; delegadas sem renderização. Outras categorias mantêm modelo estatístico simplificado de 025.26.
- 029F.20: testar aparelhos Android em pelo menos três faixas: básico, intermediário e avançado, respeitando requisitos mínimos.
- 029F.21: testes contínuos de bateria/aquecimento de 30 e 60 minutos.
- 029F.22: simular interrupções, corrupção de arquivos e recuperação de duas cópias.
- 029F.23: dez critérios obrigatórios de qualidade abaixo.
- 029F.24: centralizar parâmetros internos em tabelas configuráveis, não acessíveis ao jogador durante partida.
- 029F.25: ajustes de balanceamento justificados por testes e aprovados pelo criador; não delegar alterações livres ao programador.
- 029F.26: aprovação dos testes obrigatórios antes da liberação de cada versão.
- Observações: nenhuma.
### Dez critérios obrigatórios
1. Sem vantagens artificiais para jogador ou IA.
2. Nenhuma peça produzida fora dos limites regulamentares.
3. Nenhuma duplicação indevida de dinheiro, materiais ou componentes.
4. Resultados independentes de FPS 30/60.
5. Resultados consistentes entre corridas delegadas e assistidas com decisões equivalentes e mesmo estado/aleatoriedade.
6. Salvamentos resistentes a interrupções e corrupção, respeitando regras de recuperação e ausência de save em corrida.
7. Promoções/rebaixamentos preservam quantidades regulamentares de equipes.
8. Funcionamento integral offline.
9. Evolução tecnológica sem crescimento ilimitado de atributos.
10. Carreiras longas sem crescimento descontrolado de memória.
### Validação futura e pendências
- Metas de hardware e desempenho são requisitos de engenharia aprovados, não resultados medidos. Definir aparelhos de referência, metodologia de RAM, condições de medição, carga e critérios de aceite/reteste em 032.
- Testar perfis e investidores variados: inexperiente com risco elevado, conservador com evolução lenta, intermediário com possibilidade de crescimento, experiente disputando vitórias/promoções, especialista competitivo sem domínio garantido. Não fixar temporada de vitória nem impor resultado por perfil. Definir métricas de competitividade e cobertura de cenários na especificação de testes.
- Testes longos podem ser realizados em computador sem renderização, preservando regras e sementes; testes de compatibilidade, desempenho, bateria e aquecimento exigem Android real. Não presumir que simulação sem gráficos comprova metas móveis.
- Validar economia, transições, regras, conservação de recursos, limites, determinismo, salvamento/migração, regressões, desempenho e armazenamento. Resolver fórmulas e inconsistências de concepção na auditoria F1000-031 e especificação técnica antes de implementar. Critérios por versão aplicáveis ao escopo aprovado, sem publicar com falhas críticas conhecidas.
- F1000-029 totaliza 211 decisões aprovadas nas sete sub-rodadas (32+25+32+34+28+34+26). Balanceamento conceitual concluído; validação empírica e implementação não iniciadas.

## F1000-030 — Identidade autoral e universo fictício [APROVADO]
### Decisões expressas
> **Nota histórica.** As denominações provisórias de 030.01 e 030.02 foram substituídas pela decisão [NOME-001](NOME-001.md). Mantêm-se as regras e os identificadores.

- 030.01: manter Fórmula 1000 como nome do projeto, sujeito a verificação antes de publicação.
- 030.02: criar novas denominações fictícias para as três categorias. Até definição do catálogo, F3000/F2000/F1000 permanecem identificadores provisórios e referências das regras já aprovadas; não alterar hierarquia, valores ou tecnologias.
- 030.03: utilizar nomes de equipes semelhantes aos de equipes reais, como inspiração; preservar caráter fictício e diferenciação suficiente, sujeito à verificação de propriedade intelectual.
- 030.04: delegar ao ChatGPT a criação do catálogo completo de nomes fictícios.
- 030.05: países reais e distribuição internacional diversificada das equipes.
- 030.06: inspirar diretamente logotipos em equipes reais; elaborar desenhos próprios, sem reproduzir logotipos, símbolos ou marcas existentes sem autorização, em consonância com 030.23/25. Inspiração não equivale a autorização ou liberação jurídica.
- 030.07: nomes de pilotos iniciais semelhantes aos de pilotos reais, com identidade fictícia distinta, sem reproduzir identidade individual real.
- 030.08: retratos estilizados originais, sem reproduzir pessoas reais identificáveis.
- 030.09: novos profissionais gerados por bibliotecas de nomes/sobrenomes por nacionalidade.
- 030.10: histórico inicial resumido de equipes e principais pilotos.
- 030.11: 48 circuitos fictícios com nomes e traçados próprios, inspirados em reais conforme observação final.
- 030.12: países e cidades reais para circuitos fictícios.
- 030.13: distribuição de circuitos por diferentes continentes.
- 030.14: três calendários distintos de 24 corridas, compartilhando alguns dos 48 circuitos.
- 030.15: manter permanentemente os 48 circuitos iniciais; não criar pistas novas durante carreira. Substitui 014.16 e referências a novos circuitos; preservar revisão quinquenal dos calendários escolhendo pistas existentes (conciliação com 014.04).
- 030.16: 15 investidores fictícios iniciais.
- 030.17: 60 patrocinadores fictícios de setores diversos.
- 030.18: 12 fornecedores de materiais iniciais.
- 030.19: cinco fabricantes externos por categoria, 15 no total.
- 030.20: três fornecedores fictícios de pneus, um regulamentar por categoria.
- 030.21: modelos low-poly próprios, diferenciados por categoria e componentes.
- 030.22: sons de motores sintéticos originais ou ativos devidamente licenciados.
- 030.23: apenas ativos próprios ou com licença compatível; registrar origem.
- 030.24: catálogos de dados fictícios em documentos separados no GitHub.
- 030.25: verificar nomes, marcas e ativos antes da publicação comercial.
- Observação literal: "Circuitos - fictícios baseados nós reais cuidado com direitos autorais".
### Dimensões e conciliação
- 42 vagas de equipes (16/14/12), incluindo a empresa do jogador na categoria inicial; portanto 41 adversárias na partida inicial. 84 titulares e 42 reservas são quantidades de vagas do grid completo, sem contar profissionais livres/juvenis.
- 48 circuitos permanentes, 72 GPs anuais no universo; cada circuito com cinco setores, clima geográfico/sazonal, comprimento, traçado original e exigências próprias. A revisão de calendário a cada cinco temporadas não amplia catálogo.
- Catálogos separados devem identificar equipes, pilotos, histórico inicial, circuitos e calendários, empresas comerciais e fornecedores, modelos/pinturas/logotipos/retratos/sons e origem/licenças dos ativos. Proposta de IDs estáveis independentes de nomes e idioma, para compatibilidade dos saves e regras existentes.
- Os exemplos apresentados em F1000-030 não constituem aprovação individual, catálogo criado ou verificação de marcas. A criação do catálogo foi delegada; conteúdo concreto permanece pendente. Nomes novos das categorias ainda não definidos. Não copiar marcas, identidades pessoais ou traçados de referência; verificar originalidade, direitos e permissões antes de publicar. Nenhuma pesquisa de marcas, avaliação jurídica ou licença realizada nesta rodada.
- Fase seguinte: F1000-031 auditoria e compatibilização do GDD, incluindo pendências matemáticas e operacionais; não declarar documento final antes da aprovação integral. Nenhuma programação iniciada.

## F1000-031A — Auditoria e compatibilização operacional [APROVADO]
### Decisões expressas
- 031A.01: reservar margem do teto para despesas regulamentadas obrigatórias e compromissos assumidos até encerramento da temporada.
- 031A.02: bloquear novos investimentos que excedam caixa disponível ou margem regulamentar após compromissos; distinguir reserva de despesa efetivamente realizada, sem dupla contagem.
- 031A.03: metas dos investidores adaptadas ao grid conforme tabela aprovada abaixo.
- 031A.04: valores de contratos vigentes fixos até vencimento; inflação aplicada às novas ofertas.
- 031A.05: receita projetada para empréstimos considera apenas receitas contratuais garantidas da temporada, excluindo empréstimos e premiações futuras incertas.
- 031A.06: limite de 30% da receita elegível calculado sobre saldo devedor agregado de empréstimos.
- 031A.07: prazo de 90 dias de recuperação começa quando obrigação vencida deixa de ser paga, não por caixa zerado isoladamente.
- 031A.08: jogador na categoria inicial tem carreira encerrada se não regularizar insolvência em 90 dias.
- 031A.09: nas categorias superiores, priorizar rebaixamento financeiro no fim da temporada quando houver possibilidade de recuperação na inferior e substituição elegível; se inviável, encerrar carreira do jogador. Definir tratamento entre expiração do prazo e fechamento do ano.
- 031A.10: adversários com insolvência persistente permanecem em recuperação supervisionada, reduzem despesas e reestruturam dívidas, sem capital gratuito nem falência definitiva.
- 031A.11: priorizar equipes financeiramente inelegíveis sobre último colocado esportivo para rebaixamento, respeitando vagas e limite de uma promoção por transição.
- 031A.12: desempate de promoção por pontos de acesso, melhor posição na última temporada, maior pontuação de construtores nessa temporada e identificador estável em último caso.
- 031A.13: reserva financeira de promoção é caixa próprio livre de obrigações vencidas e compromissos imediatos, sem novos empréstimos para cumprir reserva.
- 031A.14: disponibilizar imediatamente instalações adquiridas durante criação da equipe; proibir desenvolvimento/testes antes de iniciar calendário.
- 031A.15: montagem inicial antes do calendário permitida, respeitando estoque e componentes necessários.
- 031A.16: identificador único interno por unidade física, interface mostra apenas modelo e versão.
- 031A.17: desenvolvimento e fabricação antecipados para temporada seguinte permitidos, com identificação de temporada de destino; proibir uso antecipado em sessões oficiais.
- 031A.18: peças de temporadas encerradas permanecem para venda ou estudo quando elegível, proibido uso esportivo.
- 031A.19: bloquear compras/operações que gerem excedente de almoxarifado; entregas contratuais aguardam capacidade.
- 031A.20: impedir atividades simultâneas incompatíveis do mesmo profissional; respeitar departamento, capacidade e disponibilidade.
- 031A.21: progresso de atividades por horas simuladas efetivamente transcorridas, inclusive dias de corrida e períodos gerenciais.
- 031A.22: avanço de três dias interrompido em evento obrigatório; contar somente tempo efetivamente transcorrido.
- 031A.23: quinta preparação; sexta dois treinos livres; sábado classificação; domingo corrida.
- 031A.24: regulamento inicial temporadas 1–5, anúncio na temporada 5, aplicação na 6, repetindo ciclos quinquenais.
- 031A.25: após classificação, bloquear alterações de desempenho, permitindo apenas substituições emergenciais regulamentares e ajustes necessários por segurança.
- 031A.26: IA decide administração mensalmente; executa compromissos e decisões esportivas nas datas necessárias.
- 031A.27: adversários controlam orçamento, materiais e capacidade produtiva agregados, sem estoque individual detalhado ou recursos ilimitados.
- 031A.28: ao transitar de categoria, ativar simulação detalhada da nova categoria a partir dos estados agregados preservados, mantendo resultados e histórico.
- 031A.29: save manual entre sessões e durante gerenciamento, nunca durante sessões esportivas ativas, mesmo pausadas. Autosave somente após corrida.
- 031A.30: encerrar temporada em sequência consistente: classificação, premiações, multas, bônus, envelhecimento, transições, novos contratos e abertura da próxima temporada.
- Observações: nenhuma.
### Metas dos investidores
| Perfil | Empire Bronze (16 equipes) | Empire Silver (14) | Empire Gold (12) |
| --- | ---: | ---: | ---: |
| Conservador | 12º | 11º | 9º |
| Moderado | 9º | 8º | 7º |
| Competitivo | 6º | 5º | 5º |
| Ambicioso | 3º | 3º | 2º |
| Elite | 1º | 1º | 1º |
### Conciliação e pendências
- Decisões desta rodada prevalecem sobre propostas/pendências anteriores conflitantes. Não revogar regras de custos, capacidades, quotas, proibição de filas, validade de peças, redução técnica, proteção de saves ou dificuldade única.
- Detalhar fórmulas e critérios de implementação: projeção de compromissos e reservas em caixa/teto, classificação das despesas restantes, rastreamento de origem do caixa próprio, recuperação de insolvência e elegibilidade após prazo, prioridade entre múltiplos insolventes, transições simultâneas e preenchimento de vagas, sem criar recursos gratuitos.
- Definir reserva de espaço para devolução de peças e fabricação, inclusive estoque cheio e substituição emergencial; fila apenas de entregas contratuais aguardando espaço, não fila de fabricação.
- Definir recursos/atributos iniciais, horário exato das sessões, atividades bloqueadas durante sessões, regras de segurança e troca de componentes, escalonamento de horas, calendário das revisões e cronologia da virada anual. Não permitir avanço de tempo gratuito na preparação inicial.
- F1000-031B deve resolver critérios matemáticos pendentes e estabelecer equações iniciais verificáveis, respeitando parâmetros aprovados. F1000-031C revisará catálogos e pendências antes da aprovação integral. Não iniciar programação antes de aprovação integral.

## F1000-031B — Auditoria e compatibilização matemática [APROVADO]
### Decisões expressas
- 031B.01: precisão decimal interna; arredondamento na apresentação quando necessário, ressalvadas quantidades discretas, limites regulamentares, unidades de estoque e arredondamentos explicitamente aprovados.
- 031B.02: potencial de melhoria diminui progressivamente ao aproximar-se do limite de cada atributo.
- 031B.03: preservar pesos 40/25/15/10/10% de 029E.1.05 e multiplicadores de modalidade 75/100/125% sobre potencial de melhoria, sem duplicar o mesmo efeito. Equação complementar deve explicitar como o peso e o multiplicador se conciliam.
- 031B.04: distribuir potencial conforme 100 pontos de prioridade definidos pelo jogador; atributos não priorizados podem piorar, melhorar ou permanecer.
- 031B.05: variação relativa de até 3% nos atributos elegíveis do projeto, respeitando limites físicos e regulamentares.
- 031B.06: reduções de prazo de referência por quantidade de engenheiros (1–5): 0/12/20/26/30%, ajustadas pela contribuição efetiva; máximo 30%.
- 031B.07: vida útil de referência por componente conforme tabela abaixo.
- 031B.08: multiplicador linear de durabilidade M=0,5+D/100, com D entre 0 e 100, portanto 0,5–1,5x. Vida teórica=L_base*M; em condições normais, perda incremental de condição=100*distância_incremental/vida_teórica. Modificadores de esforço, temperatura, condições e danos devem ser definidos em equações complementares. Não recalcular condição a partir de quilometragem acumulada ignorando reparações.
- 031B.09: falhas probabilísticas por distância, elevadas por baixa confiabilidade, desgaste e condições adversas.
- 031B.10: definir tabelas físicas por componente e categoria, respeitando limites já aprovados.
- 031B.11: cinco ajustes 0–100 em passos de cinco (21 posições): inclinação da asa dianteira, inclinação da asa traseira, altura geral do carro, distribuição de frenagem e abertura de refrigeração. Escalas relativas dentro de limites técnicos do carro, não medidas físicas absolutas.
- 031B.12: conhecimento do acerto cresce com voltas válidas e feedback técnico do piloto.
- 031B.13: adaptação ao carro cresce gradualmente com uso e reduz parcialmente com quantidade e relevância de componentes modificados.
- 031B.14: ganhos-base de experiência por circuito multiplicados por 0,75+0,005*A (A=atributo aprendizado 0–100); limite 100 de experiência.
- 031B.15: ganhos de atributos do piloto distribuídos ao longo das atividades/treinamento, conforme aprendizado, respeitando limites anuais e potencial individual.
- 031B.16: interpolar referências salariais conforme atributos relevantes, variar ofertas por resultados, potencial e mercado.
- 031B.17: profissionais escolhem propostas considerando salário, duração e reputação, sem garantir aceitação da maior oferta.
- 031B.18: desgaste de pneus por distância e combinação de agressividade, utilização e condições, sem duplicar efeitos.
- 031B.19: massa de combustível afeta progressivamente aceleração, frenagem e ritmo por setor.
- 031B.20: curvas contínuas de fadiga e recuperação conforme esforço, distância, resistência física e descanso.
- 031B.21: ar sujo reduz uma única vez 2% do desempenho efetivo quando elegível (até um segundo atrás), sem penalizar novamente atributos aerodinâmicos pelo mesmo efeito.
- 031B.22: probabilidades de eventos por distância ou tempo simulado, independentes de FPS.
- 031B.23: limites de alertas conforme tabela abaixo.
- 031B.24: programação de sessões conforme tabela abaixo; horários próprios para eventos noturnos.
- 031B.25: cinco jogos por carro em cada teste de pré-temporada selecionados livremente entre os compostos disponíveis.
- 031B.26: reservar capacidade de almoxarifado para componentes em fabricação e peças removidas antes de autorizar operações.
- 031B.27: base de reparação e revenda de peças externas = custo equivalente de fabricação da categoria + materiais de qualidade média, não preço de compra externo; aplicar percentuais já aprovados e ajuste de condição/obsolescência quando aplicáveis.
- 031B.28: elaboração de equações técnicas complementares delegada, com documentação de parâmetros e respeito integral às decisões aprovadas. Não autoriza alterar parâmetros nem iniciar programação antes de aprovação integral do design.
- 031B.29: validar extremos, limites, conservação de recursos, ausência de divisão por zero e valores inválidos.
- 031B.30: mudanças de parâmetros aprovados após testes exigem aprovação do criador.
- Observações: nenhuma.
### Vida útil de referência
| Componente | Vida útil base (km) |
| --- | ---: |
| Asa dianteira | 2.000 |
| Asa traseira | 2.500 |
| Assoalho | 2.500 |
| Sidepods | 3.000 |
| Cobertura do motor | 3.000 |
| Motor | 2.500 |
| ERS | 3.000 |
| Turbo | 2.500 |
| Câmbio | 3.500 |
| Escapamento | 2.000 |
| Chassi | 6.000 |
| Suspensão dianteira | 2.500 |
| Suspensão traseira | 2.500 |
| Freios | 1.500 |
| Radiador | 3.000 |
### Alertas esportivos
| Indicador | Atenção | Crítico |
| --- | --- | --- |
| Condição dos pneus | 30% | 15% |
| Condição dos componentes | 30% | 10% |
| Fadiga | 60% | 80% |
| Temperatura geral de potência | acima de 110 °C | acima de 120 °C |
| Bateria | 20% | 5% |
| Combustível | reserva projetada inferior a 3 L | projeção de combustível insuficiente |
Alertas não alteram estratégia por si; IA decide quando delegada; pausa configurável e confirmação de pit stop continuam válidas. Distinguir condição baixa, fadiga alta, limiar de atenção e limiar crítico; fórmula, prioridade e supressão de repetição a detalhar.
### Programação semanal
| Dia | Horário local | Atividade |
| --- | --- | --- |
| Quinta-feira | 09:00 | Preparação |
| Sexta-feira | 11:00 | Treino livre 1 (35 min) |
| Sexta-feira | 15:00 | Treino livre 2 (35 min) |
| Sábado | 14:00 | Classificação Q1/Q2/Q3 |
| Domingo | 14:00 | Corrida |
Horários noturnos definidos nos calendários. Duração e formato das sessões já aprovados permanecem.
### Encaminhamento
- Equações e tabelas complementares continuam por elaborar em especificação técnica documentada, conforme delegação expressa 031B.28. Simuladores/curvas ilustrativas não são fórmulas finais aprovadas. A interpretação derivada da vida teórica e experiência por circuito explicita os multiplicadores lineares aprovados, não constitui teste empírico.
- Resolver normalizações físicas e qualitativas, geração de projetos e unidades, evolução/produtividade de profissionais, probabilidade de eventos, efeitos de acerto, clima/temperatura, pneus, energia/combustível, danos, direção de prova, ofertas/finanças e inicialização coerente de equipes. Validar cada fórmula antes de implementar o módulo correspondente. Não criar mecânicas adicionais sem aprovação.
- Auditoria final deve separar regras vigentes, histórico superado, equações delegadas, catálogos de conteúdo delegados, verificação de direitos e testes futuros. 031C aprovará a linha de base de design; 032 permanece bloqueado até aprovação expressa. Não confundir design aprovado com especificação técnica completa, jogo implementado ou validação concluída.

## F1000-031C — Aprovação integral da linha de base do design [APROVADO]
- 031C.01: escopo integral definido até F1000-031B aprovado.
- 031C.02: criar GDD consolidado com somente regras vigentes, preservando GDD-MESTRE.md histórico.
- 031C.03: estrutura documental e catálogos abaixo aprovada.
- 031C.04: ChatGPT autorizado a elaborar catálogos completos conforme decisões anteriores.
- 031C.05: responsabilidades aprovadas: criador dirige, testa jogabilidade e aprova versões; ChatGPT game design, balanceamento, documentação, universo e especificação; Claude programação; ChatGPT/Codex revisão técnica; Claude/Codex testes automatizados; GitHub controle de versões. Designação de responsabilidades não implica disponibilidade automática ou execução assíncrona de agentes.
- 031C.06: equações complementares elaboradas e documentadas durante especificação técnica, sem alterar parâmetros aprovados.
- 031C.07: qualquer acréscimo ou remoção de funcionalidade exige registro e aprovação do criador.
- 031C.08: desenvolvimento progressivo em versões funcionais e testáveis.
- 031C.09: instruções técnicas por módulo, regras e critérios de aceite para programador.
- 031C.10: linha de base integral do GDD aprovada, mantendo documentação técnica e validação obrigatórias.
- 031C.11: autorizado F1000-032 (arquitetura e planejamento das versões).
- Observações: nenhuma.
### Estrutura documental aprovada
- docs/GDD-MESTRE.md: histórico cumulativo, fonte das decisões expressas.
- docs/GDD-CONSOLIDADO.md: regras vigentes, referências às decisões e resolução de conflitos.
- docs/REGRAS-E-FORMULAS.md: parâmetros, unidades, equações e validação.
- docs/ARQUITETURA-TECNICA.md: arquitetura e decisões técnicas.
- docs/PLANO-DE-DESENVOLVIMENTO.md: versões, dependências, entregas e critérios de aceite.
- docs/PLANO-DE-TESTES.md: testes unitários, integrados, simulação e Android.
- docs/REGISTRO-DE-DECISOES.md: rastreabilidade, revisões e aprovações.
- docs/catalogos/: CATEGORIAS.md, EQUIPES.md, PILOTOS.md, CIRCUITOS.md, CALENDARIOS.md, EMPRESAS-COMERCIAIS.md, COMPONENTES.md, ATIVOS-E-LICENCAS.md.
### Marco de governança
- Em 06/12/2026, fase de concepção encerrada e design integral aprovado. F1000-031 totaliza 71 decisões (30+30+11).
- A aprovação refere-se à linha de base conceitual, não à existência de todos os arquivos complementares, equações implementadas, catálogos completos, licença comercial, testes empíricos ou jogo funcional.
- F1000-032 autorizado para escolha técnica e recorte de versões; nenhuma implementação iniciada. Antes da programação de cada módulo, preparar especificação, dependências, parâmetros, dados e critérios de aceite correspondentes. Preservar o escopo integral, inclusive funcionalidades reservadas a versões posteriores.
- Propostas de arquitetura/versões ainda requerem aprovação. Alterações futuras de escopo e parâmetros aprovados devem ser registradas e autorizadas. Regras específicas mais recentes e observações expressas prevalecem sobre propostas históricas anteriores.

## F1000-032A — Arquitetura e tecnologia [APROVADO]
### Decisões expressas
- 032A.01: Godot Engine 4, versão estável; versão exata e toolchain a fixar após verificação técnica.
- 032A.02: GDScript.
- 032A.03: renderizador Compatibility, prioridade a Android básico dentro do mínimo aprovado.
- 032A.04: separação entre apresentação, controladores, simulação e persistência.
- 032A.05: estrutura modular de pastas conforme arquitetura abaixo.
- 032A.06: catálogos e configurações em JSON estruturado e versionado.
- 032A.07: saves compactados, versionados e com validação de integridade.
- 032A.08: gravação transacional validada antes da substituição do save anterior.
- 032A.09: IDs internos únicos e permanentes, independentes dos nomes exibidos.
- 032A.10: dinheiro em unidades monetárias mínimas inteiras (centavos do dólar do jogo como interpretação operacional); arredondamento explícito nos cálculos, compatibilizando 031B.01; quantidades discretas permanecem inteiras.
- 032A.11: núcleo de simulação independente da interface.
- 032A.12: gerador determinístico, sementes e estado preservados nos saves.
- 032A.13: tarefas intensivas fora da interface quando necessário, preservando consistência e ordem determinística.
- 032A.14: minimizar dependências externas, controlar versões/licenças.
- 032A.15: modelos low-poly modulares glTF/GLB.
- 032A.16: traçados vetoriais como percursos 2D com cinco setores e posições calculadas pelo motor.
- 032A.17: componentes de UI reutilizáveis, tema centralizado e layout responsivo em paisagem.
- 032A.18: traduções separadas do código, pt-BR e inglês.
- 032A.19: nenhum serviço online obrigatório, Firebase, contas ou servidor.
- 032A.20: testes unitários, integração e simulações sem interface.
- 032A.21: automação de testes nas alterações e APKs de versões de teste no GitHub.
- 032A.22: branch principal protegida, branches por entrega, integração após revisão.
- 032A.23: versionamento semântico do aplicativo separado do GDD.
- 032A.24: esquemas versionados e migrações testadas.
- 032A.25: desenvolvimento/testes rápidos em computador, APK para testes Android.
- 032A.26: fluxo de nove etapas aprovado.
- 032A.27: especificações, testes, mudanças e critérios de aceite registrados antes de integração.
- 032A.28: arquitetura simples; medir desempenho e otimizar gargalos comprovados.
- Observações: nenhuma.
### Pastas e camadas
Raiz: docs/, data/, assets/, core/, simulation/, modules/, ui/, localization/, persistence/, tests/, tools/, .github/. A apresentação utiliza controladores de comandos/validação; o núcleo de domínio calcula regras sem depender de cenas, interface ou FPS; persistência e carregamento de catálogos por interfaces explícitas. Dependências e fronteiras exatas na especificação técnica. Motor único da categoria atual, passo fixo 0,5 s, delegação sem gráficos. Outras categorias estatísticas conforme GDD.
### Fluxo de trabalho
1. ChatGPT elabora especificação modular.
2. Registrar especificação no GitHub.
3. Criador encaminha instrução ao Claude.
4. Claude implementa em branch separada.
5. Testes automatizados.
6. Auditoria técnica ChatGPT/Codex.
7. Correção de falhas.
8. Aprovação do criador quando necessária, obrigatória para liberação de versões e mudanças de escopo/parâmetros aprovados.
9. Integração revisada na branch principal.
### Pendências
- Versão exata estável do Godot, JDK/SDK/NDK necessários, ferramentas, alvos de exportação, formato de compressão, integridade e protocolo de gravação/recuperação, testes de migração, implementação do RNG, representação numérica e ordenação determinística, política de threads e ambientes CI a especificar.
- Branch protegida é requisito aprovado, não configuração já aplicada. Confirmar suporte ao plano do repositório e permissões; não bloquear acesso do criador nem afirmar proteção sem verificação.
- Metas de Android e testes aprovadas em 029F continuam obrigatórias, sem garantia prévia de desempenho.
- F1000-032B define versões e dependências. Produzir GDD consolidado, especificações, fórmulas e catálogos necessários antes de implementar cada módulo. Sem código ou APK nesta etapa.

## F1000-032B — Planejamento das versões [APROVADO]
- 032B.01: reduzir a quantidade de grandes versões. Desdobramento de planejamento escolhido pelo ChatGPT: cinco versões (0.1.0, 0.2.0, 0.3.0, 0.4.0 e 1.0.0), mantendo todas as funcionalidades aprovadas e entregas menores.
- 032B.02: primeira versão prioriza fundação, criação de carreira, interface e saves.
- 032B.03: aprovada divisão DEV-001 a DEV-010.
- 032B.04: permitir protótipo interno antecipado do motor de corrida para validação técnica.
- 032B.05: módulos futuros visíveis e bloqueados; não simular funcionalidades inexistentes.
- 032B.06: produzir catálogos conforme dependências, preservando universo completo.
- 032B.07: especificar e registrar cada entrega antes de enviar ao Claude.
- 032B.08: testes e auditoria técnica por entrega.
- 032B.09: APK por grande versão e quando necessário para validar funcionalidade específica.
- 032B.10: aprovação do criador nas grandes versões e mudanças de escopo/parâmetros aprovados.
- 032B.11: corrigir falhas críticas antes de módulos dependentes.
- 032B.12: não apresentar funcionalidade incompleta como concluída.
- 032B.13: preservar saves quando possível; migrações testadas e aviso de incompatibilidade.
- 032B.14: criar GDD-CONSOLIDADO.md e REGISTRO-DE-DECISOES.md antes da primeira implementação.
- 032B.15: autorizado preparar especificações e iniciar entregas progressivamente conforme dependências.
- Observações: nenhuma.
### Plano reduzido (agrupamento escolhido na preparação técnica)
| Versão | Conteúdo |
| --- | --- |
| 0.1.0 | Fundação: projeto Godot, arquitetura, UI, catálogos necessários, criação de carreira, menu, saves, configurações e idiomas |
| 0.2.0 | Gestão empresarial e pessoas: calendário gerencial, economia, instalações, funcionários, contratos, pilotos, mercado, formação, reputação e evolução |
| 0.3.0 | Engenharia e garagem: pesquisa, fabricação, materiais, estoque, comércio, testes, componentes 3D, montagem, acerto, reparação e manutenção |
| 0.4.0 | Beta completo: circuitos/calendários, pré-temporada, treinos, classificação, corrida, IA e universo, campeonatos, transições, histórico, relatórios, telemetria, tutorial, áudio, integração |
| 1.0.0 | Publicação: validação integrada, desempenho Android, calibração aprovada, correções, licenças e aprovação do criador |
### Entregas da fundação
DEV-001 configuração inicial Godot; DEV-002 arquitetura modular; DEV-003 tema e componentes UI; DEV-004 catálogos/validação; DEV-005 estado da carreira; DEV-006 criação da equipe; DEV-007 menu/navegação; DEV-008 save/recuperação; DEV-009 configurações/idiomas; DEV-010 integração/testes/APK.
Critérios 0.1.0: APK instalável e executável Android, navegar pelos módulos disponíveis, criar/carregar/excluir carreira com confirmação, cinco vagas, recuperação de saves por duas cópias, pt-BR/en, preferências persistentes, offline, testes aplicáveis aprovados. Tutorial e funcionalidades ainda não implementadas identificados como indisponíveis. Não é campeonato jogável.
### Governança
Design e planejamento aprovados. Antes de qualquer implementação, consolidar regras vigentes e registro de decisões; antes de cada entrega, especificar requisitos, dados, interfaces, testes e aceite. Agrupamento em cinco versões é decisão de planejamento delegada, não corte de escopo. Aprovações por versão e alterações de escopo/parâmetros mantidas. Nenhum código, APK ou validação empírica resultante desta rodada.

## Registro de temas a definir integralmente
| ID | Tema | Estado |
| --- | --- | --- |
| F1000-011 | Campeonato: hierarquia, acesso, categorias e equipes | APROVADO — 10 decisões, complementadas no F1000-013 |
| F1000-012 | Carreira, início da partida, objetivos, dificuldade e derrota | APROVADO — 14 decisões; detalhes nos módulos correspondentes |
| F1000-013 | Regulamento esportivo e técnico de cada categoria | APROVADO — 18 decisões; parâmetros operacionais pendentes |
| F1000-014 | Circuitos, calendário, setores e logística | APROVADO — 18 decisões com correção expressa para 5 setores sem trechos |
| F1000-015 | Economia, receitas, patrocínios, despesas e orçamento | APROVADO — 26 decisões e regra de encerramento de contratos na promoção; parâmetros financeiros pendentes |
| F1000-016 | Empresa, funcionários e instalações | APROVADO — 30 decisões, observações de setor e sede; capacidades e cargos pendentes |
| F1000-017 | Pilotos, contratos, academia e evolução | APROVADO — 30 decisões; parâmetros operacionais e balanceamento pendentes |
| F1000-018 | Engenharia, atributos, pesquisa, testes e fabricação | APROVADO — 194 decisões nas sete sub-rodadas; parâmetros de balanceamento e pendências explícitas remanescentes |
| F1000-019 | Materiais, estoque, fornecedores e mercado | APROVADO — 34 decisões; tabelas e conciliação confirmadas em 020.01–03 |
| F1000-020 | Construção, acerto, homologação e manutenção de carros | APROVADO — 30 decisões; parâmetros e exceções pendentes |
| F1000-021 | Treinos, classificação e preparação de corrida | APROVADO — 30 decisões; parâmetros operacionais pendentes |
| F1000-022 | Simulação de ritmo, ultrapassagens, defesa e IA | APROVADO — 34 decisões e substituição por fim de semana; parâmetros pendentes |
| F1000-023 | Pneus, combustível, energia, clima, desgaste e fadiga | APROVADO — 36 decisões; quotas e capacidades confirmadas em 024, balanceamento pendente |
| F1000-024 | Pit stops, acidentes, direção de prova e penalidades | APROVADO — 36 decisões; colisão grave e lesões removidas, parâmetros operacionais pendentes |
| F1000-025 | IA de adversários, estratégia e evolução do universo | APROVADO — 32 decisões; alta competitividade e otimização, parâmetros pendentes |
| F1000-026 | Dados, telemetria, relatórios, histórico e análise | APROVADO — 30 decisões; relatórios essenciais, quatro módulos confirmados em 027.05 |
| F1000-027 | Interface, experiência, estética e áudio | APROVADO — 28 decisões; Android inicial, paisagem, estilo videogame, baixo consumo |
| F1000-028 | Salvamento, continuidade, configurações e acessibilidade | APROVADO — 26 decisões; offline, 5 carreiras, saves locais |
| F1000-029 | Balanceamento, validação, desempenho e critérios de qualidade | APROVADO — 211 decisões conceituais; testes e equações finais pendentes |
| F1000-030 | Identidade autoral e avaliação de licenças | APROVADO — 25 decisões; catálogos e verificações ainda pendentes |
| F1000-031 | Aprovação integral do GDD | APROVADO — 71 decisões, linha de base integral aprovada |
| F1000-032 | Recorte de versões, tecnologia e plano de desenvolvimento | APROVADO — 43 decisões (28+15); execução progressiva autorizada |

## Referências de inspiração
- Fórmula 1, pneus para São Paulo 2026: https://www.formula1.com/en/latest/article/what-tyres-will-the-teams-and-drivers-have-for-the-2026-sao-paulo-grand-prix.bjn9KJgqDpr9z7i5V
- INPI, guia de marcas: https://www.gov.br/inpi/pt-br/servicos/marcas/guia-basico
- INPI, análise de disponibilidade de sinal marcário: https://manualdemarcas.inpi.gov.br/projects/manual-de-marcas-3-edicao-6-revisao-20-08-2024/wiki/5%C2%B711_An%C3%A1lise_do_requisito_da_disponibilidade_do_sinal_marc%C3%A1rio

## Próxima rodada
Preparação técnica: GDD consolidado, registro de decisões, plano de desenvolvimento e especificação DEV-001. Encaminhar ao Claude somente após cumprir dependências documentais. Não abrir novas votações de rotina; mudanças de escopo/parâmetros aprovados exigem autorização.

## Histórico de revisões
- v0.1: conceito, categorias, tempo, corrida, peças, pesquisa, materiais, pilotos e telas.
- v0.2: identidade fictícia de equipes e pilotos, promoção por 50 pontos de acesso (25/15/5), venda/estudo/estoque de componentes, fornecimento anual e ofertas de compósitos, mistura de classes na fabricação; separação das futuras rodadas de atributos e infraestrutura.

- v0.3: F1000-011 aprovado integralmente (10 respostas, sem observações): hierarquia 3000/2000/1000; promoção opcional; pontos zerados; encerramento da participação anterior; rebaixamento por problemas financeiros/esportivos; início obrigatório na F3000; mesmas regras de promoção para IA; 12/14/16 equipes; temporadas ilimitadas; mudanças técnicas/esportivas periódicas. Critérios de vagas e rebaixamento ficam em F1000-013.

- v0.4: F1000-012 aprovado (14 decisões), com observação expressa de investimentos vinculados à meta de posição e multa progressiva pelo descumprimento.

- v0.5: F1000-013 aprovado (18 decisões, sem observações); novas regras de pontuação, tecnologia, promoção/rebaixamento, teto de gastos, ciclos regulamentares e liberação automática. Interpretações e parâmetros ainda em aberto identificados separadamente.

- v0.6: F1000-014 aprovado (18 decisões), com observação final que substitui 014.08: cinco setores visíveis sem trechos internos em todos os circuitos. Calendário março–dezembro, pré-temporada em janeiro, 48 circuitos, revisão quinquenal, clima dinâmico, abrasividade uniforme, logística fixa e experiência exclusiva dos pilotos.

- v0.7: F1000-015 aprovado (26 decisões), com observação expressa de encerramento de todos os contratos na promoção, novas contratações e ausência de prejuízo por essa rescisão. Moeda dólar, um investidor, teto de $25/75/200 milhões, premiações, transmissão, empréstimo padronizado, impostos ausentes, ofertas sem contrapropostas e gestão financeira detalhada.

- v0.8: F1000-016 aprovado (30 decisões); dez níveis de instalações, sete centros, seis departamentos, contratação por setor e alocação automática, atributos individuais sem nível geral, ausência de moral, patrimônio preservado, contratos de pessoal mantidos na promoção e sede fixa sem vantagens econômicas. Observações finais prevalecem sobre alternativas conflitantes.

- v0.9: F1000-017 aprovado (30 decisões, sem observações), incluindo 16 atributos, potencial individual estimado, envelhecimento, contratos, lesões, fadiga e recuperação, experiência por pista, academia, competições juvenis, prioridade contratual, transferências e histórico.

- v0.10: F1000-018A aprovado (25 decisões), com observações finais: projetos antigos apenas do ano; reparação de 15 a 20 (unidade a confirmar). Atributos comuns não aprovados em conjunto; serão discutidos individualmente. Estudo limitado a fabricação própria, sem recuperar materiais.

- v0.11: F1000-018A.1 aprovado (25 decisões); atributos comuns, desempenho constante até falha, reparação de 15–20% da condição perdida (duas vezes, com perda de confiabilidade), biblioteca anual atual/próxima, proibição de utilizar peças de temporadas anteriores e redução de 30–50% no retorno de venda/estudo dessas peças.

- v0.12: F1000-018B aprovado (22 decisões), com listas finais de 5 atributos da asa dianteira e 6 do assoalho. Total 25 atributos específicos; contribuições independentes, uma versão por temporada, nenhuma reparação de peças aerodinâmicas, testes de túnel apenas no carro completo e simulação individual/integrada por supercomputação. Atualização definitiva de versão durante temporada permanece em aberto.

- v0.13: F1000-018C aprovado (31 decisões, sem observações); 29 atributos específicos, cinco níveis independentes de combustível/energia, temperatura geral, reparação de motor/turbo/câmbio, limites de unidades por piloto e substituição definitiva de versões em todos os componentes.

- v0.14: F1000-018D aprovado (31 decisões); três atributos de chassi e quatro de freios conforme observações finais, total 23 nesta família e 77 nos 15 componentes. Sem peso mínimo/lastro, temperatura de pneus por eixo, sem temperatura de freios, seis tipos reparáveis no total, atualização gradual por carro e reposição emergencial. Conciliação de sobrecarga térmica e critérios de emergência pendentes.

- v0.15: F1000-018E aprovado (28 decisões) e observações: motor V8 turbo 2.4 L na F1000; quotas 50/60/70 de supercomputador, 10/15/20 de túnel, cinco testes de pista pré-temporada por categoria. Quotas de peças, exceção com penalidade, reposição emergencial até fim do ano, sobrecarga térmica sem temperatura e redução parcial de conhecimento ao promover. Mudanças quinquenais somente nos parâmetros de desempenho.

- v0.16: F1000-018F aprovado (32 decisões), capacidades reduzidas conforme observações, máximo de quatro jovens, sem filas de fabricação, nível fabril/centro apenas capacidade, testes de pista de um dia, redução técnica de 20% na promoção, rebaixamento também com perda ainda sem percentual, tetos físicos e largada do final do grid por excedente de quota. F1000-018 consolidado com 194 decisões.

- v0.17: F1000-019 aprovado (34 decisões), consumo reduzido aproximadamente pela metade e crescente por categoria, seis classes genéricas, análise de desconhecidos, fornecedor anual, mercado mensal, estoque compartilhado com capacidade reduzida pela metade, compra avulsa, alertas e relatório de quantidades. Tabelas numéricas e conciliação de cancelamento registradas como propostas naquele momento.

- v0.18: revisão expressa do almoxarifado: somente cinco níveis, capacidade máxima de 725 vagas compartilhadas; demais instalações mantêm dez níveis. Progressão de 145 vagas por nível mantida como interpretação da tabela anterior. F1000-020 continua aguardando aprovação.

- v0.19: F1000-020 aprovado (30 decisões, sem observações), tabelas de materiais/almoxarifado e cancelamento confirmados, perda de 20% dos atributos técnicos também no rebaixamento, montagem manual, garagem 1/3/4/5, fabricação compartilhando serviços, sem fila, configuração bloqueada após classificação, relatórios simplificados. Identificação interna de unidades e excedente de peças no fim de temporada explicitados como interpretação/pendência.

- v0.20: F1000-021 aprovado (30 decisões); observação final substitui três treinos de 60 minutos por dois de 35; classificação Q1/Q2/Q3, sem sprint, três programas, somente titulares nos treinos livres, velocidades 1/2/4/8x, sem acidentes em treinos/classificação, clima e desgaste em sessões, delegação opcional e histórico.

- v0.21: F1000-022 aprovado (34 decisões); cálculo contínuo, cinco setores, comandos imediatos, ativação automática de ultrapassagem com duração fixa, defesa automática, sem vácuo ou bônus artificial, ar sujo com redução fixa, fadiga recuperável, ordens de equipe e destaque exclusivo da volta mais rápida geral. Observação: reserva substitui titular por todo o fim de semana.

- v0.22: F1000-023 aprovado (36 decisões), escolha de distribuição seca e quotas fixas de chuva/intermediários conforme interpretação da observação; quantidades pendentes. Combustível em litros com capacidades selecionadas em kg (conciliação pendente); modo ultrapassagem 15 s, uma vez por volta, ar sujo -2% até 1 s, previsão exata, água global, sem emborrachamento, fadiga 0–100 e alertas.

- v0.23: F1000-024 aprovado (36 decisões); dez jogos secos livres + quatro intermediários + três chuva; combustível 90/110/130 L; pit stops com confirmação, trocas de pneus/asa dianteira, SC/VSC e seis bandeiras, penalidades, classificação a 90%, ponto de volta rápida para classificado; reserva antes do primeiro treino, testes de pré-temporada permitidos; sem lesões/mortes, categoria de colisão grave removida conforme interpretação explicitada.

- v0.24: F1000-025 aprovado (32 decisões); categoria atual detalhada, demais estatísticas e sem visualização dedicada, seis perfis, recursos agregados sem estoque individual adversário, decisões administrativas mensais, sem falência adversária, mercado comum e alta competitividade sem bônus artificiais. Otimização de hardware como diretriz explícita, mecanismos agregados e recuperação financeira pendentes.

- v0.25: F1000-026 aprovado (30 decisões); dados por volta/setor, sem nota geral, comparação adversária ou entre pilotos, atributos individuais, acertos e versões comparáveis, histórico resumido ao encerrar temporada, sem exportação, filtros por temporada e carregamento sob demanda. Observação: reduzir relatórios ao essencial; quatro módulos agrupados propostos, sem duplicação de telas.

- v0.26: F1000-027 aprovado (28 decisões); Android como plataforma inicial, paisagem prioritária, visual estilizado de videogame, tema escuro e paleta aprovada, oito menus e quatro módulos de análise, low-poly com câmera fixa, personalização por biblioteca, mapa 2D com zoom, controles de corrida em várias telas, sons de motores simplificados, sem música, português brasileiro e inglês. Tecnologia e requisitos mínimos pendentes; sem programação.

- v0.27: F1000-028 aprovado (26 decisões, sem observações); offline, sem cadastro, cinco carreiras, autosave apenas pós-corrida, manual em pontos seguros, sem save durante corrida, pausa em segundo plano, duas cópias de recuperação, sem exportação/nuvem, aleatoriedade preservada, nível gráfico único, 30/60 FPS, volumes separados, ajuste textual/idioma, tutorial e confirmação de ações irreversíveis, sem coleta externa. Pendências técnicas registradas.

- v0.28: F1000-029A aprovado (32 decisões), tetos mantidos, cinco investidores iniciais, multas/bônus progressivos, sete espaços de patrocínio (um sidepods conforme observação), tabelas de receitas e custos de GP, inflação 3%, empréstimos, teto por natureza e recuperação financeira. Referências de capital F2000/F1000 e balanceamento integrado pendentes.

- v0.29: F1000-029B aprovado (25 decisões); tabelas de instalações, melhorias, manutenção e salários, estrutura mínima por categoria, capacidades de pessoal, venda 60%, cancelamento 50% da parte não executada, demissão 25% dos salários restantes, investidores de referência x3/x8. Balanceamento integrado pendente.

- v0.30: F1000-029C aprovado (32 decisões); preços de materiais, análise $5 mil/3 dias, custos e prazos por componente, multiplicadores 1/3/8, modalidades, pagamentos, cancelamentos, testes, compra externa inicial, reparações, venda, desvalorização e estudo. Referências derivadas de custos iniciais e pendências registradas; sem programação.

- v0.31: F1000-029D aprovado (34 decisões, sem observações); salários e bônus de pilotos, reserva 40%, rescisões 25%, evolução/potencial e envelhecimento, experiência de circuito, formação juvenil, reputação e multiplicador comercial, acesso 50 pontos, reserva própria $5/15 mi, uma promoção por transição/temporada e redução técnica relativa de 20%. Pendências de fórmulas e validação registradas.

- v0.32: F1000-029E.1 aprovado (28 decisões, sem observações); índices e probabilidades de materiais, pesos de potencial, prioridades, modalidades, variação 3%, 1–5 engenheiros e redução máxima 30%, XP, revisão, tempos de montagem, reparação, arredondamento de materiais e prazos em horas. Equações finais e testes pendentes; sem programação.

- v0.33: F1000-029E.2 aprovado (34 decisões, sem observações); pesos por setor, ciclo de 0,5 s, agressividade, pneus, combustível/densidade, ERS, ultrapassagens, fadiga, desgaste, falhas, temperaturas, água, quotas, pit stops, neutralizações e classificação. Parâmetros ajustáveis e validação pendente; sem programação.

- v0.34: F1000-029F aprovado (26 decisões, sem observações); Android 10, RAM do aparelho 4 GB, APK até 250 MB, RAM do jogo até 600 MB, 30/60 FPS, avanço até 3 s, corrida delegada até 5 s, carreira de 30 temporadas até 50 MB incluindo cópias, cinco perfis e investidores, 100+ simulações, testes até 100 temporadas, sementes reproduzíveis, três faixas Android, critérios de qualidade e aprovação de ajustes. F1000-029 concluído conceitualmente com 211 decisões; sem testes empíricos nem programação.

- v0.35: F1000-030 aprovado (25 decisões); nome provisório Fórmula 1000, novas denominações fictícias das categorias, identidades inspiradas nas reais com diferenciação e verificação, países/cidades reais, 48 circuitos permanentes inspirados em reais com traçados próprios, 15 investidores/60 patrocinadores/12 fornecedores/15 fabricantes/3 pneus, catálogos separados e ativos próprios/licenciados. Catálogos, nomes definitivos e verificações pendentes; sem programação.

- v0.36: F1000-031A aprovado (30 decisões, sem observações); reserva do teto e bloqueio de despesas, metas adaptadas, contratos fixos, empréstimos, insolvência e rebaixamento, preparação inicial, IDs internos, antecipação e validade de componentes, estoque, disponibilidade de profissionais, horas e calendário, parc fermé, IA agregada, saves e ordem anual. 031B–C pendentes; sem programação.

- v0.37: F1000-031B aprovado (30 decisões, sem observações); precisão decimal, evolução tecnológica limitada, modalidades e prioridades, variação relativa, produtividade, vida útil, ajuste, progressão de pilotos, probabilidades, alertas, horários, pneus de pré-temporada, reservas de estoque e base de custo externo. Equações complementares delegadas, testes futuros obrigatórios e ajustes aprovados pelo criador. 031C pendente; sem programação.

- v1.0.0: F1000-031C aprovado (11 decisões, sem observações). Linha de base integral de design aprovada; estrutura documental, responsabilidades, delegações, desenvolvimento incremental e controle de mudanças confirmados. F1000-032 aberto. Numeração 1.0.0 refere-se ao GDD, não à versão do aplicativo. Sem implementação, catálogos concluídos ou validação empírica.

- v1.1.0: F1000-032A aprovado (28 decisões, sem observações); Godot 4/GDScript/Compatibility, arquitetura modular, JSON, saves transacionais compactados, IDs estáveis, dinheiro inteiro, motor determinístico, ativos glTF/GLB, offline, testes/CI, branches revisadas, SemVer e fluxo de trabalho. 032B pendente. Nenhuma implementação iniciada.

- v1.2.0: F1000-032B aprovado (15 decisões, sem observações); redução de versões, agrupamento em cinco grandes releases, DEV-001–010, protótipo interno permitido, módulos futuros bloqueados, documentação e testes por entrega, aprovação de versões e migrações, consolidação prévia obrigatória e desenvolvimento autorizado. Nenhuma implementação iniciada.
