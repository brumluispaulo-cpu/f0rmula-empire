# FÓRMULA 1000 — Game Design Document (GDD)
**Versão 0.5 | 06/12/2026 | Fase: concepção**

## 0. Governança do projeto
- Nenhum desenvolvimento, código, escolha definitiva de tecnologia ou recorte de versão será iniciado antes de concluir e aprovar o design integral.
- Estados: DEFINIDO (decisão expressa do criador); PROPOSTA (aguarda aprovação); ABERTO (a discutir).
- O GDD é cumulativo e versionado. Cada alteração deverá preservar o histórico de decisões. A versão 0.5 acumula as decisões aprovadas até F1000-013, não é especificação final.
- A primeira versão jogável será delimitada apenas após aprovação do escopo integral.

## F1000-001 — Visão e identidade [DEFINIDO]
Manager de automobilismo combinado com simulador estratégico de corridas. O jogador gerencia a equipe, não pilota diretamente. Ênfase em decisões, engenharia, dados, comparação e consequências. Desenvolvimento visualizado com carros e peças 3D low-poly; corrida em mapa 2D da pista com pontos coloridos para os carros. Interface técnica, leve e analítica.

## F1000-002 — Universo esportivo [DEFINIDO/PENDENTE]
- Categorias: Fórmula 1000, Fórmula 2000, Fórmula 3000. Hierarquia APROVADA: Fórmula 3000 (entrada) -> Fórmula 2000 (intermediária) -> Fórmula 1000 (elite).
- Equipes e pilotos fictícios inspirados nos reais, com nomes e identidades suficientemente distintos. O criador delegou a criação dos nomes. Não há nomes definitivos aprovados. Não tratar pequenas alterações de nomes como garantia jurídica; marcas, símbolos, pinturas, circuitos e demais identidades requerem avaliação de originalidade/licenças. Não há liberação jurídica.
- Calendário semelhante ao da Fórmula 1; regras inspiradas nela, sem obrigação de reproduzir cada edição.
- Quantidade aprovada: F1000 = 12 equipes; F2000 = 14; F3000 = 16; total 42. Projeção, assumindo dois titulares e um reserva em todas as equipes: 84 carros e 126 pilotos contratados (não inclui promessas e desempregados).
- F1000-013 define pontuação, 24 corridas por categoria, condições de acesso, teto de gastos, ciclos regulamentares e liberação automática de componentes. Circuitos, calendário, premiações, limites numéricos e detalhes de implementação conceitual continuam abertos.

### Acesso esportivo entre categorias [DEFINIDO]
- Ao final de cada temporada: campeão de construtores recebe 25 pontos de acesso; segundo lugar recebe 15; terceiro recebe 5; demais recebem zero (inferência direta da tabela fornecida).
- Pontos de acesso independentes dos pontos das corridas e acumulados entre temporadas. Somente após atingir 50 pontos a equipe pode subir para a próxima categoria.
- Hierarquia aprovada: Fórmula 3000 -> Fórmula 2000 -> Fórmula 1000. Mínimo de duas temporadas por categoria, se campeã em ambas.
- Promoção opcional: o jogador decide quando subir após atingir o requisito de 50 pontos. Ao subir, a pontuação da nova categoria começa em zero, inclusive sem transferência de excedentes. A equipe encerra sua participação na categoria anterior; não mantém equipe secundária nessa categoria.
- Rebaixamento por problemas financeiros ou esportivos; critérios objetivos ainda a definir.
- Equipes adversárias controladas pela IA seguem as mesmas regras de promoção.
- A carreira começa obrigatoriamente na Fórmula 3000, com temporadas ilimitadas. Regulamentos técnicos e esportivos mudam periodicamente.
- F1000-013 complementa as regras de acesso: promoção opcional com pontos, vaga (inclusive aberta por rebaixamento), capacidade financeira e infraestrutura mínima; prioridade pela maior pontuação acumulada; último colocado pode descer; rebaixamento financeiro com prazo de recuperação e requisitos mínimos; pontos zerados ao descer. A proposta anterior de depender exclusivamente de uma vaga já aberta foi superada.

