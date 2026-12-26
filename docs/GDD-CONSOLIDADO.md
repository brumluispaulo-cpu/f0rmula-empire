# Motorsport Empire — GDD consolidado

> [NOME-001](NOME-001.md) · 22/12/2026. **Motorsport Empire** é o jogo e a modalidade é **Fórmula Empire** em pt-BR e **Formula Empire** em inglês. Empire Bronze, Empire Silver e Empire Gold correspondem às categorias de entrada, intermediária e elite.
**Revisão 1.5.1 | 25/12/2026 | seção 13 (CONS-002) consolida as Rodadas 13–61 do registro contínuo (16–18/12/2026); prevalece sobre as §§1–10 onde divergirem; em divergência com as §§11 e 12, vale a decisão de data mais recente.** (1.5.1 corrige a 1.5.0 conforme o parecer de auditoria do PR nº 141.) Revisão anterior: **1.4.0 | 21/12/2026 | Linha de base 1.2.0 de 06/12/2026 mantida nas seções 1–10; seção 11 incorpora decisões do registro contínuo de 18–20/12/2026; seção 12 (CONS-001) incorpora decisões aprovadas que estavam fora do GDD. As seções 11 e 12 prevalecem onde divergirem das anteriores**

Este documento é a referência funcional de regras vigentes, derivada de [GDD-MESTRE.md](GDD-MESTRE.md) até F1000-032B. As decisões expressas e observações mais recentes prevalecem; o Mestre conserva a íntegra histórica. As equações complementares, catálogos e critérios técnicos detalhados são elaborados antes da entrega correspondente, sem modificar parâmetros aprovados. Não há implementação ou validação empírica nesta revisão. Os identificadores de categoria permanecem estáveis. Todos os valores monetários de referência são em dólares da primeira temporada.

## 1. Visão, universo e carreira (001–014, 030, 031A)
Manager de automobilismo estratégico, sem pilotagem direta. Jogador proprietário/diretor cria equipe na categoria de entrada; identidade personalizável (nome, país, cores, símbolo e pintura). Sede fixa sem vantagens ou custos geográficos. Dificuldade única, alta competitividade, sem rubberband. Temporadas ilimitadas, até cinco carreiras independentes; tutorial opcional. Não comprar/assumir outras equipes.
- 3 categorias, 16/14/12 equipes (42 incluindo jogador), 2 titulares e 1 reserva por equipe (84 vagas titulares, 42 reservas), dois carros permanentes por equipe. 24 GPs por categoria por temporada; campeonatos independentes de pilotos e construtores. Pontos de corrida 25/18/15/12/10/8/6/4/2/1; +1 pela volta mais rápida apenas se classificado. Classificação de abandonos quando percorridos pelo menos 90% da distância do vencedor.
- Pontos de acesso separados: 25 campeão, 15 vice, 5 terceiro, demais zero. Acumulam; 50 para habilitar promoção opcional, com vaga, capacidade financeira, instalações mínimas e caixa próprio livre de obrigações/compromissos imediatos de $5 mi para Empire Silver/$15 mi para Empire Gold (inflação); não usar novo empréstimo para reserva. Até uma troca por transição/temporada. Prioridade por pontos acumulados, melhor posição de construtores, pontos na última temporada, ID estável. Priorizar financeiramente inelegíveis para descida, senão último colocado; sem promoção elegível manter grid, ressalvadas regras financeiras. Vagas primeiro por equipe existente, depois nova se necessário. Ao subir/descer zerar pontos de acesso, preservar patrimônio/profissionais e encerrar somente contratos comerciais/fornecimento sem multa de rescisão; dívidas constituídas permanecem. Atributos técnicos dos engenheiros multiplicados por 0,8 nas duas transições. Não aplicar perda aos pilotos. Acertos financeiros e transições após final da temporada.
- Pré-temporada a partir de 1º de janeiro; campeonato março–dezembro; 48 circuitos permanentes fictícios, inspirados nos reais com traçados próprios, países/cidades reais e distribuição por continentes; calendários distintos com compartilhamento de pistas. Distância aproximada 305 km, exceções por circuito. Cada pista tem cinco setores, sem subdivisões internas; exigências próprias totalizam 100 pontos (potência/velocidade, aceleração, aerodinâmica, frenagem, aderência mecânica), clima geográfico/sazonal, mesma abrasividade. Corridas noturnas possíveis; sem adiamento/cancelamento, sem simular rotas de transporte. Só pilotos ganham experiência de pista. Relatório técnico pré-evento com características, histórico, clima e recomendações. Revisar calendário a cada cinco temporadas usando exclusivamente as pistas existentes. Regulamento inicial 1–5, anunciar mudança em 5 para 6, repetir a cada cinco; mudanças regulares só parâmetros de desempenho, não tecnologias/quotas. Peças incompatíveis não competem; novos projetos para adaptar, venda/estudo quando elegível.
- Turno gerencial três dias, interrompido por evento obrigatório; atividades progridem pelas horas simuladas transcorridas, inclusive em dias esportivos. Encerrar temporada: classificação, premiação, multas/bônus, envelhecimento, transições, novos contratos, abertura da nova temporada.
- Identidade autoral: nomes de equipes e pilotos inspirados nos reais, sem reproduzir identidade real; logotipos inspirados em referências mas originais e distintos; retratos estilizados sem pessoas reais identificáveis. O jogo Motorsport Empire tem como primeira modalidade a Fórmula Empire, com Empire Bronze, Empire Silver e Empire Gold. Carreiras futuras Empire GT, Empire Endurance, Empire Touring, Empire Rally, Empire Truck e Empire Street Racing, sem ordem, versão ou data, só após concluir e validar a Fórmula Empire. 15 investidores, 60 patrocinadores, 12 fornecedores de materiais, 5 fabricantes de peças por categoria (15), 3 fornecedores de pneus (1/categoria). História inicial resumida, nomes gerados por bibliotecas de nacionalidades; conteúdo delegado. Só ativos próprios/licenciados com registro de origem; nomes, marcas, circuitos e ativos verificados antes de publicar. Nenhuma licença presumida.

## 2. Economia e contratos (015, 029A–B/D, 031A)
Um investidor principal sem participação societária/dividendos; capital inicial integral, metas por posição de construtores. Sete espaços de patrocinadores (principal, asa dianteira, traseira, sidepods ambos como um, cobertura, uniformes, capacetes). Um contrato por espaço. Propostas aceitas/recusadas sem contraproposta; contratos 1–5 temporadas, fornecedores de materiais anuais. Ofertas anuais ou mensais, variam com reputação/metas/duração/resultados. Multa por 1/2/3/4/5/6+ posições abaixo da meta: 5/10/20/30/40/50% do valor anual; bônus 5% por posição acima até 25%; liquidar fim da temporada. Valores de contratos vigentes fixos; inflação anual 3% em novas ofertas, preços, salários de referência e teto. Sem impostos.
| Perfil | Empire Bronze | Empire Silver | Empire Gold |
| --- | ---: | ---: | ---: |
| Conservador | 10.000.000 | 30.000.000 | 80.000.000 |
| Moderado | 15.000.000 | 45.000.000 | 120.000.000 |
| Competitivo | 20.000.000 | 60.000.000 | 160.000.000 |
| Ambicioso | 25.000.000 | 75.000.000 | 200.000.000 |
| Elite | 30.000.000 | 90.000.000 | 240.000.000 |
### Metas de construtores
| Perfil | Empire Bronze (16 equipes) | Empire Silver (14) | Empire Gold (12) |
| --- | ---: | ---: | ---: |
| Conservador | 12º | 11º | 9º |
| Moderado | 9º | 8º | 7º |
| Competitivo | 6º | 5º | 5º |
| Ambicioso | 3º | 3º | 2º |
| Elite | 1º | 1º | 1º |
### Receitas, prêmios, custos e teto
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
Premiações por piloto classificado creditadas após resultado oficial; prêmio de construtores linear entre campeão e último, transmissão integral no começo da temporada. Operação por GP inclui logística e pneus. Saldo de caixa passa de ano, margem de teto não. Teto inclui desenvolvimento/fabricação/engenharia/operação e salários de engenharia/fabricação/operação, logística/pneus; instalações (construção/melhorias/manutenção), pilotos e demais setores fora. Projeto do próximo ano conta no ano da despesa. Reservar margem para compromissos/despesas regulamentadas obrigatórias; bloquear gasto que exceda caixa livre ou margem. Relatórios de caixa, receitas, despesas, patrimônio, dívidas e projeções; alertas de vencimento, risco, multas e teto.
- Empréstimo: 1% mensal saldo devedor, parcelas fixas 12/24/36 meses, vários simultâneos, dívida agregada <=30% das receitas contratuais garantidas anuais; excluir empréstimos e receitas incertas, avaliar reputação e capacidade. Quitação antecipada reduz juros futuros; sem garantia por ativo.
- Insolvência inicia quando obrigação vencida não paga; 90 dias para regularizar. Na entrada, jogador encerra carreira se não recuperar. Nas categorias superiores priorizar rebaixamento financeiro no encerramento se houver recuperação viável e substituto elegível; se inviável game over. IA sem falência definitiva; recuperação supervisionada, reestruturação, redução de gastos e venda permitida, sem capital gratuito. Resolver casos de expiração antes de virada anual na especificação.
- Reputação inicial 10; índice 0–100; multiplicador comercial 0,75+0,005R. Faixas e eventos:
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

## 3. Empresa, infraestrutura e funcionários (016, 018F, 020, 029B)
14 tipos físicos em oito grupos: sede, fábrica, sete centros especializados (aero: asas/assoalho; carroceria: sidepods/cobertura; potência: motor/turbo/escapamento; híbrido: ERS; transmissão: câmbio; chassi/suspensões; auxiliares: freios/radiadores), túnel, supercomputador, almoxarifado, garagem, treinamento. Instalações próprias, até nível 10 salvo almoxarifado até 5. Sem teto por categoria. Sede/fábrica/garagem/almoxarifado mínimos 1/2/3 conforme categoria. Criação inicial paga instalações escolhidas e disponibiliza imediatamente; permitir montagem antes de calendário, sem desenvolvimento/testes gratuitos antes de iniciá-lo. Construção/melhoria simultânea, integralmente paga no início; melhorias mantêm nível anterior operacional. Manutenção mensal base × nível; venda 60% investimento acumulado corrigido pela inflação, proibida se obrigatória ou atividade em andamento; cancelamento recupera 50% do investimento não executado.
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

| Função | Inicial | Intermediário | Especialista |
| --- | ---: | ---: | ---: |
| Engenheiro | 4.000 | 10.000 | 25.000 |
| Técnico de fabricação | 2.500 | 6.000 | 12.000 |
| Mecânico | 2.500 | 6.000 | 12.000 |
| Engenheiro de corrida | 5.000 | 12.000 | 30.000 |
| Administrativo | 2.000 | 4.000 | 8.000 |
| Comercial | 3.000 | 7.000 | 15.000 |
| Desenvolvimento de pilotos | 3.000 | 8.000 | 18.000 |


### Capacidades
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
Sede quatro funcionários por nível (admin/comercial compartilhado), fábrica três por nível, garagem seis por nível (operação esportiva), treinamento dois por nível máximo oito; jovens financiados máximo quatro. Almoxarifado 145 vagas por nível, máximo 725. Serviços simultâneos da garagem 1/3/4/5 nos níveis 1–3/4–6/7–9/10. Supercomputador 7 testes internos por nível/ano e túnel 2, sujeitos à quota comum; um simultâneo por instalação. Teste externo após esgotar capacidade interna, dentro da quota. Centro/fábrica afetam capacidade, não qualidade/prazo diretamente. Sem filas de projetos/fabricação/manutenção.
- Seis departamentos: engenharia, fabricação, operação esportiva, administração, comercial, desenvolvimento de pilotos. Contratar por setor, alocar automaticamente conforme competência e disponibilidade; fabricação também realiza montagem/manutenção, sem duplicar disponibilidade. Engenheiros generalistas/especialistas. Nome, idade, salário, atributos 0–100 e histórico individual; sem nível geral, moral/satisfação. Evolução por trabalho/estudo/treino, envelhecimento/aposentadoria, novos profissionais. Contratos 1–5 temporadas; cinco faixas salariais (interpolar referências inicial/intermediário/especialista), habilidades equivalentes têm mesma referência entre categorias, ofertas variáveis. Folha dia 1, proporcional quando necessário. Rescisão 25% salários restantes; livres sem taxa, contratar rival pagando multa à equipe anterior. Escolha entre ofertas por salário, duração, reputação, não simplesmente maior salário. Não ocupar profissional em atividades incompatíveis.

## 4. Pilotos e formação (017, 029D, 031B)
16 atributos 0–100 sem nota geral: velocidade, classificação, consistência, ultrapassagem, defesa, frenagem, reflexos, controle de pneus, gestão de combustível, gestão de energia, chuva, resistência física, concentração, feedback técnico, adaptabilidade, aprendizado. Potencial individual por atributo estimado com incerteza até cinco pontos; evolução não excede potencial, ganhos graduais por atividade/treinamento/aprendizado e limites etários. Declínio físico a partir de 33 anos, 1–3 pontos/ano; aposentadoria provável crescente após 35 conforme idade/desempenho, sem idade máxima obrigatória. Mínimo 18 anos em categoria principal. Contratos 1–5 temporadas, aceitar/recusar, rescisão 25% dos salários restantes; contratação rival paga multa. Salário mensal e bônus por resultado oficial; posições de pódio não cumulativas. Reserva referência 40% equivalente titular; sem alternância durante evento, substitui antes do primeiro treino e assume quota do assento, autorizado em pré-temporada.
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


Experiência por circuito preservada 0–100, base treino +2, classificação +1, corrida +4, teste +3, vezes 0,75+0,005×aprendizado. Adaptação 0–100 cresce com uso, diminui parcialmente com alterações relevantes; conhecimento do acerto separado, cresce por voltas válidas e feedback. Fadiga separada dos atributos; recuperação progressiva. Sem personalidade, moral, lesões ou mortes.
- Academia de 16–23 anos, categorias juvenis estatísticas, financiar até um por nível do centro e quatro no máximo; $15 mil/mês por jovem; prioridade de contratação, compensação de transferência 150% do investimento acumulado, até três atributos prioritários; aos 24 encerrar financiamento e disponibilizar contratação profissional. Gerar profissionais fictícios anualmente; estimativas de atributos de adversários por observação/histórico.

## 5. Engenharia e regulamentação técnica (005–007, 018, 029C/E.1, 031B)
15 tipos de componentes; 13 na entrada sem turbo/ERS. 77 atributos específicos:
| Componente | Atributos |
| --- | --- |
| Asa dianteira (5) | Pressão aerodinâmica em baixa, média e alta velocidade (três atributos separados); eficiência aerodinâmica; arrasto aerodinâmico |
| Asa traseira (6) | Pressão aerodinâmica em baixa, média e alta velocidade (três atributos separados); estabilidade traseira; eficiência aerodinâmica; arrasto aerodinâmico |
| Assoalho (6) | Eficiência do efeito solo; pressão aerodinâmica em média e alta velocidade (dois atributos separados); estabilidade aerodinâmica; eficiência do difusor; arrasto aerodinâmico |
| Sidepods (4) | Eficiência de refrigeração; direcionamento do fluxo de ar; eficiência aerodinâmica; arrasto aerodinâmico |
| Cobertura do motor (4) | Dissipação térmica; direcionamento do fluxo traseiro; eficiência aerodinâmica; arrasto aerodinâmico |

