# SIM-ECO-002-F — Metodologia

FEM-CDX (Codex), 11 de dezembro de 2026. Simulação econômica experimental independente, sem efeito normativo.

## Recuperação e referências

A fonte foi baixada em binário do [Google Drive](https://drive.google.com/file/d/1Bm6bzM-zgyDdX1YgyPTqgTb6gtU88atu/view), na pasta **04 - BACKUP E DOCUMENTAÇÃO**. O ZIP mede 2.067.969 bytes. Seu MD5 `aa457cf31622b282b73f6787b5735af7` coincide com o informado pelo Drive. SHA-256 do ZIP: `542d565950929cc6f97b21888d5d59341b4d88f1989e1fbf93a8233a07bb8eb4`.

O teste do ZIP e a verificação das 82 entradas do manifesto passaram. A comparação byte a byte confirmou 81 arquivos idênticos ao [PR #87, commit 1a751dfc](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/tree/1a751dfc0a14b995749fcebf92afc487c6447eac/tests/experiments/sim_eco_001). Os dois arquivos adicionais são o leia-me e o próprio manifesto. Os 36 itens de Git ausentes do ZIP são os 32 gzip alternativos e as quatro partes do cenário principal. Os 33 gzip resultantes passaram no manifesto original. O arquivo recomposto foi escrito fora do checkout. Logs em [results/logs](results/logs/).

O commit não contém `AGENTS.md`. Foram consultados o `CLAUDE.md`, o GDD consolidado, o registro de decisões (especialmente F1000-029A e F1000-031A) e o workflow de testes. As definições dos indicadores foram cotejadas com os PRs [#88](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/88), [#89](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/89), [#90](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/90), [#91](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/91) e [#92](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/92). O controle segue B, C e E-R1. A e a reprodução de E no PR #92 usam o protocolo com combustível linear, com outro SHA-256.

## Desenho

Cada braço usa 128 mundos, 100 temporadas, 42 equipes por mundo (16 Bronze, 14 Silver, 12 Gold), 24 GPs por categoria e sementes 530001–530128. São 537.600 linhas equipe-temporada por braço e 1.075.200 no total. O controle é `receita_indexada` do motor original e foi regenerado do ZIP. Seu hash compacto coincide integralmente com o publicado por B, C e E-R1.

Nos dois braços a redução original do aporte referencial de investidores é de 40%, com redutor por caixa livre. As premiações de corrida e de construtores e os direitos de transmissão usam inflação de 3% por temporada. A primeira temporada é a base do índice.

| Categoria | Marketing (% do teto, fora do teto) | Logística (% dentro do teto) | Combustível (% dentro do teto) | TV anual de referência (US$ mi) | Patrocínio (abertura / GPs / fim) |
|---|---|---|---|---:|---|
| Bronze | 5 / 7,5 / 10 / 12,5 / 15 | 3 / 3,75 / 4,5 / 5,25 / 6 | 1 / 1,5 / 2 / 2,5 / 3 | 3,5 | 45 / 40 / 15% |
| Silver | 7,5 / 11,25 / 15 / 18,75 / 22,5 | 4 / 4,875 / 5,75 / 6,625 / 7,5 | 1,25 / 1,9375 / 2,625 / 3,3125 / 4 | 8,1 | 35 / 50 / 15% |
| Gold | 10 / 15 / 20 / 25 / 30 | 4,5 / 5,5 / 6,5 / 7,5 / 8,5 | 1,5 / 2,25 / 3 / 4 / 5 | 16 | 25 / 60 / 15% |

Em F, o motor é carregado em módulo isolado depois de conferir seu SHA-256. As substituições em memória exigem ocorrência única. Ajustam os índices das tabelas por categoria, a TV e as três leituras da parcela inicial. A parcela acumulada dos GPs usa a soma dos fatores originais de desempenho multiplicada pelo percentual da categoria, dividida por 240.000 para combinar os 24 GPs e as duas escalas percentuais. Cada pagamento é o incremento sobre o que já foi creditado. O encerramento preserva os 15% e os multiplicadores originais de desempenho. Os percentuais de referência somam 100% antes desses multiplicadores e do arredondamento em centavos. Logística, combustível e marketing mantêm as cobranças por GP e o arredondamento para o centavo mais próximo, com empate para cima.

As tabelas de contratos e premiações, metas, multas e bônus de investidores, pneus, crédito, instalações, engenharia, políticas, condições iniciais e regras de promoção e rebaixamento vêm do motor original. A receita garantida usada pelo crédito reflete a mudança autorizada na abertura do patrocínio e na TV. O número de GPs programados e as políticas administrativas são iguais nos dois braços.

## Indicadores e estatística

Os CSVs de horizontes cobrem os anos 1, 5, 10, 20, 30, 50 e 100. Cada estimativa por braço tem como unidade um mundo. As médias dentro de categoria usam a categoria daquela temporada. O recorte Bronze inicial segue a coorte original mesmo após promoções. Os recortes de pequenas usam o porte inicial do motor (`size=0`). Arquivos por semente, deltas F − controle e resumos com média, mediana, P05, P95 e mínimo/máximo estão em [results/tables](results/tables/). O IC95% é percentil bootstrap da média de diferenças pareadas, com 2.000 reamostragens de sementes e semente de bootstrap 530900. Os intervalos são marginais por indicador. Uma combinação sem equipe elegível é ausente, e a coluna `n` informa a cobertura.

- Dinheiro em milhões de US$. Valores reais deflacionados pelo índice da temporada. Receitas, custos e despesas de cada conta do motor são discriminados em termos reais e nominais. Dependência é aporte de investidor dividido pela receita da equipe, entre equipes com receita positiva. Multas têm conta própria. Engenharia soma desenvolvimento, testes, fabricação e materiais. Salários de engenharia e fabricação têm indicador separado.
- Insolvência anual indica ao menos um início no ano. A acumulada indica ao menos um início até o horizonte. Atraso usa o limiar do simulador (`age >= 90`), contando novos episódios que cruzam o limiar. Obrigações em aberto ao fechar o ano aparecem em outra coluna. A sobrevivência operacional inclui calendário completo e a fração de pequenas que nunca atingiu o limiar. O motor mantém as equipes de IA na simulação. Portanto, esse indicador de sobrevivência descreve permanência operacional e atraso, sem inferir encerramentos definitivos da IA.
- O marcador acumulado de encerramento usa apenas as equipes proxy do jogador, inclusive marcadores iniciais herdados e consequências financeiras implementadas pelo motor. A carreira da proxy pode permanecer como trajetória contábil após o marcador.
- GPs iniciados são 24 menos GPs bloqueados. Promoções anuais e alcance acumulado de Silver e Gold são medidos pelos marcadores do motor. O Gini de caixa e patrimônio segue B e E-R1, truncando valores negativos em zero em cada mundo e segmento. O índice é zero quando a soma dos valores é zero.
- HHI usa a soma das participações dos títulos ao quadrado, sem reescalar. Os títulos vêm do incremento por equipe no contador acumulado. As janelas são 1–25, 26–50, 51–75, 76–100, 51–100 e 1–100. Dominância ineficiente usa a fração de líderes em títulos com perfil ineficiente em caso de empate. O resultado inclui também a fatia dos títulos do perfil.

## Reprodução

Use Python 3.12 e as versões fixadas em [requirements.txt](requirements.txt). A execução publicada usou Python 3.12.14 e Godot 4.7.2.

```bash
cd tests/experiments/sim_eco_002_f
python3.12 -m venv /tmp/venv-sim-eco-002-f
/tmp/venv-sim-eco-002-f/bin/pip install -r requirements.txt
PYTHON=/tmp/venv-sim-eco-002-f/bin/python ./reproduzir.sh /tmp/sim-eco-002-f-resultados
sha256sum --check MANIFESTO-SHA256.txt
```

O script executa os testes, gera os dois gzip determinísticos, confere os hashes publicados, executa o verificador original com a referência de TV adaptada em memória apenas para F, gera as tabelas, gráficos e recortes e refaz as trajetórias de três sementes por braço. A regressão geral pode ser repetida na raiz com `GODOT=/caminho/Godot_v4.7.2-stable_linux.x86_64 tools/run_tests.sh`. Em ambientes com a pasta pessoal somente leitura, indique diretórios graváveis nas variáveis `XDG_DATA_HOME`, `XDG_CONFIG_HOME` e `XDG_CACHE_HOME`.

## Revisão

Foram revistos a ordem das cobranças e garantias contratuais, o isolamento da cópia em memória e as unidades inteiras das três tabelas. A configuração financeira e o conjunto de contas do controle foram mantidos. O pacote auxiliar Claude Code Game Studios citado em `CLAUDE.md` estava indisponível no ambiente. A revisão usou o código, os relatórios de referência e testes executáveis.
