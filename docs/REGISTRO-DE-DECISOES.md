# Registro de decisões — Fórmula 1000
Revisão 1.3.1 | 14/12/2026 (1.3.1: D105–D112; 1.3.0: seção ECO-003 experimental; 1.2.0 de 06/12/2026)

Fonte: [GDD-MESTRE.md](GDD-MESTRE.md), blob ba38cca6ef4fee19eb90e60e6ad4cd64e9b6eaf0. Registro histórico rastreável, não lista de regras vigentes. Para implementar usar [GDD-CONSOLIDADO.md](GDD-CONSOLIDADO.md), especificação do módulo e os parâmetros aprovados; em caso de dúvida confrontar o Mestre e não resolver divergência silenciosamente. Decisões posteriores e observações expressas prevalecem. Os textos numerados abaixo são extraídos do Mestre; alguns itens foram registrados em grupos, e 001–011 são registrados narrativamente, portanto quantidade de linhas não é quantidade de decisões.

## Marcos
- 031C: linha de base integral de design aprovada.
- 032A: Godot 4/GDScript/Compatibility e arquitetura aprovados.
- 032B: planejamento reduzido, desenvolvimento autorizado mediante consolidação e especificação; cinco grandes versões é agrupamento delegado ao ChatGPT, não votação específica sobre o número cinco.
- GDD 1.2.0 não é versão do aplicativo. Não há implementação nem testes executados.
- GDD 1.3.0 (20/12/2026): revisão do GDD-CONSOLIDADO, distinta das revisões deste registro; seção 11 incorpora as Rodadas 62–87 do registro contínuo (18–20/12/2026), aprovadas expressamente pelo criador, com marcação [D] design e [E] experimental. Histórico numerado preservado. Sem implementação nem testes executados.

## Resoluções de precedência
| Tema | Regra vigente / origem |
| --- | --- |
| Categorias | Novas denominações fictícias (030.02); referências F3000/2000/1000 provisórias |
| Pistas | 48 permanentes (030.15); não adicionar durante carreira |
| Setores | Três setores por volta (GDD 11.4, decisão expressa do criador de 15/12/2026, consolidada em AC-M08/71.3); substitui cinco de 014.08, 021.27, 022.02, 026.06, G10, G352–353 e G433; histórico: cinco sem subdivisões (014.08) |
| Pista | Sem emborrachamento (023.30), abrasividade uniforme |
| Lesões | Removidas; sem mortes/colisão grave (024) |
| Quotas | Emergência acima quota permitida com uma largada no fundo por corrida (018E/F, 024) |
| Potência e tecnologia | Limites 018F; ciclos 031A.24 mudam parâmetros, não tecnologias/quotas (018E.28) |
| Peso | Sem mínimo ou lastro (018D); massa de referência, pesos-base e 0,030 s/kg (GDD 11.3, Rodadas 67–69) |
| Instalações | Almoxarifado até 5, treinamento 4 jovens (018F, 020) |
| Contratos na transição | Só comerciais/fornecimento encerrados; pessoal preservado (016.26, 029A.32) |
| Sede | Sem vantagens geográficas e sem mudança (016.29–30) |
| Peças | Biblioteca atual/próxima, peças antigas sem uso (018A.1, 031A.17–19); IDs individuais internos (031A.16) |
| Reparos | Só seis tipos, 15–20% perda recuperada, duas vezes, -5 confiabilidade (018, 029C) |
| Qualidade | Nível fábrica/centro não melhora diretamente qualidade/prazo (018F) |
| Patrocínio | Sete espaços, ambos sidepods um (029A.08) |
| Combustível | Litros 90/110/130; densidade 0,75 (024, 029E.2) |
| IA | Mensal administrativa; execução por data; agregado, sem falência definitiva (025, 031A) |
| Relatórios | Quatro módulos essenciais, sem nota geral/comparativos (026, 027) |
| Saves | Manual fora sessões ativas, auto somente pós-corrida, 2 cópias, offline (028, 031A.29) |
| Teto | Compromissos reservados; caixa separado (031A.01–02) |
| Fila de fabricação | Permitida; limite adicional igual à capacidade; sem reserva até o início (GDD 11.1, Fila V1, 85); substitui L137; 018F.19 e "lotes somente capacidade imediata" não vetam a fila |
| Primeira unidade e cancelamento | Variante experimental 62.1/D137–D140 e cancelamentos 62.3–62.4 (GDD 11.1) |
| Transporte | Limite de envio 12 h antes do primeiro treino, sem viagem (GDD 11.2, 64); altera 014.14 e L10 |
| Almoxarifado | Excedente provisório e vaga mantida em transporte (GDD 11.2, 65); resolve 020.29 |
| Acerto | Onze ajustes 05H.1 rev. 2, sem refrigeração, pressão no acerto (GDD 11.4, 70–72, 80–81); substitui L561, os cinco ajustes e 031B.11; prevalece sobre 023.12 apenas no acerto |
| Manutenção na sessão | Fila apenas para ajustes de acerto na sessão; 020.15 segue na garagem (GDD 11.4, 70.2) |
| Venda de peças | D69 sem deságio por idade; condição comercial mínima histórica; valores comercial, técnico e esportivo separados (GDD 11.5, 73–74, 79.2); substitui a venda de L297/L320 e 029C.29 quanto ao valor; XP de estudo de L297 mantido; 019.33 (estoque) vinculado à tela 79.2/COM-09; COM-03 (teto do valor de venda) arquivada pela 86.2 |
| Compras externas | Lista 75, estimativa até compra ou teste, fabricantes, preços, faixas e reputação (GDD 11.6, 75–79, 82, 84, 86–87); substitui D90, "atributos reais visíveis" de 019.32 e o preço de compra a 150% de 029C.23 (por 77.1/82.3); projetos iniciais exclusivos pela 86.1; compra imediata inicial de G320/029C.24 frente à entrega de 77.1 pendente de conciliação própria |
| Mapa de substituições | 64→014.14; 68.2→67.3; 72→70.1/71.1/71.2 parcial; 77.2→frequência de 76.2/D95/D99; 79.1→fixação mensal do erro (D102); 78.3→77.3/D42; 82.5→probabilidade da 82.2; 82.4→margem da D102/79.1; 85 complementa Fila V1; 05H.11/83 (2 × 45 min) → 021.02 (2 × 35 min); 86.1 complementa 75.1; 86.2 → 73.4; 87.1 → 84.2 (GDD 11.4 e 11.7) |
| Android | 13 (API 33), só paisagem (decisão de 20/12/2026; D04-R em `9667a66`; substitui 10 do 029F.01) / 4 GB aparelho / APK 250 MB / RAM 600 MB como metas (029F) |
| Precisão | Decimal salvo dinheiro em unidades mínimas inteiras e quantidades discretas (031B.01, 032A.10) |

