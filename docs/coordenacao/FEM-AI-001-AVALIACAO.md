# FEM-AI-001 — Avaliação do coordenador (FEM-CCH) e especificação técnica aprimorada

Data: 13/12/2026 | Pedido: criador, 09:33 | Base: proposta `FEM-AI-001-Proposta-Arquitetura-IA-Gerencial.md`; PR #100 em `62e5b1b` (CI `smoke` ok); PR #98; GDD-CONSOLIDADO; ESPECIFICACAO rev. 2.3.
**Natureza:** parecer documental e proposta. Não é decisão normativa, não autoriza implementação, merge ou build. Eu li os nomes de funções e os relatórios; **não auditei linha a linha** o código do Codex. Isso continua sendo a Fase A do Codex (FEM-CDX).

## 1. Parecer

**Viável, com condições.** A arquitetura proposta (observação permitida → candidatos → validação normativa → previsão → arbitragem → execução transacional) é adequada e compatível com o GDD. Três condições:

1. **Não existe IA gerencial em GDScript.** O Godot tem só criação de carreira, catálogos, saves, relógio lógico e RNG (`core/`, `persistence/`, `simulation/`; 176 arquivos `.gd`, a maioria testes e UI). Toda a lógica de decisão existe só no simulador Python (`tests/experiments/sim_eco_004`). A "integração" é, na prática, **portar regras para GDScript depois que o domínio econômico existir**. O plano oficial ainda está em DEV-001–010 (fundação).
2. **A IA atual já é por regras com previsão**, não ingênua. A proposta deve **estender** o que existe, não criar camada paralela.
3. **O critério D26-B esconde um problema de longevidade** (seção 3). A "IA sustentável" pedida pelo criador exige corrigir a métrica antes de calibrar.

## 2. Premissas da proposta conferidas

| Afirmação | Resultado |
| --- | --- |
| 128 mundos, 100 temporadas, 537.600 registros | Confere (`RELATORIO-COORDENADOR.md`, continuação 17 do Codex) |
| 127/128 mundos acima de 10% de equipes em crise | Confere |
| Bronze com meta de 22 GPs: 120/128 | Confere (mediana de 23 GPs) |
| Idade × pontos, 35/29/29 de 128 | Confere |
| Média de 8,58 GPs da Bronze no ano 100 | **Confere** (`integral/curvas.csv`: média 8,578, mediana 8,375, P05 4,84). Ver seção 3 |
| Sem reprodução independente do ChatGPT para os 32 mundos finais | Confere. O ChatGPT atingiu limite; o Codex rodou 530097–530128 localmente com o pacote reduzido (17 blobs conferidos). O envio GPT-INT-A0 foi encerrado sem execução |
| Capacidade 4 + 2×(nível−1) | É igual a **2 × nível + 2** (D62, registrada como decisão experimental em 13/12). **Não está no GDD**, que traz 1/1/1/3/3/3/4/4/4/5 |
| Estoque 26/30/30 e planejamento contínuo "são propostas" | Desatualizado: D63 e D64 foram registradas pelo criador como decisões experimentais, em teste (rev. 2.3). Sem efeito normativo até promoção |
| "D52 permanece vigente" | Em teste, a D60 (custo efetivo com durabilidade) substitui a escolha da D52 no C4. A D52 vigente é a de C3 |

## 3. Achado crítico: a participação da Bronze decai com o tempo

Participação média da Bronze em GPs (de 24), 128 mundos: ano 10 = 22,0; ano 30 = 22,0; ano 40 = 21,2; ano 50 = 17,9; ano 60 = 14,1; ano 70 = 11,9; ano 80 = 10,4; ano 90 = 9,3; **ano 100 = 8,6**. Silver e Gold ficam em ~22 no ano 100.

