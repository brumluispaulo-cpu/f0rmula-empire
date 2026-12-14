# ECO-003 — Materiais e fabricação (D119–D123)

14/12/2026. Fonte: conversa criador/ChatGPT, proposta de intervalos e resposta expressa “Aprovado, vamos seguir”. Natureza [E], experimental; não promove ao GDD nem autoriza merge/build. Complementa D113–D118 e esclarecimento D117 (centros iniciais gratuitos, commit 72c635634d99e3b0d8c69a9d975f75d3e4ab74da).

## D119 — Faixas de variação por material

Ajustes em pontos sobre o projeto, não percentuais relativos. Desempenho em pontos normalizados por atributo, respeitando direção e faixa regulamentar. Preços base e quantidades vigentes mantidos; inflação vigente.

| Classe | USD/unidade | Confiabilidade | Durabilidade | Desempenho | Complexidade |
|---|---:|---|---|---|---|
| Baixa | 8000 | -8 a +2 | -12 a +2 | -5 a +1 | -10 a 0 |
| Média | 15000 | -3 a +3 | -4 a +4 | -2 a +2 | -3 a +3 |
| Alta | 25000 | -1 a +5 | -1 a +7 | -1 a +4 | -2 a +6 |
| Muito alta | 40000 | +1 a +7 | +2 a +10 | 0 a +5 | 0 a +10 |
| Rara | 70000 | +2 a +9 | +5 a +15 | +1 a +7 | +3 a +15 |

Material desconhecido: preservar aquisição/análise e qualidade real subjacente; não revelar qualidade sem análise. Sem consumo ou exigência de material no desenvolvimento. Projeto original imutável.

## D120 — Mistura e sorteio

Para cada atributo, ponderar os limites inferior e superior pela quantidade de unidades de cada classe na composição real da peça, dividir pela quantidade total. Sortear resultado dentro da faixa ponderada, por unidade física e atributo. Exemplo 2 baixas + 2 raras: R [-3,5.5], D [-3.5,8.5], P [-2,4], C [-3.5,7.5]. Cada peça do mesmo projeto pode usar composição diferente. Fixar atributos ao concluir fabricação; não rerrolar em teste, instalação ou reparo. Usar RNG determinístico do simulador.

## D121 — Precisão dos técnicos

Posição média esperada na faixa = 30/40/50/60/70% para precisão média 0/25/50/75/100; interpolação linear (0,30 + 0,004*precisão). Para complexidade inverter a posição (menor é melhor). Não duplicar variação equivalente existente de fabricação; preservar efeitos distintos como velocidade e reparo. Distribuição exata de sorteio enviesado não foi definida pelo criador; para implementação experimental, proposta técnica transparente a validar: t ~ Beta(2m,2(1-m)) para m alvo, EXCETO precisão 50 onde Beta(1,1) = uniforme; para complexidade usar 1-t. Não introduzir outro multiplicador. Registrar distribuição e testar médias e limites; não assumir aprovação de um método específico além da média e faixa aprovadas.

## D122 — Limites e conservação

Condição de peça nova 100%; piso 40 de confiabilidade, durabilidade e cada desempenho normalizado após efeitos/variações, teto 100; complexidade 0–100; preservar exceção D54 e demais exceções efetivamente vigentes na base T3 (não reintroduzir D111 implicitamente). Sem concessão de peças, projetos ou materiais. Mesma regra jogador/IA. Verificar se material barato se torna dominante perto do piso. Materiais consumidos uma única vez na fabricação. Não alterar regra de custo/prazo de complexidade sem conciliar a fórmula existente: a proposta anterior 0,8–1,2 de custo e 0,7–1,3 de prazo não integrou explicitamente a última aprovação de faixas e não deve ser aplicada silenciosamente.

## D123 — Escolha estratégica pela IA

Avaliar caixa, estoque, projeto, necessidade de reposição/competição, regulamento, custo total esperado e perfil; sem classe obrigatória por categoria. Algoritmo de escolha ainda requer especificação técnica, sem bônus artificial nem recalibração oculta. Comparar composição, custo de materiais e fabricação, vida útil, confiabilidade, desempenho, complexidade, participação, estoque, solvência; medir médias por categoria, origem, classe e janela. Preservar quantidade e preços existentes.

## Execução proposta

Base T3, preservar T4 suspensa e a continuação 29. Comparar cenário sem mercado externo + logística ampliada com cenário acrescido D113–D123. Interruptores independentes para diagnóstico, regressão com desligados, D26-A, conservação, determinismo, testes de limites/médias, mistura, precisão e ausência de dupla contagem. Antes de executar, conferir código e reportar lacunas (incluindo capacidade inicial e atribuição de engenheiros, distribuição e algoritmo da IA); não modificar regras fora do escopo. Publicar evidências no PR #100. Não executar merge, build ou alterar código de produção.