| Componente | Atributos |
| --- | --- |
| Motor (7) | Potência máxima (cv); torque máximo (Nm); rotação máxima (RPM); eficiência de combustível (0–100); resposta do acelerador (0–100); resistência térmica (0–100); geração de calor (0–100) |
| ERS e bateria (7) | Potência elétrica máxima (kW); capacidade de armazenamento (kWh); potência de recuperação (kW); eficiência de recuperação (0–100); eficiência de descarga (0–100); resistência térmica (0–100); geração de calor (0–100) |
| Turbo (5) | Pressão de sobrealimentação (bar); eficiência de compressão (0–100); tempo de resposta (ms); resistência térmica (0–100); geração de calor (0–100) |
| Câmbio (6) | Tempo de troca de marcha (ms); eficiência de transmissão (0–100); capacidade máxima de torque (Nm); precisão das trocas (0–100); resistência térmica (0–100); geração de calor (0–100) |
| Escapamento (4) | Eficiência do fluxo de gases (0–100); contrapressão (0–100); dissipação térmica (0–100); resistência térmica (0–100) |

| Componente | Atributos |
| --- | --- |
| Chassi (3) | Distribuição de peso; estabilidade estrutural; absorção de vibrações |
| Suspensão dianteira (6) | Aderência mecânica; estabilidade em frenagens; precisão de direção; absorção de irregularidades; conservação dos pneus; controle da altura dianteira |
| Suspensão traseira (6) | Aderência mecânica; eficiência de tração; estabilidade traseira; absorção de irregularidades; conservação dos pneus; controle da altura traseira |
| Freios (4) | Eficiência de frenagem; precisão de frenagem; resistência térmica; geração de calor |
| Radiadores (4) | Eficiência de refrigeração; capacidade de dissipação térmica; eficiência de circulação; resistência térmica |

Comuns: confiabilidade 0–100 (risco), durabilidade 0–100 (desgaste), peso kg, condição 0–100%, complexidade 0–100 (tempo/custo), custo individual, km; ano/código/revisão do projeto e ID permanente da unidade (UI modelo/versão). Sem qualidade construtiva, geração tecnológica ou nota geral. Atributos qualitativos 0–100, físicos em unidades reais. Contribuições independentes, sem índice/bônus de compatibilidade; menor arrasto é melhor, tradeoffs. Vento, altura e ângulos afetam aero; sidepods/cobertura contribuem para refrigeração. Geometria low-poly evolui. Distribuição de peso, rigidez, relações de marcha e RPM fixos pelo desenvolvimento; sem aerodinâmica ativa, peso mínimo ou lastro. Massa = componentes + estruturas fixas + piloto + combustível. Uma temperatura geral de unidade de potência; sobrecarga térmica abstrata dos freios, sem temperatura de freios.
| Parâmetro | Empire Bronze | Empire Silver | Empire Gold |
| --- | --- | --- | --- |
| Motor | 4 cilindros aspirado 2.0 L | V6 turbo 2.5 L | V8 turbo 2.4 L |
| Potência de referência (cv) | 450 | 700 | 1000 |
| Marchas | 6 | 7 | 8 |
| ERS | Ausente | Básico | Avançado |
| Potência elétrica de referência (kW) | Não aplicável | 75 | 150 |
| Teto anual de referência ($) | 25.000.000 | 75.000.000 | 200.000.000 |

| Componente | Empire Bronze | Empire Silver | Empire Gold |
| --- | --- | --- | --- |
| Motor | 5 | 5 | 4 |
| Turbo | Não aplicável | 5 | 4 |
| ERS/bateria | Não aplicável | 5 | 4 |
| Câmbio | 6 | 5 | 4 |
| Escapamento | 8 | 8 | 8 |
| Chassi | 4 | 4 | 4 |
| Demais componentes | Sem limite | Sem limite | Sem limite |

| Recurso | Empire Bronze | Empire Silver | Empire Gold |
| --- | --- | --- | --- |
| Supercomputador | 50 | 60 | 70 |
| Túnel de vento | 10 | 15 | 20 |
| Teste de pista na pré-temporada | 5 | 5 | 5 |
Máximos combustão 500/800/1150 cv; elétrico —/100/200 kW; bateria —/5/10 kWh. Quotas de peças por assento/temporada contam primeira sessão oficial, reparo não conta, reserva herda quota, testes exclusivamente pré-temporada não contam. Emergência acima da quota permitida com largada fundo do grid, uma penalidade por corrida; demais limites obrigatórios e liberação automática. Versão ativa por carro e componente, atualização gradual definitiva, retorno apenas emergência sem unidade operacional atual, pode permanecer até fim da temporada. Não alternar por pista.
- Pesquisa exige centro habilitado. Um desenvolvimento entrega projeto e primeira unidade, pagar desenvolvimento + fabricação + materiais em etapas; reproduções somente fabricação + materiais; testes opcionais, revisão antes da fabricação. Biblioteca reproduzível atual e próxima temporada, peças destinadas ao próximo ano não competem antecipadamente, antigas apenas venda/estudo; histórico preservado e XP não perdido por obsolescência. Lotes somente capacidade imediata. Sem centro, comprar peças externas; normalmente inferiores ao potencial próprio, não garantia. Estudo somente próprias, inclusive usadas/danificadas, consumo definitivo sem materiais recuperados. Nenhuma venda/licença de projetos. Prioridades livres total 100 pontos entre atributos elegíveis, até todos em um; não priorizados podem evoluir ou piorar. Estimativa antes da fabricação, valor real depois.
- Potencial técnico: engenheiros 40%, materiais 25%, conhecimento projeto 15%, modalidade 10%, variabilidade 10%; ganho decresce perto do limite; rápido/normal/prolongado potencial 75/100/125%, prazos 60/100/160%, custo dev 80/100/150%; não duplicar efeito de modalidade. Variação relativa de unidade até 3% por materiais/profissionais, ajustar limites regulamentares. Equipe 1–5 engenheiros, redução-base de prazo 0/12/20/26/30% conforme contribuição, máximo 30%; fabricação ±20% por profissionais/complexidade. Revisão após testes 20% custo-base e 25% prazo-base. Testes elevam precisão por nível e competência, sem garantir melhoria; túnel só carro completo, SC componente/integrado, sem bancada de motor.
### Custos, prazos e testes
| Classe | Preço unitário |
| --- | ---: |
| Desconhecido | 5.000 |
| Baixa | 8.000 |
| Média | 15.000 |
| Alta | 25.000 |
| Muito alta | 40.000 |
| Raro | 70.000 |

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

| Teste | Empire Bronze | Empire Silver | Empire Gold |
| --- | ---: | ---: | ---: |
| Supercomputador próprio | 10.000 | 30.000 | 80.000 |
| Supercomputador externo | 25.000 | 75.000 | 200.000 |
| Túnel de vento próprio | 20.000 | 60.000 | 160.000 |
| Túnel de vento externo | 50.000 | 150.000 | 400.000 |
| Pista | 40.000 | 120.000 | 320.000 |
Custos dev/fabricação ×1/3/8 por categoria, materiais separados e preços iguais entre categorias. Prazos-base iguais; controle em horas. Pagar integralmente no início de cada etapa; cancelamento dev 50% da parcela não executada, fabricação 50% custo não executado e materiais não utilizados (arredondar unidades recuperadas para baixo). Testes SC/túnel 3 dias; cinco testes de pista de 1 dia por equipe, dois carros permitidos, normal desgaste e falhas, sem acidentes. Cada teste cinco jogos de pneus por carro, seleção livre. Materiais desconhecidos análise $5.000/unidade, 3 dias, revela qualidade definitiva; uso sem análise permitido.
### Experiência e produtividade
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
Estudo dura 50% do prazo-base dev, sem custo adicional; XP distribuído por contribuição e atributos relevantes; redução de retorno de venda e XP de estudo de peça de ano encerrado 30% primeiro, 40% segundo, 50% terceiro em diante, não cumulativa.

## 6. Materiais, estoque e garagem (019–020, 029C, 031A/B)
Qualidade interna baixa 20, média 45, alta 65, muito alta 85, rara 100. Desconhecido: baixa 40%, média 30%, alta 20%, muito alta 9%, rara 1%. Mistura por média ponderada pelas unidades como um fator de potencial, sem garantia. Um fornecedor principal, contratos anuais entrega e pagamento integral início do ano, ofertas quantidades/qualidades conforme reputação/valor, até 20% abaixo mercado. Mercado mensal de preço fixo por classe corrigido pela inflação, compra avulsa imediata; raro limitado a ofertas especiais/contratos; sem vencimento, preservar na promoção. Vender materiais 70% preço de mercado. Cada unidade de material ou peça em estoque ocupa vaga; peças montadas não ocupam. Debitar todos materiais ao iniciar fabricação; receitas não são salvas para reutilização automática, escolher mistura por produção. Reservar capacidade de produtos em fabricação e peças retiradas; bloquear excedentes; entrega contratual excedente aguarda espaço, sem descarte automático. Alertas mínimos/máximos/reservas; relatório só quantidade atual.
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
- Fabricantes externos categoria-específicos, compras individuais sem contrato obrigatório, atributos reais visíveis, preço referência 150% de fabricação equivalente + materiais médios, variando por atributos; compra imediata inicial. Base externa de revenda/reparo é custo equivalente (não preço de compra). Venda de peça 60% custo fab+materiais × condição, com desvalorização por antiguidade; estudar próprias somente.
- Dois carros permanentes, escolher peças manualmente, autorizar substituições, transferir respeitando versão/condição/quota. Montagem e troca sem custo extra (folha), prazos da tabela 029E.1 acima, ±20% por habilidade; manutenção preventiva recomendada mas jogador decide. Reparar motor, turbo, câmbio, suspensões dianteira/traseira, radiador apenas; no máximo duas vezes/unidade, recuperação de 15–20% da condição perdida por competência, perda permanente 5 pontos confiabilidade; custo 25% base fabricação+materiais, prazo 50% fabricação mínimo 1 dia. Peça zerada inutilizável, estudo se própria. Carro incompleto/incompatível não participa; validação automática antes de sessões. Substituições entre sessões respeitam tempo, estoque, regras; após classificação bloquear alterações de desempenho, somente troca emergencial regulamentar/segurança. Cinco ajustes de 0–100 passo 5: asas dianteira/traseira, altura geral, distribuição frenagem e abertura refrigeração. Salvar por piloto/pista; recomendações de pilotos/engenheiros. Durante corrida só estratégia e paradas regulamentares. Dados dos dois carros separados, relatório manutenção apenas condição atual.
### Vida útil e condição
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


Vida teórica = base × (0,5+durabilidade/100). Condição inicial 100%; perda incremental normal = 100×distância/vida teórica, modulada por uso, condições, temperatura e danos. Reparações preservadas no estado; não recalcular condição só pela quilometragem. Desgaste normal não reduz desempenho até falha, exceto pneus; danos/falhas parciais e totais afetam desempenho. Diagnóstico peça/tipo/consequência. Probabilidades por distância/tempo, não FPS.

## 7. Sessões e corrida (021–024, 029E.2, 031B)
| Dia | Horário local | Atividade |
| --- | --- | --- |
| Quinta-feira | 09:00 | Preparação |
| Sexta-feira | 11:00 | Treino livre 1 (35 min) |
| Sexta-feira | 15:00 | Treino livre 2 (35 min) |
| Sábado | 14:00 | Classificação Q1/Q2/Q3 |
| Domingo | 14:00 | Corrida |
Q1 32/28/24 pilotos, Q2 22/20/18, Q3 10; 18/15/12 min. Sem sprint. Treinos e quali em tempo real pausável, acelerar 1/2/4/8x ou delegar separadamente, três programas (acerto, quali, corrida). Alterar acerto nos boxes em treino; selecionar combustível, programa e jogos; quali saída/pneus/combustível/tentativa de volta rápida, tráfego interfere, completar volta iniciada antes de zerar cronômetro. Sem tempo válido largar atrás se elegível; aplicar penalidades de grid após quali. Sem limite numérico de voltas além de duração/recursos/condição. Desgaste normal e falhas, sem acidentes em pré-temporada/treinos/quali. Dados por volta/5 setores, recomendações.
- Motor contínuo passo fixo 0,5 s simulado; pesos internos componentes 50%, piloto 25%, acerto 10%, estratégia 10%, experiência/adaptação 5%, modulados por condições reais. Variação até 1% por volta reduzida por consistência. Largada reflexos/tração/pneus/pista. Controles independentes 5 níveis de agressividade, pneus, combustível e ERS (quando aplicável), comandos imediatos, pausa e delegação. Corrida 2D superior, 5 setores, boxes e sentido, pontos coloridos/número, zoom; posições, gaps, tempos, pneus, combustível, energia e ocorrências; destacar só volta mais rápida geral. Ordens trocar/manter/liberar disputa, execução automática quando válidas; retardatários facilitam passagem.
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
- Pneus: 10 jogos secos escolhidos antes do primeiro treino, 4 intermediários, 3 chuva por piloto/evento, custo incluído GP; reutilizar no evento, descartar no fim, sem devolver entre sessões, quatro pneus mesmo composto; usar dois secos distintos salvo uso de intermediário/chuva; temperatura/condição por eixo, aquecimento gradual, sem pressão. Secos ideal macio 100%, médio 98,5%, duro 97%; desgaste progressivo mais forte abaixo 30%, furos risco maior abaixo 20% ou danos. Multiplicadores uso 70/85/100/120/145%, combinar agressividade e condições sem duplicidade.
- Combustível: tanque 90/110/130 L, consumo normal 24/30/35 L/100 km, modos 80/90/100/110/118%; densidade 0,75 kg/L, massa afeta aceleração/frenagem/ritmo; definir carga inicial, autonomia/saldo previsto, sem reabastecimento, zero abandono. ERS bateria 100% largada, níveis 0/25/50/75/100% potência disponível, recuperação automática por frenagem/atributos/eficiência, limites carga/potência, bateria vazia só combustão até recarga. Temperatura geral 90–110 °C, acima efeitos progressivos de superaquecimento.
- Ultrapassagem automática elegível até 1 s atrás, estratégia agressiva/conservadora e perfil separado de controles; até 15 s, uma vez por volta, termina ao passar/perder elegibilidade/recursos; retorno automático. Entrada até 3% potência adicional combustão dentro teto, categorias híbridas apenas potência ERS adicional disponível. Probabilidade diferença ritmo, ataque/defesa/dificuldade setor; defesa automática, qualquer setor; sem vácuo; ar sujo -2% uma única vez até 1 s. Erros dependem concentração/consistência/agressividade/fadiga/clima, perda tempo/posição/desgaste/colisões.
- Água global 0–100%, previsão exata 15/30/60 min, asfalto temperatura dinâmica, secagem clima/temperatura/passagem, sem emborrachamento. Referências secos <20%, intermediário 20–65%, chuva >65%, transição gradual. Fadiga 0–100, perda progressiva conforme tabela, esforço/clima/pista/resistência; recuperação conservadora e entre sessões.
- Pit stops planejados e alteráveis, jogador confirma cada parada, pausa automática configurável, IA decide se delegada. Somente quatro pneus e asa dianteira; segundo carro aguarda atendimento, erros por mecânicos; limite 80 km/h. Penalidades de tempo cumprir antes de serviço ou acrescentar ao tempo final. Bandeiras verde, amarela (proibido ultrapassar setor), azul, vermelha (interrupção temporária/relargada atrás SC ordem oficial), preta (DSQ), quadriculada; SC agrupa, voltas contam, VSC preserva gaps aproximadamente; boxes abertos sob ambos. Direção automática. Colisões leves/múltiplas e danos individuais, sem categoria colisão grave, lesões/mortes ou abandono automático por colisão; abandono se carro inoperável, combustível zero/falha total. Sem track limits. Desempate pela precisão interna de tempos.
| Ocorrência | Penalidade |
| --- | --- |
| Excesso de velocidade nos boxes | 5 segundos |
| Largada antecipada | 5 segundos |
| Colisão com responsabilidade | 5 ou 10 segundos |
| Ultrapassagem sob bandeira amarela | 10 segundos |
| Saída insegura dos boxes | 5 segundos |
| Descumprimento da regra de compostos | Desclassificação |
| Exceder quota de componentes | Final do grid, uma penalidade por corrida |
### Alertas
| Indicador | Atenção | Crítico |
| --- | --- | --- |
| Condição dos pneus | 30% | 15% |
| Condição dos componentes | 30% | 10% |