## F1000-003 — Calendário e progressão [DEFINIDO]
- No manager, avanço de três dias por turno.
- Começar o ano meses antes da primeira corrida para contratar, decidir e desenvolver o carro.
- Projetos levam tempo; durante o ano é possível desenvolver peças para a temporada atual ou a próxima.
- Na corrida, tempo real pausável.
- PROPOSTA: janeiro e fevereiro de preparação, março a novembro de campeonato e dezembro de fechamento; datas exatas a validar.
- ABERTO: tratamento de eventos dentro de turnos de três dias, pausas por eventos, aceleração de tempo nas sessões, calendário anual, transição de temporada, limites regulatórios de desenvolvimento antecipado.

## F1000-004 — Corridas e estratégia [DEFINIDO/PENDENTE]
### Controles individuais
Definir utilização de pneus, agressividade, consumo de combustível, uso de energia, estratégia de ultrapassagem; priorizar tentativa ou conservar. PROPOSTA: cinco níveis para cada controle de consumo/agressividade, três para prioridade de ultrapassagem, planos de boxes manuais ou pré-programados.
### Modo ultrapassagem
Quando o carro estiver até um segundo atrás do carro da frente, habilitar modo de ultrapassagem com energia adicional disponível para acelerar. O jogador poderá configurar aumento de agressividade, uso de pneus e combustível quando o modo entrar em ação; uso de energia também é um parâmetro estratégico. Não confundir capacidade de liberar energia com recarga ilimitada: origem, capacidade, recuperação, condições de ativação e encerramento ainda serão decididas.
PROPOSTA: perfil normal e perfil de ultrapassagem separados por piloto, com retorno automático ao perfil normal quando o modo encerrar.
ABERTO: pontos de detecção, zonas de ativação, duração, defesa, tráfego, vácuo, ar sujo, retardatários, ordens de equipe, regras de combustível e energia, limites de risco, IA e equações de ultrapassagem.
### Pneus
DEFINIDO: regras inspiradas nos pneus da F1. Referência operacional: macio (vermelho), médio (amarelo), duro (branco), intermediário (verde), chuva intensa (azul); regra geral de dois compostos diferentes de pista seca quando não utilizados pneus de chuva/intermediários. Exceções, estoque, alocações, devoluções e regras por categoria ainda a detalhar. PROPOSTA: temperatura, pressão, desgaste, faixa ideal, histórico por jogo de pneus, perda de ritmo, aquecimento, aderência e risco de falhas.
### Clima
DEFINIDO: papel estratégico central. PROPOSTA: chuva dinâmica, previsão imperfeita, água/aderência por setor, secagem, temperatura ambiente/asfalto, vento e umidade. ABERTO: modelos, frequência, previsibilidade, diferenças regionais, visibilidade e impactos na direção de prova.
### Desgaste
DEFINIDO: pneus, peças e piloto desgastam; agressividade contínua aumenta fadiga; confiabilidade determinada durante desenvolvimento. PROPOSTA: separar condição física da peça de sua confiabilidade intrínseca, condição do piloto de suas habilidades; associar fadiga a consistência, reação e risco de erro. ABERTO: recuperação, descanso, vida útil, substituições, penalidades e balanceamento.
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
| Asa dianteira | carga dianteira, arrasto, sensibilidade à turbulência |
| Asa traseira | carga traseira, arrasto, eficiência em reta |
| Assoalho | carga aerodinâmica, estabilidade, sensibilidade à altura |
| Sidepods | arrasto, refrigeração, fluxo para a traseira |
| Cobertura do motor | arrasto, refrigeração, massa |
| Motor | potência, torque, eficiência de combustível |
| ERS/bateria | capacidade de energia, recuperação, potência de descarga |
| Turbo | resposta, eficiência, geração de calor |
| Câmbio | eficiência de transmissão, tempo de troca, relações |
| Escapamento | eficiência do motor, massa, dissipação térmica |
| Chassi | massa, rigidez, estabilidade |
| Suspensão dianteira | aderência, estabilidade em frenagem, controle de pneus |
| Suspensão traseira | tração, estabilidade, controle de pneus |
| Freios | potência de frenagem, resistência térmica, modulação |
| Radiadores | capacidade de refrigeração, arrasto, massa |
Atributos transversais propostos: confiabilidade, durabilidade, peso, custo e compatibilidade (conforme aplicável). Distinguir projeto/versão, unidade fabricada, condição atual e homologação. Escalas e fórmulas ainda abertas. Proposta: desempenho final emerge da combinação de peças, acerto, piloto, pista e condições ambientais, não apenas de uma nota média.

