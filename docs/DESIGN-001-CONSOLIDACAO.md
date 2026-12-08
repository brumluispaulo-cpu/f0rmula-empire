# DESIGN-001 — Consolidação das decisões visuais
Data: 08/12/2026. Fonte: rodada de aprovação dos protótipos pelo criador. Complemento normativo ao GDD-MESTRE após integração deste documento. Não constitui implementação nem autorização para iniciar entregas técnicas ainda bloqueadas.

## Decisões expressas posteriores ao GDD
- Nome comercial: Fórmula Empire Manager. Preservar identificadores internos F1000 e repositório.
- Categorias visíveis: F Bronze (F3000), F Silver (F2000), F Gold (F1000).
- Manter CINCO setores por circuito, sem subdivisões. A proposta de três setores foi expressamente descartada. Nenhuma refatoração para três setores.
- Símbolos/logotipos e capacetes podem usar cores independentes dos carros. Uniformes de pilotos e funcionários seguem as cores da equipe.
- Multa máxima de investidor: 65% do valor anual do contrato. Bônus máximo permanece 25%. Escada intermediária de multas ainda requer confirmação explícita: proposta 1=5%, 2=10%, 3=20%, 4=30%, 5=40%, 6=50%, 7=60%, 8+=65%; não implementar valores intermediários novos como definitivos sem validação.
- Reputação 0–100, inicial 10. Iniciante pode contratar perfil competitivo; ambicioso exige 30 e elite 50. Para os demais, proposta de limiares 0/10/10 (conservador/moderado/competitivo), permitindo os três na criação. Não confundir elegibilidade com garantia de proposta futura.
- Aumentar custo incremental de upgrades de qualquer estrutura em 50%. Interpretação apresentada e aprovada com o design: construção NV1 mantém preço-base, manutenção e prazos inalterados. Multiplicadores NV1–10: 1; 1,125; 1,5; 1,875; 2,25; 3; 3,75; 4,5; 6; 7,5. Custo acumulado das quatro obrigatórias: NV1 $1,4M; NV3 $5,075M; NV5 $10,85M, antes de inflação.
- Infraestrutura mínima das quatro obrigatórias (sede, fábrica, garagem, almoxarifado): Bronze NV1, Silver NV3, Gold NV5.
- Promoção exige terminar P1/P2/P3 no campeonato de construtores da temporada recém-encerrada, cumulativamente com >=50 pontos de acesso, reserva própria livre ($5M Silver/$15M Gold corrigidos pela inflação), infraestrutura, vaga e aceitação. Pontos preservados se recusar; P4 ou pior na temporada seguinte impede promoção mesmo com demais requisitos. Mesma elegibilidade esportiva para IA. Reiniciar pontos ao efetivar promoção ou rebaixamento conforme GDD; recusar promoção não reinicia pontos. Preservar desempates e limite de uma promoção por transição.
- Conservar regras GDD não modificadas. Não confundir exemplos fictícios de protótipos com balanceamento aprovado.

