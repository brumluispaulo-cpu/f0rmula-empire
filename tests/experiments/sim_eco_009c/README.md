# SIM-ECO-009C · FEM-CDX

Experimento do #120, base 82d2aa70a181622670db3f00e27ff818a96435a1. O motor histórico é o 2513a21cacce3b372f6f0550dd9e6c56c3a1d97d do #111. Os lançadores e observadores de 009 e 009B são lidos sem edição. Todas as variantes são temporárias. O diretório contém apenas código experimental, tabelas de análise e documentação.

## Desenho

Sementes 530001 a 530008, 42 equipes, 100 temporadas, dois carros e 24 GPs anuais. A mesma semente fixa o mundo inicial, mas decisões distintas podem alterar o consumo posterior de aleatoriedade. São 40 execuções novas e 24 mundos reutilizados da 009B. A análise pareia por semente.

| Braço | Política |
|---|---|
| A0 | Controle solicitado, um reserva. Repetição integral com comparação dos arquivos da 009 antes de acrescentar o diagnóstico da 009B. |
| A | Controle de atribuição, igual a A0 com dois reservas. Os isolados e a correção partem de A para manter o quadro de C. |
| A2 | Só a substituição do compromisso anual pela curva líquida até 90 dias, inclusive o restante de pneus fora do horizonte. Sem faixas ou reação à dívida. |
| A3 | Só o orçamento e a restrição de gastos por faixa, com fator neutro de segurança. Usa a curva de 90 dias para medir o risco, mas retorna o compromisso anual de A para a decisão de financiamento. |
| A4 | Só os marcos cumulativos da 009B sobre a dívida logística. Registra plano e prioridade em 1 e 2 GPs, suspende adiáveis em 2,5 e reavalia crédito permitido em 2,8. Preserva a previsão anual. O abatimento automático de dívida já existe em A. |
| F | A2–A4 combinados, da 009B. |
| C | Financeiro completo da 009B, antes da correção. |
| FIX | C corrigido. Preserva o teste de caixa antes do despacho, a reserva integral líquida de sobras, as faixas, a política logística e A7. |

A0, A, A2, A3, A4 e F conservam D43 e o complemento imediato. Todos mantêm Bronze +50%, patrocínio por categoria, bônus de entrada, marketing fora do teto, sobras D32 e multa máxima de 50%. O limite ordinário do principal continua em 30% da garantia, com os mesmos prazos, critérios e tratamento legado de liquidação. Volume efetivamente tomado e capacidade autorizada são medidas diferentes.

## Implementação da correção

1. A curva até o menor entre 90 dias e o fim do exercício informa risco e reação à dívida. Seu total não substitui nem se soma ao compromisso anual.
2. O planejamento de caixa recupera o horizonte anual do controle, incluindo a provisão por desgaste de 990 km por GP para dois carros, custo de fabricação e materiais proporcional à vida teórica. A parcela D43 e seu complemento saem do cálculo antes de incluir a proteção integral A1 por composto e por carro.
3. Na abertura mensal e após GPs, antes da fila opcional, considera-se essencial a peça instalada que não suporta os próximos dois GPs, a 495 km por carro e evento. A ordem é prazo, proibição de compra emergencial, componente e vaga. A peça já encomendada para o carro sai da seleção. Só uma vaga pode usar cada sobressalente elegível. Exigem-se entrega até T−12 h, tempo para montagem, vaga no estoque, projeto próprio, fábrica livre, teto, saldo mínimo e provisão de desgaste. A produção debita essa provisão e o compromisso pelo valor gasto. Não há empréstimo nessa rotina. O teste de gasto opcional continua para o restante da fila.
4. Essa prioridade experimental usa fabricação própria e não compara fornecedores para a peça protegida. Isso afeta diretamente M2. Não se deve atribuir toda a diferença de fabricação à curva de caixa. Os demais canais de reposição permanecem ativos.

## Reprodução

Usar Python 3.12.14, NumPy 2.3.5, pandas 2.2.3 e zstandard 0.25.0. Exportar ENGINE com o caminho absoluto da árvore do #111 acima. Materializar os arquivos Python de tests/experiments e o diretório sim_eco_004/model. Preservar as pastas irmãs sim_eco_009 e sim_eco_009b da base. Para uma execução a partir de clone sem dados brutos, gerar primeiro A0, A e C da 009 e depois A, F e C da 009B. A e C são comparados byte a byte pela 009B. No diretório deste documento, com ENGINE exportada:

```bash
for parity in 1 2; do
  bash ../sim_eco_009/batch.sh "$parity" A0 A C
done
(
  cd ../sim_eco_009b
  export OPENBLAS_NUM_THREADS=1
  for arm in A F C; do
    for i in {1..8}; do
      python -B diagnostic.py "$ENGINE" "$arm" "$i" || exit 1
    done
  done
)
python -B test_009c.py
bash control.sh
bash batch.sh 1
bash batch.sh 2
python -B analyze.py
python -B audit.py
sha256sum -c tabelas/SHA256SUMS
```

Os lotes ímpar e par de uma mesma rodada podem rodar ao mesmo tempo. Uma pasta de mundo só é publicada após conclusão. Para repetir em vez de retomar, usar árvore limpa. Os arquivos brutos ficam fora do Git. Os hashes em tabelas/SHA256SUMS referem-se apenas às 40 execuções novas.

A análise confere a conciliação de caixa, teto, crédito e frete, a presença por vaga e os máximos de equipe, a produção prioritária contra os registros anuais e os indicadores das referências contra as tabelas publicadas. Os campos de caixa distinguem estágio de corte, compra exclusivamente bloqueada por caixa e bloqueio simultâneo por teto e caixa. As médias de M2 e das razões financeiras dão o mesmo peso a cada mundo. A tabela de pares subtrai a referência indicada.
