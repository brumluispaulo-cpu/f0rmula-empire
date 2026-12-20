# ECO-003 — D177–D184: qualidade, preços e escolha estratégica de materiais

15/12/2026. Aprovação expressa do criador “Aprovado” em resposta às oito propostas D177–D184. Base IND30, auditoria fase31 @ a79a413661826c70e867c0d29ecdfb89e2ce1ba9 e D126–D176. Experimental [E], sem autorização de execução, merge, build ou promoção ao GDD.

## D177 — Preços
Preços-base USD por unidade: baixa 8000; média 12000; alta 18000; muito alta 28000; rara 45000. Substituem preços de D119 no cenário experimental; preservar inflação e quantidades. Revisar referências à cotação do material médio e demais cálculos dependentes para consistência, sem alterar taxas ou regras de fornecimento.

## D178–D179 — Faixas
Ajustes aditivos em pontos sobre o projeto, desempenho normalizado por atributo, preservar sentido físico e limites. Baixa e média mantêm as faixas anteriores, não os preços da média (D177).
| Classe | Confiabilidade | Durabilidade | Desempenho | Complexidade |
|---|---|---|---|---|
| Baixa | -8 a +2 | -12 a +2 | -5 a +1 | -10 a 0 |
| Média | -3 a +3 | -4 a +4 | -2 a +2 | -3 a +3 |
| Alta | +1 a +7 | +3 a +12 | +1 a +5 | -2 a +6 |
| Muito alta | +4 a +12 | +8 a +20 | +3 a +9 | 0 a +10 |
| Rara | +7 a +18 | +15 a +30 | +5 a +14 | +3 a +15 |
Manter ponderação por quantidade, precisão, sorteio por unidade/atributo, condição 100%, efeitos somente físicos (inclusive primeira unidade D137–D143). Complexidade maior continua desvantagem; não introduzir multiplicador de custo/prazo não aprovado.

## D180 — Quilômetros úteis
Corrigir índice anterior V × sobrevivência final, que ignora distância útil antes da falha. Para risco constante h e horizonte V, referência analítica E[min(T,V)] = (1−exp(−hV))/h, limite V quando h=0. Trata-se de referência técnica para validação, não autorização de substituir a dinâmica real de risco variável, desgaste, carro completo e acidentes por risco constante. Considerar tempo até regulamento, prazo de entrega/montagem e condição; não contabilizar km além da utilização possível. Integrar distribuição limitada/piso na expectativa em vez de limitar apenas média, ou demonstrar erro e custo da aproximação. Não alterar a física.

## D181 — Escolha multidimensional
Avaliar custo total, vida útil, confiabilidade/abandono, desempenho, complexidade, prazo, horizonte regulamentar, estoque, impacto financeiro/esportivo esperado e perfil. Comparar composições viáveis, respeitar D126–D151 e disponibilidade. Não duplicar valor de risco, receita ou material já comprado; distinguir custo econômico de saída de caixa. Uma equipe em disputa pode justificar maior custo por ganho competitivo. Fórmula quantitativa, normalização e pesos ainda requerem especificação e teste; não criar bônus artificial, garantia de resultado ou receita fictícia.

## D182 — Perfis
Tendências: agressiva desempenho imediato; inovadora ganho tecnológico e materiais superiores; equilibrada custo-benefício; formadora durabilidade e sustentabilidade; comercial retorno financeiro; conservadora confiabilidade e previsibilidade. Não são quotas, proibições ou autorização de gasto excessivo. Pesos numéricos não aprovados; propor e validar antes da execução.

## D183 — Liberdade
Todas as categorias podem utilizar qualquer classe e mistura admissível; nenhuma quota mínima/máxima por qualidade. Preservar análise de material desconhecido conforme regra vigente, reconhecendo lacuna do simulador. Não revelar qualidade sem análise.

## D184 — Piso
Manter piso 40 para confiabilidade, durabilidade e cada desempenho normalizado, teto 100 e complexidade 0–100, respeitando exceções vigentes D54/D10 na base até deliberação específica. Avaliar incidência, efeito sobre escolha e vantagem econômica; não retirar piso implicitamente.

## Validação
Proposta de desenho experimental: separar alterações de preço, faixas e algoritmo, com controle IND30 e comparação conjunta sob demais decisões aprovadas quando especificadas; não autoriza nova simulação. Testar custos, misturas, precisão, limites, expectativa analítica e casos de risco zero/alto, comparação mesmo projeto, decisões por perfil, prazo, estoque, orçamento e primeira unidade, conservação e regressão. Medir classe por categoria, tipo e janela; custo de ciclo, confiabilidade, desgaste, participação, insolvência e efeito do piso. Preservar dados individuais necessários à auditoria. Não alterar física, salários, capital, teto ou parâmetros externos ao escopo. Próximo tópico: divergências de implementação e preparação da próxima rodada.
