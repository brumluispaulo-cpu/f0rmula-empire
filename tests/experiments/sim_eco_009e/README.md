# SIM-ECO-009E · Validação em sementes novas

Base do #120 em 9b86c10bcf7998fa04e32e66896d2d788bf5697a. O motor histórico é 2513a21cacce3b372f6f0550dd9e6c56c3a1d97d do #111. Todo o código desta rodada fica em tests/experiments. Nenhum parâmetro foi recalibrado.

## Protocolo

- Oito sementes consecutivas de 530101 a 530108, distintas de 530001–530008 das tabelas da série 009 até 009D. Rodar os três braços para cada semente, sempre com 100 anos e 42 equipes, dois carros, 24 GPs e quatro sessões por GP. Cada braço reúne 33.600 equipes-ano e 6.451.200 sessões de vaga. As decisões podem mudar o consumo posterior dos sorteios dentro do mundo.
- **A0** e **FIX** executam o lançador da 009C. A0 é a referência com um reserva. FIX usa dois, mantém reserva integral de pneus líquida das sobras, teste de caixa no corte, compromisso anual com desgaste, risco em 90 dias e fabricação própria prioritária de peças essenciais.
- **SEL** executa a variante da 009D sem alterar o limiar de 60%. Se a folha, manutenção e parcelas mensais anualizadas superam essa parcela da garantia, só fábrica e almoxarifado continuam elegíveis no orçamento positivo de obras. Permanecem a prioridade e os limites de crédito de FIX. O contraste SEL menos FIX isola a seleção de obras. SEL menos A0 compara os pacotes completos.
- O lançador aceita os índices 101 a 108 no lugar de 1 a 8 e desativa a comparação byte a byte de A0 com a execução antiga da mesma semente, inexistente para estes índices. Preserva os controles do motor e o mapeamento semente = 530000 + índice.
- Critério de validação frente a A0 definido antes de consolidar os dados, avaliado no agregado e também por par. Exigir aumento de presença por equipe e por vaga e diferença não positiva de insolvências. A presença por equipe considera o máximo entre os dois carros no GP. A presença por vaga contabiliza ambos. Insolvências contam equipes-ano. A meta M3 verifica separadamente se cada ano teve menos de 10% de insolventes, ou seja, até 4 em 42.
- M2 mede a proporção de unidades fabricadas entre as obtidas. M2 e crédito sobre entradas são médias das razões dos mundos. Os campos de proporção nos CSV usam frações. As diferenças em pares.csv subtraem o segundo braço do primeiro. Os valores monetários em categorias.csv estão em centavos.

## Reprodução

Usar o ambiente Python da 009D com pandas, numpy e zstandard. Exportar ENGINE com o caminho absoluto da árvore histórica do #111. Executar nesta pasta, em árvore limpa. Os dois lotes independentes retomam mundos concluídos se já estiverem em dados/.

```bash
python -B ../sim_eco_009d/test_revision.py
bash batch.sh 0
bash batch.sh 1
python -B analyze_e.py
sha256sum --check --quiet tabelas/SHA256SUMS
```

A análise confere a disjunção das sementes anteriores, a identidade da semente gravada, anos, equipes, presença, caixa, teto, crédito, frete, produção prioritária e triagens da SEL. Os dados brutos permanecem fora do Git.