| Fadiga | 60% | 80% |
| Temperatura geral de potência | acima de 110 °C | acima de 120 °C |
| Bateria | 20% | 5% |
| Combustível | reserva projetada inferior a 3 L | projeção de combustível insuficiente |


Recomendações textuais de engenheiros não executam mudanças quando jogador controla. Relatório pós-prova resultado, tempos, setores, estratégia, paradas, incidentes, penalidades e abandonos.

## 8. IA e mundo (025, 031A)
Simulação detalhada apenas categoria do jogador; outras duas resultados estatísticos, preservam dados internos de mercado/transição/histórico, sem telas específicas. Ao mudar ativar detalhe a partir do estado agregado existente, não recriar equipes. Perfis inovadora, conservadora, agressiva, formadora, comercial, equilibrada; podem mudar com situação e resultados. Decisões administrativas mensais, execução de compromissos/eventos/estratégias nas datas necessárias. Mesmas regras e recursos, projetos individuais, estoque/material agregado por orçamento/capacidade (sem recursos ilimitados), instalações e mercado comuns, contratação/academia, concorrência e contratos, financiamento/recuperação; nunca falência definitiva rival. Estratégia dinâmica com recursos/clima, reação somente a dados observáveis, decisões imperfeitas por competência, mesmas ordens; sem manipular ritmo para aproximar jogador. Preservar identidade e histórico. Visibilidade pública nome/identidade/resultados/títulos/pilotos/funcionários/níveis de instalações/pneus em corrida; estimativas atributos e finanças, projetos/estratégia futura ocultos. Análises de adversários só resultados, sem comparação técnica.

## 9. Interface, relatórios e continuidade (026–028, 031A)
Menu inicial Continuar carreira, Nova carreira, Carregar partida, Configurações, Tutorial, Créditos. Oito menus internos: Início (dashboard/calendário/notificações), Empresa (finanças/instalações/contratos), Pessoas (funcionários/pilotos/jovens), Engenharia (desenvolvimento/testes/fabricação/almoxarifado), Garagem (montagem/acerto/manutenção), Mercado (materiais/peças/contratação), Competição (sessões/campeonato), Análises (relatórios essenciais/histórico). Dashboard finanças/campeonato/próximo evento/acesso/pendências. Menu lateral largo e compacto em telas menores, paisagem prioritária. Tema escuro fundo #111827, painel #1f2937, destaque #2563eb, texto #e2e8f0, positivo #16a34a, crítico #dc2626. Textos/símbolos além de cor. 3D modular low-poly carro/componentes câmera fixa, pintura predefinida personalizável, biblioteca símbolos sem importação, retratos reutilizáveis. Corrida 2D controles em várias telas, animações mínimas, comunicação textual, sons motores categoria/UI/alertas, sem música. PT-BR/EN, tamanho texto 3 opções, volumes separados, 30/60 FPS qualidade única, sem modo bateria, notificações internas prioritárias.
- Análises quatro módulos: esportivo; engenharia; empresarial; campeonato/histórico. Só atributos individuais componentes, sem nota/indicadores derivados/comparação adversários ou pilotos; sugerir deficiências/prioridades, comparar acertos e versões. Telemetria volta/setor (não segundo), temperatura/condição pneus eixos, combustível/consumo/autonomia, ERS carga/consumo/recuperação, piloto ritmo/fadiga/erros/ultrapassagens/setores, condição de peças, temperatura geral e falhas; estratégia compostos/paradas/stints. Financeiro mensal, projetos custos/prazos/testes/produtividade/atributos; funcionários atividades/tempo/XP; instalações nível/capacidade/uso/manutenção. Recordes vitórias/poles/pódios/voltas rápidas/títulos/pontos, melhor volta por categoria/pista. Filtros temporada, tabelas/gráficos ordenáveis, sem exportar, relatórios sob demanda, estoque e manutenção só estado atual.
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
- Offline, sem cadastro/servidor/coleta de dados/telemetria externa; 5 carreiras, autosave só após corrida, manual fora de sessões ativas (inclusive pausa não autoriza). Pausar em segundo plano, fechamento recupera último save válido, sem reiniciar corrida em andamento, duas cópias além principal, sem importação/exportação/nuvem. Estado aleatório preservado; compatibilidade por migrações, aviso se incompatível; confirmar exclusão, vendas/demissões/cancelamentos irreversíveis. Tutorial opcional interativo repetível; mudança de idioma sem perda de progresso.

## 10. Arquitetura, testes e entregas (029F, 031B/C, 032)
Godot 4 estável/GDScript/Compatibility; apresentação, controladores, domínio e persistência separados. JSON versionado, saves compactados transacionais com verificação, IDs estáveis, dinheiro inteiro em unidades mínimas, demais atributos precisão decimal; RNG determinístico com estado persistido; tarefas pesadas fora UI quando necessário sem perder ordem. Modelos GLB/glTF, traçados vetoriais 2D de cinco setores, UI reutilizável tema centralizado, traduções separadas. Dependências mínimas com licenças/versionamento, CI/testes sem gráficos, APK por versão/teste necessário, SemVer separado do GDD, branch principal protegida e branches por entrega/revisão. Pastas: docs,data,assets,core,simulation,modules,ui,localization,persistence,tests,tools,.github.
- Android mínimo 13 (API 33), somente orientação paisagem (decisão expressa de 20/12/2026; substitui o mínimo Android 10 do 029F.01), 4 GB aparelho, metas APK <=250 MB, RAM jogo <=600 MB normal, 30 FPS estáveis/60 opcionais, iniciar <=5 s, carregar <=3 s, salvar <=2 s, avançar 3 dias <=3 s, corrida delegada <=5 s, carreira 30 temporadas com cópias <=50 MB. Não reduzir precisão 0,5 s por hardware, desacelerar visual se preciso; mesmo motor em delegação. Testes 1/5/10/30/100 temporadas, >=100 simulações completas, sementes reproduzíveis, 5 perfis (inexperiente, conservador, intermediário, experiente, especialista), cinco investidores viáveis no início sem garantia de sucesso, 3 faixas Android, bateria/aquecimento 30/60 min, interrupções/corrupção/duas cópias. Critérios: sem vantagem artificial, peças regulamentares, conservação recursos, independência FPS, equivalência delegada/assistida com decisões iguais, saves resistentes, grids fixos, offline, atributos limitados, memória controlada. Testar extremos/divisão por zero/valores inválidos; centralizar parâmetros. Ajustes de parâmetros e escopo só com aprovação do criador. Testes/auditoria por entrega, falhas críticas corrigidas antes de dependentes, aprovação de versão antes liberação.
- Design aprovado, planejamento em cinco grandes versões conforme [PLANO-DE-DESENVOLVIMENTO.md](PLANO-DE-DESENVOLVIMENTO.md); especificação por módulo antes de implementar. Conteúdo futuro visível bloqueado, não mascarar incompletude. [REGISTRO-DE-DECISOES.md](REGISTRO-DE-DECISOES.md) rastreia fonte histórica. Equações, dados físicos, catálogos, ferramentas, infraestrutura CI/proteção de branch e validação real ainda precisam de execução; detalhes técnicos delegados não são autorização para alterar regra aprovada. Quando faltar parâmetro, documentar e resolver antes do módulo afetado; não implementar suposição silenciosa.

## 11. Atualizações do registro contínuo (Rodadas 62–87, 18–20/12/2026)
A decisão de plataforma da Rodada 87 (Android 13 / API 33, só paisagem) é tratada em PR documental próprio; até a integração dele vale a D04-R da especificação DEV-010, integrada em `9667a66`.

Origem: documento "FEM — Registro contínuo de decisões e pesquisa" (Google Docs, id 10rY-gCtASQM5YhTPZJ6BdX3ceU5ffDZjBO2oLSPgtMA), rodadas aprovadas expressamente pelo criador. Onde esta seção diverge das seções 1–10, prevalece esta seção; o histórico das seções 1–10, do GDD-MESTRE e do REGISTRO-DE-DECISOES é preservado. Marcação: **[D]** decisão de design; **[E]** parâmetro ou variante experimental, sujeito à simulação e ao balanceamento, sem promoção automática. Mesmas regras e informações para jogador e IA em todos os itens.

### 11.1 Primeira unidade, cancelamento e fila
- **[E] Primeira unidade (62.1 revisada, D137–D140).** Variante de teste, separada da base de G223/L260. Projeto novo com n ≥ 1 unidades = desenvolvimento ajustado + (n − 1) taxas de fabricação + materiais de n unidades; reprodução = n taxas + materiais. A primeira unidade é construída num posto da fábrica, com 50% do prazo normal de fabricação adicionado ao desenvolvimento, sem taxa de fabricação própria e sem duplicação em revisão ou adaptação. Material próprio entra no custo econômico uma vez, sem novo pagamento. A prévia do projeto mostra os pagamentos por etapa e distingue material disponível, a reservar e a adquirir; o material é adquirido ou reservado na abertura do projeto e consumido uma única vez na construção. Exemplo de controle: duas asas Empire Bronze por $ 130 mil; com materiais quitados, restam $ 70 mil a pagar.
- **[D] Cancelamento (L260, 62.3, 62.4).** Fabricação: devolve 50% do custo pago não executado e piso de 50% dos materiais não usados. Desenvolvimento: 50% da parcela não executada. Projeto antes da construção da primeira unidade: libera 100% da reserva física intocada, sem estornar compra, e devolve 0,50 × taxa de projeto × horas de projeto restantes / horas de projeto totais. Durante a construção: devolve $ 0 em dinheiro e piso de 50% do material não utilizado. Cancelar a construção cancela o projeto, sem versão nem unidade, preservando histórico e liberando o posto. Controle: projeto de $ 50 mil (9 dias + 1 de construção) cancelado no dia 4,5 devolve $ 12.500; durante a construção devolve $ 0.
- **[D] Capacidade (D62, 62.5).** Fábrica única; capacidade = 2 × nível + 2 postos (4 a 22), compartilhada entre os dois carros, reserva e próxima temporada. Cada unidade ativa ocupa um posto até conclusão ou cancelamento. **[E]** 62.5 mantém os números para teste, sem comprovar suficiência em todos os picos; critério: nenhuma ausência em GP ou versão inferior cuja causa única seja falta de posto; medir espera por posto, atrasos, ocupação por período e retorno da ampliação.
- **[D] Prévia (62.2).** Estados distintos: prévia (consulta, não cria ordem nem reserva), pedido confirmado na fila e ordem iniciada. Classifica cada unidade em começa agora, aguarda ou impedida; mostra a primeira restrição na ordem projeto → caixa → teto → antecipação → materiais → almoxarifado → profissionais → posto; prevê o primeiro instante em que todos os requisitos coincidem (liberação_k = k-ésimo menor término em andamento); mostra destino, tipos faltantes e GP previsto; oferece ajuste de quantidade antes de confirmar; revalida na confirmação, sem início parcial não confirmado.
- **[D] Fila de fabricação (Fila V1 de 18/12 e 85).** Pedidos podem ser confirmados na fila com todos os postos ocupados; o próximo começa automaticamente quando houver posto livre e todos os requisitos forem revalidados no início; ordem reorganizável antes do início; fabricação em andamento não pausa, só cancela; temporada atual e próxima compartilham fila e capacidade; a interface mostra impedimentos. O pedido aguardando **não reserva caixa nem materiais**; cobrança e consumo só no início; sair da fila é gratuito; 62.3/62.4 valem só após o início da etapa. Limite de pedidos aguardando = capacidade, **adicional** às unidades ativas (nível 1: 4 em produção + até 4 aguardando; nível 3: 8 + 8). A regra de "lotes somente capacidade imediata" (G223) não veta a fila. A reserva do projeto aberto (62.1/D138) não é a entrada na fila (85.1): a primeira unidade já comprometida mantém sua reserva e não é cobrada nem consumida duas vezes ao entrar na fila. **Substitui a vedação de fila de fabricação (L137)**; projetos e manutenção na garagem continuam sem fila.
- **[D] Painel da fábrica (62.6).** Nível, postos, unidades com destino e término; ocupação da temporada e dos últimos 30 dias, picos, espera por posto, atrasos por falta de posto; espera evitada no próximo pico (pré-temporada ou troca de regulamento) pela ampliação, ao lado do custo e do prazo da obra. Ociosidade informativa; alerta somente quando a falta de posto atrasar unidade. Sem bônus novo.

### 11.2 Conclusão, transporte, almoxarifado e cotas
- **[D] Conclusão (63).** Inspeção incluída no prazo, sem etapa, custo ou sorteio de defeito. Registrar ID, projeto, versão, origem, data e vaga reservada; liberar o posto no mesmo instante; destino alterável sem custo até a montagem; a mesma unidade não fica disponível simultaneamente para os dois carros (disponibilidade, não cota).
- **[D] Transporte (64).** Unidade só vai ao GP se concluída e no almoxarifado até 12 h antes do primeiro treino; sem tempo de viagem, rota ou distância. Componentes dos dois carros vão sempre; extras limitados à transportadora (D39, 10–30 unidades), com prévia do que vai e do que fica; o que fica na base é indisponível no GP; retorno instantâneo ao fim do GP e venda só após o retorno. **Altera 014.14.**
- **[D] Almoxarifado (65).** Unidade em transporte mantém a vaga; peças montadas não ocupam vaga. Peça retirada do carro ou de temporada encerrada sem vaga vira excedente provisório, nunca descartada ou vendida sem decisão; com excedente, bloquear novas entradas (fabricação, compras e materiais); escolha de destino pelo jogador (venda, estudo, sucata ou ampliação do almoxarifado) e D81 na IA; aviso antes de confirmar operação que gere excedente. Entrega contratual aguardando espaço é distinta do excedente. Resolve a pendência de 020.29.
- **[D] Cotas (66).** Cada unidade conta uma vez em cada assento, no primeiro uso oficial nesse assento. A transferência em si não consome cota; a unidade transferida passa a contar no segundo assento no seu primeiro uso oficial por ele; a cota já usada no primeiro assento permanece. Antes da transferência, mostrar impacto nas cotas e eventual largada no fundo. Reparo, testes de pré-temporada e montagem sem uso oficial não contam. Versão, condição e quilometragem preservadas.

