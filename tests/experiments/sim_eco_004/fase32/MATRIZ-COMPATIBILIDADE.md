# IND32 · Auditoria prévia

O [inventário individual](tabelas/decisoes.csv) cobre D01 a D193 em sequência. O título antigo do índice termina em D112. Valem as decisões e esclarecimentos nos documentos, não as colunas de cobertura do índice. A [relação de 26 documentos](tabelas/fontes.csv) contém os IDs Git conferidos e SHA-256 do [PR 98 no commit indicado](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/tree/32ebfec149a30f3734b4849226f7f06b793460df/docs/coordenacao). A coluna de pendência marca decisões diretamente afetadas, sem certificar o restante do código.

Conferi os arquivos experimentais, as tabelas IND30, a auditoria causal e os arquivos da suíte independente [pelos objetos Git e manifestos](evidencias/auditoria.txt). A verificação não inclui .gdignore nem requirements.txt. Os controles físicos são as sementes comuns completas de T3, T4, EXP-AB e IND30. As duas primeiras usam mercado externo. T4 tem mudanças simultâneas e não isola efeitos. IND30 é a base causal imediata. Não ativar D105–112, nem por semelhança com nova regra.

| Grupo | Precedência e consequência |
|---|---|
| D01–25 | D11 sobre D02. D117 na abertura patrimonial, D115 para engenharia. Manter capital, teto, inflação, contratos, recursos de abertura e conhecimento. |
| D26–52 | D126–131 sobre o bloqueio geral D37. D43 preserva compromissos líquidos. D163–166 sobre retorno automático D27. Capacidade extra EXP-AB por carro. Sem emergencial. |
| D53–64 | D187–188 substituem versão única. D193 restringe D54. Testes e revisões não entregam peças. D147 mantém dois extras por tipo. |
| D65–104 | Manter venda e conservação, inclusive sucata obrigatória a zero. D175 sobre D88. Sem ofertas. D185 sobre exceções físicas. |
| D113–125 | D138 muda a presença do material, sem mudar Q. D132 separa reposição de desenvolvimento. D177–183 substituem preço, faixas e escolha. D189–190 corrigem o instante de sorteio e a medição de precisão da IND30. |
| D126–151 | Projetos ausentes essenciais, reserva por data, duas filas. Primeira unidade ligada à versão e à necessidade atendida. D137 posterior supera a nota de pendência no fim de D136. |
| D152–167 | Limite de vagas não é demanda. D160 protege somente o que já existe. D165 mantém análise de gastos indispensáveis mesmo em recuperação. |
| D168–193 | Anúncio depois do GP12 do quinto ano. Ciclos segregados. D193 prevalece inclusive sobre a redação inicial da própria D193. Uma adaptação subsidiária, nunca uma peça grátis. |

## Decisões necessárias antes de integrar

1. D181–182 e D186 exigem validar a comparação de composições e versões. Proposta sem pesos livres em [especificação](ESPECIFICACAO-IND32.md). O critério afeta inclusive a primeira peça.
2. D187 implica cinco por tipo. Cinco globais impediriam os 13 ou 15 tipos de D125. O documento pede confirmação sobre vagas por ciclo e destino de ordens e primeira peça em D188.
3. D132/135, D154–155 e D159 deixam em aberto referências de melhoria, ponto da faixa e retorno de obras.
4. D160 e D161 precisam conciliar o piso 1 com a proteção até 1/3/5 da IND30 em sede, fábrica, garagem e almoxarifado. O GDD consolidado chama a sede de administrativa e a garagem de operação esportiva. D27 prevê vender acima do mínimo.

Prosseguir com verificações e componentes independentes. Bloquear apenas decisões dependentes e a execução conjunta até resolver estes pontos. A autorização da continuação 32 prevalece sobre as notas históricas de execução pendente.
