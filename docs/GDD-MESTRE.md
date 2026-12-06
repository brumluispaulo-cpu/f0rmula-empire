# FÓRMULA 1000 — Game Design Document (GDD)
**Versão 0.1 | 06/12/2026 | Fase: concepção**

## 0. Governança do projeto
- Nenhum desenvolvimento, código, escolha definitiva de tecnologia ou recorte de versão será iniciado antes de concluir e aprovar o design integral.
- Estados: DEFINIDO (decisão expressa do criador); PROPOSTA (aguarda aprovação); ABERTO (a discutir).
- O GDD é cumulativo e versionado. Cada alteração deverá preservar o histórico de decisões. A versão 0.1 registra a primeira rodada, não é especificação final.
- A primeira versão jogável será delimitada apenas após aprovação do escopo integral.

## F1000-001 — Visão e identidade [DEFINIDO]
Manager de automobilismo combinado com simulador estratégico de corridas. O jogador gerencia a equipe, não pilota diretamente. Ênfase em decisões, engenharia, dados, comparação e consequências. Desenvolvimento visualizado com carros e peças 3D low-poly; corrida em mapa 2D da pista com pontos coloridos para os carros. Interface técnica, leve e analítica.

## F1000-002 — Universo esportivo [DEFINIDO/PENDENTE]
- Categorias: Fórmula 1000, Fórmula 2000, Fórmula 3000. A hierarquia 1000 (elite), 2000 (intermediária), 3000 (formação) é PROPOSTA, não aprovada.
- Equipes fictícias com referências às reais; exemplo preliminar do criador: Perrari. Não tratar pequenas alterações de nomes como garantia jurídica; marcas, símbolos, pinturas, circuitos e demais identidades requerem avaliação de originalidade/licenças. Não há liberação jurídica.
- Calendário semelhante ao da Fórmula 1; regras inspiradas nela, sem obrigação de reproduzir cada edição.
- ABERTO: número de equipes, carros por categoria (2 titulares e 1 reserva por equipe do jogador já definidos), hierarquia, regras de acesso/promoção, controle de equipes em múltiplas categorias, circuitos, calendário, pontos, premiações, regulamento técnico e mudanças regulatórias.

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

### O que são atributos de peças [PROPOSTA]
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
- ABERTO: custos, prazos, níveis de centros, capacidade, dependências, estoques, unidades sobressalentes, reparos, falhas de fabricação, terceirização, mercado de fornecedores e contratos, efeitos de testes e regras de homologação.

## F1000-007 — Materiais e compósitos [DEFINIDO]
Classes: sem qualidade mensurada (resultado pode ser bom ou ruim, fator sorte), baixa, média, alta, altíssima, raros (melhores). Não interpretar material desconhecido como automaticamente inferior.
PROPOSTA: lotes de materiais, fornecedor, preço, quantidade, qualidade conhecida/desconhecida, propriedades específicas, prazo de entrega, rastreabilidade, inspeção e desperdício. Definir materiais aplicáveis a cada peça (compósitos não substituem metais e outros materiais em todos os componentes).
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

## F1000-011 — Registro de temas a definir integralmente
| ID | Tema | Estado |
| --- | --- | --- |
| F1000-011 | Campeonato: hierarquia, acesso, categorias e equipes | ABERTO |
| F1000-012 | Carreira, início da partida, objetivos, dificuldade e derrota | ABERTO |
| F1000-013 | Regulamento esportivo e técnico de cada categoria | ABERTO |
| F1000-014 | Circuitos, calendário, setores e logística | ABERTO |
| F1000-015 | Economia, receitas, patrocínios, despesas e orçamento | ABERTO |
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
Confirmar hierarquia das categorias, se todas são jogáveis, sistema de progressão das equipes e como iniciar a carreira. Atributos de peças acima são propostas a discutir na rodada técnica.