### 11.3 Massa
- **[D] Referência (67, 68.2).** Massa de referência sem combustível, com piloto: Empire Bronze 698 kg, Empire Silver 788 kg, Empire Gold 768 kg — calibração, não peso mínimo (018D mantido). Piloto, banco e equipamento: 82 kg. O monocoque integra o componente chassi (68.2 prevalece sobre 67.3). Estruturas fixas = estruturas de impacto, halo, tanque vazio, rodas, pneus, volante, eletrônica e fluidos = referência − 82 − Σ pesos-base: 281 / 275 / 270 kg.
- **[D] Pesos-base (68), Empire Bronze/Empire Silver/Empire Gold, kg:** asa dianteira 9/11/10; asa traseira 7/9/8; assoalho 20/28/25; sidepods 10/13/12; cobertura 5/6/6; motor 120/140/130; ERS —/20/35; turbo —/12/15; escapamento 5/6/5; câmbio 40/45/40; chassi 50/50/45; suspensão dianteira 22/28/25; suspensão traseira 22/28/25; freios 15/20/20; radiador 10/15/15. Somas 335/431/416. O peso real de cada projeto varia a partir do peso-base pelas regras de desenvolvimento; a redução fica limitada pela variação permitida por projeto.
- **[E] Efeito (69).** massa_total = estruturas fixas + Σ pesos reais + 82 + litros × densidade. Efeito = 0,030 s × (massa_atual − massa_de_referência) por volta de referência de 5 km, distribuído por setor pelas exigências de aceleração e frenagem com pesos normalizados, usando a massa média no trecho. Se a dinâmica do motor já contabilizar a massa, o coeficiente serve apenas à comparação, sem dupla penalização.

### 11.4 Acerto e treinos
- **[D] Ajustes (05H.1 rev. 2, 72).** Onze ajustes 0–100 com faixa ideal oculta, variável por peças e piloto: asas dianteira e traseira, suspensões dianteira e traseira, altura, distribuição de frenagem, relação de marchas, pressão dos pneus, motor, turbo e ERS (9 na Empire Bronze, sem turbo e ERS). A abertura de refrigeração deixa de ser ajuste de acerto; a temperatura segue os atributos de 05L.19–20 e os modos de condução. **Substitui** os cinco ajustes das seções 6/7 e a vedação de suspensão e relações de marcha do GDD-MESTRE (L561). A pressão dos pneus é ajuste de acerto, prevalecendo sobre "sem pressão" em L386/023.12 apenas para o acerto, sem criar nova simulação térmica.
- **[D] Setores.** Três setores por volta em todos os circuitos e categorias, por decisão expressa do criador de 15/12/2026, consolidada em AC-M08/71.3. Prevalece sobre os cinco setores de L10/014.08, 021.27, 022.02, 026.06 e sobre as ocorrências legadas de G352–353 e G433. Não há segundo particionamento da pista.
- **[E] Qualidade (AC-M08, AC-T01, 71.3, 80, 81).** e = (ajuste − ideal)/100; Qi = 100 × máx(0, 1 − 2e²); Qindividual = Σ(peso_i × Qi)/100; Qacerto = 0,8 Qindividual + 0,2 Qinterações; peso global de 10%, aplicado uma vez. Acerto único por volta; cada setor mistura os perfis pela fração de cada perfil. Vetores (ordem: asa D / asa T / susp. D / susp. T / altura / freios / marchas / pressão / motor / turbo / ERS):
  - Empire Silver/Empire Gold — neutro 13/13/9/9/9/8/12/9/8/5/5; retas 9/9/5/6/9/5/22/7/14/7/7; técnico 13/13/10/10/9/13/9/9/8/3/3; rápido 18/18/8/8/10/8/9/9/6/3/3.
  - Empire Bronze (sem turbo e ERS) — neutro 14/14/10/10/10/9/14/10/9; retas 10/10/6/6/10/5/24/8/21; técnico 14/14/11/11/10/14/10/9/7; rápido 19/19/9/9/11/9/10/9/5.
  - Interações (soma 100): asas D–T 25; asas–marchas 15; altura–suspensões 15; motor–marchas 15; motor–suspensão traseira 10; pressão–suspensões 10; freios–suspensão dianteira 10.
  - AC-T01: adaptação uma vez por sessão, conhecimento por configuração efetivamente usada, sem dupla penalização de desgaste.
- **[D] Boxes (05H.5, 70, 72).** Tempos, pessoal, zonas, simultaneidade e fator de Manutenção da 05H.5; suspensões 180 s com 2 mecânicos cada, simultâneas com equipes separadas; motor, turbo e ERS 45 s com engenheiro. Ajustes de acerto dentro da sessão usam fila com previsão de liberação — **exceção à 020.15**, que segue valendo para a garagem.
- **[E] Pit stop (70.3).** Ajuste de incidência da asa dianteira durante a troca de pneus acrescenta 0,5 s; erros seguem as regras de pit stop, separados da 05H.6. Não se confunde com a troca física da asa.
- **[D] Treinos (05H.9–13, 83).** Dois treinos de 45 minutos (05H.11). Programas e objetivos da 05H.10 como modos de trabalho; o jogador define e avalia seus objetivos, sem medidor de progresso ou verificação automática (83). Engenheiro delegado e IA mantêm a avaliação interna da 05H.13. Aprendizado da 05H.9 mantido.

### 11.5 Comercialização
- **[D] Valor de venda (73, D69).** valor = custo equivalente **com materiais, da categoria de origem** × (0,10 + 0,005 × condição comercial), sem desconto por idade, incompatibilidade ou atributo. **Substitui o deságio de venda por antiguidade e a fórmula de venda de L297/L320**; a redução do XP de estudo de L297 permanece. Condição comercial = menor condição física histórica; condições física e comercial exibidas separadas; reparo não eleva a comercial; condição zero vira sucata sem retorno de material; sem venda entre equipes. Valor comercial, valor técnico e utilidade esportiva são separados, sem nota geral pública; a IA pondera vida útil esperada, prazo, cobertura, ciclo regulamentar e caixa. Controle: custo $ 100 mil, mínimo histórico 40%, reparo a 90% → venda $ 30 mil, independentemente da idade. COM-03 (teto de 90%) **arquivada** pela 86.2: sem brecha em 1.315.310 compras externas na SIM-ECO-005; reabrir somente se nova simulação demonstrar lucro de revenda.
- **[D] Proteção e crise (74).** Proibida a venda de instaladas, reservadas, essenciais e peças futuras válidas. Demais vendas do jogador com aviso e confirmação, sem nova trava absoluta. IA: cobertura dos próximos 2 GPs, planejamento de 6 GPs e da temporada, meta subordinada de 2 extras por tipo, sem vender para refabricar equivalente sem motivo. Após o anúncio regulamentar (GP 12), para jogador e IA: identificar excedentes e incompatíveis, não vender reserva necessária nem peça futura válida, preservar cinco projetos por tipo e ciclo e o histórico; sem desconto por idade e sem descarte gratuito; D175 prevalece onde altera D88. Crise: ordem componentes → materiais da D161, proteção D218 e escolha de instalações D214–219; separar venda preventiva por projeção (D128) de liquidação por vencidos (D162); vender só o necessário, reavaliando após cada venda sem dupla contagem de estoque, ordens e instaladas; sem compra automática; receita imediata não recompõe teto; materiais livres a 70%.
- **[D] Tela de estoque (79.2, COM-09).** Estoque por ID com condição física e comercial, status, versão, ciclo, uso previsto, destino, valores por unidade e lote, alerta de cobertura, caixa antes e depois e confirmação. Sem venda automática para o jogador e sem atributos ocultos.

### 11.6 Compras externas
- **[D] Peças liberadas (75).** Somente fabricação própria: asas, assoalho, sidepods, cobertura do motor, chassi e motor. Liberadas para compra: turbo, ERS, escapamento, câmbio, suspensões, freios e radiador — Empire Bronze 6/13, Empire Silver e Empire Gold 8/15. **Substitui a D90.** Toda equipe, do jogador e da IA, inicia a carreira com projeto próprio válido de cada tipo exclusivo aplicável à categoria, com atributos e unidades conforme as regras de patrimônio inicial (86.1). "Sem centro, comprar" (G223) não autoriza comprar os tipos exclusivos. **[E]** medir a meta D97 (≥ 50% de peças fabricadas).
- **[D] Informação (79.1, D100–103).** **Substitui "atributos reais visíveis" de L320/019.32**: a oferta mostra estimativa com erro por oferta e atributo, fixo no mês; valor real só após a compra ou teste no supercomputador de 3 dias com vaga única.
- **[D] Fabricantes e ofertas (76, 77.2).** Cinco fabricantes por categoria, nome original, reputação e especialidade; 10 ofertas por mês por equipe, válidas até o fim do mês.
- **[E] Preço e entrega (77.1, 82.3).** Nova = 1,75 × custo de fabricação × (0,90 + 0,002 × R); usada (condição 50–75%) = preço da nova × (0,60 + 0,01 × (condição − 50)). Entrega em 2 dias com frete de US$ 5.000 corrigido pela inflação. A "compra imediata inicial" de L320/029C.24 não é alterada por esta seção e fica para conciliação própria.
- **[E] Qualidade (78.1, 78.2).** Nova externa, atributos normalizados: Empire Bronze 30–45, Empire Silver 35–50, Empire Gold 40–55. Usada: D93 sobre a faixa da categoria — confiabilidade e durabilidade −U(5,15), complexidade sem redução, desempenho × 0,95, condição U(50%, 75%).
- **[D] Emergência (78.3).** Uma peça por equipe por GP, dobro do preço externo, montagem de 4 h **entre sessões**, mesma lista de peças liberadas. Substitui 77.3 e a restrição da D42.
- **[E] Reputação (82.1, 82.3–82.5, 84).** Chance de metade superior (pontos percentuais, limitada a 0–100): 37 + 0,34 × (R − 50) se R ≤ 50; 37 + 0,36 × (R − 50) se R > 50; +10 na especialidade (82.5 substitui 82.2). Margem da estimativa = 25% − 0,10 × R (82.4). Controles: R = 20 comum → 26,8%; R = 80 especialista → 57,8%. Inicial 20/35/50/65/80 em ordem sorteada; especialidade fixa. Anual (84.2 alterada pela 87.1): ΔR = 0,10 × (qualidade média normalizada na faixa − 50) − 0,5 × (quebras por 100 peças − média dos cinco fabricantes) − 0,10 × (R − 50), limitado a ±5 e R em [0, 100]; com qualidade constante e falhas na média, R converge para a qualidade entregue; sem vendas no ano, aplica-se só o termo de retorno; reputação pública, insumos ocultos. Controles: 50 com qualidade 70 → 52; 80 com qualidade 40 e +4 falhas → Δ −6 limitado a −5 → 75; 95 com qualidade 60 → 91,5.

### 11.7 Mapa de substituições do registro contínuo
64 → 014.14; 68.2 → 67.3; 72 → 70.1, 71.1 e partes de 71.2 (70.2 e 70.3 mantidas); 77.2 → frequência de D95/D99 e 76.2; 79.1 → fixação mensal do erro (D102); 78.3 → 77.3 e D42; 82.5 → probabilidade da 82.2; 82.4 → margem da D102/79.1; 85 complementa a Fila V1; 05H.11/83 → 021.02 (2 × 45 min); 86.1 complementa 75.1; 86.2 → 73.4 (COM-03 arquivada); 87.1 → 84.2.

## 12. Consolidação CONS-001 — decisões aprovadas fora do GDD (21/12/2026)
Origem: auditoria de consolidação pedida pelo criador em 21/12/2026 ("Ajuste todas as regras"), depois do teste físico do APK 0.1.0 mostrar uma regra aprovada ausente do GDD (investidores por reputação). Fontes: DESIGN-001 (PR nº 44, `714815d`) e DECISOES-VIGENTES rev. 1.2 (PR nº 78, `6275800`), aprovados e não integrados; decisões ECO-003 do PR nº 98 (`c70b857`), citadas por ID; registro contínuo (Google Docs `10rY-gCtASQM5YhTPZJ6BdX3ceU5ffDZjBO2oLSPgtMA`) depois da Rodada 87; inventários históricos do ChatGPT de 12/12 e de 12–15/12 (PR nº 122). Mesmas regras para jogador e IA. Marcação [D]/[E] da §11; **[L]** marca leitura do consolidador ainda não confirmada. Onde esta seção diverge das anteriores, prevalece esta seção; o mapa está na 12.5.