## F1000-006 — Pesquisa, engenharia e fabricação [DEFINIDO/PENDENTE]
- Pesquisa própria só com centro de pesquisa habilitado para a peça.
- Sem centro, adquirir peças no mercado de fabricantes, inferiores às de referência do desenvolvimento próprio (critérios e limites a definir).
- Testes em supercomputadores e túnel de vento; recursos limitados. Exemplos do criador: 50 usos de supercomputador e 10 de túnel de vento. São exemplos, não quotas finais. Definir período de renovação, custo, duração, elegibilidade por peça e o que cada teste revela.
- Qualidade da peça depende do nível de infraestrutura de produção, do nível dos engenheiros e da qualidade do material adquirido.
- Projetos levam tempo e destinam-se à temporada vigente ou seguinte.
- PROPOSTA: pesquisa -> definição do objetivo técnico -> projeto -> simulação/testes -> revisão -> liberação -> fabricação -> controle de qualidade -> estoque -> instalação -> avaliação em pista. Não é fluxo aprovado.
- PROPOSTA: centros especializados por família (aerodinâmica, motor, transmissão, híbrido, chassi, suspensão e freios/refrigeração), contratação de engenheiros especializados, capacidade simultânea de projetos e produção, testes que reduzam incerteza sem garantir sucesso.
- ABERTO: custos, prazos, níveis de centros, capacidade, dependências, estoques, unidades sobressalentes, reparos, falhas de fabricação, terceirização, mercado de fornecedores e contratos, efeitos de testes e detalhes de validação automática de compatibilidade regulamentar (sem homologação manual, conforme F1000-013).

### Destinação de peças fabricadas [DEFINIDO]
- Vender para gerar receita.
- Desmontar e estudar: dedicar tempo dos engenheiros em troca de experiência. Enquanto estudam, não estão disponíveis para desenvolvimento concorrente que exija seu tempo. Desmontagem consome a unidade (interpretação a validar quanto a eventual recuperação de materiais).
- Guardar no estoque para substituição de peças desgastadas. Instalar no carro é a destinação operacional implícita.
- ABERTO: preços, compradores, duração de estudo, especialidade e quantidade de engenheiros, experiência adquirida, elegibilidade de peças usadas/danificadas, recuperação de materiais, rastreabilidade, estoque mínimo.
- O criador solicitou discussão exclusiva posterior das estruturas de pesquisa e da equipe; níveis, especialidades e custos não foram aprovados.

## F1000-007 — Materiais e compósitos [DEFINIDO]
Classes: sem qualidade mensurada (resultado pode ser bom ou ruim, fator sorte), baixa, média, alta, altíssima, raros (melhores). Não interpretar material desconhecido como automaticamente inferior.
### Abastecimento [DEFINIDO]
Três canais: mercado de compósitos para compras; ofertas esporádicas de fornecedores dirigidas à empresa; fornecedor principal contratado, que entrega uma quantidade específica anualmente, no início do ano conforme exemplo. Exemplo de contrato, não quantidade fixa: 10 de alta qualidade, 30 de média, 40 de qualidade desconhecida e 1 raro (81 unidades). A equipe escolhe como alocar os materiais. 
### Mistura de qualidades na fabricação [DEFINIDO]
Cada peça consome uma quantidade específica de unidades de compósitos; o jogador pode combinar classes diferentes na mesma fabricação. Exemplo: uma peça que exige seis unidades pode receber seis médias ou cinco médias e uma rara. A mistura com material superior aumenta a chance de obter um resultado superior, sem garantia. A infraestrutura e os engenheiros continuam influenciando a qualidade. Material desconhecido conserva seu caráter aleatório. Quantidade exigida por componente, fórmula, distribuição de resultados, escala e influência relativa dos fatores não definidas. Não assumir média aritmética simples nem bônus fixos.
PROPOSTA: reservar materiais ao iniciar uma ordem, debitar na fabricação, impedir consumo acima do estoque, registrar composição por unidade produzida, permitir repetir uma receita; manter lotes, fornecedor, preço, quantidade, qualidade conhecida/desconhecida, propriedades específicas, prazo de entrega, rastreabilidade, inspeção e desperdício. Definir materiais aplicáveis a cada peça (compósitos não substituem metais e outros materiais em todos os componentes).
ABERTO: escalas, probabilidades, disponibilidade, raridade, compra, inspeção, efeitos no desempenho/confiabilidade e relação entre materiais e engenharia.

