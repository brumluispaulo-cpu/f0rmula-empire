# ECO-003 — D168–D176: planejamento das mudanças regulamentares

15/12/2026. Aprovação expressa do criador “Aprovado” à proposta D168–D176. Base IND30, auditoria fase31 e D126–D167. Experimental [E], sem autorização de execução, merge, build ou promoção ao GDD.

## D168 — Ciclo
Manter mudança regulamentar a cada cinco temporadas, preservando demais regras vigentes.

## D169 — Anúncio
Publicar especificações técnicas do próximo ciclo após o GP 12 da última temporada do ciclo. Disponibilizar igualmente a jogador e IA. Nenhum acesso antecipado privilegiado. GPs 13–18: avaliação e início de projetos; GPs 19–24: desenvolvimento, fabricação e preparação; pré-temporada seguinte: montagem, testes e conclusão. Essas janelas são planejamento, não proibição de iniciar produção antes do GP19 após anúncio.

## D170 — Desenvolvimento paralelo
Permitir projetos do próximo regulamento após anúncio, em paralelo ao atual, respeitando centros, pessoal, prazos, materiais, D137–D143 e orçamento. Identificar ciclo alvo por projeto e unidade física. Não substituir biblioteca atual por projeto futuro antes de sua vigência.

## D171 — Tendências de investimento
Divisão indicativa da verba opcional de desenvolvimento atual/futuro nas últimas 12 corridas: agressiva 70/30%; inovadora 30/70%; equilibrada 50/50%; formadora 40/60%; comercial 60/40%; conservadora 40/60%. Flexível conforme situação esportiva e financeira. Não é divisão de orçamento total nem obrigação de gastar. Priorizar obrigações e capacidade mínima atual; preservar D126–D136. Não criar crédito ou capacidade.

## D172 — Fabricação antecipada
Permitir fabricar para próximo ciclo após anúncio, inclusive primeira unidade do projeto (D137). Cobrar recursos no período em que incorridos, consumir teto conforme regras vigentes, ocupar fábrica, pessoal e almoxarifado. Nenhuma peça gratuita. Preservar estoque futuro compatível na virada; não vender como obsoleto. Manter rastreabilidade por ciclo, categoria e tipo.

## D173 — Compatibilidade
Não usar componente de futuro regulamento em corrida do atual. A partir da vigência, utilizar apenas componentes compatíveis com novo regulamento, inclusive unidades legitimamente fabricadas a partir de projeto adaptado conforme D54. Não usar peça física antiga incompatível como se fosse adaptada. Respeitar regras de montagem e testes vigentes; definir tratamento de testes pré-vigência antes de implementar.

## D174 — Adaptação
Manter D54: desempenho normalizado ×0,5; confiabilidade ×0,6; durabilidade e complexidade preservadas. Projetos novos especificamente para próximo regulamento não sofrem essa penalidade de adaptação. Não adaptar ou conceder unidade física gratuitamente. Preservar exceções vigentes ao piso até decisão específica posterior.

## D175 — Estoque de fim de ciclo
Substituir suspensão automática de toda reserva nos últimos seis GPs por redução progressiva conforme demanda restante, risco, estoque, pedidos e prazo, em consonância com D144–D151. Produzir o necessário para terminar atual campeonato com segurança sem acumular obsoletos. Separar estoque dos dois ciclos.

## D176 — Planejamento de transição
IA planeja prazos encadeados e cobertura do novo ciclo, mantendo dois carros atuais quando viável. Considerar promoção/rebaixamento possíveis sem antecipar decisão incerta de categoria como fato. Preservar regras vigentes de mudança de categoria; definir tratamento de projetos/estoque futuro incompatíveis antes de executar, não inventar compensações.

## Testes e métricas
Testar anúncio e bloqueios antes/depois, ciclos 5→6 e seguintes, projeto e fabricação paralelos, D137 primeira unidade futura, capacidade e teto compartilhados, não instalação antecipada, preservação de estoque futuro compatível, adaptação, obsolescência, redução de estoque sem abandono artificial, mudança de categoria, conservação e regressão. Medir cobertura e GP1, custos por ciclo, estoque obsoleto, preparação, desempenho, participação, insolvência. Não alterar intensidade da adaptação nem outras regras. Interpretações de janelas e compatibilidade acima são conservadoras e devem ser verificadas na especificação técnica. Próximo tópico: materiais e fórmula de escolha.

## D193 — Seleção aleatória de uma versão adaptada por tipo
15/12/2026. Determinação expressa do criador: “Na mudança de regulamento de forma aleatória é mantido apenas 1 projeto tipo adaptado de cada”. Na virada de regulamento, para cada equipe e tipo de componente aplicável, selecionar aleatoriamente uma das versões válidas salvas do ciclo anterior elegíveis à adaptação. Somente essa versão permanece como projeto adaptado produtivo; as demais versões antigas perdem autorização de produção e ficam no histórico. Se existir uma única versão elegível, ela é a selecionada; se nenhuma, não criar projeto gratuito. Aplicar D174 à versão selecionada, e D185 (piso físico 25) às novas peças dela derivadas. Projetos desenvolvidos especificamente para o novo regulamento não participam do sorteio nem sofrem penalidade de adaptação; preservar sua validade e estoques compatíveis segundo D170–D173. A interpretação técnica proposta é sorteio uniforme, determinístico por semente, uma vez por transição, sem rerrolagem; registrar candidatos, versão escolhida, ciclo, tipo e resultado. Não gerar peça física pela adaptação (D137). Mesmo tratamento para jogador e IA. Conciliar limite de cinco versões de D187: a versão adaptada ocupa uma vaga, não é uma sexta versão produtiva. Se cinco projetos novos já estiverem salvos, há conflito entre preservação dos cinco e manutenção obrigatória de um adaptado; não descartar automaticamente versão nova, submeter política de resolução ao criador na auditoria de compatibilidade. Testar 0/1/5 candidatos, coexistência de ciclos, determinismo, ausência de duplicação e histórico. Registro experimental, sem autorização de execução.
