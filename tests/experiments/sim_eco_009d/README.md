# SIM-ECO-009D · Experimento de prioridade e orçamento

Base do #120 em 77d0db32310958da9b47e3cc9154da75167379c3. Motor histórico do #111 em 2513a21cacce3b372f6f0550dd9e6c56c3a1d97d. Os lançadores compõem o código da 009C em memória. Nenhuma alteração de produção.

## Desenho pareado

Cada braço usa 530001 a 530008, 42 equipes, dois carros, 24 GPs anuais e 100 anos. São 33.600 equipes-ano e 6.451.200 sessões de vaga por braço. Os mesmos mundos iniciais podem divergir depois que as decisões mudam o consumo de aleatoriedade.

- **A0 e FIX** são as oito execuções de cada referência da 009C. A0 usa um reserva. Os quatro braços da família FIX mantêm dois. A atribuição de cada mudança usa FIX como referência.
- **SEM** retira apenas a chamada da fila prioritária da FIX antes do planejamento padrão. Mantém a produção ordinária, o desgaste no compromisso anual e a curva separada de 90 dias. FIX menos SEM mede o efeito de acrescentar prioridade.
- **REV** preserva a prioridade da FIX. A3 mantém as faixas e seus cortes e acrescenta um veto ao orçamento positivo de obras quando 12 × (folha mensal + manutenção mensal + parcelas mensais vigentes) supera 60% da garantia anual. No limite exato mantém o orçamento. Os outros índices permanecem iguais, sem redistribuição. REV menos FIX mede o efeito incremental da regra na presença da prioridade.
- **SEL** é exploratório. Foi acrescentado após os quatro primeiros pares de REV mostrarem queda de presença. Preserva a prioridade da FIX. Aplica o mesmo limiar na seleção de obras, com folha e obrigações vigentes nessa etapa. Acima dele, só fábrica e almoxarifado podem concorrer ao orçamento de obras já permitido pela A3. Não libera verba quando a A3 a congela. O contador de SEL mede triagens restritas com orçamento positivo. A etapa e a elegibilidade diferem de REV, então SEL menos REV compara políticas completas.

O limiar experimental de 60% reserva margem de 40% para outras despesas na decisão de expandir. É um filtro sobre o custo corrente anualizado, sem previsão da nova manutenção ou de vencimentos intermediários. Não cria uma reserva contábil. O contador de bloqueios mede revisões de orçamento, não obras que teriam sido executadas. O corte de caixa, a reserva integral líquida de pneus, o teto e as regras de crédito da FIX permanecem em vigor.

## Reprodução

Usar o ambiente Python da 009C e definir ENGINE como a raiz da árvore histórica. A análise lê também os dados brutos A0 e FIX da 009C para o detalhamento financeiro. Gerar esses arquivos conforme o README daquela rodada se necessário. Iniciar em diretório sem saídas anteriores.

```bash
python -B test_revision.py
bash batch.sh SEM
bash batch.sh REV
bash batch.sh SEL
python -B report.py
sha256sum -c tabelas/SHA256SUMS
```

Os lotes são independentes. Os dados brutos ficam fora do Git. Os hashes cobrem apenas as novas execuções. O analisador reutiliza a conciliação de 009C, aplicando a SEM o teste de corte sem prioridade e a REV e SEL o de corte com prioridade. Em custos.csv os valores monetários estão em centavos. Em pares.csv as diferenças são primeiro braço menos segundo, por semente. As razões são frações.