## Índice histórico por rodada
- F1000-001 — Visão e identidade [DEFINIDO]
- F1000-002 — Universo esportivo [DEFINIDO/PENDENTE]
- F1000-003 — Calendário e progressão [DEFINIDO]
- F1000-004 — Corridas e estratégia [DEFINIDO/PENDENTE]
- F1000-005 — Carros e componentes [DEFINIDO]
- F1000-006 — Pesquisa, engenharia e fabricação [DEFINIDO/PENDENTE]
- F1000-007 — Materiais e compósitos [DEFINIDO]
- F1000-008 — Pilotos e formação [DEFINIDO; detalhado em F1000-017]
- F1000-009 — Empresa e pessoas [DEFINIDO/PENDENTE]
- F1000-010 — Interface [DEFINIDO/PENDENTE]
- F1000-012 — Modo carreira [APROVADO]
- F1000-013 — Regulamentos esportivos e técnicos [APROVADO]
- F1000-014 — Circuitos, calendário, setores e logística [APROVADO]
- F1000-015 — Economia e gestão financeira [APROVADO]
- F1000-016 — Estrutura empresarial, instalações e funcionários [APROVADO]
- F1000-017 — Pilotos, contratos e formação de talentos [APROVADO]
- F1000-018A — Regras gerais de engenharia [APROVADO COM PENDÊNCIAS]
- F1000-018A.1 — Atributos comuns e vida útil [APROVADO]
- F1000-018B — Aerodinâmica e carroceria [APROVADO]
- F1000-018C — Unidade de potência e transmissão [APROVADO]
- F1000-018D — Chassi, suspensões, freios e radiadores [APROVADO]
- F1000-018E — Tecnologias e limites regulamentares por categoria [APROVADO]
- F1000-018F — Capacidades, testes, fabricação e evolução tecnológica [APROVADO]
- F1000-019 — Materiais, almoxarifado e fornecedores [APROVADO]
- F1000-020 — Montagem, configuração e manutenção [APROVADO]
- F1000-021 — Treinos livres, classificação e preparação [APROVADO]
- F1000-022 — Motor de simulação das corridas [APROVADO]
- F1000-023 — Pneus, combustível, energia, clima, desgaste e fadiga [APROVADO]
- F1000-024 — Pit stops, acidentes, direção de prova e penalidades [APROVADO]
- F1000-025 — Inteligência artificial, estratégia e evolução do universo [APROVADO]
- F1000-026 — Dados, telemetria, estatísticas e relatórios [APROVADO]
- F1000-027 — Identidade visual, interfaces, navegação e áudio [APROVADO]
- F1000-028 — Salvamento, continuidade, configurações e gerenciamento de partidas [APROVADO]
- F1000-029A — Balanceamento econômico [APROVADO]
- F1000-029B — Infraestrutura, funcionários e salários [APROVADO]
- F1000-029C — Balanceamento de engenharia, materiais e fabricação [APROVADO]
- F1000-029D — Pilotos, reputação e progressão [APROVADO]
- F1000-029E.1 — Balanceamento técnico da engenharia [APROVADO]
- F1000-029E.2 — Balanceamento da simulação esportiva [APROVADO]
- F1000-029F — Validação, competitividade e otimização [APROVADO]
- F1000-030 — Identidade autoral e universo fictício [APROVADO]
- F1000-031A — Auditoria e compatibilização operacional [APROVADO]
- F1000-031B — Auditoria e compatibilização matemática [APROVADO]
- F1000-031C — Aprovação integral da linha de base do design [APROVADO]
- F1000-032A — Arquitetura e tecnologia [APROVADO]
- F1000-032B — Planejamento das versões [APROVADO]
## Registro numerado extraído
### F1000-001 — Visão e identidade [DEFINIDO]
Consultar seção narrativa correspondente no Mestre.

### F1000-002 — Universo esportivo [DEFINIDO/PENDENTE]
Consultar seção narrativa correspondente no Mestre.

### F1000-003 — Calendário e progressão [DEFINIDO]
Consultar seção narrativa correspondente no Mestre.

### F1000-004 — Corridas e estratégia [DEFINIDO/PENDENTE]
Consultar seção narrativa correspondente no Mestre.

### F1000-005 — Carros e componentes [DEFINIDO]
Consultar seção narrativa correspondente no Mestre.

### F1000-006 — Pesquisa, engenharia e fabricação [DEFINIDO/PENDENTE]
Consultar seção narrativa correspondente no Mestre.

### F1000-007 — Materiais e compósitos [DEFINIDO]
Consultar seção narrativa correspondente no Mestre.

### F1000-008 — Pilotos e formação [DEFINIDO; detalhado em F1000-017]
Consultar seção narrativa correspondente no Mestre.

### F1000-009 — Empresa e pessoas [DEFINIDO/PENDENTE]
Consultar seção narrativa correspondente no Mestre.

### F1000-010 — Interface [DEFINIDO/PENDENTE]
Consultar seção narrativa correspondente no Mestre.

### F1000-012 — Modo carreira [APROVADO]
- 012.01: criar uma equipe do zero; entrada obrigatória na Fórmula 3000.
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

### F1000-013 — Regulamentos esportivos e técnicos [APROVADO]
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

### F1000-014 — Circuitos, calendário, setores e logística [APROVADO]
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

### F1000-015 — Economia e gestão financeira [APROVADO]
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
- 015.19: tetos anuais de referência: F3000 = $25.000.000; F2000 = $75.000.000; F1000 = $200.000.000. Substituem exemplos anteriores.
- 015.20: todo saldo financeiro não utilizado permanece para a temporada seguinte.
- 015.21: preços, salários e tetos podem variar ao longo das temporadas (inflação).
- 015.22: logística tem custo fixo por corrida, diferente por categoria; não depende de rota ou distância.
- 015.23: não simular impostos.
- 015.24: relatórios financeiros de fluxo de caixa, receitas, despesas, patrimônio, dívidas e projeções.
- 015.25: alertas de vencimentos, risco de insolvência, multas e aproximação do teto.
- 015.26: negociação comercial consiste apenas em aceitar ou recusar propostas recebidas; não há contrapropostas. Prazos, metas e valores podem variar entre ofertas, mas não são editados pelo jogador.

### F1000-016 — Estrutura empresarial, instalações e funcionários [APROVADO]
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

### F1000-017 — Pilotos, contratos e formação de talentos [APROVADO]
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
- 017.24: categorias juvenis simplificadas simuladas abaixo da F3000.
- 017.25: prioridade contratual de contratação de pilotos financiados.
- 017.26: compensação financeira pela transferência de pilotos financiados.
- 017.27: jogador escolhe atributos prioritários do treinamento.
- 017.28: novos pilotos fictícios gerados a cada temporada, com nacionalidades e características variadas.
- 017.29: atributos dos adversários estimados com base em observação e dados históricos.
- 017.30: histórico completo de equipes, corridas, vitórias, títulos, contratos e evolução.

### F1000-018A — Regras gerais de engenharia [APROVADO COM PENDÊNCIAS]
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

### F1000-018A.1 — Atributos comuns e vida útil [APROVADO]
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