### 12.1 DESIGN-001 e índice de decisões vigentes (#44, #78)
- **[D] Investidores por reputação.** Reputação 0–100, inicial 10. **Ambicioso exige 30; Elite exige 50.** Na criação da carreira (reputação 10) ficam acessíveis Conservador, Moderado e Competitivo, conforme a UX-INV-01 (21/12/2026). Limiares exatos de Conservador e Moderado fora da criação continuam **pendentes** (os 0/10/10 do DESIGN-001 são proposta): PEND-INV-01. Interface: perfil bloqueado visível com o requisito.
- **[D] Instalações.** Custo incremental de melhorias +50% a partir do nível 2; nível 1, manutenção e prazos inalterados. **Nova coluna de custo incremental, em % do preço-base do nível 1, níveis 1–10: 100; 112,5; 150; 187,5; 225; 300; 375; 450; 600; 750** (substitui a coluna 100/75/100/125/150/200/250/300/400/500 da §3). Quatro fundamentais acumuladas, antes da inflação: NV1 US$ 1,4 mi; NV3 US$ 5,075 mi; NV5 US$ 10,85 mi.
- **[D] Mínimos das quatro fundamentais** (sede, fábrica, garagem, almoxarifado): Empire Bronze 1, Empire Silver 3, Empire Gold 5.
- **[D] Promoção.** Além de ≥ 50 pontos de acesso, reserva própria livre de US$ 5/15 mi corrigida, instalações, vaga e aceitação: **Top 3 no campeonato de construtores da temporada recém-encerrada**. 4º ou pior impede a promoção naquele encerramento. Recusa preserva os pontos; troca efetiva zera. Mesma elegibilidade esportiva para a IA.
- **[D] Identidade.** Símbolos, logotipos e capacetes podem usar cores independentes das do carro; uniformes seguem as cores da equipe.
- **[D] Circuitos (ORG-D02, ORG-D02a).** Universo de **49 circuitos**, incluindo o **049 Empire Speedway**, oval inspirado em Indianápolis, quatro curvas, sentido anti-horário. A distribuição de 3 ou 5 setores da ORG-D02a foi superada pela decisão de 15/12/2026 de três setores em todos os circuitos (§11.4).
- **[D] Sessões esportivas (ORG-D05, ORG-D06).** Treinos, classificação e corrida em mapa 2D com círculos nas cores da equipe e número do piloto; carros detalhados só nas telas administrativas pertinentes. O jogo pode ser simples como esquemas de teste, desde que tenha ótima jogabilidade.
- **[D] Interface DESIGN-001.** Seis telas esportivas: Mapa, Tempos, Dados, Estratégia, Acerto e Sessão; categoria ativa, mapa amplo, controles compactos, sem barra lateral gerencial. Biblioteca de 10 formatos/30 símbolos/48 cores/10 pinturas e tutorial de 9 módulos/36 lições continuam **proposta**.
- **Substituídas por decisões posteriores:** marca (ORG-D03) pela marca Motorsport Empire e carreiras (17/12/2026, #104; app em `e20d5c0`); equipe ativa (ORG-D10) pelo registro de 20/12/2026 (quatro agentes). **Mantidas sem alteração:** aprovações visuais (ORG-D04, ORG-D07), instruções (ORG-D08) e destinatário (ORG-D09).

### 12.2 Registro contínuo depois da Rodada 87
- **[D] Logística (88.1–88.4).** A equipe viaja sem pagamento prévio; a logística vira fatura com vencimento 30 dias após o GP. Fatura não paga torna o caixa negativo, conta como atraso a partir do vencimento e rende juros de 3% ao mês pro rata por dia; abatimento automático no primeiro valor que entrar, depois dos salários. Saldo negativo da logística limitado a 3 GPs; acima disso a equipe não viaja até ficar abaixo. **O limite de 3 GPs será revisto junto com a calibração** (fechamento da SIM-ECO-007). Negativo por 90 dias seguidos aciona a crise e segue o ciclo de 90/120 dias.
- **[D] Encaixe (88.5–88.8).** Faturas a vencer entram na projeção de obrigações e no aviso preventivo (ECO-V1-03), com saldo negativo e distância ao limite. Logística no teto na data do GP; juros fora do teto. O negativo não é empréstimo nem entra no limite de 30%, mas conta na capacidade de crédito; empréstimo abate primeiro o negativo. Limite = 3 × custo de logística do próximo GP da categoria, corrigido pela inflação; prazo de 90 dias contínuo, sem reinício por abatimento parcial.
- **[E] Calibração (89).** Diagnóstico e teste da receita própria da Empire Bronze (+0/+25/+50%); nenhum parâmetro alterado. Base experimental da SIM-ECO-009: Empire Bronze +50% em TV e patrocínio (91.7), sem valor final.
- **[D] Reserva de pneus (90.1).** Altera a D43: reserva **financeira** de 100% da demanda prevista de pneus dos GPs restantes, recalculada após cada GP. Sem compra antecipada.
- **[D] Pilotos (90.3, 90.4, 91.5).** **Dois titulares e dois reservas por equipe**, um reserva por carro; qualquer reserva cobre qualquer carro. Universo: 84 vagas titulares e 84 reservas. Mantidas a referência salarial do reserva de 40% (029D.03) e as regras da Rodada 53. Se os quatro estiverem indisponíveis, a equipe pode inscrever piloto em desenvolvimento próprio com 18 anos ou mais, que mantém o contrato vigente, sem bônus nem promoção salarial automática. Largada com um só carro permitida quando o outro não tem condição.
- **[D]/[E] IA das equipes (90.2, 91).** Especificação normativa em [`docs/entregas/IA-001.md`](entregas/IA-001.md) (rev. 1.6, integrada em `adba8b9`). Decisões 91.1–91.7: cobertura de produção 2/3/4 GPs só como variante [E]; peças da IA por unidade física na categoria do jogador; revalidação de ordem mensal não é decisão nova; exceções fora da revisão mensal em lista fechada; perfil muda só no encerramento da temporada; horizonte de projeção mín(90 dias, fim da temporada). Por decisão do criador de 21/12/2026 (recomendação da SIM-ECO-009, #120), o pacote financeiro da IA-001 não é adotado como está; segue em diagnóstico na SIM-ECO-009B, com a A0 como base.
- **[D] Interface 0.1.1 (UX-COR-01, UX-INV-01).** Cores por grade de amostras tocáveis, com o campo #RRGGBB como opção avançada, normalização da entrada (acrescentar #, maiúsculas, sem espaços) e pré-visualização; investidores bloqueados com o requisito de reputação visível. Save inalterado.
- **Visão de longo prazo (20/12/2026).** Motorsport Empire como plataforma modular; Fórmula Empire primeira modalidade. Sem iniciar outras modalidades, sem módulos vazios e sem atrasar entregas. Análise formal e revisão da DEV-011/DEV-012 depois do APK 0.1.0.

### 12.2A Decisões de 10–11/12/2026 recuperadas do histórico do ChatGPT
Fonte: inventário histórico de 12/12/2026 (ChatGPT), itens com aprovação expressa [A]; redação recuperada em paráfrase.
- **[D] Usabilidade (UX-01 a UX-12, aprovadas integralmente em 11/12/2026).** Prioridade máxima: UX-01 informações essenciais visíveis sem abrir submenus; UX-02 comandos esportivos em até dois toques; UX-03 dashboard com pendências administrativas; UX-04 botão de avanço do tempo facilmente acessível. Prioridade alta: UX-05 comparação de profissionais e componentes; UX-06 cronograma visual de projetos e fabricação; UX-07 alertas de vencimento de contratos; UX-08 projeção financeira; UX-09 aplicar configurações nos dois carros; UX-10 tutoriais contextuais. Obrigatórias: UX-11 compatibilidade com navegação Android por gestos e botões; UX-12 consumo reduzido de bateria. Demais oportunidades do PESQ-UX-001 continuam proposta.
- **[D]/[E] Transportadoras (aprovação de 10/12/2026, 18:24; ECO-003-D39 e D47).** Cinco pacotes por GP — peças extras / engenheiros / mecânicos Empire Bronze, Empire Silver, Empire Gold: E1 10 / 6 / 12, 16, 20; E2 15 / 8 / 14, 18, 22; E3 20 / 10 / 16, 20, 24; E4 25 / 12 / 18, 22, 26; E5 30 / 14 / 20, 24, 28. **Custo [E] (D39, confirmado pelo criador em 21/12/2026):** % do teto normal da categoria ÷ 24 × índice de inflação — Empire Bronze 3/4/5/6/7; Empire Silver 4/5/6/7/8; Empire Gold 4,5/5,5/6,5/7,5/8,5 (E1 a E5). A reserva da temporada considera a E1 nos GPs restantes. D47 [A][E]: mesma empresa, pacote escolhido por GP, troca de pacote sem custo, seleção fecha no início do primeiro treino, sem duração, renovação, cancelamento ou multa. Detalha a capacidade de 10–30 extras da 64.2.

### 12.2B Decisões da consolidação (21/12/2026, expressas do criador)
- **[D] Patrocínio — divisão do valor anual (ECO-003-D22).** Assinatura / parcelas por GP / final: **Empire Bronze 45/40/15%, Empire Silver 35/50/15%, Empire Gold 25/60/15%**. A parcela por GP é dividida igualmente entre os dois carros; carro que não larga perde metade da parcela do GP; a parcela final de 15% liga-se à meta de construtores (D22).
- **[D] Marketing (ECO-003-D29).** **Fora do teto.** Cinco níveis por categoria, conforme decidido em 21/12/2026: Empire Bronze 5/7,5/10/12,5/15; Empire Silver 7,5/11,25/15/18,75/22,5; Empire Gold 10/15/20/25/30 (% do teto anual); custo por GP = valor anual ÷ 24. Mínimo obrigatório conforme D127/D164; na restrição financeira, marketing nível 1 (ECO-003-D27).
- **[D] Pneus por evento (ECO-003-D32, D29).** Compra por piloto e evento: 7 a 10 jogos secos, com pelo menos 1 de cada composto seco; 8 a 10 molhados, com pelo menos 3 intermediários e 3 de chuva. Jogos **não usados passam ao evento seguinte**; usados são descartados ao fim do evento. Compra de emergência custa o dobro. Preço por jogo na Empire Bronze, em US$: macio 2.950, médio 2.800, duro 2.385, intermediário 2.800 (D29), **chuva 2.950** (preço do macio, histórico INV-047, confirmado pelo criador em 21/12/2026); Empire Silver ×3, Empire Gold ×8; indexados pela inflação. Substitui os 10/4/3 descartados da §7. Os pneus deixam de compor o pacote de operação por GP da 029A.18; a logística segue a Rodada 88 e as transportadoras, sem dupla cobrança. **[L]** A reserva da 90.1 cobre a compra prevista descontados os jogos não usados disponíveis: leitura do consolidador, a confirmar.
- **[D] Mecânicos de pit stop (decisão expressa do criador, 21/12/2026 07:53).** **Efetivo fixo: Empire Bronze 12, Empire Silver 16, Empire Gold 20** (mínimo = máximo), compatível com a transportadora E1. **Substitui a ECO-003-D44** (Empire Bronze 6 a 12 conforme a garagem), inclusive o vínculo do efetivo com o nível da garagem. **[E]** Pesos de conhecimento 5% e trabalho em equipe 25% até a fórmula do pit stop; tempos, zonas e fator de Manutenção seguem a 05H.5 e a Rodada 70.
- **[D] Acidentes.** Mantida a regra do registro contínuo: sem sorteio fixo de acidente; incidentes só em conflito de trajetória, avaliados uma vez por ocorrência (05J.5); sem acidentes em treino, classificação ou testes de pré-temporada (021.23) nem sorteio de acidente de largada. Gravidades do erro leve 70%, moderado 25%, grave 5% (rodada sem colisão) **na tentativa de classificação** (05I.13). Erro de pilotagem em corrida: sem regra aprovada localizada; a CONS-002 confirmou a lacuna (§12.3, PEND-CONS002-04). **Substitui a ECO-003-D33** (4% por carro e corrida, experimental).
- **[D] Bônus de entrada na Empire Bronze (ECO-003-D01, D05–D07).** Toda equipe recém-fundada na Empire Bronze, do jogador ou da IA, recebe US$ 5.000.000 adicionais uma única vez, separados da receita operacional e do investidor, e teto de US$ 27.000.000 na primeira temporada; depois, o teto da categoria. Não se renova por mudança de dono, rebaixamento, recuperação ou promoção. Capital de giro D05 (US$ 2 mi; abertura total de 7 mi) é separado do bônus. No primeiro contrato, o redutor do investidor desconsidera D05 + D01 (D06). Custos percentuais sobre o teto normal × índice de inflação; o teto extra é só margem; bônus, teto extra e capital de estreante futura × índice de inflação (D07).

### 12.3 Lacunas conhecidas (não são novas decisões)
- ~~Rodadas 13 a 61 do registro contínuo ainda não consolidadas~~ — **consolidadas na §13 (CONS-002, 24/12/2026; revisão 1.5.1 em 25/12/2026).** A CONS-003 prevista foi absorvida pela CONS-002 (as quatro partes 13A–13D cobrem as Rodadas 13–61).
- **Erro de pilotagem em corrida** (deixado pela §12.2B): as Rodadas 13–61 não trazem regra; lacuna aberta (PEND-CONS002-04).
- ~~PEND-CONS002-01~~ resolvida em 25/12/2026: aporte do investidor = capital inicial único da 029A.03 (13C.5). **PEND-CONS002-02:** transcrever no repositório o mínimo das séries 05F, 05K e 05M. **PEND-CONS002-03:** ajustar `promotionsPerTransition` na entrega da virada (0.4.0).
- Itens [H] dos inventários históricos sem mensagem original recuperada não são incorporados sem conferência.
- **IA-P01:** resolvida quanto aos pneus (12.2B); quanto à logística, os custos das transportadoras ficam pela D39 (12.2A).
- PEND-INV-01 (limiares de Conservador e Moderado fora da criação).

### 12.4 Conflito resolvido
- **CONS-C01 — Multa máxima do investidor: 50%.** O DESIGN-001 (#44, 08/12/2026) havia aprovado máximo de 65% e bônus máximo de 25%. A Rodada 91.3 (20/12/2026) aprovou o limite de 50% da 029A.05. **Decisão expressa do criador em 21/12/2026: vale 50%** — multa de 5/10/20/30/40/50% por 1/2/3/4/5/6+ posições abaixo da meta; bônus de 5% por posição acima, até 25%. Substitui o máximo de 65% do DESIGN-001 e a escada D24 experimental.

### 12.5 Mapa de substituições
| Regra anterior | Regra nova |
|---|---|
| §1: 2 titulares e 1 reserva (42 reservas) | 12.2: 2 titulares e 2 reservas (84 reservas) |
| §1: 48 circuitos | 12.1: 49 circuitos, com o 049 Empire Speedway |
| §2 e 029A.02: cinco investidores livres na criação | 12.1: Ambicioso e Elite bloqueados até reputação 30/50 |
| §3: mínimos 1/2/3 | 12.1: mínimos 1/3/5 |
| §3: coluna 100/75/100/125/150/200/250/300/400/500% | 12.1: coluna 100/112,5/150/187,5/225/300/375/450/600/750% |
| §7: pneus 10/4/3 por piloto, descartados | 12.2B: D32, 7–10 secos e 8–10 molhados, sobra entre eventos |
| §10 (029F): cinco investidores viáveis no início | Três perfis acessíveis na criação viáveis; testar os cinco perfis nas reputações elegíveis |
| 029A.18: pneus dentro do pacote de operação | 12.2B: pneus à parte; logística pela Rodada 88 e transportadoras |
| D43 (50%) | 90.1: reserva financeira de 100% |
| ECO-003-D33 (acidentes 4%) | 12.2B: sem sorteio fixo |
| ECO-003-D44 (Empire Bronze 6–12 pela garagem) | 12.2B: Empire Bronze 12 fixo; Empire Silver 16 e Empire Gold 20 |
| DESIGN-001: multa até 65% | 12.4: até 50% |

O CONS-001 preservou o título anterior. A revisão de nomenclatura de 22/12/2026 atualizou o título e as referências vigentes sem alterar as decisões funcionais.

## 13. Consolidação CONS-002 — Rodadas 13 a 61 do registro contínuo (16–18/12/2026)

Origem: lacuna da §12.3, consolidação autorizada pelo criador em 24/12/2026 11:58. Fonte principal: registro contínuo (Google Docs `10rY-gCtASQM5YhTPZJ6BdX3ceU5ffDZjBO2oLSPgtMA`), na **leitura aprovada** de cada rodada (propostas reprovadas, substituídas ou só pesquisadas ficam de fora). Redação resumida, sem criar regra. Salvo indicação, as rodadas foram aprovadas **para testes na V1** — marcação **[E]**: valem como regra de trabalho, com coeficientes sujeitos a simulação e balanceamento. Mesmas regras para jogador e IA. Onde esta seção diverge das §§1–10, prevalece esta seção; em divergência com as §§11 e 12 (decisões de 18–21/12/2026), vale a decisão de data mais recente. O conflito é listado no fim de cada parte. **Outras fontes:** D37, D38 e D160–D167 (incluindo D164 e D165) estão no PR nº 98, ainda aberto; as séries 05F, 05K e 05M existem só no registro contínuo (blocos ECO-V1-05F de 16/12/2026, 05K Ataque e defesa e 05M ERS) e não têm texto no repositório — transcrição pendente (PEND-CONS002-02). Entrega em quatro partes: **13A** (corrida, Rodadas 13–26), 13B (sessões, resultado e temporada, 27–42), 13C (finanças, mudança de categoria e comercial, 43–49C) e 13D (pré-temporada, pessoas e engenharia, 50–61).

### 13A. Corrida (Rodadas 13–26, 16–17/12/2026)

#### 13A.1 ERS (Rodadas 13, 14, 15, 16 e 23.1)
- **Escopo.** Empire Bronze sem ERS; Empire Silver até 100 kW e 5 kWh; Empire Gold até 200 kW e 10 kWh, respeitando os valores da unidade instalada. Bateria cheia só na largada inicial; nenhuma recarga gratuita em relargada.
- **[E] Modos.** Preservação, Econômico, Equilibrado, Desempenho e Máximo pedem 0%, 25%, 50%, 75% e 100% da potência elétrica (U = 0 … 1). Nível zero desliga o uso normal e mantém a recuperação. O ataque automático original (05K) usa só a margem autorizada e integra a mesma descarga. Reprovados o botão de potência máxima e a assistência adicional de combate (05M.5 e 05M.7). A reserva configurável (05M.6) ficou sem aprovação nas Rodadas 13–14 e foi aprovada depois pela Rodada 31 (13B.3).
- **[E] Balanço (23.1, que resolve a compatibilização de 13 e 14).** Potência nominal de tração e limite de captação são medidos **antes** das perdas; a eficiência incide uma vez em cada sentido. Com Δt em s, potência em kW, energia em kWh, carga B e capacidade C:
  - ηd = 0,80 + 0,0018 × índice de descarga; ηr = 0,55 + 0,0035 × índice de recuperação (índices 0–100);
  - Psol = Pnom × U (mais a margem de ataque), limitada pela demanda útil e pelos limites da peça e da categoria;
  - Eretirada = mín(B, Psol × Δt / 3600); Eentregue = ηd × Eretirada;
  - Earmazenada = mín(C − B, ηr × mín(Efrenagem recuperável, Pcaptação × Δt / 3600)); Bfinal = B − Eretirada + Earmazenada.
  - Exemplo: Empire Silver a 100 kW por 10 s com ηd = 89% retira 0,2778 kWh e entrega 89 kW; Empire Gold a 200 kW, 0,5556 kWh e 178 kW.
- **[E] Recuperação só na frenagem.** Energia cinética perdida = m × (vi² − vf²) / 7.200.000 (massa total em kg, velocidades em m/s), descontadas as perdas fora do sistema regenerativo. Tração e frenagem em intervalos separados. Sem descarga em desaceleração sem frenagem, parado ou no limitador dos boxes; sem recarga por tempo parado; pausa não tem fluxo. Bateria cheia interrompe a recuperação; vazia mantém só a combustão. O circuito influi pela sequência real de acelerações e frenagens, sem multiplicador por tipo de pista.
- **[E] Temperatura própria do ERS (Rodada 15, 05O; aprovada a variante V2 da rodada — "V2" aqui é a variante escolhida, não a versão 2 do jogo; vale na V1 para testes).** Temperatura da bateria e do sistema elétrico, distinta da temperatura geral da unidade de potência (018C.19; faixa normal 90–110 °C da 029E.2.23 e alertas de 110/120 °C da §7 continuam valendo para esta). Até 60, 70, 80, 90 e 100 °C: potência disponível 100%, 95%, 85%, 60% e 0%, com interpolação linear; multiplicadores de desgaste 1,00 / 1,10 / 1,30 / 1,75 / 2,50. Tnova = Tatual + aquecimento − resfriamento (uso, recuperação, eficiência, ambiente, velocidade e refrigeração). A 100 °C desliga a assistência elétrica, avisa e só reativa a 85 °C ou menos. Desempenho afeta potência; durabilidade, desgaste; confiabilidade, falhas; as eficiências, suas funções.
- **[E] Por setor (Rodada 16, V3).** Configuração de cada um dos três setores por piloto, com perfis salvos por circuito, piloto e sessão; a mudança vale na entrada do setor; opção de voltar ao controle global. IA decide por circuito, ERS, bateria, dados de treino, clima e estratégia, sem bônus nem informação privilegiada.
- **Telemetria.** Carga, nível, potência entregue e indicação de recuperação; resumo por volta; nas últimas cinco voltas, consumo, recuperação e saldo; por setor, consumo, recuperação e saldo. Sem sugestão de modo.

#### 13A.2 Paradas (Rodada 17, V1 com revisão)
- Planejamento por piloto: quantidade, volta e janela, compostos e jogos, ritmo, combustível e ERS; antecipar, adiar e cancelar.
- Perda estimada = entrada + trânsito no pit lane + serviço + saída − tempo do trecho equivalente na pista, considerando circuito, limite de velocidade, mecânicos, reparos e SC/VSC.
- Prévia mostra **só** posição atual e perda estimada; sem posição de retorno, intervalos projetados ou previsão de tráfego.
- Prioridade definida antes da entrada; com equipe compartilhada, espera do segundo carro = máx(0, liberação − chegada).
- Revisão por clima, pneus, acidentes, danos, neutralizações, tráfego e adversários. Até três estratégias comparáveis por piloto (paradas, tempo, perda, risco de desgaste). Paradas confirmadas pelo jogador, salvo corrida delegada.

#### 13A.3 Ordens de equipe (Rodadas 18, 23.2, 24 e 25)
- **Ordens:** disputa livre, manter posições, ceder posição, não dificultar e priorizar resultado coletivo. Respostas e recusas pelo rádio. Execução em local seguro, com perda de tempo real, sem inversão instantânea nem troca voluntária sob neutralização (salvo exceção regulamentar).
- **[E] Probabilidade de obedecer, em %** (entradas 0–100): **V1** P = 0,45D + 0,25R + 0,30E; **V2** P = 0,35D + 0,25M + 0,20R + 0,20E (moral só na V2). Sem novos atributos permanentes.
- **[E] Entradas da V1 (Rodada 24):** D = 100 para todos; R = máx(0, 100 − 25 × máx(0, C − F)), com C e F = posições cedidas e recebidas por ordem no GP atual, contadas só por trocas concluídas antes da ordem e zeradas no GP seguinte; E = 100 se não exige ceder, 50 se exige ceder sem perda imediata de pontos, 0 se exige ceder com perda imediata (comparando os pontos das posições atuais antes e depois da troca). Exemplo: R = 75, E = 0 → P = 63,75%.
- **[E] Execução (Rodada 25):** uma resposta por ordem na mesma disputa, sorteada uma vez com o gerador reproduzível (chave GP, disputa, piloto, instrução); repetir, cancelar e reenviar ou mudar a velocidade não dá nova tentativa; P = 100 aceita sempre. Ordem aceita aguarda trecho seguro e se encerra se a disputa acabar ou a ordem for trocada; aguardar não é recusar. Histórico atualizado uma vez por troca concluída por ordem (identificador único), sem contar ultrapassagem independente, abandono ou troca por parada.
- **V2:** favorecimento recorrente pode afetar moral, relações, renovação e salários futuros.

#### 13A.4 Sinalizações (Rodada 19, V1 revisada)
Amarela única: redução automática de 20% na zona e ultrapassagem proibida; permite abortar volta rápida ou antecipar parada. Vermelha suspende a sessão e permite rever estratégia, trocar pneus disponíveis e preparar a relargada, preservadas as restrições de reparos e componentes, sem reabastecer. SC e VSC como aprovados. Quadriculada só visual. Retardatários facilitam a passagem automaticamente. Advertências e problemas mecânicos por rádio ou alerta; a interface simplificada não elimina penalidades.

#### 13A.5 Rádio e percepção do piloto (Rodadas 20 e 26)
- Piloto relata aderência, desgaste, vibrações, potência, dirigibilidade, pista, ritmo e necessidade de parada; engenheiro informa clima, falhas, consumo, temperatura, penalidades, ocorrências e janela programada, sem escolher a melhor estratégia. Telemetria medida fica fora do erro subjetivo.
- **[E] Erro subjetivo (26):** atributo existente **Feedback técnico** F (0–100); margem relativa m = (25 − 0,20F) / 100 (F = 75 → 10%); erro e = m × (u − v), u e v uniformes independentes; percebido = limitar(referência × (1 + e), mínimo e máximo físicos). Mesmo erro por ocorrência (chave sessão, carro, piloto, tipo, ocorrência), recalculado quando a condição muda, sem novo sorteio ao reabrir o rádio, pausar ou mudar a velocidade; sequência aleatória própria, independente da física. O erro não altera dados medidos, alarmes nem segurança.
- Prioridades de mensagem: baixa discreta, média temporária, alta destacada, crítica com padrão 1×. Texto com identificação, histórico por carro, supressão de repetições e opção de silenciar baixa prioridade. Comandos acessíveis sem alteração unilateral, exceto proteções e automatismos aprovados. Voz: futuro.

#### 13A.6 Tempo das sessões (Rodada 21, V1 com teto corrigido)
- Pausa e 1×, 2×, 4× e 8× em treino, classificação e corrida (sem velocidades maiores). Na pausa: consulta, estratégia, comandos para os dois carros e preparação de paradas, executados ao retomar.
- Volta a 1× na largada, relargada, SC, VSC, acidente próprio, falha crítica, início de chuva, entrada própria nos boxes e última volta; vermelha suspende. Por evento, configurar manter, voltar a 1× ou pausar, respeitadas as interrupções obrigatórias.
- Em treino e classificação, avançar até saída programada, retorno aos boxes, fim da volta rápida, mudança meteorológica relevante ou fim da sessão, calculando todos os passos. Mesmos comandos nos mesmos instantes com a mesma semente reproduzem o resultado. Passo simulado de 0,5 s (029E.2.03) preservado; no Android pode-se reduzir a frequência visual dos marcadores.

#### 13A.7 Salvamento (Rodada 22)
Atualiza 028.05 e 031A.29: salvamento **automático antes e depois da corrida** — o anterior logo depois de confirmadas estratégias e configurações, imediatamente antes da largada, preservando o estado aleatório. Salvamento manual só entre sessões e no gerenciamento; nunca durante sessão ativa, mesmo pausada. Segundo plano pausa. Fechamento inesperado recupera o último estado válido. Principal e duas cópias de recuperação por carreira; sem reiniciar corrida em andamento.

#### 13A.8 Ataque e defesa (complemento de 05K, 17/12/2026)
05K.1–8 mantidas: execução automática pelos atributos, condições e estratégia, a até 1 s do rival, por até 15 s, uma vez por volta, com os critérios de encerramento e os limites por categoria; a agressividade define o risco autorizado. **[E] V1:** por adversário, normal, evitar disputa, priorizar ultrapassagem ou facilitar passagem segura (05K.9); defesa conservadora, equilibrada ou agressiva por piloto, automática e segura (05K.12); efeitos só pelos fenômenos já simulados (ar sujo, agressividade, pneus, combustível, ERS, fadiga, desgaste; a 05K.10 citava também o vácuo, que não é simulado — 022.18 mantida, ver 13A.10), sem multiplicador por disputar posição (05K.10); perda de tempo pela trajetória e pelas tentativas, sem penalidade fixa (05K.11). Histórico detalhado de tentativas fica para V3 ou depois; só a última corrida (05K.13).

#### 13A.9 Nome e carreiras (17/12/2026)
Decisão de 17/12/2026: Motorsport Empire é o jogo; a primeira carreira contém Empire Bronze, Silver e Gold; seis expansões futuras sem versão ou ordem (GT, Endurance, Touring, Rally, Truck, Street Racing); concluir e validar a primeira antes das demais. **Atualizado por NOME-001 (22/12/2026):** a modalidade chama-se Fórmula Empire (pt-BR) / Formula Empire (en); "Empire Formula" do registro de 17/12 é nome histórico.

#### 13A.10 Divergências com as §§1–11
- **Rodada 22 × §9 (028.05, 031A.29):** o salvamento automático passa a ser antes e depois da corrida, como acima.
- **Ordens × 022.26 e §7:** a 022.26 ("pilotos executam automaticamente ordens válidas") é substituída pela probabilidade de obedecer; o criador aprovou a desobediência na V1 com cálculo transitório (Rodada 23, 17/12/2026; entradas pela Rodada 24).
- **Moral × 016.25, 017.09 e §§3–5:** na V1 a vedação de moral e satisfação continua (D = 100 e sem M; a Rodada 24 não simula personalidade nem moral). A V2 a revoga só neste uso: moral M na fórmula de obediência (23.2) e efeito do favorecimento recorrente em moral e relações (05R.4), conforme a EV-02, que reserva a moral para a V2.
- **Temperatura do ERS × 018C.19:** exceção à temperatura única da unidade de potência, só para o ERS, valendo na V1 para testes (Rodada 15, variante V2 aprovada; ver 13A.1). Nas rodadas, "• Vn aprovada" no título indica a variante escolhida; quando o texto fala em versão do jogo, diz "na V1"/"na V2" (ex.: Rodada 24).
- **Vácuo (05K.10 × 022.18):** a 05K.10 manda usar apenas efeitos existentes; como o vácuo não existe (022.18; controle "sem vácuo" das ECO-V1-05I.2), nenhum efeito novo é criado. 022.18 mantida.
- Nenhuma outra divergência encontrada nesta parte.

### 13B. Sessões, resultado e temporada (Rodadas 27–42, 17/12/2026)

#### 13B.1 Início e identificação da carreira (Rodada 27)
**[E]** Enquanto houver uma só modalidade jogável, "Nova carreira" abre direto a criação da equipe; o seletor aparece só com duas ou mais, sem opções bloqueadas. Cada partida guarda a modalidade numa chave estável (`"formula"`), independente do nome exibido; partida antiga sem o campo, do formato conhecido, é lida como `"formula"`; chave desconhecida não é substituída. Em "Continuar" e "Carregar", carreira e categoria aparecem separadas (ex.: "Fórmula Empire • Empire Silver"); promoção ou rebaixamento muda só a categoria. Mantidos o menu inicial e os cinco espaços de salvamento.

#### 13B.2 Relatórios do último GP (Rodadas 28–30)
Calculados sob demanda, por piloto da equipe, sem comparação entre pilotos, sem alterar a física e sem guardar os relatórios calculados de GPs anteriores (os dados de origem seguem a retenção da 026.16 e da §9: tempos por volta e telemetria por setor da temporada atual completos). Sem dados → "Sem dados"; amostra pequena → "Amostra insuficiente".
- **[E] Ritmo e regularidade (28.1–28.2):** por trecho entre paradas, só voltas completas e válidas (fora largada, relargadas, entrada e saída dos boxes, bandeiras e neutralizações), sem corrigir combustível; mínimo de três voltas. Ritmo R = mediana dos tempos; regularidade D = mediana(|t − R|), sem alterar o atributo Consistência.
- **[E] Parada estimada × realizada (28.3):** perda realizada = tempo pela via dos boxes − referência pela pista (mesmos pontos, espera e serviço uma vez); Δ = realizada − estimada; sinaliza mudança de neutralização; sem posição de retorno nem projeções.
- **[E] Recursos (29):** desgaste por eixo em pontos percentuais por 100 km, separando danos de incidente; combustível consumido − previsto para o mesmo percurso, com a previsão congelada na confirmação pré-largada; energia não armazenada por falta de espaço (Silver e Gold): máx(0, ηr × mín(Efrenagem, Pcaptação × Δt/3600) − (C − B)), acumulada por volta.
- **[E] Setores (30), sempre com três setores:** volta teórica = soma das melhores parciais (≥ 3 voltas elegíveis); diferença por setor da melhor volta real para a melhor parcial; evolução = mediana das três últimas − mediana das três primeiras parciais (≥ 6 voltas), sem atribuir causa.

#### 13B.3 Bateria em Silver e Gold (Rodada 31; retoma 05M.6, 05M.9, 05M.10)
- **[E] Reserva por piloto:** 0% a 50% em passos de 10% (padrão 0%); piso vale para toda descarga, inclusive ataque; R = C × r; energia liberada = máx(0, B − R). Carga abaixo do novo piso suspende a descarga até recuperar.
- **[E] Voltas até a reserva:** gasto líquido g por volta (retirada − armazenada) nas três últimas voltas verdes, sem boxes e no mesmo nível; G = média; estimativa = (B − R)/G; mensagens "Limite atingido", "Aguardando dados" e "Carga estável ou em alta". Sem sugerir nível.
- **[E] SC e VSC:** descarga e ataque suspensos (Psol = 0), recuperação só em frenagens reais; o nível normal é guardado, pode ser revisto e é aplicado na liberação; sem devolver ativações consumidas.

#### 13B.4 Alertas durante a corrida (Rodada 32)
Limites existentes mantidos. **[E]** "Reserva atingida" aparece no painel sem reduzir a velocidade; alertas de carga real seguem (crítico ≤ 5%, atenção ≤ 20%), e havendo coincidência prevalece a gravidade física com a informação da reserva. Pneus por eixo: crítico ≤ 15, atenção ≤ 30; o carro mostra o mais grave, sem esconder os valores. Avisos simultâneos dos dois carros agrupados por passo; entre comandos automáticos de velocidade, vale o mais restritivo, respeitando as preferências; nunca acelera simulação já mais lenta ou pausada; sem retomada automática; suspensão obrigatória prevalece.

#### 13B.5 Chuva e compostos (Rodadas 33 e 34)
- **[E] Água (33):** mostra a água atual W% e a variação nos últimos 60 s simulados (pausa não avança a janela), sem extrapolar. Faixas: W < 20%, 20–65%, > 65%; aviso de rádio só quando nova faixa se mantém por 10 s; leitura visual imediata e aviso de início de chuva mantidos; as faixas não obrigam composto. Mudança de faixa depois de escolhido o jogo da próxima parada é destacada, com opção de manter ou revisar até o limite operacional; sem resposta, mantém. Previsão de 15/30/60 min continua separada da medição.
- **[E] Regra de compostos (34):** dois compostos secos distintos na corrida, salvo uso de intermediário ou chuva intensa; descumprimento: desclassificação (regra existente). Conta o composto usado por **um setor completo na pista**, com a corrida em andamento, inclusive sob SC/VSC; montagem no grid, nos boxes ou sob vermelha não conta. Painel: "Cumprida", "Pendente" (x de 2) ou "Dispensada por uso de pneus de chuva" — chuva na pista, sozinha, não dispensa. Aviso único quando o plano não permite mais cumprir, sem bloquear nem impor parada.

#### 13B.6 Penalidades de tempo (Rodada 35)
**[E]** Saldo P = soma das penalidades confirmadas, distintas (ID único) e não cumpridas, sem fracionar. Ao confirmar a parada, escolher cumprir todo o saldo nos boxes ou deixá-lo para o resultado (padrão); a lista a cumprir fica fixa quando o carro ocupa a posição de atendimento; sem parada, o saldo vai para o resultado. Tempo oficial = cronometrado + saldo pendente no fim. Parada = fila + punição + serviço; a punição começa com o carro parado e o box livre; nenhuma troca antes de terminar; vaga ocupada = punição + serviço. Ex.: fila 3 s, punição 5 s, serviço 2,5 s → parada 10,5 s, vaga 7,5 s.

#### 13B.7 Apuração e desempates (Rodadas 36 e 37)
- **[E] Classificação do abandono:** 10 × distância do piloto ≥ 9 × distância do vencedor, pela distância oficial (inclui a fração da volta, sem desvios), sem arredondar; desclassificação prevalece.
- **[E] Ordem:** mais voltas completas; na mesma volta, tempo da última passagem + penalidades pendentes. A fração da volta só serve para a elegibilidade.
- **[E] Volta mais rápida:** se o autor da mais rápida válida não se classificar, ninguém recebe o ponto; volta anulada fica fora; abandonado classificado pelos 90% é elegível.
- **[E] Chaves de desempate (crescentes, tempos internos):** corrida (−voltas, tempo ajustado, tempo na linha, posição no grid, ID); volta mais rápida (duração, instante de conclusão, grid, ID); campeonatos (−pontos, −vitórias, −2ºs, … até a última posição; depois resultados GP a GP do mais recente ao mais antigo, melhor carro e depois o segundo para construtores; ausência = depois da última posição; ID estável). Sem pontos extras.

#### 13B.8 Título, valor das posições e disputas (Rodadas 38–40 e diretriz de 17/12/2026)
- **Diretriz [D]:** o jogo valoriza a disputa por **todas** as colocações, inclusive fora da luta pelo título (ex.: 3º × 4º nos construtores: prêmio anual e pontos de acesso). A eliminação do título não encerra os objetivos.
- **[E] Máximo disponível:** piloto 26N; construtor 44N (N = GPs restantes). "Título garantido" se líder > vice + M; "Fora da disputa" se pontos + M < líder; empate possível mantém em aberto. Só informativos.
- **[E] Painel de disputa (39):** rival à frente e atrás, diferença para igualar, saldo a defender, ganho líquido = diferença + 1; impossível por pontos quando excede o máximo; Δprêmio pela fórmula linear dos construtores e Δacesso (25/15/5 no Top 3, só Bronze e Silver), como projeção; resumo pós-GP com o mesmo rival ("tirou 6 pontos do terceiro…").
- **[E] Campeonato ao vivo (40):** classificação provisória com as posições do instante, bônus provisório de volta rápida uma vez, desempates da 37 e pendências (punições, compostos), sem presumir desclassificação; disputa fixada com saldo e impacto "se a temporada terminasse assim"; impacto de ultrapassagem concluída ou defesa, agrupado, sem histórico permanente.

#### 13B.9 Promoção e permanência (Rodadas 41, 42 e revisão de 41.3)
- **[E] Caminho para a promoção (Bronze e Silver):** posição mínima de construtores para chegar a 50 pontos de acesso (bônus 25/15/5); com A ≥ 50, ainda é preciso Top 3; reserva exigida (base US$ 5 mi para Silver, 15 mi para Gold, inflação uma vez), caixa próprio livre elegível e falta financeira, sem empréstimos nem prêmios projetados; instalações mínimas em lista separada. "Aguardando seleção" até a confirmação.
- **[D] Prioridade do jogador (revisão de 41.3, 17/12/2026):** o jogador habilitado recebe **sempre a primeira oferta** da vaga, mesmo atrás da IA em acesso ou classificação; a IA só é consultada se ele recusar ou não estiver habilitado; entre equipes da IA: mais pontos de acesso, melhor posição de construtores, mais pontos de construtores, ID estável. Promoção é opcional depois da oferta. Mantidos Top 3, 50 pontos, reserva, instalações e o limite por transição da 45.2.
- **[E] Permanência (Silver e Gold):** disputa pela penúltima posição (D = penúltima − última; necessário D + 1; acima de 44N, inalcançável por pontos, sem confirmar rebaixamento). "Risco esportivo" para o último; queda esportiva só com promoção confirmada da inferior e substituta distinta; Bronze não cai.
- **[E] Painel financeiro (42.3, conciliado na Rodada 43):** valor vencido em aberto, data do vencimento mais antigo e dias até o próximo marco; caixa zero sozinho não inicia contagem; pagamento parcial não reinicia o prazo da mesma ocorrência.

#### 13B.10 Divergências com as §§1–11
- **Setores:** 014.08 e 026.06 ainda citam cinco setores; vale três (§11.4).
- **Promoção (§12.1 Top 3):** confirmado.
- **Prioridade do jogador (revisão de 41.3, 17/12/2026) × 013.07, 029D.30, 031A.12 e §1 (prioridade por pontos):** decisão expressa do criador; exceção declarada a "mesmas regras para jogador e IA" (025.01), só na ordem da oferta da vaga.
- **42.3 × 031A.07–09:** prazos conciliados na Rodada 43 (parte 13C).

### 13C. Finanças, mudança de categoria e comercial (Rodadas 43–49C, 17–18/12/2026)

#### 13C.1 Prazos de atraso e recuperação (Rodada 43; concilia 42.3 com ECO-V1-03/04 do PR nº 98)
- **[E] Marcos:** o alerta começa no primeiro vencimento obrigatório não pago integralmente após a tentativa de quitação; conta-se a idade do **vencimento original mais antigo ainda aberto** (pagamento parcial não muda essa data). **Aos 90 dias, crise; aos 120 dias, insolvência**, se ainda houver atraso após a tentativa de pagamento. Painel com o próximo marco (ex.: dia 94 → faltam 26 para a insolvência). Sem vencidos, o contador se encerra. **Desloca de 90 para 120 dias as consequências de insolvência da 031A.07–08, inclusive na Bronze.**
- **[E] Silver e Gold:** insolvência confirmada antes do encerramento mantém a equipe em recuperação até o fechamento, com investimentos opcionais suspensos (D164) e só operações essenciais viáveis (D165), sem caixa gratuito nem cancelamento automático de contratos. Na virada, depois dos acertos, se persistir, há três saídas (D38, que concilia a 031A.09 e a §2): recuperação viável na inferior **e** substituta confirmada → rebaixamento; recuperação viável **sem** substituta → segue em recuperação na categoria atual, com o orçamento dela (13C.3); recuperação inviável → fim de carreira. Atraso regularizado não impõe queda só pelo histórico. Na Bronze não há espera pelo encerramento. IA conforme 031A.10.
- **[E] Saída da recuperação:** quitação integral não encerra a recuperação; o primeiro dia regular é o seguinte à quitação; saída exige, juntos, sem vencidos, projeção sustentável por 90 dias, dois carros operacionais, capacidade técnica e **90 dias regulares consecutivos**; novo atraso reinicia a contagem.

#### 13C.2 Viabilidade da recuperação em Silver e Gold (Rodada 44)
- **[E] Proteção:** substitui a reserva agregada da D37 pelo **maior déficit acumulado** dos compromissos líquidos da temporada seguinte na categoria inferior (entradas garantidas e despesas obrigatórias, depois de acertos, vendas permitidas e refinanciamento; na mesma data, despesa antes da receita — critério prudente só desta **projeção**; o processamento real segue a DEV-013 §4.5, de 23/12/2026, com receitas antes da folha). Margem de recuperação = caixa após os acertos − proteção; atendida com margem ≥ 0.
- **[E] Prévia de vendas** escolhidas pelo jogador, recalculando caixa, receitas, despesas e capacidade técnica, com o primeiro compromisso descoberto; recursos protegidos não podem ser vendidos.
- **[E] Inviabilidade** só depois de avaliação completa: dados incompletos nunca equivalem a inviabilidade; se o plano escolhido falhar e houver alternativa viável, a escolha volta ao jogador; o jogo não cria crédito nem vende sozinho.

#### 13C.3 Promoções, rebaixamentos e escolha das equipes (Rodadas 45–47 e revisão de 45.2)
- **[D] Limite por transição (revisão de 45.2, 17/12/2026):** por temporada e por transição (Bronze–Silver e Silver–Gold), **uma troca regulamentar e até uma adicional por insolvência**; cada troca exige uma equipe elegível que aceite subir e outra, distinta, que desça; cada equipe muda no máximo uma categoria; grids de 16, 14 e 12 preservados; o teto não garante preencher as vagas.
- **[E] Quem desce:** entre candidatas com insolvência persistente e recuperação viável, a pior colocada nos construtores (desempates da 37); sem candidata financeira, a regra esportiva; com duas substitutas, a última ocupa a vaga esportiva e a pior entre as demais candidatas financeiras ocupa a adicional; com uma só substituta, prioridade financeira (031A.11). Sem vaga de descida, recuperação na categoria atual com o orçamento dela (D38), sem encerrar a carreira só por isso.
- **[D] Elegibilidade nas duas vagas (Rodada 47):** Top 3 oficial **e** 50 pontos de acesso (saldo com o bônus anual contado uma vez) **e** caixa e instalações aptos, para jogador e IA, nas duas vagas. A última da Silver não sobe à Gold. Quem fica em 4º ou abaixo mantém os pontos. Se só uma equipe habilitada aceitar, faz-se só a troca financeira prioritária; o 4º colocado nunca é convidado.
- **[E] Decisão do jogador:** uma por virada; "Permanecer" recusa as duas vagas daquela transição, sem zerar pontos; a prioridade volta na temporada seguinte. Painel do objetivo: com saldo < 25 não alcança 50 nesta temporada; 25–34 precisa ser campeão; 35–44 até 2º; ≥ 45 até 3º ("Pontos atingidos • Termine entre os três primeiros").
- **[E] Prévia de subir × permanecer:** atributos dos engenheiros com a redução de 20% (por atributo, sem nota agregada) e pontos de acesso (zero ao subir; saldo ao permanecer).

#### 13C.4 Engenheiros na mudança de categoria (Rodada 48)
**[E]** Resolve os "atributos elegíveis a definir" da 018F.24. Redução relativa de 20% (já aprovada) aplicada às **sete especialidades de projeto** (aerodinâmica, carroceria, potência, híbrido, transmissão, chassi e suspensão, sistemas auxiliares) e, na engenharia de corrida, a **acerto e análise de dados**; preservados inovação, precisão, produtividade, estratégia e comunicação; mesma regra para generalista, especialista e engenheiro-chefe; nada para pilotos e demais profissionais. Usa o valor interno anterior à troca e arredonda só a exibição (uma casa); só quem acompanha a equipe; uma vez por transição e engenheiro; a prévia não grava. Ex.: 83 → 66,4 → 53,12 em duas mudanças.

#### 13C.5 Contratos e orçamento na mudança de categoria (Rodadas 49 e 49A)
- **[E] Tela comparativa** (permanecer × mudar), informativa no rebaixamento obrigatório, sem lançar nada: contratos de pilotos e funcionários vigentes são mantidos; **comerciais e de fornecedores encerrados pela mudança, sem multa**; obrigações já constituídas continuam devidas. Diferença de receitas contratuais garantidas (sem bônus condicionais, propostas não assinadas e prêmios hipotéticos), como projeção. Ocupação do teto da próxima temporada pela folha garantida de engenharia, fabricação e operação esportiva (pilotos e demais fora); "Aguardando definição do teto" se zero.
- **[D] Contrato plurianual (49A, 17/12/2026):** total nominal = valor anual × anos; antecipação só da temporada que começa; na troca de categoria, liquidar uma vez direitos e obrigações constituídos e encerrar as parcelas futuras sem indenização automática. Saldo do ano = máx(0, conquistado − já recebido). Patrocinador: vínculo encerra na promoção; se a meta foi cumprida e a marca tiver interesse e orçamento, pode vir proposta de continuidade com valor e meta da nova categoria. Investidor: aporte do ano separado do acerto por posição (**[D] 25/12/2026:** vale a 029A.03, capital inicial único recebido integralmente; o "aporte anual" da 49A.3 é o valor do investidor no ano do contrato, sem novo aporte a cada temporada); antes de assinar, três cenários (meta, uma acima, uma abaixo); ano fechado na origem antes das propostas da nova categoria; mesmas condições para a IA.

#### 13C.6 Centro Comercial, licenciamento e torcida (Rodadas 49B revisada e 49C — **V2**)
**[D] para a V2** (design aprovado, sem balanceamento):
- Jogador define orçamento de marketing, escolhe campanhas, contrata a equipe comercial, evolui o Centro Comercial e decide os acordos; a equipe executa. Frentes: Marketing e Torcida, Licenciamento, TV da Equipe (alcance gratuito ou assinaturas de bastidores, sem duplicar a transmissão). Campanhas simultâneas = mín(vagas do centro, equipes de campanha, campanhas financiadas). Subir o centro não dá fãs por si.
- Licenciamento: a parceira produz, precifica, distribui e assume o estoque; o clube recebe só royalties sobre vendas líquidas elegíveis; qualidade baixa eleva o risco de reclamações.
- Torcida: painel mensal com total, tendência, saldo, motivos e comentários curtos ligados a acontecimentos simulados; F_final = F_inicial + entradas únicas − saídas únicas; falta de campanha reduz aquisição sem baixa automática; sem repetir perdas nem reaplicar o multiplicador de reputação.
- Campanha financiada pela equipe, pela marca ou dividida (custo da equipe = total − aporte da marca); campanha da marca sempre depende de autorização (aprovar, pedir alteração ou recusar; pode-se exigir a retirada de oferta de crédito); versão aprovada guardada; P(desvio publicado) = P(tentativa) × (1 − P(detecção)); equipe comercial melhor detecta mais e avalia melhor a reputação real da marca (margem candidata = máxima × (1 − competência/100)).

#### 13C.7 Divergências com as §§1–12
- **Insolvência (§ "Receitas, prêmios, custos e teto" e 031A.07–08):** na leitura vigente, crise aos 90 dias e **insolvência aos 120**, com 90 dias regulares para sair (13C.1). A DEV-014 registra só a data da vencida mais antiga, compatível com essa contagem.
- **Fim de recuperação na virada × 031A.09 e §2:** três saídas da D38 (13C.1); falta de substituta, sozinha, não leva a fim de carreira.
- **Promoção (§12.1):** Top 3 confirmado e estendido às duas vagas (Rodada 47); prioridade do jogador (13B.9).
- **029D.29, 029D.31, 031A.11 e §1 ("até uma troca por transição"):** limite por transição pela revisão de 45.2 (até duas trocas). O catálogo `promotion_rules` (`promotionsPerTransition: 1`, dormente; DEV-012 §4.13) será ajustado na entrega da virada (PEND-CONS002-03, 0.4.0).

### 13D. Pré-temporada, pessoas e engenharia (Rodadas 50–61, 18/12/2026)

#### 13D.1 Patrimônio na mudança de categoria (Rodada 50)
**[E]** O patrimônio fica com a equipe; consulta sem vendas, compras, adaptações ou despesas automáticas. Instalações: nível utilizável = mín(nível instalado, limite da categoria), liberado sem nova construção ao voltar; a 50.1 aplica só limites já definidos e, sem limite aplicável, usa o nível instalado. Como não há limite de nível por categoria (016.04 e §3), hoje nível utilizável = nível instalado; a fórmula fica dormente. Peças: cada unidade conferida uma vez — prontas, dependentes de ação permitida (reparo, adaptação autorizada) ou impedidas, com motivo; nenhuma adaptação presumida. Dois carros: por tipo de peça, quantas faltam para completar as duas montagens, com atribuição ótima de unidades compatíveis a vagas (sem contar reservas).

#### 13D.2 Testes de pré-temporada (Rodadas 51, 51A e 51B)
- **Base:** cinco sessões de um dia por equipe, em circuitos do calendário; reserva pode participar; desgaste e falhas mecânicas, **sem acidentes**.
- **[E] Sessão:** pode-se testar com um carro enquanto o outro espera peças; a sessão conta uma vez pela equipe na primeira saída à pista; data sem saída expira. **Cinco jogos de pneus por carro participante**, escolhidos livremente entre os compostos, com "copiar seleção para o outro carro"; sem transferir cota do carro ausente nem acumular. Peça sujeita a cota usada só em testes não ocupa cota; conta uma vez, pelo ID, no primeiro uso oficial.
- **[E] Aproveitamento:** volta de instalação opcional (sintomas detectáveis pela telemetria, sem sorteio extra, fora da amostra de ritmo); plano B por carro, ofertado no box se o principal ficar inviável (no modo delegado só se autorizado); simulação de corrida com progresso = mín(100, 100 × km da tentativa / distância do GP) e maior sequência sem parar, sem somar tentativas nem prever quebra.
- **[E] Compatibilidade entre peças (51B, experimental):** par sem evidência aparece como **"Sem teste"** (ou "Em análise"), sem percentual nem aviso que revele o resultado; cálculo interno da 05F desde o primeiro uso, neutralidade de 70%, igualdade jogador/IA. Revelação por pré-temporada e treinos livres ao atingir N voltas válidas comparáveis, N = máx(5, teto(6 − 3Q)), Q = (0,50 consistência + 0,30 experiência na pista + 0,20 comunicação do engenheiro)/100; corrida revela no relatório pós-corrida; classificação não gera evidência; túnel revela só as ligações aerodinâmicas. Histórico por par de assinaturas técnicas, compartilhado entre os dois carros; mudança de versão ou material exige nova evidência só nas ligações afetadas; desgaste não apaga. **Substitui a prévia numérica para pares desconhecidos** em 05F.2, 05F.5 e 05F.6 (diverge de 018B.06, 018B.22, 018C.07 e 018D.06).
- **[E] Resumo para o 1º GP (52):** cobertura "X de Y" de pares confirmados da montagem; voltas restantes por amostra; falhas dos testes com estado ("Sem intervenção", "Reparada, ainda sem teste", "Testada após reparo") e km desde o último reparo. Sem nota geral nem bloqueio por falta de teste.

#### 13D.3 Piloto reserva e fadiga (Rodadas 53 e 53A)
- **Atualização:** a base "dois titulares e um reserva" da Rodada 53 foi alterada para **dois reservas** (90.3/90.4, §12.2); as regras abaixo valem para qualquer reserva.
- **[E] Escalação:** substituição antes do início do evento, vale pelo fim de semana e conserva a cota do carro. Comparação lado a lado (fadiga, experiência no circuito, adaptação, último teste) sem nota nem previsão. Experiência só para quem pilotou: XP-base = 2 × treinos livres + 1 × classificação + 4 × corrida (9 num GP completo); titular ausente recebe zero. Escalação gravada por GP; no seguinte, volta o titular se elegível, com opção "Repetir escalação"; nunca o mesmo piloto nos dois carros.
- **[D] Diretriz de calibração (18/12/2026):** os melhores pilotos disputam a temporada inteira sem rodízio por cansaço; na Gold a troca por fadiga é rara ou inexistente. Fadiga de acidente é aceitável e pode justificar o reserva (sem troca automática nem no evento em andamento).
- **[E] Fadiga:** fadiga seguinte = limitar(anterior + carga − recuperação, 0, 100), recuperação uma vez por intervalo, mesmas curvas em todas as categorias; nenhuma troca automática. **Meta de validação na Gold:** ≥ 99% das temporadas individuais normais de 24 GPs sem pressão de troca por fadiga (pressão = o reserva só é preferível por causa do cansaço, em simulação pareada).

#### 13D.4 Evolução, treino e jovens (Rodadas 54 e 55)
- **[E] Histórico por atributo** (início da temporada, atual, variação) e estimativa de potencial com incerteza de até 5 pontos, sem revelar o real nem ressortear; acompanha o piloto entre equipes.
- **[E] Plano de treino persistente** com até três prioridades; trocar o foco preserva ganhos e consumo do limite anual; ganho aplicado = máx(0, mín(calculado, limite anual − ganhos do ano, potencial − atual)); perdas físicas não liberam margem; sem ganhos automáticos.
- **[E] Jovem financiado × reserva:** compensação em transferência elegível = **1,5 × mensalidades efetivamente pagas** (029D.20); a partir dos 18 anos, negociação se elegível.
- **[E] Academia:** jovens de 16 a 23 anos, **uma vaga por nível do centro, até quatro**; filtro salvo com até três atributos mínimos e destaque uma vez para quem passa a atender; relatório trimestral; **prioridade contratual de sete dias** à financiadora para a proposta fechada, sem contraproposta nem reinício; recusa ou prazo vencido liberam o rival; sondagem, recusa ou fim natural aos 24 anos não geram crédito.

#### 13D.5 Contratos e disponibilidade de pessoal (Rodadas 56 e 57)
- **[E] Vencimentos:** destaque a 90 dias e reforço a 30, uma vez por contrato; proposta de renovação ou busca de substitutos; prazos de propostas separados (inclusive os sete dias da academia).
- **[E] Comparação financeira:** desembolso, variação mensal da folha e compromissos garantidos até o fim da temporada; bônus à parte. **Multa por vínculo rompido = 25% dos salários restantes do contrato** (pro rata por dia em cada mês); profissional livre sem multa; contratar de rival paga a multa do vínculo de origem, uma vez.
- **[E] Troca em uma confirmação:** saída e entrada numa decisão só, revalidando vínculos, capacidade, inscrição, caixa, teto e oferta; qualquer falha desfaz tudo sem multa; termos mudados exigem nova confirmação.
- **[E] Disponibilidade:** por atividade, profissionais habilitados e livres (cada pessoa conta uma vez, sem duas vagas simultâneas); previsão do primeiro início com equipe, espaço e recursos, sem reservar nem criar fila; impacto de uma escolha em outro serviço selecionado (atraso previsto). Sem fadiga de funcionários nem fila de manutenção.

#### 13D.6 Engenharia, projetos e estreia (Rodadas 58–60)
- **[D] Materiais pertencem à empresa (58, correção de 18/12/2026):** opções de materiais iguais para qualquer chefe de projeto; saída ou troca do engenheiro-chefe não mexe em materiais. Comparação de candidatos por especialidade, disponibilidade e versões anteriores do componente com horas suas (informativo, sem bônus). Troca de chefia em projeto em andamento: preserva o trabalho validado, pausa só o projeto sem responsável, o novo chefe assume o restante (sem multa técnica fixa). Unidades fabricadas da mesma versão comparadas por atributos de saída, sem atribuir causa automaticamente.
- **[E] Modalidades de projeto** (fatores de prazo, custo e potencial de melhoria): rápido 0,60 / 0,80 / 0,75; normal 1 / 1 / 1; prolongado 1,60 / 1,50 / 1,25. Ganho marginal de mais um engenheiro mostrado antes de comprometer; redução total por equipe ≤ 30% do prazo-base. Primeiro GP viável por carro considerando projeto, fabricação, inspeção, transporte, montagem e janelas de envio, sem contar a mesma unidade nos dois carros.
- **[E] Resultado e estreia:** desvio por atributo em relação à faixa prevista e à versão anterior; revisão = 20% do custo-base normal e 25% do prazo-base normal (029E.1.21), sem garantia de ganho; ativação definitiva por carro; o carro atualizado só volta à versão substituída em reposição emergencial elegível.

#### 13D.7 Transição regulamentar e desenvolvimento antecipado (Rodadas 61 e 61.4–61.6)
- **[E] Calendário em duas etapas:** no início do quinto ano, aviso de que o novo regulamento vale na temporada seguinte; após o GP 12, requisitos técnicos definitivos publicados para todos e projetos da mudança liberados (altera a antecedência da 013.13). Sem uso antecipado em sessões oficiais; despesa no teto do ano em que ocorre.
- **[E] Janela de janeiro (61.2) e estoque (61.3):** o original anterior sai da produção na virada; sem projeto novo válido, uma única versão adaptada provisória pode iniciar fabricação até 31/1; a partir de 1/2, só o novo projeto; ordens iniciadas podem terminar; nenhuma peça gratuita. Elegibilidade pela temporada de destino da unidade (61.3): unidade fabricada em dezembro para a nova temporada compete a partir da vigência se cumprir os requisitos; unidade destinada ao ano encerrado fica impedida, inclusive em janeiro; peças antigas não mudam com a adaptação do projeto.
- **[E] Limite de desenvolvimento antecipado (experimental):** L(p, N) = 3,5% + 11,5% × (p − 1)/(N − 1); L_final = mín(15%, (L_anterior + L_atual)/2, L_atual + 1,5 p.p.), com L_anterior = L(posição final de construtores do ano anterior, N) e L_atual = L(posição após o GP 12, N); sem histórico na categoria, máx(5%, L_atual); congelado após o GP 12. Até o GP 12, todos podem antecipar até 3,5%; depois, só o saldo. Saldo = máx(0, teto × L − antecipado − compromissos antecipados em aberto); novo gasto ≤ mín(saldo, margem livre do teto, caixa livre). Validação por simulação comparando quatro modelos antes de adotar. **O limite vale todos os anos** (61.5), não só na mudança quinquenal; a janela de janeiro (61.2) e a separação do estoque (61.3) valem na transição regulamentar.

#### 13D.8 Divergências com as §§1–12
- **Reserva (Rodada 53 × 90.3/90.4):** vale dois reservas por equipe (§12.2).
- **Compatibilidade (51B × 018B.06, 018B.22, 018C.07, 018D.06):** prevalece a 51B ("Sem teste" até haver evidência).
- **Materiais (58):** substitui qualquer orientação que ligue materiais ao engenheiro-chefe.
- **013.13:** antecedência dos requisitos técnicos pela 61.1.
- **Limite antecipado anual (61.5) × 031A.17 e 018A.10:** o desenvolvimento antecipado continua permitido, mas limitado todos os anos pela 61.4–61.5.
- **Instalações (50.1) × 016.04:** sem conflito enquanto não houver limite por categoria (fórmula dormente).
