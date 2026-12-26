# SIM-ECO-009F · Liquidez da Silver

Base experimental 902de2c9a769ba792e33f2bc41e9192659895ca7 do #120. Motor do #111 em 2513a21cacce3b372f6f0550dd9e6c56c3a1d97d. A0, FIX e SEL são as 24 execuções da 009E, verificadas por hash. Os cinco ensaios independentes partem da SEL com uma única intervenção de cada vez. Cada braço usa 530101–530108, 42 equipes por 100 anos, 24 GPs e dois carros. As sementes são pareadas. Não há amostra de confirmação independente nesta rodada.

## Ensaios

| Código | Decisão aplicada somente quando a equipe está na Silver |
|---|---|
| F | Veta uma troca opcional que eleve a folha quando 12 × (folha projetada após troca + manutenção + parcelas mensais) + multas pendentes supera 60% da garantia. Não veta preencher vagas. |
| P36 | Para crédito preventivo, tenta só o prazo existente de 36 meses em vez de buscar o primeiro viável em 12, 24 ou 36 meses. Mantém os limites, a taxa e os testes de capacidade. |
| RES | Além dos testes da SEL, a função optional exige que o caixa após a compra cubra a reserva mais 25% do valor anual do investidor (metade da exposição máxima à multa). |
| R125 | Mesmo filtro de RES com 12,5%. |
| LATE | Filtro de 25% apenas a partir do dia 181 do relógio anual, sem parcelas de multa pendentes. |

A margem é um teste de autorização, sem transferência ou despesa adicional. Só afeta decisões que consultam optional. A prioridade da FIX permanece, assim como a A3 seletiva da SEL, o corte de caixa e o limite da multa. F, P36, RES, R125 e LATE escrevem dados em dados/SEL, 36/dados/SEL, 25/dados/SEL, 125/dados/SEL e 181/dados/SEL. O nome interno SEL preserva a composição original. Os relatórios distinguem os ensaios pelo diretório. Os vetos de F contam propostas recusadas, os demais filtros contam consultas recusadas, inclusive repetidas. Não representam compras efetivas.

Intervir em uma categoria pode alterar promoções, rebaixamentos, mercado de pessoal, resultados e sorteios subsequentes das demais. Comparar com SEL por categoria e por mundo. Procurar menos insolvências na Silver sem aumentá-las em Bronze e Gold, conferindo também presença por equipe e por vaga. As variantes foram exploradas sequencialmente, inclusive após resultados parciais. A escolha entre elas requer nova validação.

## Medidas

- Insolvência conta equipe-ano, mesmo com eventos repetidos. O motor aciona a liquidação ao atingir 120 dias de atraso comum ou logístico. O gatilho é a obrigação mais antiga registrada ao entrar em crise comum a partir de 90 dias. Pode não ser a obrigação de 120 dias. Ausência de registro não implica causa logística. A marca logística pode coexistir com atraso comum.
- A origem é a categoria do mesmo ID no ano anterior. A multa herdada vem de multas_futuras89 no encerramento anterior. O indicador de redutor corresponde a reducer abaixo de 100. A curva considera o primeiro dia em que o mínimo projetado em até 90 dias fica negativo. A0 não tem essa telemetria. A projeção é revista ao longo do ano e pode refletir dificuldades já iniciadas.
- Os campos com sufixo pct são médias das razões individuais em porcentagem sobre investidor + assinatura de patrocínio + TV. O denominador descreve entradas de base, distinto da garantia da IA. Fixos somam os oito grupos de remuneração, academia, manutenção, principal e juros de empréstimos registrados. Pressão indica fixos mais multas superiores às entradas de base mais caixa de abertura, sem prêmios, demais receitas ou giro. É uma medida retrospectiva, não a decisão do motor. As multas do ano incluem a primeira parcela de encerramento. Não somar a multa herdada novamente.
- M1 por vaga conta sessões realizadas das 192 possíveis por equipe-ano. M1 por equipe soma o máximo entre carros a cada GP sobre 96. M3 falha com pelo menos 5 insolvências entre 42 equipes em qualquer ano. Os CSV mostram M1, M2 e taxas como frações. Pares são braço menos SEL.

## Reprodução

Usar Python com pandas, numpy e zstandard. Exportar ENGINE com o caminho da árvore histórica. Requer os dados de 009E, geráveis conforme o respectivo README. Executar nesta pasta. Os lotes retomam mundos concluídos, em processos separados.

```bash
(cd ../sim_eco_009e && sha256sum -c --quiet tabelas/SHA256SUMS)
python -B test_guard.py
python -B diagnosis.py
for script in batch long reserve half late; do
  bash "$script.sh" 0
  bash "$script.sh" 1
done
python -B finish.py
python -B gold.py
sha256sum -c --quiet tabelas/SHA256SUMS
```

O primeiro analisador cria um cache local das referências. O segundo refaz as tabelas com os ensaios, confere a conciliação dos mundos da 009F e compara as métricas reconstruídas com os totais das oito políticas. Arquivos brutos e cache ficam fora do Git.