### F1000-018B — Aerodinâmica e carroceria [APROVADO]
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

### F1000-018C — Unidade de potência e transmissão [APROVADO]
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

### F1000-018D — Chassi, suspensões, freios e radiadores [APROVADO]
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

### F1000-018E — Tecnologias e limites regulamentares por categoria [APROVADO]
- 018E.01: F3000, quatro cilindros aspirado 2.0 L.
- 018E.02: F2000, V6 turbo 2.5 L.
- 018E.03: F1000, V8 turbo 2.4 L, reforçado pela observação final.
- 018E.04: potências de referência 450/700/1000 cv.
- 018E.05: limite máximo regulamentar de potência por categoria; números pendentes.
- 018E.06: 6/7/8 marchas.
- 018E.07: F3000 sem ERS, F2000 básico, F1000 avançado.
- 018E.08: em carros sem ERS, modo ultrapassagem concede potência temporária adicional do motor com aumento de consumo e desgaste; manter elegibilidade previamente definida.
- 018E.09: potências elétricas de referência 75/150 kW.
- 018E.10: limite de capacidade da bateria diferente por categoria; F1000-018F aprovou 5 kWh na F2000 e 10 kWh na F1000.
- 018E.11: mesmos cinco componentes aerodinâmicos, com possibilidades tecnológicas distintas por categoria.
- 018E.12: não implementar aerodinâmica ativa.
- 018E.13: escala qualitativa 0–100 igual em todas as categorias, sem teto artificial distinto; limites físicos regulamentares permanecem.
- 018E.14: aprovar tabela de unidades apresentada, com ajuste de turbo F3000 descrito acima.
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

### F1000-018F — Capacidades, testes, fabricação e evolução tecnológica [APROVADO]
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
- 018F.26: potência máxima de combustão F3000 500 cv, F2000 800 cv, F1000 1150 cv.
- 018F.27: potência elétrica máxima F2000 100 kW, F1000 200 kW; F3000 não aplicável.
- 018F.28: capacidade máxima de bateria F2000 5 kWh, F1000 10 kWh; F3000 não aplicável.
- 018F.29: ultrapassar quota de componentes mediante unidade adicional emergencial gera largada no final do grid.
- 018F.30: apenas uma penalidade por corrida, independentemente de quantas unidades adicionais a gerem.
- 018F.31: elaborar tabelas individuais de custos e prazos das instalações no balanceamento econômico.
- 018F.32: relatórios de engenharia incluem histórico de projetos, custos, testes, produção, evolução de atributos e produtividade.

### F1000-019 — Materiais, almoxarifado e fornecedores [APROVADO]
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

### F1000-020 — Montagem, configuração e manutenção [APROVADO]
- 020.01: aprovar tabela de consumo de materiais de F1000-019, total 39/62/79 unidades por carro F3000/F2000/F1000.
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

### F1000-021 — Treinos livres, classificação e preparação [APROVADO]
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

### F1000-022 — Motor de simulação das corridas [APROVADO]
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

### F1000-023 — Pneus, combustível, energia, clima, desgaste e fadiga [APROVADO]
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

### F1000-024 — Pit stops, acidentes, direção de prova e penalidades [APROVADO]
- 024.01: dez jogos secos por piloto por evento, distribuição livre entre macios, médios e duros.
- 024.02: quatro intermediários e três de chuva intensa por piloto/evento. Total de 17 jogos por piloto e 34 por equipe com dois carros. Confirmam 023.02; momento da escolha e restrições de distribuição ainda a definir.
- 024.03: capacidade máxima de combustível F3000 90 L, F2000 110 L, F1000 130 L. Substitui limites em kg de 023.16. Densidade de 0,75 kg/L confirmada posteriormente em 029E.2.14.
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

### F1000-025 — Inteligência artificial, estratégia e evolução do universo [APROVADO]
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

### F1000-026 — Dados, telemetria, estatísticas e relatórios [APROVADO]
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

### F1000-027 — Identidade visual, interfaces, navegação e áudio [APROVADO]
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

### F1000-028 — Salvamento, continuidade, configurações e gerenciamento de partidas [APROVADO]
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

### F1000-029A — Balanceamento econômico [APROVADO]
- 029A.01: manter tetos anuais iniciais F3000 $25 milhões, F2000 $75 milhões, F1000 $200 milhões.
- 029A.02: cinco opções de investidores iniciais na F3000, tabela abaixo.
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

### F1000-029B — Infraestrutura, funcionários e salários [APROVADO]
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
- 029B.13: promoção exige sede, fábrica, garagem e almoxarifado pelo menos nível 2 na F2000 e nível 3 na F1000.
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
- 029B.24: capital de referência de investidores F3000 multiplicado por 3 na F2000 e por 8 na F1000; adaptar metas ao grid.
- 029B.25: impedir venda de instalação obrigatória ou com atividades em andamento.

### F1000-029C — Balanceamento de engenharia, materiais e fabricação [APROVADO]
- 029C.01: seis preços de materiais conforme tabela.
- 029C.02: análise de desconhecido custa $5.000 por unidade e dura 3 dias.
- 029C.03: análise revela qualidade definitiva antes da fabricação.
- 029C.04: contratos anuais de materiais até 20% abaixo do preço de mercado, conforme oferta.
- 029C.05: quantidades/qualidades variadas conforme fornecedor, reputação e valor contratado.
- 029C.06: raros limitados a ofertas especiais e contratos específicos.
- 029C.07–08: custos de desenvolvimento e fabricação conforme tabela, materiais cobrados separadamente.
- 029C.09: multiplicadores de custos de desenvolvimento e fabricação F3000 1x, F2000 3x, F1000 8x.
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

### F1000-029D — Pilotos, reputação e progressão [APROVADO]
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
- 029D.28: reserva financeira própria mínima para promoção: F2000 $5 milhões, F1000 $15 milhões, corrigidos pela inflação.
- 029D.29: até uma promoção por transição entre categorias por temporada.
- 029D.30: empate em pontos de acesso prioriza melhor posição de construtores na última temporada; desempate residual pendente.
- 029D.31: rebaixar última equipe da categoria superior quando promoção confirmada, preservando regras de rebaixamento financeiro.
- 029D.32: sem promoção elegível, manter equipes nas categorias, ressalvadas consequências financeiras aprovadas.
- 029D.33: reduzir em 20% relativos os atributos técnicos dos engenheiros a cada promoção e rebaixamento (multiplicar por 0,8); não reduzir atributos dos pilotos.
- 029D.34: transição somente após fim da temporada e acerto financeiro dos contratos. Preservar opção de recusar promoção, requisitos de vaga, finanças e infraestrutura, reinício dos pontos de acesso e regras contratuais já aprovadas.

### F1000-029E.1 — Balanceamento técnico da engenharia [APROVADO]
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