- A meta D26-B ("mediana ≥ 22") passa porque a mediana das medianas ao longo de 100 anos é dominada pelos primeiros 40 anos.
- **Isto é descrição, não causa.** Pode ser falta de caixa, mudança regulamentar, desgaste de peças, envelhecimento de pilotos ou o ciclo de promoção/rebaixamento. O diagnóstico por divisão que propus antes continua sem resposta.
- Consequência para a IA: qualquer política nova deve ser julgada **por janela** (1–5, 6–20, 21–50, 51–100), não só pela mediana global. A proposta já sugere isso (§11); falta virar critério.

## 4. Mecanismos que já existem (Python, `sim_eco_004`)

| Necessidade da proposta | Já existe | Onde |
| --- | --- | --- |
| Perfis gerenciais (6) e mudança de perfil | Sim: `profile_change`, `conservative_exit`, `facility_increments`; 7 equipes por perfil; jogador = equilibrada | `model/__init__.py`, spec D28/D35 |
| Reserva e ordem de pagamento | Sim: `committed_reserve`, `payment_order`, `minimum_to_run`, `gp_locks`, `insolvency_phase` | D37, D43 |
| Previsão de desgaste e prevenção | Sim: `wear_forecast`, `prevention_orders`, `mandatory_swaps` | D40, D41 |
| Compra emergencial | Sim: `emergency_purchase` | D42 |
| Origem das peças (fabricar/normal/expressa/usada) | Sim: `sourcing.choose`; D60 em teste | `sourcing.py`, D52/D60 |
| Engenharia: projetos, testes, desenvolvimento | Sim: `develop`, `service`, `finish` | `engineering.py` |
| Logística | Sim: `choose_logistics` | D39 |
| Contratação e gasto mensal da IA | Sim, por regra (substitui o pior titular se valor ≥ titular + 3 e caixa após 12 meses ≥ reserva do perfil; gasto mensal limitado pela margem do teto) | spec §6, linhas 117 e 174 |
| Igualdade jogador/IA | Sim: o jogador usa as mesmas funções, com perfil equilibrada | spec linha 21 |
| Motivo de cada compra, atributos por origem | Sim: MED-01 e MED-02 (D61) | `med01.py` |
| Ocupação da fábrica e estoque × meta | **Não** (MED-03 especificada na rev. 2.3) | — |
| Utility AI, arbitragem central, histórico de previsão, aprendizado leve | **Não** | — |

## 5. Conflitos e correções à proposta

1. **Nomes dos departamentos.** O GDD tem seis departamentos de pessoal (engenharia, fabricação, operação esportiva, administração, comercial, desenvolvimento de pilotos). A proposta tem oito módulos de decisão (Diretor, Financeiro, Comercial, RH, Engenharia, Produção, Esportivo, Infraestrutura). São coisas diferentes: manter os nomes de decisão separados dos departamentos e **mapear** os dois (ex.: Produção decide; o departamento de fabricação executa).
2. **"Sem fila produtiva"** (GDD). A D62 aumenta posições simultâneas, mas não cria fila. O planejador só inicia fabricação quando existe posição livre; nenhuma ordem fica "esperando" na fábrica.
3. **Utility AI não pode substituir fórmulas oficiais** (a proposta já diz isso). Para origem de peças, a escolha continua sendo a do domínio (D52/D60). A Utility AI só entra onde não há fórmula: priorização entre investimentos (obra, contratação, desenvolvimento), com candidatos já validados.
4. **Determinismo entre linguagens.** O Python usa `rng.random()` de uma biblioteca; o Godot tem `rng_pm48271`. Fluxos de aleatoriedade diferentes: a **equivalência Python/GDScript só vale com sorteios injetados** (vetores de teste), não por semente. A comparação por semente entre os dois motores não será possível.
5. **Aritmética.** O modelo usa centavos inteiros; a pontuação da Utility AI usa decimais. Especificar arredondamento, ordem de soma e desempate. Dinheiro nunca em ponto flutuante. Pontuação em inteiros (pontos-base) evita divergência entre linguagens.
6. **"Atributos ocultos".** O GDD dá estimativa ±5 de potencial. A IA só pode ler o que o jogador veria. Precisa de um único canal de leitura (ver §6).
7. **Jogador e IA nas mesmas regras** (D48/D49): o jogador não tem compra automática; a IA decide sozinha. Isso é **comportamento**, não vantagem de regra. Registrar esta distinção para a auditoria, como a proposta já sugere.
8. **Aprendizado leve.** Persistir estado exige versão e migração de saves (DEV-008). Adaptação que muda pesos deve ser reproduzível a partir do histórico, para não gerar saves que divergem do replay.
9. **Métricas de aceite.** A proposta pede preservar D26-B. A D26-B ainda falha em 8 de 14 metas em pelo menos um mundo; só a D26-A (normas) está limpa. Uma IA nova não deve ser reprovada por metas que o C3 já reprova: usar **comparação pareada contra o C3/C4**, mais as janelas de longevidade.
10. **Suíte #99 (957 casos)** está no contrato antigo (rev. 1.x). Precisa ser atualizada para rev. 2.0–2.3 antes de servir de oráculo da IA. Tarefa do Claude Code, quando houver franquia.

