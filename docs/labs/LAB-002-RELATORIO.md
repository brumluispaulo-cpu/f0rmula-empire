# LAB-002 — Circuitos vetoriais e posicionamento de carros

Execução em 7 de dezembro de 2026. Branch `lab/002-circuit-designer` criada a partir da `main` em `e3b5ee0534802e388028bf9e01b0cd9f89689012`. A base atual do PR nº 12 é `f5d7b13352fa63e5e2623bd9a77bd230f449146e`, que inclui o DEV-004. O código e as evidências estão em [tests/experiments/circuit_designer](../../tests/experiments/circuit_designer/).

O laboratório segue o [GDD consolidado](../GDD-CONSOLIDADO.md), a [arquitetura técnica](../ARQUITETURA-TECNICA.md) e os [contratos técnicos](../CONTRATOS-TECNICOS.md). As decisões 014.08 e 022.02 fixam cinco setores visíveis, 029E.2.03 fixa o passo de 500 ms e 032A.16 orienta o uso de percursos vetoriais 2D. As decisões 030.11–15 definem o catálogo permanente de 48 circuitos fictícios. Os três percursos deste laboratório são originais e exclusivamente experimentais. [Registro de decisões](../REGISTRO-DE-DECISOES.md)

O [relatório do LAB-001](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/7ed70297d551859c9e53f1ab9ca45a5d739362a6/docs/labs/LAB-001-RELATORIO.md) serviu de referência para distância em milímetros inteiros e passo fixo. O [parecer do PR nº 10](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/10#issuecomment-7478708959) orientou a inclusão dos logs completos e das medições brutas nesta entrega. O LAB-002 usa apenas a `main` como base.

## Ferramenta

| Circuito experimental | Perfil | Comprimento de referência | Captura real | Geometria |
| --- | --- | ---: | --- | --- |
| Reta da Aurora | Alta velocidade, retas longas | 3.482.811 mm | [PNG](../../tests/experiments/circuit_designer/evidence/velocidade.png) | [JSON](../../tests/experiments/circuit_designer/circuits/velocidade.json) |
| Serra do Basalto | Técnico, curvas de raios variados | 4.511.149 mm | [PNG](../../tests/experiments/circuit_designer/evidence/tecnico.png) | [JSON](../../tests/experiments/circuit_designer/circuits/tecnico.json) |
| Vale das Brisas | Misto, retas e encadeamento de curvas | 3.511.268 mm | [PNG](../../tests/experiments/circuit_designer/evidence/misto.png) | [JSON](../../tests/experiments/circuit_designer/circuits/misto.json) |

As capturas são do framebuffer do Godot. Cada uma mostra uma volta com 32 carros numerados e orientados no sentido da tangente, cinco setores coloridos, a linha quadriculada, setas de direção e o trajeto rosa dos boxes com as duas âncoras identificadas.

O editor integrado permite colar ou editar a geometria JSON, validar, aplicar e salvar. Para criar um traçado, edite a lista `loop_m` e as âncoras dos boxes, repita o primeiro controle no final e use **Recalcular 5 setores** para propor limites uniformes. Use **Validar e aplicar** para preservar limites personalizados. **Gerar do perfil** cria uma variante a partir do perfil selecionado e da semente informada. A opção **Pontos de controle** mostra os índices usados na autoria. O controle de demonstração reposiciona os 32 carros, e **Enquadrar** restaura o ajuste à janela. Foram verificados no desktop a troca de perfil, o controle de posição, o enquadramento, a rejeição de JSON inválido e a geração com a semente 2027.

## Modelo experimental

- A ordem de `loop_m` define o sentido da corrida. O controle zero é a largada e a chegada. Entre controles, a curva é uma Bézier cúbica com tangentes compartilhadas, obtidas pelas direções adjacentes. As coordenadas de autoria estão em metros.
- Uma polilinha de referência com 128 passos por curva calcula o comprimento e detecta cruzamentos na geometria amostrada. O comprimento da volta é arredondado uma vez para o milímetro mais próximo. Os cinco limites acumulados são crescentes e o quinto coincide com esse comprimento. Em um limite, passa a valer o setor seguinte. As amostras são auxiliares geométricos.
- As tabelas de consulta conservam as distâncias acumuladas da referência e selecionam nós de acordo com a densidade escolhida. A consulta reduz a distância inteira módulo a extensão da volta, faz busca binária na tabela e interpola o parâmetro da curva. A derivada fornece a orientação em radianos. O mapa recebe uma lista de distâncias e a renderiza quando muda a vista ou a entrada.
- Os boxes usam dois índices distintos da pista e uma polilinha entre eles. A validação rejeita segmentos degenerados, autointerseções, sobreposição com a pista e contato fora das âncoras. A trajetória indica entrada e saída.
- O JSON tem `kind: lab002-circuit` e `schemaVersion: 1`. Os milímetros dos setores são strings decimais canônicas para preservar precisão no parser do Godot. A leitura valida UTF-8 antes de decodificar. O laboratório valida a sintaxe, incluindo duplicidade de chaves após interpretar escapes, e rejeita vírgulas finais, conteúdo excedente e truncamento. A versão, a estrutura, os limites e a geometria são validados antes de aplicar. A edição mantém o último circuito válido se houver erro. A geração usa `pm48271-v1` da base sobre controles predefinidos, com deslocamentos inteiros de laboratório.

## Reprodução

Da raiz do repositório, com Godot 4.7.2:

```sh
lab=tests/experiments/circuit_designer
godot --headless --path . --script "$lab/run_lab.gd"
godot --headless --path . --script "$lab/test_designer_import.gd"
bash tools/run_tests.sh
godot --path . --script "$lab/designer.gd"

# Regenera os três JSONs de laboratório na semente 2026.
godot --headless --path . --script "$lab/run_lab.gd" -- --generate

mkdir -p /tmp/lab002-evidencias
godot --headless --path . --script "$lab/run_lab.gd" -- --benchmark /tmp/lab002-evidencias

# Execute com display gráfico disponível.
godot --path . --resolution 1440x900 --audio-driver Dummy \
  --script "$lab/designer.gd" -- --capture /tmp/lab002-evidencias
```

No Linux, as variáveis `XDG_DATA_HOME`, `XDG_CACHE_HOME` e `XDG_CONFIG_HOME` podem apontar para pastas graváveis.

## Verificação

- **LAB-002 na base atual (C01/C02).** Em Linux 6.18.64 x86-64 e Godot `4.7.2.stable.official.ed1daf0bf`, a suíte passou com 7 testes e 1.638 asserções. O teste do callback de importação do designer passou com 50 asserções e zero erros de execução. Ambos saíram com código 0. A correção `5bb71dae34bf632226ce0a3be4e7a2f9163c8a3a` foi aplicada em um checkout local descartável sobre `f5d7b13`, resultando no SHA testado `f3948378747c3042ea0ef0f7d4e84378f7be65e4`. [Log completo na base atual](../../tests/experiments/circuit_designer/evidence/testes-base-atual.log)
- **Evidência local histórica.** Na base inicial `e3b5ee0`, o laboratório registrou 6 testes e 1.618 asserções. A regressão local registrou 138 testes e 1.901 asserções. [Log inicial do laboratório](../../tests/experiments/circuit_designer/evidence/testes.log) · [Log inicial da regressão](../../tests/experiments/circuit_designer/evidence/regressao.log)
- **CI do PR com DEV-004.** Na rodada auditada, o job `smoke` passou com 220 testes, 3.333 asserções, validação de 92 registros, verificação dos dois PCKs e controle negativo. O laboratório específico foi executado pelos comandos separados acima. [Rodada auditada](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/actions/runs/47815951562/job/146618046930) · [Checks do PR](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/12/checks)
- **Capturas:** Godot Compatibility, OpenGL 4.5 Mesa llvmpipe em X11. O display efetivamente forneceu um viewport de 1180 × 812. O driver registrou um aviso sobre ajuste de V-Sync durante as capturas. [Log de captura](../../tests/experiments/circuit_designer/evidence/capturas.log)

### Importação corrigida (C02)

Na versão auditada `12e59e1`, `Geometry.parse` aceitava `{"a":1,"a":2}` com o valor 2 e aceitava `{"a":1,}`. A validação sintática agora precede a leitura dos valores pelo Godot, aceita frações e expoentes e limita o aninhamento a 32 níveis sob o teto de 64 KiB já existente. O teste do designer importa um circuito válido, tenta arquivos com chaves equivalentes por escape, vírgula final, sufixo excedente, JSON truncado, esquema inválido, bytes malformados e NUL com sufixo. O circuito e o título ativos persistem em cada falha, e uma importação válida posterior é aplicada.

## Benchmark

Godot `4.7.2.stable.official.ed1daf0bf`, Linux 6.18.64 x86-64, AMD EPYC 9V74, cgroup com quota de 2 CPUs e limite de 8 GiB. As medições headless usam três circuitos e três densidades, com 32 carros por cenário durante 10.800 ticks de 500 ms. São 90 minutos simulados e 345.600 consultas por cenário, em um total de 3.110.400 consultas.

Cada tick recebe distâncias inteiras incrementadas de forma sintética, com um deslocamento de teste por ID. A construção mede amostragem de referência, tabela e validação, com o JSON já lido. A consulta mede busca, avaliação da curva, orientação e soma de controle das 32 poses. A atualização das distâncias, a gravação do CSV, a análise de erro e a renderização ficam fora do tempo das consultas. O p95 e o p99 usam posto arredondado para cima sobre os 10.800 tempos de consulta de cada cenário.

| Amostras por curva | Construção, faixa nos três circuitos | Consultas por cenário | p95 / p99 por tick, faixas | Maior desvio de pose observado |
| ---: | ---: | ---: | ---: | ---: |
| 8 | 7,693–15,036 ms | 373,856–377,306 ms | 44–57 / 75–123 µs | 2,676 m |
| 32 | 7,865–15,158 ms | 407,371–421,117 ms | 50–61 / 85–108 µs | 0,153 m |
| 128 | 7,864–14,856 ms | 463,236–478,262 ms | 58–70 / 108–126 µs | Referência |

O desvio de posição em X/Y compara 512 distâncias distribuídas pela volta com a tabela de 128. A aproximação de comprimento com 128 passos por curva diferiu da polilinha de 2.048 passos por 3,7 mm na Reta da Aurora, 16,5 mm na Serra do Basalto e 8,8 mm no Vale das Brisas, antes de arredondar a extensão de 128 para milímetros. Nos três casos, variar a densidade de consulta preservou a extensão e os setores em milímetros.

O processo do benchmark durou 4,347 s e atingiu pico de RSS de 67.236 KiB, medido por `getrusage(RUSAGE_CHILDREN)` em um processo Python com um único filho. O pico registrado pelo alocador do Godot foi de 29.047.591 bytes. A tabela de consulta ocupou de 712 a 22.536 bytes de carga numérica por traçado. As diferenças observadas no alocador após a construção foram de 7.952 a 38.128 bytes. A diferença de 86.784 bytes após o laço inclui o buffer de tempos. Os picos abrangem o processo inteiro, com uma geometria de referência retida para comparação.

[CSV com os nove cenários](../../tests/experiments/circuit_designer/evidence/benchmark.csv) · [CSV bruto com 97.200 ticks](../../tests/experiments/circuit_designer/evidence/benchmark_ticks.csv) · [Log completo do benchmark](../../tests/experiments/circuit_designer/evidence/benchmark.log)

## Limitações e recomendações

- O erro de posição foi medido nos três traçados e nas distâncias amostradas. A densidade de 32 é um ponto de partida para estes exemplos. Medir o erro máximo admissível em tela e avaliar amostragem adaptativa para curvas de raio curto antes de fixar uma densidade de produção.
- A validação de cruzamentos usa polilinhas. Interseções entre pontos amostrados, especialmente em curvas quase tangentes, exigem tolerâncias geométricas definidas e verificação mais fina antes de aprovar traçados de catálogo. A validação de boxes cobre a conectividade geométrica da linha central. Larguras, raios mínimos e sinalização esportiva exigem especificação.
- O determinismo observado abrange geração, troca de densidade e consultas no ambiente testado. As curvas usam aritmética de ponto flutuante do Godot. Para tornar a extensão de referência estável entre alvos, considerar uma tabela canônica validada e testes cruzados de exportação entre desktop e Android.
- As medições cobrem construção e consultas headless em Linux x86-64. A cadência de renderização, a entrega de dados à interface e o desempenho em Android exigem medições próprias. As distâncias de teste e o demonstrador por controle deslizante servem à inspeção da geometria.