### F1000-029E.2 — Balanceamento da simulação esportiva [APROVADO]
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
- 029E.2.12: consumo-base F3000 24, F2000 30, F1000 35 L/100 km.
- 029E.2.13: modos de combustível 80/90/100/110/118% de consumo-base.
- 029E.2.14: densidade fictícia padronizada 0,75 kg/L para massa interna do combustível; unidade de gestão permanece litros.
- 029E.2.15: ERS em cinco níveis 0/25/50/75/100% da potência disponível, respeitando carga e condições.
- 029E.2.16: recuperação de energia conforme frenagem, atributos do ERS e eficiência de recuperação, limitada pela capacidade da bateria e potência de recuperação.
- 029E.2.17: modo ultrapassagem F3000 até 3% de potência adicional do motor, dentro do teto regulamentar, com consumo/desgaste adicional.
- 029E.2.18: F2000/F1000 liberam potência adicional disponível de ERS, dentro de limites regulamentares e carga existente; sem criação de energia. Manter duração, elegibilidade e frequência aprovadas em 022/023.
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

### F1000-029F — Validação, competitividade e otimização [APROVADO]
- 029F.01: Android 10 como versão mínima. **Substituída em 20/12/2026** por Android 13 (API 33), somente paisagem (ver "Decisões expressas posteriores").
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

### F1000-030 — Identidade autoral e universo fictício [APROVADO]
- 030.01: manter Fórmula 1000 como nome do projeto, sujeito a verificação antes de publicação. **Substituída em 17/12/2026** por Motorsport Empire (ver "Decisões expressas posteriores").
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

### F1000-031A — Auditoria e compatibilização operacional [APROVADO]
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

### F1000-031B — Auditoria e compatibilização matemática [APROVADO]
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

### F1000-031C — Aprovação integral da linha de base do design [APROVADO]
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

### F1000-032A — Arquitetura e tecnologia [APROVADO]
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

### F1000-032B — Planejamento das versões [APROVADO]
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

## Decisões experimentais ECO-003 (D01–D112) — não vigentes

Acrescentada em 14/12/2026 por pedido do criador ("Registra todas, mesmo com divergências"; confirmado às 07:00). **Todas são experimentais [E]: não alteram o GDD, as regras vigentes nem os parâmetros aprovados.** Promoção só com resultados da simulação e aprovação expressa do criador. Várias divergem do GDD-CONSOLIDADO (por exemplo D53, D54, D62, D65–D84 e D92–D104); as divergências não foram resolvidas e estão a registrar na promoção. Texto integral, cobertura na simulação e divergências: [ECO-003-INDICE-DECISOES.md](coordenacao/ECO-003-INDICE-DECISOES.md). Resumos abaixo.

