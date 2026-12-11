# FEM-CDX • Protocolo e reprodução

## Proveniência

* Base de publicação 1cff3aa, branch sim/eco-003-cdx. O simulador do ZIP do Drive e lab_data.json conferem byte a byte com 1a751dfc0a14b995749fcebf92afc487c6447eac (#87). A cópia modificada está restrita a esta pasta. Regras de trabalho de CLAUDE.md e do AGENTS.md proposto no #80, GDD consolidado, GP-01–06 do #57, plano #60, decisões, controle, fila, validador e parecer #78–83. Experimentos econômicos #87–95. A pasta consolidada forneceu controle, F e G. Sem consulta à reprodução paralela de SIM-ECO-003.
* Ponto de registro prévio 7bf774e. Versão de execução f291bef. A revisão antes da bateria integral completou a representação dos postos de apoio e o rastreamento de mensalidades. Não houve ajuste por desempenho. Consulte [evidência e hipóteses](FEM-CDX-AUDITORIA.md).
* C0 é o controle indexado de F. O arquivo c.gz foi apenas reunido e lido. S1 usa a configuração receita indexada com a estrutura corrigida. Em S2 a TV passa a 3,5 / 8,1 / 16 milhões e as fatias assinatura, GPs e fim a 45/40/15, 35/50/15 e 25/60/15. Valor bruto e redutores de desempenho permanecem. Despesas por GP usam pontos-base do teto anual divididos por 24, com arredondamento por cobrança. Marketing fica fora, combustível e logística dentro. S3 acrescenta uma única dotação de 20/25/30% segundo porte. S4 substitui apenas os multiplicadores de 60/60/60% da referência do investidor por 80/70/60%. Inflação anual composta de 3%. Tetos de 25/75/200 milhões na origem.
* Cada mundo tem 42 equipes fixas, grids 16/14/12 e 24 GPs por categoria e ano. Cada braço tem 128 mundos completos de 100 anos, sementes 530001–530128. Pilotos de execução e históricos não integram a amostra de 2.688.000 registros. O marcador de saída acompanha a equipe 0. As equipes continuam simuladas depois da marcação.

## Estimadores e limites

A unidade de inferência é o mundo. Primeiro obter a média das equipes de cada recorte por semente. Depois medir média, mediana, P05, P95, mínimo e máximo entre sementes. IC95% normal da média = média ± 1,96 × desvio amostral / raiz de n, sem truncamento nem ajuste por comparações múltiplas. Valores ausentes são excluídos, com n explícito. A aproximação é limitada para eventos raros. Grupos mudam com o grid, exceto coortes iniciais e perfis. Contrastes usam diferença por semente antes das estatísticas. Os canais 6–11 de sorteio são específicos de pessoas e projetos. As trajetórias divergem por composição, decisões e ordem de consumo. O pareamento identifica o mesmo mundo inicial, sem garantir eventos equivalentes. S1−C0 agrega correções e hipóteses. Não atribuir o resultado a uma única mudança.

* Cada CSV de indicadores tem chaves arm, group, metric e season ou start/end. Valores monetários em US$ milhões. Sufixo real divide pelo índice do ano. Nominal preserva moeda corrente. Abertura não entra no lucro. Caixa final = abertura + receitas + crédito tomado − pagamentos. Patrimônio = caixa + ativos − dívida − obrigações vencidas sem principal. O Gini segue G, zerando saldos negativos e retornando zero se a soma for nula.
* insolvent_pct marca episódio novo de atraso, expired_pct a primeira passagem de um episódio por 90 dias, arrears_pct saldo pendente ao fechar. Sufixo acc indica ocorrência desde o início. never_expired_pct é a sobrevivência operacional de G. gps_started = 24 − GPs bloqueados. reached_gold_pct registra acesso efetivo, inclusive no encerramento do ano observado. O indicador de carreira só tem denominador válido para grupos com a equipe marcada.
* engineering soma materiais, fabricação, desenvolvimento e testes. Folha é separada. tech_gain registra progresso antes de mudança de regulamento e depreciação, tech o estoque final. driver_contract e staff_contract medem temporadas contratadas restantes incluindo a atual para titulares e responsáveis. driver_salary_real é salário mensal médio dos dois titulares. staff_age descreve os dois responsáveis. Apoio usa postos individuais por coorte salarial, sem simular competição externa por cada auxiliar. A atividade de pilotos usa a participação da equipe como aproximação. A academia mantém a identidade do jovem até a saída. Atributos latentes de ingresso são materializados ao assumir a vaga. A evolução externa, a negociação detalhada, a fabricação peça a peça do ganho de ritmo e a física de volta completa ficam fora do modelo.
* Títulos são incrementos no contador cumulativo. HHI é a soma dos quadrados das frações por equipe em cada janela. Top share é percentual. Empates no perfil dominante são rateados. Em D só há microdados dos sete horizontes publicados e resumos esportivos. Não preencher lacunas de anos, acumulados ou dispersão. Em C0, D, F e G faltam as novas colunas individuais e de ganho técnico. Não imputar zero. Comparação D usa os arquivos de resultados do #94. F e G1–G3 usam os hashes integrais de #93 e #95.
* Verificador derivado de verify_results.py. Adapta importação, nomes e plano, TV indexada, abertura e configuração sem operação legada. Acrescenta checagens de temporada, identificação e fluxos de pessoal. Logs de replay comparam todos os campos das duas primeiras sementes aos pilotos. O teste do protocolo S0 lê C0.
* Godot 4.7.2 em cópias isoladas da árvore. FEM-CDX-branch.log registra a branch de execução. FEM-CDX-godot.log registra a repetição com export_labs.gd original no caminho do #87. As sete falhas de dependências ausentes coincidem nominalmente com #93 e #95 e estão em FEM-CDX-herdadas.log. A branch não inclui o exportador.

## Como reproduzir

Use Python 3.12.14 sem -O, NumPy 2.3.5, pandas 2.2.3 e matplotlib 3.10.8. A partir desta pasta, prepare uma área externa indicada por W, com c.gz remontado conforme [dados](FEM-CDX-DADOS.md). Em raw, reúna F.csv.gz e G1.csv.gz a G3.csv.gz dos históricos. O original extraído do ZIP deve ficar em W/original. D aponta para a pasta results do PR #94. Para validar sem simular, use os gzip remontados e pule as duas chamadas do executor, mantendo a primeira para o replay se desejar.

```bash
set -e
mkdir -p "$W/raw" "$W/parts"
(cd "$W/original" && python -m unittest -v)
python FEM-CDX-validar.py "$W/c.gz"
python -m unittest -v
for s in 1 2 3 4; do
    python FEM-CDX-executar.py "$s" 2 "$W/p$s.gz"
done
python FEM-CDX-executar.py 4 2 "$W/repeat.gz"
cmp <(gzip -dc "$W/p4.gz") <(gzip -dc "$W/repeat.gz")
for s in 1 2 3 4; do
    name="FEM-CDX-S$s.csv.gz"
    python FEM-CDX-executar.py "$s" 128 "$W/raw/$name"
    python FEM-CDX-integridade.py "$W/raw" "$s" "$W/p$s.gz"
    split -b 64M -d "$W/raw/$name" "$W/parts/$name.part-"
    python FEM-CDX-analisar.py "S$s" "$W/raw/$name"
done
python FEM-CDX-verificar.py --results "$W"
python FEM-CDX-analisar.py C0 "$W/c.gz"
for arm in F G1 G2 G3; do
    python FEM-CDX-analisar.py "$arm" "$W/raw/$arm.csv.gz"
done
python FEM-CDX-D.py "$D"
python FEM-CDX-analisar.py
python FEM-CDX-relatorio.py
(cd ../../.. && GODOT=godot bash tools/run_tests.sh)
```

O gzip bruto fixa mtime em zero e usa o nome indicado. Arquivos intermediários por semente são reconstruídos localmente. O manifesto registra os bytes publicados. Verifique os arquivos originais antes de regenerar tabelas e figuras.
