# ECO-003 — D194–D199: critérios de escolha de materiais e versões

15/12/2026. Aprovação expressa do criador: “Aprovado vamos seguir”, em resposta às propostas D194–D199. Base IND32, auditoria prévia PR #100 @ 87a096625c82859424f4d008f94fbeda790e9c4a, D177–D188. Experimental [E]; não promove ao GDD nem autoriza merge/build. A autorização de execução IND32 anterior permanece sujeita à resolução das demais pendências e ao portão.

## D194 — Avaliação ponderada
Avaliar composições de materiais e versões válidas com pontuação ponderada segundo perfil administrativo. Avaliar atributos físicos esperados após materiais, precisão e limites, sem alterar física nem sortear repetidamente peças para decidir. Comparar alternativas para a mesma necessidade, horizonte e tipo. Custo-benefício representa custo econômico por km útil esperado, sem multiplicar novamente pelo desempenho; considerar estoque, caixa, prazo e risco conforme D180–D181. Confiabilidade e durabilidade também expressam preferências estratégicas, não uma segunda aplicação de risco na física. Distinguir preferência de efeito causal no custo/vida. Não contabilizar receita, custo ou risco duas vezes no cálculo financeiro.

## D195 — Pesos aprovados
| Perfil | Custo-benefício | Confiabilidade | Durabilidade | Desempenho | Complexidade |
|---|---:|---:|---:|---:|---:|
| Agressiva | 20 | 15 | 10 | 50 | 5 |
| Inovadora | 15 | 20 | 15 | 40 | 10 |
| Equilibrada | 30 | 20 | 20 | 20 | 10 |
| Formadora | 25 | 20 | 35 | 10 | 10 |
| Comercial | 50 | 15 | 15 | 10 | 10 |
| Conservadora | 25 | 35 | 25 | 5 | 10 |
Pesos percentuais, soma 100 em cada perfil. Pontuação = soma dos pesos em fração vezes os cinco indicadores normalizados D197. Não recalibrar durante execução.

## D196 — Filtro de viabilidade
Excluir alternativas que violem regulamento, validade, disponibilidade de insumos, prazo necessário, caixa, compromissos, teto, capacidade ou outras restrições aplicáveis. Não confundir custo econômico do estoque com desembolso novo. Avaliar alternativas dominadas somente dentro de mesma necessidade e condições comparáveis; não eliminar alternativa disponível a tempo por outra indisponível. Não exigir classe mínima de material.

## D197 — Normalização
Indicadores comparáveis na escala 0–100, maior sempre preferível. Para confiabilidade, durabilidade e desempenho usar atributos normalizados pertinentes; para complexidade menor é melhor. Custo-benefício maior corresponde a menor custo econômico por km útil esperado. A fórmula exata de transformação econômica e agregação de atributos, tratamento de km zero, empates e candidatos equivalentes não foi explicitamente aprovada; registrar proposta técnica reproduzível antes da integração, sem novos pesos ou recalibração. Possível interpretação técnica para discussão: 100 × menor custo/km viável dividido pelo custo/km da alternativa, com convenções explícitas para denominador zero; não tratar como aprovação adicional. Índices usados na demonstração do chat eram ilustrativos, não dados ou constantes de execução.

## D198 — Disponibilidade operacional
Quando houver risco de não disputar o próximo GP, priorizar solução viável que atenda a necessidade dentro do prazo e proteja obrigações essenciais. Aplicar D126–D136 e D148–D151; pontuação estratégica ordena alternativas dentro da prioridade pertinente, não autoriza sacrificar cobertura essencial por melhoria opcional. Registrar motivo, candidatos recusados e restrições. Não inventar dinheiro, materiais, capacidade ou prazo.

## D199 — Liberdade do jogador
Jogador pode escolher qualquer composição e versão válida sob as mesmas restrições físicas, contratuais e financeiras aplicáveis. Pesos orientam IA, não limitam escolhas do jogador. Preservar mistura, primeira unidade e biblioteca.

## Verificação
Testar somas dos pesos, sentido dos indicadores, alternativas inviáveis, estoque versus desembolso, prazo, pisos 40/25, mistura, primeira unidade, versão antiga versus nova, risco zero e km zero, empate determinístico, preferência por perfil e rastreabilidade. Comparar preços, faixas e algoritmo separadamente no diagnóstico, preservando IND30 e sem quotas de materiais. Não criar bônus esportivo ou alterar física. Restam decisões sobre coexistência de bibliotecas, critérios quantitativos de desenvolvimento/contratação/expansão, patrimônio mínimo e armazenamento. Nenhum envio de comando de retomada nesta etapa.