## F1000-008 — Pilotos e formação [DEFINIDO/PENDENTE]
- Dois titulares e um reserva.
- Jovens promessas são acompanhados ou financiados para futuras contratações.
- Fadiga aumenta com agressividade.
- PROPOSTA: atributos de ritmo, classificação, ultrapassagem, defesa, consistência, chuva, gestão de pneus/energia/combustível, feedback técnico, resistência física e potencial; contratos, salários, moral, idade, evolução, lesões e recuperação.
- ABERTO: categorias de base simuladas, academias, direitos/preferência de contratação, custo e retorno do financiamento, visibilidade dos atributos, scouting, substituição do reserva, aposentadoria e geração de novos pilotos.

## F1000-009 — Empresa e pessoas [DEFINIDO/PENDENTE]
Telas de estrutura empresarial e quadro de funcionários definidas. Engenheiros influenciam qualidade das peças.
ABERTO: organograma, cargos e especialidades, níveis, salários, contratação/demissão, mercado de trabalho, treinamento, moral, capacidade, chefia, equipe de boxes, departamentos, expansão de instalações, manutenção e logística.

## F1000-010 — Interface [DEFINIDO/PENDENTE]
Menu principal; durante a partida: estrutura da empresa; quadro de funcionários; pilotos titulares/reserva/jovens; desenvolvimento de peças; carros; estratégia de corrida. Visual low-poly no desenvolvimento e mapa 2D na corrida.
PROPOSTA: painel inicial e calendário, caixa de mensagens, campeonato, finanças, mercado, estoque, telemetria e relatórios, configurações, ajuda. Corrida: mapa, classificação, gaps, voltas, clima, alertas, pneus, condição das peças, energia, combustível, fadiga e comandos.
ABERTO: navegação, hierarquia, filtros, acessibilidade, resoluções, idiomas, controle de tempo e alertas.

