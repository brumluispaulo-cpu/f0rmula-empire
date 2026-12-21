# SIM-ECO-009B · diagnóstico de C

Base fixa do PR #120 em 77f8d6d695ab1f109c6735b62646ac84043364c2 com motor #111 em 2513a21cacce3b372f6f0550dd9e6c56c3a1d97d. O executor lê o launcher de 009, verifica a unicidade das substituições e executa uma variante em diretório temporário. Não modifica o motor nem os arquivos da execução anterior. A telemetria acrescentada não faz sorteios. A e C precisam reproduzir byte a byte os arquivos originais de cada semente antes de gravar o diagnóstico.

## O que mudou em cada braço

Todos partem de A com os mesmos perfis iniciais, duas vagas titulares e dois reservas, bônus de entrada, Bronze +50%, patrocínio por categoria, marketing fora do teto, D32 com sobra e multa limitada. São 8 sementes pareadas 530001–530008, 42 equipes, 100 temporadas e 24 GPs anuais por braço. Em cada mundo, 201.600 vagas de GP e 806.400 sessões de vaga. Ações diferentes podem mudar o consumo posterior de aleatoriedade.

| Código | Alteração sobre A |
|---|---|
| A | Controle D43 com um pacote por GP futuro e complemento imediato para o outro carro. |
| P50 | Apenas A1. Metade da demanda líquida de sobras, arredondada para cima no centavo. Substitui D43 e o complemento, inclusive no mínimo de execução. |
| P100 | Apenas A1. Demanda líquida integral, mesma substituição de P50. |
| S6 | Apenas §6. Mantém D43. A tentativa de crédito para a viagem é feita após os testes de elegibilidade e teto, antes da decisão de caixa e do despacho. |
| F | Apenas A2–A4. Curva de até 90 dias, faixas de risco, segurança de caixa e medidas de dívida. Mantém D43, inclusive complemento imediato, mínimo, crédito de viagem e margem de teto legados. |
| T7 | Apenas A7. Acrescenta a proteção de frete e pneus futuros à permissão de gastos opcionais. |
| C | Referência completa do #120, incluindo A9 informativo. |

Nos braços P50/P100, a compra efetiva ainda é a mínima regulamentar do motor por evento. A previsão de pneus abate saldos por carro e composto. Não há crédito pelo estoque acumulado no caixa real. Para projeção de rebaixamento permanece a implementação legada de 009. T7 testa o escopo implementado em C, não uma nova contabilidade de teto.

## Reprodução

Usar o [ambiente da 009](../sim_eco_009/README.md) e exportar ENGINE com o caminho absoluto da árvore do #111. Manter o diretório irmão sim_eco_009 da base indicada e os arquivos brutos originais dos controles A e C. Se necessário, regenerá-los com os dois lotes de 009 para A e C, conferindo os arquivos correspondentes no manifesto de 009. Usar Python 3.12.14, NumPy 2.3.5, pandas 2.2.3 e zstandard 0.25.0. Na pasta deste arquivo, em árvore limpa:

```bash
bash batch.sh 1
bash batch.sh 2
python -B measure.py
python -B mechanism.py
sha256sum -c tabelas/SHA256SUMS
```

Os lotes ímpar e par podem rodar simultaneamente. Para retomar, o lote ignora pastas concluídas. Cada pasta final aparece por renomeação após a execução. Os dados brutos ficam fora do Git.

## Leitura das evidências

- Em tabelas/diagnostico.csv, tipo compra conta tentativas de compra por vaga, incluindo as pagas. Uma recusa perde quatro sessões. Tipo corte conta sessões de vaga por insuficiência de caixa após as prioridades. O estado indica se viajou um carro ou nenhum. Tipo sessao conta as sessões restantes perdidas. A sessão em que ocorre a falha já foi disputada.
- Em tabelas/mundos.csv e resumo.csv, caixa separa insuficiência exclusiva de caixa dos casos simultâneos de caixa e teto (ambos). O teste é sequencial na §6. O teto pode barrar a participação antes do exame de caixa. Os outros braços observam o pagamento de pneus depois de tentar o transporte. O campo interrupcoes conta carros-evento interrompidos. perda_sessao pondera cada interrupção por 3, 2 ou 1 sessão restante. por_mil_inicios usa como denominador as vagas que disputaram pelo menos o primeiro treino.
- Em tabelas/sessao.csv, quebra é a ocorrência de quebra sorteada na última sessão disputada, inclusive se outra peça também se desgastou. Desgaste significa condição esgotada sem quebra sorteada. detalhe contém as peças ainda faltantes. estado reúne os motivos da tentativa de emergência. vedada indica componente excluído, recursos indica verba insuficiente após travas, limite indica compra emergencial já usada e multipla indica que uma compra não recompôs o carro. Combinações são mutuamente exclusivas.
- Os totais de estoque usam unidades disponíveis por equipe, dia e tipo. Cobertura é a fração dessas observações com pelo menos duas unidades. O indicador não garante ter a peça certa no circuito. A faixa de risco é contada por avaliação, incluindo recálculos. Os fluxos financeiros estão em centavos nominais, e as razões agregadas usam entradas com empréstimos. A tabela de diferenças subtrai A na mesma semente.