## 6. Especificação técnica aprimorada

### 6.1 Princípios (mantidos da proposta, mais três)
Jogador e IA nas mesmas regras; sem conhecimento futuro; sem bônus; seis perfis; núcleo determinístico e offline; regras só na camada de domínio. **Acrescento:** (a) **uma única porta de leitura**, o `ObservationBuilder`, que entrega à IA o mesmo que a tela entregaria ao jogador; (b) **reserva antes de gasto**: nenhuma decisão gasta sem reservar no livro de recursos; (c) **decisão essencial nunca é cortada** por orçamento de processamento.

### 6.2 Camadas
1. **Domínio (existente, autoridade).** Regras, custos, prazos, limites. A IA só chama `validar(ação)` e `executar(ação)`.
2. **Planejadores por área.** Produção, Engenharia, Financeiro, RH, Comercial, Infraestrutura, Esportivo. Cada um produz **candidatos** e usa previsões determinísticas (`wear_forecast`, `committed_reserve` e novas, como projeção de caixa em 30/90 dias).
3. **Arbitragem.** O Diretor ordena as propostas por prioridade de objetivo e urgência, reserva recursos no `ResourceLedger` e revalida antes de executar. Em crise, só ações obrigatórias; fora de crise, investimento conforme perfil.

### 6.3 Contratos (conceituais; o Codex ajusta nomes aos arquivos reais)
- `Observation`: imutável; data, categoria, perfil, dados visíveis, estimativas e versão das regras. Construído só pelo `ObservationBuilder`.
- `Candidate`: tipo, alvo, custo, prazo, recursos, efeito previsto (com faixa de incerteza), pré-condições, justificativa em código numérico (não texto).
- `Ledger`: caixa, teto, reservas, vagas, materiais, pessoal, posições de fábrica e compromissos por data; operações `reservar`, `confirmar`, `liberar`; transacional.
- `Decision`: escolhido, pontuação inteira, rejeitados com motivo, versão da política.
- `Trace`: ring buffer das últimas K decisões por equipe (K a definir pelo benchmark) com previsão × resultado; contadores agregados por motivo.

### 6.4 Pontuação (Utility AI restrita)
`U = Σ (w_i × s_i)`, `s_i` normalizado em pontos-base inteiros (0–10.000), `w_i` do perfil, soma 10.000. Só entre candidatos **válidos** e **sem fórmula oficial**. Desempate: menor custo, depois menor prazo, depois ID estável. Uma ação com `U` alto nunca vence uma restrição normativa. Pesos iniciais **são hipóteses do coordenador**, a testar; nenhum valor entra sem rodada.

### 6.5 Agendamento por eventos
Replanejar quando: vencimento, GP, quebra, chegada de peça/obra/projeto, novo contrato, mudança de categoria ou de regulamento, e uma vez por dia gerencial se houver posição de fábrica ociosa (D64). Não por quadro. Cada planejador mantém **cache com versão do estado**; o evento invalida só o que depende dele.

