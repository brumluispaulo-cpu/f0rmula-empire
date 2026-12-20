# SIM-ECO-008 · Rodada 89

Experimento isolado sobre o [#107](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/107) em 3fadeb8. Reutiliza os oito mundos publicados da 88. Primeiro mede as correções em +0%, depois aplica +25% e +50% à TV e ao valor dos novos contratos de patrocínio Bronze, incluindo assinatura, parcelas de GP e final. Contratos mantêm o valor nominal. As demais divisões preservam parâmetros, com possíveis efeitos de trajetória. Não se alteram prêmios ou o investidor.

* P0-1 aplica o corte D−0,5 da instalação ao serviço, reparo e prevenção, descontando a montagem quando prevista. Cobertura preventiva exige disponibilidade até o corte imediato.
* P0-2 mantém a D43 de 50% no horizonte. Para o próximo GP completa o segundo pacote e projeta juros simples do principal vigente até a viagem sem presumir entradas. Inclui frete vencendo no próprio corte. Antes de despachar com carro apto e caixa insuficiente, repete a análise preventiva existente sobre a necessidade dos carros aptos e dívidas exigíveis, com os mesmos limites. Não cria veto à viagem, receita ou crédito garantido.
* P1-1 escritura emissões e baixas logísticas por GP de origem, juros em separado, empréstimos por motivo e instalações efetivas por equipe, serial e carro. A alocação FIFO é analítica. O dia de instalação é referência do relógio financeiro, não hora física.

Cada execução usa um processo novo e módulos derivados em diretório temporário. A partir desta pasta, executar bash batch.sh para cada nível (0, 25, 50) e início de par (1, 3, 5, 7), nessa ordem, passando os dois números como argumentos. Para repetir as sementes 530001 e 530002, acrescentar replay ao comando do primeiro par. Os arquivos de unidades MED-02, volumosos e alheios aos indicadores desta rodada, ficam representados pelos hashes do motor, também comparados na repetição. O manifesto global cobre os arquivos entregues.

Após a falha registrada em logs/falha-0-8.txt, a parcela Price foi limitada a principal remanescente mais juros do mês, também na projeção. Em 530008 +0%, equipe 0, ano 38, dia 151, seriam 6 centavos sobre saldo de 4, restando dois meses. O débito excedente gerava uma última parcela negativa. Nenhum ajuste de taxa ou prazo. O script rounding.py confere que a fronteira nunca foi alcançada nos sete mundos já medidos, em todos os prazos disponíveis.

## Conferência

Com Python 3.12, pandas, numpy e zstandard, usar python3 -B tests.py e python3 -B ../sim_eco_007/tests.py. A partir dos dados entregues, python3 -B audit.py e python3 -B resumo.py recompõem as tabelas. O script rodada.sh é a sequência de execução e publicação no PR original, apenas para registro. Para reproduzir localmente, usar batch.sh sem a etapa de publicação. Os logs com 87 e Completo86 identificam rotinas internas herdadas, todas as execuções novas usam a reputação 87.1 e logística 88.