## F1000-012 — Modo carreira [APROVADO]
Decisões expressas do criador:
- 012.01: criar uma equipe do zero; entrada obrigatória na Fórmula 3000.
- 012.02: jogador é proprietário e diretor.
- 012.03: escolher diferentes investidores iniciais.
- 012.04: infraestrutura inicial variável conforme investimento inicial.
- 012.05: personalização de nome, país, cores, logotipo e pintura dos carros.
- 012.06: escolher país da sede, com vantagens e desvantagens.
- 012.07: dificuldade única.
- 012.08: reputação dinâmica conforme resultados e histórico.
- 012.09: crise financeira permite empréstimos, venda de ativos e recuperação financeira.
- 012.10: falência definitiva implica game over quando não houver possibilidade de recuperação.
- 012.11: objetivos livres com metas de investidores e patrocinadores.
- 012.12: pilotos e funcionários envelhecem, evoluem e se aposentam; novos profissionais surgem.
- 012.13: tutorial interativo opcional.
- 012.14: histórico completo de temporadas, pilotos, peças, resultados e finanças.
- Carreira com temporadas ilimitadas (F1000-011).
### Metas contratuais [DEFINIDO]
Investidores e patrocinadores oferecem investimentos maiores de acordo com a posição que o jogador se compromete a alcançar no campeonato. Não cumprir a meta gera multa progressiva. A fórmula, teto, vencimento, frequência de cobrança, possibilidade de renegociação, tipos de investimento, contrapartidas e distinção entre investidores e patrocinadores serão discutidos no F1000-015. Não tratar exemplos de valores ou percentuais como definitivos.
### Propostas ainda não aprovadas
- Fluxo inicial: identidade, sede, investidores, infraestrutura, funcionários, pilotos, fornecimento, preparação do carro e pré-temporada.
- Dificuldade emergente das condições iniciais e decisões, sem seletor de níveis.
- Multa baseada na diferença entre posição prometida e alcançada, podendo também repercutir na reputação e nas ofertas futuras.
- Modelo meramente ilustrativo de multa: min(80%, 2,5% × d × (d+1)), onde d = max(0, posição final - meta). Não aprovado; base e parâmetros sujeitos a discussão. 
- Estados de saúde financeira, crise, insolvência e recuperação, com eventual rebaixamento antes de falência quando aplicável; gatilhos não definidos.
- Escolher país/nacionalidade da equipe e localização da sede; decidir se são campos independentes em rodada futura.
- ABERTO: valores e condições dos investidores, aquisição ou locação de imóveis, mapa de vantagens por país, critérios de reputação, limites de empréstimos, insolvência e falência, escopo do tutorial e formato do histórico. Definições detalhadas nos módulos correspondentes.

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
- 013.18: não permitir infrações regulamentares.
- Observações adicionais do criador: nenhuma.
### Interpretações e propostas não aprovadas
- Contabilizar o ponto de volta mais rápida também para o campeonato de construtores. Com essa hipótese e sem pontos adicionais, máximos de 624 pontos por piloto e 1.056 por equipe em 24 corridas; 102 pontos distribuídos por corrida.
- Manter quantitativos aprovados (F3000: 16; F2000: 14; F1000: 12) mediante trocas de vagas. Avaliar as promoções/rebaixamentos na transição de temporada; não está definida a quantidade máxima de trocas nem o tratamento de várias promoções simultâneas.
- Primeiro ciclo: temporadas 1–5 com o regulamento inicial; anúncio na temporada 5 e novo regulamento na temporada 6; próximo anúncio na 10 e mudança na 11. Marco inicial da contagem ainda a confirmar.
- Validar automaticamente projetos, instalações e despesas sujeitas ao teto antes de executar operações incompatíveis. Componente legal fabricado fica imediatamente liberado. Não confundir liberação automática com permissão de usar peças incompatíveis. Não há sistema de trapaça regulamentar planejado. Alcance da proibição sobre incidentes, erros de pilotos, limites de pista e penalidades esportivas deverá ser confirmado em F1000-024.
### Pendências de implementação conceitual
- Diferenças tecnológicas concretas, limites e peças por categoria (F1000-018/020).
- Valores e escopo do teto, requisitos de solvência, prazo para recuperação, ativos/infraestrutura mínimos por categoria (F1000-015/016).
- Desempate em pontos de acesso, número de vagas/trocas por transição, prioridade entre rebaixamentos financeiros e esportivos, reposição no último nível e procedimento quando nenhuma equipe cumprir os requisitos.
- Pontuação em empates, abandono, desclassificação, corrida interrompida, volta rápida por piloto não classificado, critérios de desempate de campeonatos; formato de fins de semana e eventuais sprints (F1000-021/024). Premiações financeiras (F1000-015).
- Escopo e início dos ciclos regulatórios; regras para adaptação, venda e estudo de componentes incompatíveis.
- Não reabrir decisões aprovadas sem solicitação do criador.

