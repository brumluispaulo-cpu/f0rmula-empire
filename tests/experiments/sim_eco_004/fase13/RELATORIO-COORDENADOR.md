# SIM-ECO-004 · Continuação 17 · reprodução pelo FEM-CDX

1. A0 V2 C3, 128 mundos, 100 temporadas e 42 equipes. Total de 537.600 registros.
2. Branch `exp/sim-eco-004-cdx`, HEAD de partida `30ca4d416ec39c9292a835b20c62736dcdfe27b6`.
3. Modelo e executor fixados em `324dcb57fa19ff76dd13a9ee3610019205a69b53`.
4. [PR #100 em rascunho](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/100). Sem merge.
5. Testes locais 107/107 e contrato #99 intacto 957/957. Todos os 128 lotes reconciliados.
6. [CI do PR por commit](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/100/checks). Resultado atualizado no PR.
7. D26-A sem violações detectadas nos verificadores. D26-B com falhas em 8 das 14 metas em pelo menos um mundo.
8. Principais problemas observados em crises anuais, persistência da associação idade × pontos e contratação de pilotos no ano 5.
9. Não houve reprodução independente pelo ChatGPT. O teste de determinismo da simulação permanece o do piloto C3.
10. Examinar os resultados com o criador. Nenhuma calibração, mudança de regra ou autorização de C4 implícita.

## Procedência e integridade

Luis Paulo autorizou a continuação local depois que o ChatGPT validou o pacote e atingiu o limite de execução. O Drive continha apenas o pacote de entrada. O progresso e a árvore do PR terminavam em 530096. Antes da retomada, os 919 hashes do HEAD e os 96 manifestos unitários passaram. As cinco fontes da revisão 2.1 em 3d6522f conferem com fase13/fontes.sha256. A revisão 2.2 não foi aplicada.

O FEM-CDX usou os 17 blobs do pacote reduzido conferidos com Git e SHA-256, em diretório separado. A diferença entre o executor do HEAD e o fixado limita-se ao intervalo da CLI e à mensagem de progresso. Não houve edição de run ou export. Os 16 pares consecutivos de 530097–530128 usaram dois processos. Cada mundo teve 4.200 linhas. O executor escreveu dados em diretório temporário e só publicou o lote após validação. Quatro avisos de tipos mistos do pandas na coluna career não afetaram as verificações. A leitura integral usa low_memory=False.

Cada manifesto unitário cobre anual.csv.zst e eventos.csv.zst. A releitura por relatorio14.read conferiu A0, semente, caixa, continuidade, limites, lançamentos por origem, ausências, peças adaptadas e custo de testes. Não houve repetição de sementes, inclusive nas extremidades. As duas simulações do piloto C3 e seus hashes permanecem em PORTAO e piloto/pares.sha256. Não houve ZIP externo a comparar.

## Exportação e testes

O arquivo [registros_financeiros.csv](fem_cdx32/registros_financeiros.csv) contém 134.400 chaves únicas de mundo, braço, ano e equipe, em centavos, mais cabeçalho. Não substitui a exportação do piloto. Para cada par, dois links temporários apontaram os caminhos fixos 530001 e 530002 de export aos lotes reais. O campo mundo vem dos registros anuais. Após conferir 4.200 linhas por semente, o controlador concatenou os pares com um cabeçalho. Uma segunda leitura aplicou financial.project diretamente a cada registro. Os dois CSVs coincidiram byte a byte. O contrato #99 recebeu somente essas duas pastas financeiras. Assim, o teste de bytes verifica a exportação dos mesmos dados anuais. Uma terceira projeção a partir dos lotes do repositório também coincidiu.

CSV de 12.226.779 bytes, SHA-256 `e16f0ff400ca8a7ec48f4cfa1d9e8e41a4ee79a584a3167c88799563c2927dbd`. [PDF de 42 páginas](RELATORIO-INTEGRAL-CRIADOR.pdf), 72.535 bytes, SHA-256 `b57cbdd370acffbb12bddaefaad3244d56062d2dbeb5f79bb4104b24aa6caa9a`. Ambos conferidos por tamanho e SHA-256 no [Drive](https://drive.google.com/drive/folders/1LYjgj5fQ68dgq3jShS1qZbWvQV3aYmzA).

- Simulação em Linux com Python 3.13.5, NumPy 2.3.5, pandas 2.2.3 e zstandard 0.25.0. Dependências transitivas python-dateutil 4.0.0, pytz 2026.6 e tzdata 2026.6.
- Consolidação, relatório e testes locais com Python 3.12.14 e requirements.txt, incluindo matplotlib 3.10.8 e reportlab 4.4.9. Contrato a2f28f5c93f590a43fd393ce56646eb265617407 em ambiente isolado com Python 3.12.14, NumPy 2.5.5 e pytest 9.2.0.
- CPU acumulada dos novos lotes de 9.048,57 s. Pico de 280.488 KiB por processo. Telemetria separada em telemetria/original. Os tempos de dois processos simultâneos se sobrepõem.

## Indicadores D26-B

[Comparativo das 14 metas](fem_cdx32/comparativo.csv) · [Resultados dos 32 mundos](fem_cdx32/saude.csv) · [Série integral](integral/saude_resumo.csv) · [Distribuições anuais](integral/curvas.csv)

Nos novos mundos, somente 530103 manteve a fração de equipes em crise em até 10% em todos os anos a partir de T5. A mediana foi de cinco anos acima do limite. Na série completa, 127/128 ultrapassaram o limite. As incidências médias anuais por divisão foram 7,64% na Bronze, 4,57% na Silver e 0,95% na Gold. Os maiores saldos médios vencidos em moeda do ano 1 foram parcelas na Bronze e Gold e multas na Silver. São associações descritivas, sem identificação de causa.

A Bronze teve mediana de 23 GPs. A meta de 22 passou em 30/32 e 120/128. As exceções novas foram 530100 e 530116. A redução pela metade da correlação absoluta entre idade e pontos de T1 a T5 ocorreu em 10/32, 9/32 e 5/32 na Bronze, Silver e Gold, respectivamente. Na integral, 35, 29 e 29 de 128. Em T5 o mercado atingiu as metas em 25/32 e 102/128. Nos sete novos casos abaixo do limite, o número médio de pilotos ficou abaixo de 0,3 por equipe.

O limite de concentração por perfil passou em 28/32 e 117/128. Insolvência inicial, pequenas da Bronze, acesso à Gold, HHI, diversidade de campeãs e mercado em T30 passaram em 128/128. Em T100 o mercado passou em 127/128. Não houve fração de usadas acima de 80% nas 38.400 combinações de mundo, ano e divisão. Os indicadores de saúde, metas, idade e títulos dos 96 mundos coincidem com parcial96. O IC95% pareado com C2 cobre só dois mundos e não permite extrapolação.

## Conferência sem simular

Na pasta tests/experiments/sim_eco_004, com o ambiente local indicado e sem otimização, execute

```sh
sha256sum -c SHA256SUMS
(cd fase13 && sha256sum -c fem_cdx32/lotes.sha256)
python -B -m unittest -v
destino=$(mktemp -d)
python -B fase13/fem_cdx32/verificar.py "$destino/registros_financeiros.csv"
cmp "$destino/registros_financeiros.csv" fase13/fem_cdx32/registros_financeiros.csv
```

Em uma cópia de trabalho descartável, python -B relatorio14.py recompõe integral e python -B fase13/fem_cdx32/relatorio.py gera as tabelas dos 32 e o PDF. A data interna do PDF pode mudar. Os logs de execução, conferência, testes e consolidação estão em fem_cdx32. executar.py registra o controlador usado com PYTHONPATH apontando para a raiz do pacote isolado. Não o invoque sobre os dados publicados. O manifesto fontes-324dcb5.sha256 aplica-se ao pacote fixado. O SHA256SUMS da raiz aplica-se à árvore do PR.
