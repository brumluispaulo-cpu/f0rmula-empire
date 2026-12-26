# IND32 · Conformidade em aberto

Esta revisão separa funções experimentais testadas de regras aplicadas pelo motor. O único mundo executável neste pacote é o controle curto IND30. As funções novas não foram ligadas às decisões econômicas e esportivas do controle. **Nenhum pacote está certificado de ponta a ponta.**

| Decisões | Evidência disponível | Pendente para o cenário conjunto |
|---|---|---|
| D126–131 | [Calendário e reserva](src/financeiro32.py) com saldo por data, baixa integral de um empenho, valores parcialmente pagos, classificação, teto e margem. A IND30 recebe investidor, TV e assinatura na abertura. Finais de patrocinador, GPs, bônus e prêmios são condicionais. | Ligar compromissos industriais, pagamentos e atualizações ao ciclo diário. Verificar também prioridade entre prevenção e evolução. |
| D132–136 | [Duas prioridades independentes](src/planejar32.py), necessidade por posição e compatibilidade. O desenvolvimento não recebe falta física como argumento. | Aprovar viabilidade, ligar objetivos à distribuição de pontos, escolher versões e conciliar filas concorrentes. |
| D137–143 | [Ordem](src/producao32.py) exige empenho, disponibilidade e tempo técnico. Debita material uma vez, calcula metade do prazo e não cobra fabricação da primeira. Caso integrado sintético de motor com US$ 223 mil. | Orquestrar centro, posto, pagamentos, montagem, revisão, cancelamento e estoque no mundo. |
| D144–151 | [Planejamento](src/planejar32.py) com metas, horizontes, cobertura, datas limites, condição e km. | Emitir compras e ordens por classe, replanejar por eventos e conciliar limites e fornecimento. |
| D152–159 | Capacidade herdada da IND30, fórmula por demanda parametrizada, faixas, limite de cinco e exclusão de IDs ocupados no grupo. | Validar ponto da faixa, demanda por área, mercado, atividades livres, não renovação e investimento. |
| D160–167 | [Finanças](src/financeiro32.py) com alienação suficiente de ativos previamente elegíveis, estados e dias consecutivos. | Confirmar pisos, filtrar patrimônio real, integrar venda, saldo residual, capacidade, atrasos e recuperação. |
| D168–176 | Anúncio e tendências em [planejamento](src/planejar32.py). D174 por adapted_version da base. | Planejar em dois ciclos com capacidades compartilhadas, transições de categoria e estoques. |
| D177–184 | [Preço e faixas](src/producao32.py) separados. Esperança de atributo limitado via beta incompleta e km por integração da sobrevivência por trechos. | Validar ordenação D181–182, alimentar risco real do carro e aplicar preços a todas as cotações. Sem resultado de escolha da IA. |
| D185–190 | Pisos e precisão por tempo, sorteio só no fim, três operações de biblioteca em um conjunto de vagas. | Definir escopo entre ciclos, garantir vínculo com versões ativas, adoção, intervalos reais e capacidade global dos técnicos. |
| D191–192 | [Diário e checkpoint](src/registro32.py) com leitura, [conciliação independente](verificar.py) e [regressão curta](src/controle.py). | Ampliar cobertura de recusas, estoques, alocações e ordens da IND32. Validar continuação a partir de checkpoint e capacidade de armazenamento. |
| D193 | [Transição](src/producao32.py) sobre versões elegíveis salvas. Testes 0/1/5 × 0/1/5 e independência da ordem de leitura. | Selecionar candidatas no estado real, gravar sorteio e impedir uso prematuro. |

Os [testes dirigidos](src/test_ind32.py) usam valores sintéticos. A referência reduzida de risco não altera a física. Nenhum cenário novo foi simulado.
