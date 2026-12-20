# FEM-CDX · SIM-ECO-006

Experimento isolado sobre o [PR #102](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/102), HEAD 807ca3a. Oito pares de sementes 530001–530008, 42 equipes, 100 anos. O braço 86 reconstitui as ausências do Completo 86.1 e exige igualdade dos arquivos com o histórico. O braço 87 muda exclusivamente a atualização anual da reputação. Cada par de mundos concluídos tem parcial provisória. As reexecuções do portão ficam fora da amostra.

## Reputação

Fonte documental [GDD consolidado, 87.1](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/62aee3f3ba754c90e46676fcce748715e729e8b8/docs/GDD-CONSOLIDADO.md). A rotina de 86.1 no #102 usava a fração de vendas na metade superior. A nova rotina usa a qualidade média normalizada na faixa, a diferença da taxa de quebras frente à média dos cinco e o retorno à média. Cada alteração é limitada a ±5, sem arredondamento anual. Sem vendas aplica-se apenas o retorno. Os controles são executados antes dos mundos.

A qualidade usada é o escore comum dos atributos sorteado por commerce.design, convertido da faixa da divisão para 0–100. Registram-se as quebras mecânicas sorteadas em pista em unidades externas identificadas pelo fabricante e divisão da venda. Desgaste e acidentes não são quebras mecânicas. A taxa anual é de quebras observadas no ano por 100 vendas do ano, incluindo falhas de estoque anterior no numerador. Na média simples dos cinco, a taxa sem vendas entra como zero. Esses critérios operacionais são mantidos em insumos.csv.zst. O observador não consome aleatoriedade.

## Diagnóstico M1

A unidade é uma sessão de equipe. Para cada GP contam-se as sessões atingidas por pelo menos um carro, até quatro. O arquivo ausencias.csv.zst identifica ano, equipe, divisão, GP, sessão, causa e detalhe. Não se somam duas ausências se os dois carros faltam.

1. Depois de participar de uma sessão, a perda das seguintes decorre da interrupção sem reposição de peça ou carro.
2. Antes da primeira sessão, distingue-se falta de piloto e, havendo piloto, falta de carro completo para os assentos atendidos.
3. Com carro e piloto, identifica-se o pagamento que impediu a participação, logística ou pneus. Insuficiência de caixa é classificada como crise financeira operacional, ou insolvência se a equipe já sofreu insolvência naquele ano. O campo crise preserva separadamente o sinal formal de 90 dias. O estado anual não prevalece sobre uma causa física direta.
4. Bloqueio por teto com caixa suficiente entra em outra. O motor não modela recusa explícita de inscrição. A tabela mantém essa classe mesmo quando vazia.

A classificação registra a restrição imediata. Não identifica se dívidas anteriores causaram falta de peças nem se o orçamento causou uma falha em pista. A exposição é de 403.200 sessões por mundo.

## Reprodução

A partir de tests/experiments/sim_eco_006, usar Python 3.12 e as dependências de ../sim_eco_004/requirements.txt. Manter disponíveis os módulos de sim_eco_004, o catálogo, o motor e os resultados Completo86 de sim_eco_005. O código não escreve nesses diretórios. A execução usa dois processos e exige assertivas ativas.

- Para conferir a entrega, executar `sha256sum -c SHA256SUMS`. Para reconstruir as tabelas a partir dos dados, executar `python3 -B consolidate.py`.
- Para repetir do início em uma cópia de trabalho separada, usar diretório com apenas os arquivos de código, sem resultados, logs ou parciais anteriores. Executar `python3 -B reputation.py`, `bash series.sh` e `python3 -B consolidate.py`. Sem a variável PR, o script não publica comentários. As linhas de tempo dos logs variam. Os diretórios de dados não contêm os tempos.
- O motor herdado usa internamente a identificação Completo86 para inicializar os dois braços. A pasta dados/86 armazena apenas a presença e a classificação reconstruídas, pois os demais arquivos coincidiram com os do PR #102. dados/87 contém também os oito CSVs do contrato e os insumos da regra. O portão compara em nova execução todos os arquivos da 87.1 nas duas primeiras sementes. O ambiente de repetição usa PYTHONHASHSEED=567.
- A tabela causas_crise_formal.csv mantém a classificação por bloqueio direto, mas desloca para outra a falta de caixa sem crise formal já acionada no ano. Essa segunda leitura distingue a definição estrita de crise da restrição operacional. Em todas as tabelas de causas, a parcela usa o total de ausências da própria linha de braço e divisão como denominador.
