# ECO-003 — D132–D136: separação das filas industriais
15/12/2026. Aprovação expressa “Aprovado” à proposta das cinco decisões, na sequência de D126–D131. Base IND30; auditoria fase31 @ a79a413661826c70e867c0d29ecdfb89e2ce1ba9. Registro experimental [E], não autorização de execução, merge ou build.

## D132 — Hierarquias independentes
Desenvolvimento: 1 projetos obrigatórios inexistentes; 2 substituir projetos adaptados; 3 melhorar confiabilidade; 4 melhorar durabilidade; 5 melhorar desempenho; 6 reduzir complexidade. Substitui a prioridade de risco de falta de unidade física da D124; preserva cobertura integral D125, ganho/custo dentro da mesma prioridade, paralelismo e limites. Fabricação segue D134. A escolha de atributo deve corresponder ao objetivo do projeto; limiares e suficiência devem ser especificados antes da execução, sem alterar fórmula de ganho unilateralmente.

## D133 — Necessidade física não implica novo projeto
Se existe versão válida, falta de unidade ou risco de falta aciona análise de estoque, pedidos, fabricação e montagem, não novo desenvolvimento por esse motivo isolado. Se não existe versão válida, aciona desenvolvimento essencial conforme D126. Não duplicar ordem já em andamento. Preservar D54 e validade da base.

## D134 — Prioridades de fabricação
1 Completar dois carros; 2 substituir quebrados; 3 substituir componentes que não suportarão próximo GP; 4 reposição preventiva; 5 estoque estratégico; 6 peças superiores para substituir instaladas. Categorias podem sobrepor-se: contabilizar necessidade física uma vez, usando prioridade mais alta. Usar estoques/pedidos compatíveis antes de nova ordem; não produzir artificialmente para atingir indicador.

## D135 — Viabilidade de novas versões
Avaliar ganho tecnológico esperado, custo, qualidade atual, tempo até mudança regulamentar, possibilidade de fabricar e utilizar nova versão e situação financeira. Sem limite artificial anual. Melhorias opcionais não comprometem obrigações nem capacidade de competir. Fórmula quantitativa e critérios de adoção a especificar e testar, não presumir limiar aprovado.

## D136 — Paralelismo
Permitir desenvolver nova versão enquanto fabrica versão válida diferente, respeitando capacidade, pessoal, caixa, teto e validade. Preservar rastreabilidade da versão de cada unidade e ordens. Nenhum recurso gratuito.

## Testes
Falta de unidade com versão válida não inicia projeto por risco; lacuna de projeto inicia fila essencial; ordens distintas não duplicam demanda; paralelismo respeita recursos; projetos opcionais demonstram viabilidade; conservação, determinismo, regressão. Medir projetos repetidos e nunca fabricados, cobertura, utilização, estoque, participação e finanças. Não reintroduzir T4 implicitamente.

## Estado
D132–D136 aprovadas para registro, execução pendente. A ideia de voltar a consumir materiais durante o projeto para gerar uma primeira peça foi levantada pelo criador como nova proposta para discussão; ainda não aprovada como mudança de D113, D119–D122 ou custos/prazos. Não implementar implicitamente.