## Inventário visual aprovado (24 protótipos, 23 interfaces/revisões distintas)
01 Classificação original: substituída por 24.
02 Treino livre: mapa, tempos, dados, estratégia, acerto, sessão; 2 TL de 35 min, três programas (configuração/classificação/corrida).
03 Corrida: mapa ampliado, comandos, tempos, dados, estratégia, acerto, sessão. Comandos individuais independentes e acesso rápido às decisões; sem menu gerencial lateral.
04 Pré-sessão: visão geral, carros, pneus, acerto, estratégia; validar disponibilidade e quotas.
05 Pós-sessão: resultados, voltas, estratégia, carros, engenharia; relatórios por piloto e sessão.
06 Central da equipe: Início, Empresa, Pessoas, Engenharia, Garagem, Mercado, Competição, Análises. Cabeçalho compacto, caixa, posição, calendário, pendências, avanço de três dias interrompido por evento obrigatório.
07 Empresa: finanças (resumo, movimentações, empréstimos), instalações, contratos. Separar caixa e teto.
08 Pessoas: pilotos, funcionários, academia. Atributos individuais, contratos, carreira, treinamento; sem nota geral.
09 Engenharia: desenvolvimento, testes, fabricação, almoxarifado. Prioridades total 100 pontos; projetos e unidades físicas separados.
10 Garagem: montagem, acertos, manutenção, quotas; seleção de carro e componente, legalidade, disponibilidade e condição.
11 Mercado: materiais, componentes, pilotos, funcionários, fornecedores. Comprar/vender somente bens elegíveis; propostas aceitas ou recusadas.
12 Competição: calendário, campeonato, circuitos, regulamento, progressão. Aplicar requisitos novos de promoção.
13 Análises: esportivo, engenharia, gestão, histórico. Relatórios compactos, cinco setores, sem exportações.
14 Menu inicial: continuar, nova carreira, carregar, configurações, tutorial, créditos; offline.
15 Criação: carreira, identidade, personalização, investidor, estrutura, revisão. Cinco espaços; início Bronze.
16 Personalização: identidade, logotipo, pintura, uniformes; símbolos e capacetes independentes de cores do carro, uniformes vinculados. Biblioteca proposta de 10 formatos, 30 símbolos, 48 cores e 10 pinturas; validar ativos originais/licenciados.
17 Investidor: proposta, simulação, contrato. Atualizar limites e reputação conforme decisões acima.
18 Estrutura inicial: complexo esquemático, instalações, orçamento; 14 estruturas (4 obrigatórias, 3 complementares, 7 centros). Atualizar custos e níveis mínimos; aquisição inicial imediata conforme GDD, validar regras detalhadas de níveis opcionais.
19 Saves: cinco carreiras, principal + duas cópias, confirmação de exclusão, recuperação, saída segura. Autosave só após corrida; manual em gerenciamento/entre sessões, nunca em sessão ativa mesmo pausada; offline local sem exportação/nuvem.
20 Configurações: interface, áudio, desempenho, simulação. PT-BR/EN, texto pequeno/normal/grande, 30/60 FPS independentes do motor, três volumes, sem música; preferências de pausa por ocorrência, pausa obrigatória em segundo plano.
21 Tutorial: opcional, guiado, biblioteca de nove módulos/36 lições propostas, ajuda contextual, exercícios isolados sem vantagens. Conteúdo completo previsto no beta.
22 Notificações: informação/importante/crítica, filtros, leitura distinta de resolução, comunicação textual de engenheiros, confirmações de ações irreversíveis, supressão de repetição. Sem notificações externas.
23 Encerramento: resultados, financeiro, pessoas, promoção, contratos, nova temporada. Aplicar Top 3 e requisitos acumulados. Fechamento na ordem 031A.30.
24 Classificação definitiva: Mapa, Tempos, Dados, Estratégia, Acerto, Sessão. Cabeçalho compacto, sem barra lateral, mapa com zoom e cinco setores; Q1/Q2/Q3 18/15/12 minutos, Bronze 32/22/10, Silver 28/20/10, Gold 24/18/10. Tempos e linha de corte; comandos individuais de saída, composto/jogo, combustível, tentativa; cinco ajustes 0–100 passo 5, bloqueio regulamentar após classificação; grid oficial após penalidades. Quadro de compostos apresenta utilização média consumida, controles individuais condição restante. Apenas categoria ativa.

## Sistema visual e critérios de consolidação
Tema escuro: fundo #111827, painéis #1f2937, ação #2563eb, texto #e2e8f0, sucesso #16a34a, crítico #dc2626. Cores da equipe como identidade, não substituem sinais de estado; ícones e texto complementam cores. Paisagem Android prioritária, modelos low-poly e mapas vetoriais 2D, sem efeitos desnecessários. Sessões com mapa amplo, navegação inferior, controles compactos, seleção individual de pilotos. Nenhum ativo final produzido nesta rodada.
Exemplos de valores, nomes, gráficos, tempos e estados de UI são ilustrativos. Não copiar como dados de produção. Corrigir inconsistências de protótipos conforme GDD e decisões expressas. Não adicionar funcionalidades sem aprovação (incluindo regras de acerto durante classificação, detalhamento de ofertas e limiares financeiros pendentes).

## Próximas entregas
DESIGN-002: sistema visual e componentes reutilizáveis; DESIGN-003: navegação/estados e especificações detalhadas; DESIGN-004: compatibilização textual do GDD e testes de regressão; DESIGN-005: revisão e integração GitHub; DESIGN-006: instruções separadas para Claude/Codex. Preservar branches existentes. Não gerar APK, não implementar nem fazer merge nesta entrega documental.