## Registro de temas a definir integralmente
| ID | Tema | Estado |
| --- | --- | --- |
| F1000-011 | Campeonato: hierarquia, acesso, categorias e equipes | APROVADO — 10 decisões, complementadas no F1000-013 |
| F1000-012 | Carreira, início da partida, objetivos, dificuldade e derrota | APROVADO — 14 decisões; detalhes nos módulos correspondentes |
| F1000-013 | Regulamento esportivo e técnico de cada categoria | APROVADO — 18 decisões; parâmetros operacionais pendentes |
| F1000-014 | Circuitos, calendário, setores e logística | PARCIAL — 24 corridas por categoria aprovadas |
| F1000-015 | Economia, receitas, patrocínios, despesas e orçamento | PARCIAL — metas contratuais, investimento variável e multas progressivas definidos em princípio |
| F1000-016 | Empresa, funcionários e instalações | PARCIAL |
| F1000-017 | Pilotos, contratos, academia e evolução | PARCIAL |
| F1000-018 | Engenharia, atributos, pesquisa, testes e fabricação | PARCIAL |
| F1000-019 | Materiais, estoque, fornecedores e mercado | PARCIAL |
| F1000-020 | Construção, acerto, homologação e manutenção de carros | PARCIAL |
| F1000-021 | Treinos, classificação e preparação de corrida | ABERTO |
| F1000-022 | Simulação de ritmo, ultrapassagens, defesa e IA | PARCIAL |
| F1000-023 | Pneus, combustível, energia, clima, desgaste e fadiga | PARCIAL |
| F1000-024 | Pit stops, acidentes, direção de prova e penalidades | ABERTO |
| F1000-025 | IA de adversários, estratégia e evolução do universo | ABERTO |
| F1000-026 | Dados, telemetria, relatórios, histórico e análise | PARCIAL |
| F1000-027 | Interface, experiência, estética e áudio | PARCIAL |
| F1000-028 | Salvamento, continuidade, configurações e acessibilidade | ABERTO |
| F1000-029 | Balanceamento, validação, desempenho e critérios de qualidade | ABERTO |
| F1000-030 | Identidade autoral e avaliação de licenças | ABERTO |
| F1000-031 | Aprovação integral do GDD | BLOQUEADO até concluir decisões |
| F1000-032 | Recorte de versões, tecnologia e plano de desenvolvimento | BLOQUEADO até aprovação integral |

## Referências de inspiração
- Fórmula 1, pneus para São Paulo 2026: https://www.formula1.com/en/latest/article/what-tyres-will-the-teams-and-drivers-have-for-the-2026-sao-paulo-grand-prix.bjn9KJgqDpr9z7i5V
- INPI, guia de marcas: https://www.gov.br/inpi/pt-br/servicos/marcas/guia-basico
- INPI, análise de disponibilidade de sinal marcário: https://manualdemarcas.inpi.gov.br/projects/manual-de-marcas-3-edicao-6-revisao-20-08-2024/wiki/5%C2%B711_An%C3%A1lise_do_requisito_da_disponibilidade_do_sinal_marc%C3%A1rio

## Próxima rodada
F1000-014: circuitos e calendário — 24 corridas por categoria, identidade e traçados, características técnicas, setores, clima regional, variação de calendário, logística e visualização. Manter decisões aprovadas. F1000-015 deverá detalhar investimentos, multas e teto de gastos. Componentes/atributos e infraestrutura/equipe em rodadas separadas. Não interpretar opções pré-selecionadas como aprovação.

## Histórico de revisões
- v0.1: conceito, categorias, tempo, corrida, peças, pesquisa, materiais, pilotos e telas.
- v0.2: identidade fictícia de equipes e pilotos, promoção por 50 pontos de acesso (25/15/5), venda/estudo/estoque de componentes, fornecimento anual e ofertas de compósitos, mistura de classes na fabricação; separação das futuras rodadas de atributos e infraestrutura.

- v0.3: F1000-011 aprovado integralmente (10 respostas, sem observações): hierarquia 3000/2000/1000; promoção opcional; pontos zerados; encerramento da participação anterior; rebaixamento por problemas financeiros/esportivos; início obrigatório na F3000; mesmas regras de promoção para IA; 12/14/16 equipes; temporadas ilimitadas; mudanças técnicas/esportivas periódicas. Critérios de vagas e rebaixamento ficam em F1000-013.

- v0.4: F1000-012 aprovado (14 decisões), com observação expressa de investimentos vinculados à meta de posição e multa progressiva pelo descumprimento.

- v0.5: F1000-013 aprovado (18 decisões, sem observações); novas regras de pontuação, tecnologia, promoção/rebaixamento, teto de gastos, ciclos regulamentares e liberação automática. Interpretações e parâmetros ainda em aberto identificados separadamente.