### 6.6 Adaptação (aprendizado leve)
Indicadores móveis (média exponencial) de erro de previsão, compras expressas e quebras por tipo. Cada peso do perfil pode variar no máximo **±20%** do valor inicial, com amostra mínima de N eventos e passo máximo por temporada (hipóteses a calibrar offline). O perfil nunca vira outro perfil por adaptação; mudanças de perfil seguem D28/D35. Sem aprendizado por reforço no jogo.

### 6.7 Desempenho Android
- **Metas oficiais (GDD §10):** Android 10+, 4 GB, RAM do jogo ≤ 600 MB, **avançar 3 dias ≤ 3 s**, salvar ≤ 2 s, carregar ≤ 3 s, carreira de 30 temporadas ≤ 50 MB com cópias, 30 FPS estáveis.
- **Carga:** só a categoria do jogador é detalhada (12–16 equipes); as outras duas usam resultados estatísticos (GDD). A IA gerencial detalhada roda para essas equipes; as demais usam o modelo agregado.
- **Ordem de grandeza (estimativa minha, não medição):** os 32 mundos novos consumiram 9.049 s de CPU: ≈ 283 s por mundo de 100 anos com 42 equipes, ou ≈ 0,07 s por equipe-ano. Se a simulação avançasse por dia, seria ≈ 0,2 ms por equipe-dia em CPython no servidor. Para 16 equipes detalhadas, ≈ 3 ms por dia; 3 dias ≈ 10 ms, muito abaixo de 3 s. **O risco real não é o custo médio, é o pior caso**: fim de temporada, mudança de regulamento, rebaixamento com folha alta e muitos candidatos ao mesmo tempo. Também não sei o fator GDScript × CPython no aparelho. Por isso, **medir antes de prometer**.
- **Regras:** limitar candidatos por evento (top-N por planejador); fila de decisões opcionais "adiáveis" quando o tempo do quadro estiver estourado, mantendo ordem determinística; sem cópia profunda de estado; logs agregados em produção, detalhados só em modo diagnóstico; salvar o estado dos planos de forma versionada e reconstruir caches ao carregar.
- **Threads:** só se o benchmark provar ganho; ordem determinística obrigatória.

### 6.8 Testes de contrato novos
- **Firewall de informação:** alterar um dado oculto (atributo real, sorteio futuro) e verificar que **nenhuma decisão muda**.
- **Igualdade jogador/IA:** a mesma função de validação e custo para os dois; propriedade testada em milhares de estados.
- **Cotação pura:** avaliar candidato duas vezes não altera estado nem consome RNG.
- **Livro de recursos:** conservação (reservado + livre = total), sem dupla alocação.
- **Salvar/carregar no meio de um plano:** decisões futuras idênticas ao replay contínuo.
- **Vetores dourados Python → GDScript:** casos com sorteios injetados, exportados do simulador.

## 7. Plano de implementação progressiva

| Fase | Conteúdo | Quem | Portão de saída |
| --- | --- | --- | --- |
| 0 | Resultados do piloto rev. 2.3 (F1, F2, F3, F123) e decisão do criador sobre D62–D64; critério de longevidade aprovado | Coordenador, criador | Decisão registrada |
| A | Parecer do Codex: mapa de funções, dependências, lacunas, estimativa; confirma ou corrige esta avaliação | FEM-CDX | Parecer no PR, sem implementar |
| B | **Observabilidade neutra:** MED-03 e traço de decisões no simulador, sem mudar decisões (hash idêntico ao C3/C4) | FEM-CDX | Hashes iguais às saídas atuais |
| B2 | Diagnóstico do decaimento da Bronze por divisão e causa primária | FEM-CDX + coordenador | Relatório com causas medidas |
| C1 | Política financeira (projeção de caixa 30/90 dias, redução de opcionais) | FEM-CDX | Braço pareado, critério abaixo |
| C2 | Planejamento de produção (D62–D64, se aprovadas) | FEM-CDX | idem |
| C3 | RH, Infraestrutura, Comercial: um braço por vez | FEM-CDX | idem |
| C4 | Arbitragem do Diretor sobre os planejadores | FEM-CDX | idem |
| D | Port para GDScript: primeiro funções puras com vetores dourados, depois planejadores | FEM-CCD | Equivalência com sorteios injetados; depende do domínio econômico (DEV pós-010) |
| E | Android: benchmark p50/p95/p99, memória, saves, 3 faixas de aparelho, 30/60 min de bateria | FEM-CCD + criador | Metas do GDD §10 |