| ID | Data | Status | Resumo | Fonte |
| --- | --- | --- | --- | --- |
| ECO-003-D01 | 11/12/2026 | Experimental [E] | Estreantes Bronze (2 rivais + jogador): +US$ 5 mi ao capital de giro, uma única vez; teto US$ 27 mi só no 1º ano, depois 25 mi. Mesma regra jogador/IA; não renova por… | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D02 | 11/12/2026 | Experimental [E] | Distribuição de idade das equipes (Bronze 0:3, 1:1, 2:2, 3:1, 4:3, 5:2, 6:1, 7:2, 8:1; Silver 1–5:3, 6–10:4, 11–20:5, 21–30:2; Gold 1–5:1, 6–10:2, 11–20:4, 21–30:3, 31… | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D03 | 11/12/2026 | Experimental [E] | Abertura com 60% dos componentes disponíveis (medianos), pessoal contratado, pequeno capital de giro, investidor e patrocinadores contratados no início. | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D04 | 11/12/2026 | Experimental [E] | Fornecedor externo: normal 7 dias, expresso 4 dias; adicional expresso B/S/G US$ 5/10/25 mil. | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D05 | 11/12/2026 | Experimental [E] | Capital de giro inicial = 8% do teto normal da categoria, igual para todos os portes: Bronze US$ 2,0 mi; Silver US$ 6,0 mi; Gold US$ 16,0 mi. Substitui (não se soma a)… | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D06 | 11/12/2026 | Experimental [E] | No primeiro contrato de investidor de cada equipe, o redutor por caixa livre desconsidera o capital de abertura (D05 + bônus D01). A partir da renovação, todo o caixa… | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D07 | 11/12/2026 | Experimental [E] | Custos percentuais (logística, combustível, marketing e demais rubricas % do teto) sempre sobre o teto normal da categoria × I(t); o teto extra da D01 é só margem de g… | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D08 | 11/12/2026 | Experimental [E] | Ativos de abertura: equipes com idade ≥1 (D02) recebem instalações, 60% dos componentes (D03) e pessoal já existentes, sem desembolso no dia 1; instalações no patrimôn… | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D09 | 11/12/2026 | Experimental [E] | Componentes de abertura (D03) contados por carro: Bronze 8 de 13 disponíveis (5 faltantes), Silver/Gold 9 de 15 (6 faltantes). Lista fixa e igual para todas as equipes… | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D10 | 11/12/2026 | Experimental [E] | Atributos dos componentes de abertura (substitui a proposta de valores iguais, recusada pelo criador): valores com casas decimais, variando entre equipes, abaixo do to… | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D11 | 11/12/2026 | Experimental [E] | Altera D02: idade máxima Bronze 8, Silver 15, Gold 20 anos. Idade inteira sorteada dentro da faixa. Instalações partem dos mínimos B1/S3/G5; cada ano = 1 incremento es… | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D12 | 11/12/2026 | Experimental [E] | Entrega externa (complementa D04): adicional expresso cobrado por peça; adicional dentro do teto de gastos; compra normal e expressa disponíveis o ano todo; cancelamen… | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D13 | 11/12/2026 | Experimental [E] | Atributos de funcionários (0–100, 1 casa, potencial individual por atributo com estimativa ±5, sem nota geral). Engenheiro de projeto: aerodinâmica, carroceria, potênc… | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D14 | 11/12/2026 | Experimental [E] | Mercado de profissionais e pilotos: mercado único para as 42 equipes, cada pessoa existe uma vez; no início de cada ano, gerar novos profissionais até que os disponíve… | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D15 | 11/12/2026 | Experimental [E] | Salário de referência: valor de mercado interno (nunca exibido) = média ponderada dos atributos da função (engenheiro de projeto: 40% melhor área, 20% segunda, 40% méd… | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D16 | 11/12/2026 | Experimental [E] | Aceitação de propostas: nota = 60% salário (oferta/referência) + 25% reputação (0,75+0,005R) + 15% duração (preferida: ≤27 anos 2 temporadas, 28–33 3, ≥34 a mais longa… | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D17 | 11/12/2026 | Experimental [E] | Envelhecimento (P13): declínio GP-01 sorteado 1/2/3 com chance igual, independente em reflexos e resistência física. Aposentadoria de piloto no fim da temporada: p = m… | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D18 | 11/12/2026 | Experimental [E] | Quadro inicial (P14): funcionários a 100% da capacidade das instalações (sede 4/NV administrativo+comercial, fábrica 3/NV técnicos, garagem 6/NV mecânicos, treinamento… | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D19 | 11/12/2026 | Experimental [E] | Academia (P15): mantém GDD (16–23, US$15 mil/mês, até min(NV treinamento,4)). Jovens de 16–17 surgem anualmente em mercado juvenil único; evolução pela tabela etária d… | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D20 | 11/12/2026 | Experimental [E] | Fadiga (P20): acumulada dentro do evento, zerada nos dias de descanso entre GPs. Ganho por minuto de pista = 0,5 × (1,25 − resistência física/200) × clima (calor ou ch… | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D21 | 11/12/2026 | Experimental [E] | Inflação (P27): corrigidos por I(t) no início de cada temporada: teto, TV, prêmios de construtores e individuais, preços de instalações/materiais/peças/testes/pneus, s… | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D22 | 11/12/2026 | Experimental [E] | Patrocínios (P24): divisão assinatura/GPs/fim — Bronze 45/40/15, Silver 35/50/15, Gold 25/60/15; antecipação não aumenta o total. Parcela de GPs paga após cada GP em 1… | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D23 | 11/12/2026 | Experimental [E] | Conhecimento do projeto (P17): patrimônio da equipe, 0–100 por componente e atributo; engenheiro que sai leva só os próprios atributos. Cresce pelo XP do GDD (desenvol… | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D24 | 11/12/2026 | Experimental [E] | Investidores (P23): multa 5/10/20/30/40/50/60/65% para 1/2/3/4/5/6/7/8+ posições abaixo da meta (completa a escada do GDD até o máximo 65% do DESIGN-001); bônus 5% por… | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D25 | 11/12/2026 | Experimental [E] | Testes e revisão (P18): resultado real definido ao fim do desenvolvimento e oculto até a fabricação; estimativa com margem inicial ±40% do ganho projetado; cada teste… | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D26 | 11/12/2026 | Experimental [E] | Critérios de aceite da SIM-ECO-004 (P29). A — obrigatórios em 100% dos registros: conservação financeira; regras iguais jogador/IA; atributos, idades e contratos nos l… | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D27 | 11/12/2026 | Experimental [E] | Insolvência (P26), com prazo ampliado pelo criador: ordem de pagamento salários → manutenção/fornecedores → parcelas → multas. Alerta dias 0–29: avisos; bloqueio de no… | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D28 | 11/12/2026 | Experimental [E] | Perfis da IA (P21): 6 perfis oficiais definem a divisão do dinheiro livre (após obrigações e reserva), sem efeito no ritmo. Reserva/engenharia/instalações/pessoal/acad… | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D29 | 11/12/2026 | Experimental [E] | Custos de operação (P25): eliminar o custo legado por GP; logística fixa por GP = 4,5/5,75/6,5% do teto normal ÷ 24 (B/S/G), sem níveis [SUBSTITUÍDO nesta parte pela D… | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D30 | 11/12/2026 | Experimental [E] | Ganho técnico (P16): Q = 0,40·E + 0,25·M + 0,15·K + 0,10·Mod + 0,10·V. E = média dos engenheiros do projeto em (0,7×área da peça + 0,3×Inovação)/100; M = qualidade da… | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D31 | 11/12/2026 | Experimental [E] | Peças → ritmo e quebras (P19): atributos alimentam 5 capacidades internas 0–100 (potência/velocidade; aceleração; aerodinâmica; frenagem; aderência mecânica), pela pos… | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D32 | 11/12/2026 | Experimental [E] | Pneus (P28, substitui 10/4/3 descartados do GDD): por piloto e evento, compra de 7–10 jogos secos (mínimo 1 de cada composto) e 8–10 de chuva (mínimo 3 intermediários… | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D33 | 11/12/2026 | Experimental [E] | Acidentes em corrida (P28): 4% de chance por carro e corrida de envolvimento em incidente, modulada por agressividade, concentração, consistência, fadiga e clima; grav… | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D34 | 12/12/2026 | Experimental [E] | Multa do investidor (complementa D24): valor inalterado, cobrada em 6 parcelas mensais iguais a partir do encerramento da temporada (resíduo de centavos na última). Pa… | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D35 | 12/12/2026 | Experimental [E] | Saída do perfil conservador (complementa D28): equipe que virou conservadora por crise, após 2 temporadas consecutivas sem crise, tem 30% de chance por encerramento de… | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D36 | 12/12/2026 | Experimental [E] | Correções da IA (achados AUD-SIM-ECO-004 e diagnóstico): vários projetos simultâneos até a capacidade das instalações (tabela GDD); qualidade do material escolhida con… | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D37 | 12/12/2026 | Experimental [E] | Reserva da temporada (completa D28): o caixa se divide em comprometido (custo obrigatório até o fim da temporada: logística, combustível, pneus mínimos, salários, manu… | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D38 | 12/12/2026 | Experimental [E] | Insolvência do jogador na Silver/Gold (completa GDD e D27): a equipe termina a temporada; decisão no encerramento. Recuperação viável = após vender não essenciais e re… | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D39 | 12/12/2026 | Experimental [E] | Logística por transportadora (restaura a regra de 10/12, não registrada no GitHub; substitui a logística fixa da D29): cinco empresas E1–E5, contratada a cada GP; cust… | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D40 | 12/12/2026 | Experimental [E] | Troca obrigatória de componentes (resolve a lacuna do diagnóstico das ausências "Sessão"; complementa D36, D37 e D39): antes de cada sessão do fim de semana (treinos,… | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D41 | 12/12/2026 | Experimental [E] | Prevenção de ausências (complementa D36, D37 e D40; mesma regra jogador/IA): a equipe antecipa a compra ou a fabricação de componentes pelo desgaste previsto, consider… | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D42 | 12/12/2026 | Experimental [E] | Compra emergencial no GP (resolve em parte HIST-02): no circuito, 1 peça por equipe por GP, que não pode ser motor, câmbio nem ERS. Preço = preço externo normal × 2 (m… | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D43 | 12/12/2026 | Experimental [E] | Mínimo para correr e travas de início de temporada (corrige D41 e amplia D37): no início da temporada o jogo trava, no comprometido, o valor integral de logística (E1… | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D44 | 12/12/2026 | Experimental [E] | Pit stop e mecânicos (resolve P-LOG-01, com ressalvas do criador): Silver e Gold mantêm o efetivo fixo de pit stop de 16 e 20 mecânicos (a garagem mínima S3/G5 dá 18 e… | `docs/coordenacao/ECO-003-REGRAS-DE-JOGO.md` |
| ECO-003-D45 | 12/12/2026 | Experimental [E] | Treinos: manter 2 treinos de 35 minutos (regra vigente do GDD). Os 3 treinos de 60 minutos do inventário histórico (INV-014, resumo sem mensagem original) ficam regist… | `docs/coordenacao/ECO-003-REGRAS-DE-JOGO.md` |
| ECO-003-D46 | 12/12/2026 | Experimental [E] | Compra emergencial, pontos restantes (HIST-02, com definições do criador): (1) a inspeção é automática e dura 20 minutos (leitura do coordenador, a confirmar: não cons… | `docs/coordenacao/ECO-003-REGRAS-DE-JOGO.md` |
| ECO-003-D47 | 12/12/2026 | Experimental [E] | Transportadora (resolve P-LOG-02): conceitualmente é a mesma empresa, e E1 a E5 são pacotes contratados a cada GP (D39); trocar de pacote não tem custo de troca, paga-… | `docs/coordenacao/ECO-003-REGRAS-DE-JOGO.md` |
| ECO-003-D48 | 12/12/2026 | Experimental [E] | Interface do jogador, peças e caixa (altera a proposta do coordenador): o jogo avisa, mas não faz compras automáticas para o jogador, que pode mandar fabricar com a in… | `docs/coordenacao/ECO-003-REGRAS-DE-JOGO.md` |
| ECO-003-D49 | 12/12/2026 | Experimental [E] | Troca automática (corrige a leitura do coordenador na D48): para o jogador, a troca obrigatória da D40 é automática somente quando já existe peça no estoque (na base a… | `docs/coordenacao/ECO-003-REGRAS-DE-JOGO.md` |
| ECO-003-D50 | 12/12/2026 | Experimental [E] | Almoxarifado nível 1 da Bronze (altera o GDD só no experimento): a capacidade do almoxarifado nível 1 passa de 145 para 200 vagas (+55); níveis 2 a 5 permanecem em 290… | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D51 | 12/12/2026 | Experimental [E] | Frete das peças usadas: 5.000 fixos por peça, iguais nas três categorias e para qualquer componente (substitui a proposta de 30% do frete normal). Leitura do coordenad… | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D52 | 12/12/2026 | Experimental [E] | Mercado de peças usadas (experimento; mesma regra jogador/IA): (1) condição 50% a 75% (sorteio uniforme; média 62,5%); (2) preço de 60% (condição 50%) a 75% (condição… | `docs/coordenacao/ECO-003-DECISOES.md` |
| ECO-003-D53 | 12/12/2026 | Experimental [E] | Simplificação de projetos, item 1 (direção aprovada, ainda não implementada na SIM-ECO-004): cada componente tem uma versão atual, sempre fabricável. Tendo o component… | `docs/coordenacao/ECO-003-REGRAS-DE-JOGO.md` |
| ECO-003-D54 | 12/12/2026 | Experimental [E] | Mudança de regulamento, item 2 (direção; revisada às 16:21 e esclarecida às 16:52): quando o regulamento muda, o projeto já existente da temporada anterior surge na bi… | `docs/coordenacao/ECO-003-REGRAS-DE-JOGO.md` |
| ECO-003-D55 | 12/12/2026 | Experimental [E] | Testes, item 3 (direção; REVISADA às 16:52 e complementada às 16:55): o túnel de vento é para o carro inteiro (regra do GDD mantida); o teste por projeto (componente)… | `docs/coordenacao/ECO-003-REGRAS-DE-JOGO.md` |
| ECO-003-D56 | 12/12/2026 | Experimental [E] | Revisões, item 4 (direção): manter as revisões como estão (custo 20% do desenvolvimento, prazo 25%, até 2), mas a revisão não gera novo projeto: apenas melhora ou não… | `docs/coordenacao/ECO-003-REGRAS-DE-JOGO.md` |
| ECO-003-D57 | 12/12/2026 | Experimental [E] | Criador, 12/12/2026 18:37 (intenção: "Fabricação: peças melhores e mais baratas, porém demanda tempo e estrutura / Peças novas: peças caras, especificações abaixo das… | `docs/coordenacao/ECO-003-REGRAS-DE-JOGO.md` |
| ECO-003-D58 | 12/12/2026 | Experimental [E] | Criador, 12/12/2026 18:37 (intenção: "Fabricação: peças melhores e mais baratas, porém demanda tempo e estrutura / Peças novas: peças caras, especificações abaixo das… | `docs/coordenacao/ECO-003-REGRAS-DE-JOGO.md` |
| ECO-003-D59 | 12/12/2026 | Experimental [E] | Usada derivada da nova externa (item 3; altera a geração de atributos da D52): confiabilidade = 50 − U(5,15) (média 40); durabilidade = 50 − U(5,15) (média 40); comple… | `docs/coordenacao/ECO-003-REGRAS-DE-JOGO.md` |
| ECO-003-D60 | 12/12/2026 | Experimental [E] | Criador, 12/12/2026 18:37 (intenção: "Fabricação: peças melhores e mais baratas, porém demanda tempo e estrutura / Peças novas: peças caras, especificações abaixo das… | `docs/coordenacao/ECO-003-REGRAS-DE-JOGO.md` |
| ECO-003-D61 | 12/12/2026 | Experimental [E] | Criador, 12/12/2026 18:37 (intenção: "Fabricação: peças melhores e mais baratas, porém demanda tempo e estrutura / Peças novas: peças caras, especificações abaixo das… | `docs/coordenacao/ECO-003-REGRAS-DE-JOGO.md` |
| ECO-003-D62 | 13/12/2026 | Experimental [E] | Capacidade produtiva das fábricas, REGRA 01 (decisão experimental [E]; altera a tabela "Unidades simultâneas na fábrica" do GDD apenas no experimento): capacidade simu… | `docs/coordenacao/ECO-003-REGRAS-DE-JOGO.md` |
| ECO-003-D63 | 13/12/2026 | Experimental [E] | Estoque estratégico de componentes, REGRA 02 ([E]): a IA busca manter um conjunto completo de reserva para equipar os dois carros: Bronze 26, Silver 30, Gold 30 compon… | `docs/coordenacao/ECO-003-REGRAS-DE-JOGO.md` |
| ECO-003-D64 | 13/12/2026 | Experimental [E] | Planejamento contínuo e antecipado da fabricação, REGRA 03 ([E]): a IA planeja a fabricação durante toda a temporada, incluindo pré-temporada e intervalos entre GPs, c… | `docs/coordenacao/ECO-003-REGRAS-DE-JOGO.md` |
| ECO-003-D65 |  | Experimental [E] | Substitui a base "60% custo fab+materiais × condição" do GDD (§ fabricantes externos) apenas quanto à fórmula; a base "custo equivalente" já era do GDD | `docs/coordenacao/ECO-003-COMERCIALIZACAO.md` |
| ECO-003-D66 | 13/12/2026 | Experimental [E] | Substitui a redução 30/40/50% de venda do GDD (§ estudo, linha "redução de retorno de venda e XP de estudo"). Esclarecimento do criador (13/12/2026 15:17, "Sim"): a re… | `docs/coordenacao/ECO-003-COMERCIALIZACAO.md` |
| ECO-003-D67 |  | Experimental [E] | Componentes incompatíveis podem ser vendidos ou estudados, quando elegíveis; sem penalidade comercial adicional. | `docs/coordenacao/ECO-003-COMERCIALIZACAO.md` |
| ECO-003-D68 |  | Experimental [E] | Danificados podem ser vendidos independentemente da condição; condição zero: sucata ou estudo, quando elegíveis. | `docs/coordenacao/ECO-003-COMERCIALIZACAO.md` |
| ECO-003-D69 |  | Experimental [E] | `valor_venda = custo_fabricacao_com_materiais × (0,10 + 0,005 × condicao_comercial)`, linear de 10% (condição 0) a 60% (condição 100); contínua, sem degraus nem mínimo… | `docs/coordenacao/ECO-003-COMERCIALIZACAO.md` |
| ECO-003-D70 |  | Experimental [E] | Venda imediata; recebimento integral e imediato; sem comissão, frete ou taxa; individual ou em lote; vaga do almoxarifado liberada na hora; a receita não recompõe o te… | `docs/coordenacao/ECO-003-COMERCIALIZACAO.md` |
| ECO-003-D71 |  | Experimental [E] | Permitida: novo, usado, danificado, condição zero e obsoleto em estoque; transportado para o GP após retornar à sede; instalado após retirada. Proibida: em fabricação,… | `docs/coordenacao/ECO-003-COMERCIALIZACAO.md` |
| ECO-003-D72 |  | Experimental [E] | A IA avalia diariamente oportunidades de venda, considerando corridas próximas, estoque estratégico, desgaste previsto, utilidade esportiva e tecnológica, caixa, almox… | `docs/coordenacao/ECO-003-COMERCIALIZACAO.md` |
| ECO-003-D73 | 13/12/2026 | Experimental [E] | Altera a origem das ofertas da D52 (ver D75). Esclarecimento do criador (13/12/2026 15:14, "Ela não vai aparecer no mercado"): a peça compatível com condição acima de… | `docs/coordenacao/ECO-003-COMERCIALIZACAO.md` |
| ECO-003-D74 |  | Experimental [E] | Condição ofertada entre 50% e 75%; mantém a tabela D52: `preco_usada = preco_nova_externa × (0,60 + 0,006 × (condicao_fisica − 50))`; frete US$ 5.000 corrigido pela in… | `docs/coordenacao/ECO-003-COMERCIALIZACAO.md` |
| ECO-003-D75 |  | Experimental [E] | 8 ofertas/mês por equipe; priorizar peças vindas de vendas das equipes, complementando com peças geradas pelo mercado; ofertas válidas até o fim do mês; mesma categori… | `docs/coordenacao/ECO-003-COMERCIALIZACAO.md` |
| ECO-003-D76 |  | Experimental [E] | Dois indicadores por peça: condição física (pode subir com reparo) e condição comercial = menor condição física já registrada, nunca aumenta: `min(anterior, física_atu… | `docs/coordenacao/ECO-003-COMERCIALIZACAO.md` |
| ECO-003-D77 |  | Experimental [E] | Promoção/rebaixamento: incompatíveis podem ser vendidas ou estudadas; sem desvalorização extra; referência = custo equivalente da categoria de origem; a IA avalia vend… | `docs/coordenacao/ECO-003-COMERCIALIZACAO.md` |
| ECO-003-D78 |  | Experimental [E] | Compatível com D57–D61 (atributos valem esportivamente e na escolha de compra, não na revenda) | `docs/coordenacao/ECO-003-COMERCIALIZACAO.md` |
| ECO-003-D79 |  | Experimental [E] | Na última temporada do ciclo: início, gestão normal; últimos 6 GPs: reduzir fabricação de reservas desnecessárias; últimos 3 GPs: avaliar venda de excedentes; após o ú… | `docs/coordenacao/ECO-003-COMERCIALIZACAO.md` |
| ECO-003-D80 |  | Experimental [E] | O custo equivalente usado na fórmula é atualizado pela inflação vigente no momento da venda; sem desvalorização por antiguidade; a condição comercial independe da infl… | `docs/coordenacao/ECO-003-COMERCIALIZACAO.md` |
| ECO-003-D81 |  | Experimental [E] | Nenhuma peça retirada do carro pode desaparecer ou ser descartada automaticamente. Destinos: estoque, reutilização, reparo, venda, estudo, sucata. Almoxarifado cheio:… | `docs/coordenacao/ECO-003-COMERCIALIZACAO.md` |
| ECO-003-D82 |  | Experimental [E] | Materiais vendidos a 70% do valor de mercado atualizado, qualquer qualidade (baixa, média, alta, muito alta, rara); venda e recebimento imediatos; correção por inflaçã… | `docs/coordenacao/ECO-003-COMERCIALIZACAO.md` |
| ECO-003-D83 |  | Experimental [E] | Antes de novos empréstimos, a IA avalia vender ativos excedentes, nesta ordem: (1) condição zero; (2) incompatíveis com o regulamento; (3) incompatíveis com a categori… | `docs/coordenacao/ECO-003-COMERCIALIZACAO.md` |
| ECO-003-D84 |  | Experimental [E] | Proibido comercializar projetos, licenças de fabricação, conhecimento tecnológico, resultados de testes e dados de desenvolvimento. Comprar usada não transfere o proje… | `docs/coordenacao/ECO-003-COMERCIALIZACAO.md` |
| ECO-003-D85 | 13/12/2026 | Experimental [E] | Critério de longevidade no D26-B: a participação da Bronze (GPs de 24) passa a ser critério obrigatório por janela (anos 1–5, 6–20, 21–50 e 51–100), sem mudar as metas… | `docs/coordenacao/ECO-003-LONGEVIDADE.md` |
| ECO-003-D86 | 13/12/2026 | Experimental [E] | Diagnóstico B2 antes do FEM-AI-001: o Codex rastreia, em simulação, por que a Bronze deixa de correr depois do ano 40 (ausências por "prazo"), sem mudar nenhuma regra.… | `docs/coordenacao/ECO-003-LONGEVIDADE.md` |
| ECO-003-D87 | 13/12/2026 | Experimental [E] | Braço T: simulação das regras de comercialização (D65–D84) antes da T2. | `docs/coordenacao/ECO-003-COMERCIALIZACAO.md` |
| ECO-003-D88 | 13/12/2026 | Experimental [E] | Últimos 6 GPs: meta D63 suspensa; fabricar só pela projeção; nunca faltar peça. | `docs/coordenacao/sim-eco-004/ERRATA-REV-2-4.md` |
| ECO-003-D89 | 13/12/2026 | Experimental [E] | Peça com condição zero vai sempre para a sucata. | `docs/coordenacao/sim-eco-004/ERRATA-REV-2-4.md` |
| ECO-003-D90 | 13/12/2026 | Experimental [E] | Motor, câmbio e ERS só de fabricação própria (jogador e IA); vendidos a terceiros/sucata, somem. | `docs/coordenacao/sim-eco-004/ERRATA-REV-2-4-B.md` |
| ECO-003-D91 | 13/12/2026 | Experimental [E] | Mercado de usadas sempre gerado; sem negociação entre equipes. | `docs/coordenacao/sim-eco-004/ERRATA-REV-2-4-C.md` |
| ECO-003-D92 | 13/12/2026 | Experimental [E] | Nova externa: confiabilidade, durabilidade, complexidade e desempenho normalizado sorteados 30–50 (média 38,70). | `docs/coordenacao/ECO-003-EXTERNAS.md` |
| ECO-003-D93 | 13/12/2026 | Experimental [E] | Usada: −U(5,15) em confiabilidade e durabilidade, desempenho ×0,95, condição U(50,75). | `docs/coordenacao/ECO-003-EXTERNAS.md` |
| ECO-003-D94 | 13/12/2026 | Experimental [E] | Peça vendida deixa de existir; ofertas geradas pelas regras. | `docs/coordenacao/ECO-003-EXTERNAS.md` |
| ECO-003-D95 | 13/12/2026 | Experimental [E] | Preservados preço 150%, tabela D74, frete US$ 5.000, prazo de 2 dias. | `docs/coordenacao/ECO-003-EXTERNAS.md` |
| ECO-003-D96 | 13/12/2026 | Experimental [E] | Vendidas compatíveis 50–100% saem como mercado de terceiros, valor pela D69. | `docs/coordenacao/sim-eco-004/REV-2-5-T2.md` |
| ECO-003-D97 | 13/12/2026 | Experimental [E] | Rodada T2 e metas M1 (99% das sessões), M2 (≥50% fabricadas), M3 (<10% quebram). | `docs/coordenacao/sim-eco-004/REV-2-5-T2.md` |
| ECO-003-D98 | 13/12/2026 | Experimental [E] | Peça vendida deixa de existir; peças do mercado geradas aleatoriamente dentro das regras. | `docs/coordenacao/ECO-003-OFERTAS-EXTERNAS.md` |
| ECO-003-D99 | 13/12/2026 | Experimental [E] | 10 ofertas por semana por equipe; exibição estimada; valor real só após compra ou teste. | `docs/coordenacao/ECO-003-OFERTAS-EXTERNAS.md` |
| ECO-003-D100 | 13/12/2026 | Experimental [E] | Teste no supercomputador mostra a especificação real. | `docs/coordenacao/ECO-003-OFERTAS-EXTERNAS.md` |
| ECO-003-D101 | 13/12/2026 | Experimental [E] | Margem da estimativa proporcional à especificação da peça. | `docs/coordenacao/ECO-003-OFERTAS-EXTERNAS.md` |
| ECO-003-D102 | 13/12/2026 | Experimental [E] | Erro da estimativa U(−20%;+20%) por oferta e atributo, fixo na semana. | `docs/coordenacao/ECO-003-OFERTAS-EXTERNAS.md` |
| ECO-003-D103 | 13/12/2026 | Experimental [E] | Leitura do coordenador (A13): teste de oferta segue o GDD (3 dias, vaga única). Aberta a veto. | `docs/coordenacao/ECO-003-OFERTAS-EXTERNAS.md` |
| ECO-003-D104 | 14/12/2026 | Experimental [E] | Piso 40 nas peças fabricadas; exceção D54; complexidade livre; aberta A1. | `docs/coordenacao/ECO-003-QUALIDADE-FABRICADAS.md` |
| ECO-003-D105 | 14/12/2026 | Experimental [E] | Validade dos projetos: válidos até 31/jan; de fevereiro, novo desenvolvimento obrigatório sem substituição; peças físicas ficam; altera D53. | `docs/coordenacao/ECO-003-T4.md` |
| ECO-003-D106 | 14/12/2026 | Experimental [E] | Pagamento antecipado no início da temporada: 100% frete, 100% marketing, 50% pneus; depois só diferenças; concilia D37, D39, D43. | `docs/coordenacao/ECO-003-T4.md` |
| ECO-003-D107 | 14/12/2026 | Experimental [E] | Planejamento industrial: orçamento anual por necessidade (desenvolvimento, materiais, fabricação, reposição, testes), sem percentuais obrigatórios. | `docs/coordenacao/ECO-003-T4.md` |
| ECO-003-D108 | 14/12/2026 | Experimental [E] | Planejamento diário de necessidades de componentes (desgaste, quilometragem, estoque, trânsito, projetos, capacidade). | `docs/coordenacao/ECO-003-T4.md` |
| ECO-003-D109 | 14/12/2026 | Experimental [E] | Fabricar × comprar: revisão da D60 (custo por vida útil, desempenho, risco, prazo, capacidade, mudança regulamentar); sem bônus à fabricação. | `docs/coordenacao/ECO-003-T4.md` |
| ECO-003-D110 | 14/12/2026 | Experimental [E] | Prioridade de desenvolvimento: obrigatória sem projeto, adaptados, próximos GPs, baixa confiabilidade, baixo desempenho, melhorias. | `docs/coordenacao/ECO-003-T4.md` |
| ECO-003-D111 | 14/12/2026 | Experimental [E] | D104 sem exceção D10: novas peças fabricadas respeitam o piso 40; só a D54 permite abaixo; unidades iniciais preservadas. | `docs/coordenacao/ECO-003-T4.md` |
| ECO-003-D112 | 14/12/2026 | Experimental [E] | Instalações: IA avalia utilização, gargalos e demanda futura antes de ampliar; prioriza investimentos produtivos. | `docs/coordenacao/ECO-003-T4.md` |

## Política de alterações
Registrar ID, data, solicitação, motivo, regra anterior/nova, dependências, impacto em saves e testes, aprovação expressa do criador quando alterar escopo ou parâmetro aprovado, commit/PR e status. Decisão técnica delegada deve indicar premissas e teste, sem criar regra de produto oculta. Histórico não é apagado.

## Decisões expressas posteriores
Registradas no documento "FEM — Registro contínuo de decisões e pesquisa" e trazidas para cá por prevalecerem sobre o histórico.

| Data | Tema | Decisão | Substitui |
| --- | --- | --- | --- |
| 17/12/2026 | Nome do jogo | Motorsport Empire. Escolha encerrada | Nome de trabalho Fórmula 1000 e nome visual Fórmula Empire, mantidos como referência histórica |
| 17/12/2026 | Carreiras | Empire Formula é a primeira (Empire Bronze, Silver e Gold) e deve ser concluída e validada antes das demais. Futuras: Empire GT, Empire Endurance, Empire Touring, Empire Rally, Empire Truck e Empire Street Racing, sem ordem, versão ou data | — |
| 20/12/2026 | Plataforma | Android 13 (API 33) em diante, somente paisagem. Aplicação técnica no DEV-010 (D04-R, integrada na `main` em `9667a66`) | 029F.01 (Android 10) e o mínimo de API 29 do TEC-001 |

Não altera: identificador interno do preset (`Android Debug (Gradle, API 29)`, I26 do DEV-010), `config/name` do `project.godot`, pacote ou textos de interface. A troca do nome exibido no aplicativo depende de entrega própria, autorizada pelo criador.
