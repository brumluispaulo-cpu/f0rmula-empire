# ECO-003 — D126–D131: reserva financeira e despesas essenciais

15/12/2026. Aprovação do criador: “Aprovado a 6”, em resposta à proposta explícita das seis regras D126–D131 para teste experimental. Fonte diagnóstica: AUD-IND30-001, PR #100 @ a79a413661826c70e867c0d29ecdfb89e2ce1ba9. Registro [E], não promoção ao GDD, não autorização de execução, merge ou build. Base IND30, D113–D125.

## D126 — Desenvolvimento indispensável
Primeiro projeto inexistente necessário para completar carros regulamentares passa a despesa essencial, e não melhoria opcional. Projeto de versão válida existente para melhoria permanece opcional; reposição física não exige automaticamente novo projeto. Preservar D54 e D124–D125; detalhamento da separação das filas é tópico posterior. Não autorizar crédito automático nem despesa sem caixa, teto, capacidade ou prazo.

## D127 — Quatro grupos de prioridade financeira
1. Obrigações contratuais e operacionais: salários, manutenção, parcelas de empréstimo, multas e pagamentos vencidos, contratos obrigatórios de fornecimento.
2. Capacidade mínima para competir: projetos inexistentes indispensáveis, fabricação de componentes obrigatórios, matéria-prima necessária, montagem e reposição essencial, logística, pneus e combustível necessários.
3. Prevenção e continuidade: estoque estratégico, reposição preventiva, materiais para necessidades futuras, preparação regulamentar e reserva adicional do perfil.
4. Investimentos e evolução: melhorias de desempenho, ampliações, contratação adicional, treinamentos opcionais, marketing acima do mínimo obrigatório.
Preservar obrigações contratuais de marketing e pessoal já assumidas; classificação não anula obrigações nem permite atraso deliberado. Em conflito, respeitar vencimentos e registrar insuficiência.

## D128 — Projeção cronológica
Projetar fluxos de toda a temporada por vencimento, considerando receitas contratuais garantidas (investidores, parcelas incondicionais de patrocinadores e TV) somente quando recebíveis antes ou no vencimento relevante. Excluir bônus, prêmios, receitas condicionadas à participação e demais receitas incertas até efetivo recebimento ou garantia contratual comprovada. Não contabilizar previsão como caixa efetivo nem como aumento de teto. Conservar separadamente caixa atual, compromissos, projeção e limite orçamentário. O exemplo agregado da conversa é ilustrativo; o algoritmo deve respeitar cada data, sem antecipar receita futura para pagar hoje. Proposta operacional derivada: proteção líquida = máximo déficit acumulado projetado dos compromissos protegidos ao longo do calendário (incluindo zero), não mero total anual líquido; validar ordem intradiária e entradas/saídas já liquidadas.

## D129 — Reserva adicional do perfil
Manter meses de folha + manutenção: agressiva 1, inovadora 2, equilibrada 3, formadora 3, comercial 4, conservadora 5. A margem adicional protege despesas opcionais; pode ser utilizada para capacidade mínima de competir, após assegurar obrigações contratuais e operacionais e demais compromissos essenciais com vencimentos. Não eliminar proteção financeira nem impor um perfil único. Não confundir margem prudencial intencional com débito duplicado.

## D130 — Eliminar duplicidade
Conciliar item, quantidade, vencimento e empenho: estoque utilizável, peças em fabricação com entrega compatível, materiais já adquiridos, serviços pagos/contratados, obrigações quitadas e créditos efetivamente disponíveis reduzem somente a necessidade ainda não atendida. Não contar duas vezes kit imediato e reposição prevista para a mesma unidade; não liberar reserva de serviço meramente contratado mas não pago. Separar teto de caixa e despesas futuras de despesas pagas. Não revogar proteções sem evidência de sobreposição.

## D131 — Atualização diária
Recalcular diariamente a reserva e atualizar após eventos que alterem caixa, obrigações, previsões ou cobertura física, antes de nova decisão financeira relevante. Registrar motivo dos bloqueios, projeção de saldo por data e eventual insuficiência essencial. Sem alterar capital inicial, teto, salários, preços, receitas, taxas, empréstimos ou demais regras.

## Compatibilidade e testes
Revisar D28/D37/D43 e fluxos de engenharia, fabricação, planejamento e orçamento da IND30; não reintroduzir D105–D112 implicitamente. Testar vencimento anterior/posterior à receita, receita condicional, caixa insuficiente hoje mesmo com receita futura, empate no dia (ordem explícita), teto independente, projeto essencial versus opcional, margem dos seis perfis, kit/reposição sobrepostos, estoque/ordem entregue a tempo, serviço contratado mas não pago, pagamentos parciais, atualização diária, conservação e regressão com alterações desligadas. Instrumentar valores por equipe, item, data e filtro antes/depois. Medir presença, cobertura, reserva, compromissos não atendidos, crises e insolvências; não pressupor sustentabilidade da liberação. Teste curto antes de eventual rodada longa mediante autorização. D128 fórmula operacional e detalhes intradiários são especificação técnica proposta para validação, não novos parâmetros aprovados unilateralmente.

## Estado
Seis regras aprovadas para registro experimental; execução pendente. Próximo tópico: separar desenvolvimento tecnológico de fabricação e reposição física.