Regras: um braço por mudança; combinações só depois de cada uma isolada; sem calibração fora de rodada autorizada; nenhum merge sem o criador.

## 8. Metodologia de validação experimental

**Unidade e desenho.** A unidade estatística é o **mundo**, não a equipe-temporada. Sementes pareadas entre braços. Piloto pequeno (2 a 8 mundos) valida contratos e o tamanho do efeito; a rodada principal usa ≥ 32 mundos por braço (mais se o efeito for pequeno). **Sementes de validação separadas** (por exemplo 540001–540064) nunca usadas para ajuste.

**Pré-registro.** Antes de rodar: braços, métricas, limites de aceite e tolerância a regressão, escritos e com hash. Resultados que não estavam no pré-registro são relatados como exploratórios.

**Portões de aceite (todos obrigatórios, nesta ordem):**
1. **Normativo:** D26-A sem violações; verificadores e igualdade jogador/IA; determinismo byte a byte; neutralidade da instrumentação (hash).
2. **Saúde:** por janela (1–5, 6–20, 21–50, 51–100) e marcos 1/5/10/20/50/100: GPs da Bronze, anos-equipe em crise, endividamento, insolvências, folha × receita. **Nenhuma janela pior que o braço de referência além da tolerância pré-registrada.**
3. **Competitividade:** HHI, campeãs distintas, promoção/rebaixamento, perfis, idade × pontos; e **IA nova contra IA antiga no mesmo mundo** (metade das equipes de cada perfil com cada política, cuidando de simetria) para medir desempenho relativo.
4. **Desempenho:** benchmark Android e testes de salvamento (portão da Fase E).

**Estatística.** Diferença pareada por mundo com intervalo de confiança por bootstrap; correção de múltiplas comparações (Holm) para o conjunto de métricas do pré-registro; relatar tamanho do efeito, não só significância. Dois mundos ou correlação simples não provam causa. Sensibilidade das hipóteses (20 pontos de prioridade, perda de 5% da usada, referências de utilidade, pesos) variando **um parâmetro por vez**, sem escolher o melhor para calibrar sobre os mesmos mundos.

**Independência.** Reprodução do ChatGPT em ambiente separado (Python 3.13.5/NumPy 2.3.5, comparação de SHA-256) para cada rodada principal; auditoria do código pelo Claude Code com a suíte de contrato atualizada; relatório de procedência com SHAs, versões e telemetria separada dos dados comparados.

**Android.** Protocolo: 3 faixas de aparelho; aquecimento prévio; 5 repetições; p50/p95/p99 por decisão, por 3 dias e por virada de temporada; pico de memória e tamanho do save; cenário de pior caso fixo (virada com mudança de regulamento e rebaixamento com folha alta). Limites vêm do GDD §10 e do benchmark real, nunca de números inventados.

## 9. Decisões que dependem do criador (curtas)

1. **Longevidade como critério:** adotar janelas (1–5, 6–20, 21–50, 51–100) e a participação da Bronze por janela como critério obrigatório do D26-B? (proponho que sim, sem mudar as metas atuais).
2. **Diagnóstico do decaimento da Bronze (B2)** antes de qualquer política nova de IA: autorizar como tarefa do Codex após o piloto rev. 2.3?
3. **Autorizar a Fase A** (parecer do Codex, sem implementação) depois do piloto rev. 2.3.

## 10. O que não foi feito
Nenhuma implementação, nenhuma simulação, nenhum merge. Estimativas de desempenho são aritmética sobre dados de telemetria do Codex, não medições em Android. Pesos, limites de adaptação e orçamentos por evento são hipóteses do coordenador e ficam rotulados até teste.
