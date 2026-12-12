# ESTADO-ATUAL — Fórmula Empire (coordenação)

Atualizado: 12/12/2026 15:40 BRT | Responsável: Claude Chat (FEM-CCH, coordenador) | Natureza: operacional, não normativo. Em divergência, valem os documentos oficiais e `ECO-003-DECISOES.md`.

Regra de uso: ler este arquivo antes de reler o histórico. Atualizar só nos marcos (decisão, entrega, parecer). Não duplicar aqui o conteúdo das especificações.

## 1. Papéis atuais
- **Luis Paulo:** criador e autoridade; aprova decisões, merge, build e aceite.
- **Claude Chat (FEM-CCH):** coordenação geral desde 11/12/2026, decisões em formato de aprovação (uma por vez), especificações dos experimentos, Central de Acompanhamento.
- **Codex (FEM-CDX):** implementa e roda a SIM-ECO-004.
- **Claude Code (FEM-CCD):** testes de contrato independentes (PR #99) e auditoria do código do Codex. **Parado por limite de franquia** (12/12).
- **ChatGPT:** auditoria independente quando solicitada (parecer parcial AUD-SIM-ECO-004 no PR #100) e consulta ao histórico das conversas antigas. Ver `INSTRUCOES-CHATGPT.md`.

## 2. Decisões
- **ECO-003-D01..D52** registradas em `docs/coordenacao/ECO-003-DECISOES.md` (texto exato, data, fonte). Todas **[E] experimentais**: valem só para simulação, sem efeito normativo no GDD. Promoção ao GDD só com aprovação expressa e depois dos resultados.
- Última: **D50–D52** (12/12 15:29: almoxarifado nível 1 = 200 vagas; frete das usadas 5.000 por peça; mercado de peças usadas, 8 ofertas/mês por equipe). Antes: **D43** (12/12 14:26: mínimo para correr, travas de início de temporada, pneus 50%); antes D42 (12/12 14:07); antes D40 (12/12 09:48): troca obrigatória de componente com condição zero ou quebrado, com peça do estoque (base) ou transportada (circuito). Antes: D39 (transportadoras E1–E5).
- Não pedir de novo decisões já aprovadas.

## 3. PRs e SHAs (conferir HEAD atual antes de usar)
| PR | Conteúdo | Estado |
|---|---|---|
| #98 | Registro de decisões, especificação rev. 1.9, comandos, este estado | rascunho; HEAD = ver GitHub |
| #99 | Suíte de contrato (Claude Code), 957 casos, 120/120 mutantes | SHA `a2f28f5c93f590a43fd393ce56646eb265617407`, congelada |
| #100 | Código do Codex (`tests/experiments/sim_eco_004/`) | rascunho; SHA `e5883718352ef1fc7d7036e79cff22a2a4f8b4f2`; CI smoke ok |
Nenhum merge, build ou APK autorizado. Rodada integral (128 mundos, A0): **autorizada em 12/12 16:58** (ver abaixo).

## 4. Resultado do último piloto (A0, sementes 530001/530002, 100 temporadas)
| Indicador | Meta | 40d95be | 302114e | e588371 (D39) |
|---|---|---|---|---|
| Participação Bronze (mediana, GPs) | ≥22 | 14–14,5 | 14 | **21** |
| Anos com >10% de equipes em crise | 0 | ~80 | ~80 | 14 e 10 |
| Bronze inicial que chega à Gold | 25–70% | 75% | 75–94% | 62,5% e 93,75% |
Dentro da meta: mercado, HHI, campeãs, perfil líder (A0). Suíte #99: 957/957; determinismo e conservação de caixa ok.
Causa que restou: ~19,5 mil de ~25,8 mil ausências Bronze são "interrupção em treino/classificação" (antes ~1,1 mil). Peças extras não influem na largada no código atual (hipótese do criador em verificação).

## 5. Em andamento
- **Codex, D40 (`0432e1e`):** mediana Bronze 21 GPs, suíte #99 957/957. **Continuação 9 (`f28f0dd`, `ECONOMIA-BRONZE.md`):** 54% dos GPs perdidos são carros ausentes em sessão nos dois assentos; em 99,6% das ausências de sessão havia caixa para a compra normal, mas a entrega leva 7 dias (4 expressa) e quase não havia peça útil em estoque (468 de 35,8 mil) nem na carga (0). O resultado operacional da Bronze é levemente positivo; após o serviço da dívida fica negativo a partir do ano 6. Antecipar a compra pelo desgaste custaria só ~US$ 37–60 mil por equipe/ano (estimativa otimista, previsão perfeita). Zerar anos de crise só pela Bronze é impossível no mundo 530002 (Silver e Gold também excedem em alguns anos).
- **Decididas (12/12 14:07):** D41 prevenção por desgaste previsto, IA valoriza a ausência acima do expresso/emergencial; D42 compra emergencial no GP (1 peça por equipe, exceto motor, câmbio e ERS). **Falta:** Codex implementar D41/D42 e repetir só A0 × 530001–530002 (continuação 10).
- **Continuação 10 (Codex, `978d237`):** Bronze 24 GPs (meta ≥22 passou), promoção/HHI/campeãs/perfil ok; ausências de sessão 35,8 mil → 2,2 mil; mas anos com >10% de equipes em crise subiram para 37 e 30 de 96 (causa provável: gasto essencial fora da reserva). Criador decidiu a D43 (14:26); **falta** o Codex implementar e repetir A0 em V1/V2 (continuação 11).
- **Ideia do criador (12/12 14:32), aguardando o resultado da D43:** estoque inicial de peças por temporada **sem custo** para a equipe, caso as peças ainda sejam gargalo. Não é decisão; não implementar antes da aprovação.
- **Continuação 11 (Codex, D43, `f4132b6`, CI verde, suíte #99 957/957 por variante):** Bronze 24 GPs nas duas variantes (V1 pneus 100%, V2 pneus 50%); anos com >10% de equipes em crise 27/19 (V2) e 24/20 (V1), antes 37/30; D26-B ainda falha em crises anuais e em metas de idade. V1 × V2 sem diferença que sustente preferência. Codex sugere investigar vencimentos e reposição obrigatória nos anos em crise. Em aberto: diagnóstico das crises por divisão (inclui Silver e Gold).
- ChatGPT: AUD-DOC-001 (PR #98) e inventário histórico em `INVENTARIO-HISTORICO-CHATGPT-2026-12-12.md` (recuperação, não normativo).

- **Continuação 12 (Codex, a enviar):** implementar §18 (D50–D52) e rodar só A0 × 530001/530002, V2, braços C1 (200 vagas, sem usadas) e C2 (200 vagas, com usadas); C0 = D43/V2 já publicado. Pergunta a responder: a IA passa a comprar sempre usada ou continua comprando novas e fabricando? Dominância = usada >80% das reposições elegíveis de uma divisão. Frete de 5.000 corrigido por I(t), confirmado pelo criador (15:31).
- **Continuação 12 + MED-01 entregues (Codex, `4c12eb1`, CI smoke ok, 100/100 locais, suíte #99 957/957 por braço, determinismo ok, relatório `D50-D52.md`):** a IA **não** passa a comprar só usada (usadas 12–15% das reposições; novas normais 51–65%; fabricadas 14–24%; sem dominância). Revenda sem ciclo lucrativo (3.500 verificações). Almoxarifado 200 vagas: efeito zero (Bronze usou no máx. 26 vagas). Compras novas: 81% por "sem projeto válido" (componente sem projeto concluído no ciclo de regulamento, não pode fabricar), 13% fábrica sem capacidade, 1,7% por custo, 0,3% por prazo; caixa, vaga e materiais 0. Folga de 1 GP irrelevante (0,2%). D26-B ainda falha (crises anuais 27/19 em C1, 27/26 em C2). Pontos a decidir: (i) se o modelo deve permitir fabricar sem projeto concluído (verificar no GDD, linha 223 do consolidado: reprodução exige projeto da biblioteca); (ii) confiabilidade das usadas (~60) acima da nova externa do modelo (50), contra a D52 ("10 abaixo da nova").
- **Simplificação de projetos (criador, 12/12 16:16):** D53 (versão atual sempre fabricável, aprovada), D54 (projeto adaptado na biblioteca após mudança de regulamento: status pela metade e confiabilidade −40%), D55 (túnel para o carro inteiro; teste por projeto no supercomputador; revisada 16:52), D56 (revisões mantidas, só melhoram ou não os status), em `ECO-003-REGRAS-DE-JOGO.md`. **Sem simulação** até a especificação e a autorização do criador. D55 confirmada (16:44). **Rascunho da rev. 2.1** em `sim-eco-004/RASCUNHO-REV-2-1.md` (conferido com o GDD; esclarecimentos de 16:52: projeto adaptado surge na biblioteca, peças antigas seguem o GDD, túnel para o carro inteiro e teste por projeto no supercomputador; sem divergência com o GDD nesses pontos). **Não executar** sem autorização; piloto proposto C3 = C2 + D53–D56.
- **Rodada integral autorizada (criador, 12/12 16:58):** especificação **rev. 2.1** (§19 D53–D56 e §20 rodada e relatórios). Leitura do coordenador: A0 × 128 mundos × 100 anos com todas as regras; A1–A3 fora. Portão: piloto C3 + verificadores + critério A; falha em B não para. Entregas: relatório do coordenador e PDF do criador (`fase13/`). Continuação 13 do Codex (comando em `COMANDOS.md`).
- **Continuação 13, parada no portão C3 (Codex, modelo `e82e166`, HEAD `d030bf4`, CI smoke ok):** testes próprios 107/107; suíte #99 956/957. A única falha é `test_dados_determinismo_byte_a_byte`: o Codex gravou `recursos.txt` (tempo e memória) dentro dos diretórios comparados; só esses 4 arquivos diferem entre execução e repetição (conferido em `contrato.log` e `pares.sha256`); `anual` e `eventos` são idênticos. Problema de instrumentação, não do modelo. C3 × C2 (530001 / 530002): anos com >10% em crise 27→12 e 26→9; Bronze 24→23 e 24→22 GPs (meta ≥22 ok); Bronze→Gold 37,5%/37,5%; HHI melhor; idade ainda falha (só a Bronze de 530001). Integral **não iniciada**. Autorizada correção mecânica: mover a telemetria para fora dos dados comparados e repetir o portão, sem mudar o oráculo (coordenador, 12/12).
- **Dossiê AUD-FAB-001 (ChatGPT, Drive, `DOSSIE-FEM-AUD-FAB-001.md`, 12/12 18:21; diagnóstico da própria implementação, não auditoria independente):** simulações locais do criador com o ChatGPT. **Atenção ao nome: o "C3" do dossiê (compra externa a 200% do custo de fabricação, anos 1–11) NÃO é o C3 do Codex (D53–D56).** Resultado do dossiê: preço mais alto da compra reduziu fabricação (−39,7%), projetos (−55%) e largadas (−16,8%) e dobrou equipes-ano em crise (55→120): preço não é a alavanca. Verificado por mim: **FAB-02 (capacidade da fábrica) está correto**: o código usa 1/3/4/5 por faixas de nível e a tabela do GDD "Unidades simultâneas na fábrica" é 1/1/1/3/3/3/4/4/4/5 (linhas 125–135 do consolidado); o dossiê citou a linha da garagem. **FAB-01** (projeto válido) é a causa já medida (81% das compras novas) e a D53 a resolve. **FAB-03 confirmado:** nova externa tem confiabilidade fixa 50, fabricada ~57 e usada ~55–61 (contra a D52, "10 abaixo da nova"); **decisão do criador pendente.** FAB-04 (confiabilidade/durabilidade não priorizáveis no desenvolvimento) e FAB-05 a FAB-10: a tratar após a rodada integral; nenhuma recalibração.
- **Qualidade das peças por origem (criador, 12/12 18:39, "Aprovo"):** D57–D61 em `ECO-003-REGRAS-DE-JOGO.md` e especificação **rev. 2.2** (§21): fabricada pode priorizar confiabilidade, durabilidade e complexidade (sem prioridade, U(−1,+1)); nova externa 50/50/50, preço 150%; usada = nova − 10 (conf. e dur.) e −5% de desempenho; IA pesa a durabilidade; medição MED-02. **Piloto C4 especificado, execução aguarda ordem do criador** (o Codex está na rodada integral com a rev. 2.1; a parte de usadas e a qualidade dela ficam na regra antiga e serão repetidas depois). Resolve a pendência FAB-03 (opção A).
- **Propostas P01–P10 do ChatGPT (18:43) e metas de fatia (criador, 18:46):** **metas de fatia (Bronze 55/30/15, Silver 65/25/10, Gold 75/20/5) NÃO aprovadas** pelo criador; "vamos simular primeiro e ver como vai ficar". Avaliação do coordenador: P01 = D53, P04 = D60, P06 = D57, P08 = D58/D59; P02 (fábrica 2 peças/nível) contradiz o GDD (1/1/1/3/3/3/4/4/4/5) e já foi descartada no registro; P03/P05/P10 sem evidência (MED-01: prazo 0,3%, caixa/vaga/materiais 0); P09 só se o preço da nova mudar. O criador vai simular no **Codex e no ChatGPT** (ChatGPT roda Python 3.13.5/NumPy 2.3.5 no próprio ambiente). Regras para o ChatGPT: commit fixo + hashes, sem editar código, IDs próprios (prefixo GPT-), resultados no Drive com SHA256SUMS, telemetria fora dos dados comparados, divergência reportada e não corrigida.
- **Acréscimo de medição MED-01 (criador, 12/12 15:50, "Aprovado"):** a pedido do criador (compras de peças novas maiores que as fabricadas), o Codex registra, na continuação 12 e sem mudar parâmetro, o **motivo de cada compra nova** (prazo de fabricação não cabe, fábrica cheia, caixa/trava, vaga ou materiais) e a fatia fabricadas × compradas por divisão, ano e janela. Enviado como complemento do comando, fora da especificação, para não alterar os hashes. Incentivos à fabricação (folga maior da prevenção, cota de compras externas, preço da compra, capacidade da fábrica Bronze) só depois do diagnóstico.

## 6. Pendências abertas
- **P-LOG-01 resolvida (D44, `ECO-003-REGRAS-DE-JOGO.md`):** Bronze com 6 a 12 mecânicos, afeta o tempo do pit stop; Silver/Gold fixos 16/20. Ainda a definir: curva do tempo e se afeta também a troca de componentes. P-LOG-02 resolvida (D47).
- Conflitos do inventário histórico a decidir (não alterar regras): INV-014 (3 treinos de 60 min) × spec (2×35); INV-051 (acidentes em treino/classificação) × D33; INV-040/P-LOG-01 (pit 12/16/20 × garagem 6/nível); HIST-02 (compra emergencial) e P-LOG-02.
- Auditoria do código do Codex pelo Claude Code (nova sessão, quando houver franquia); atualizar suas funções à rev. 1.6 (D34–D39).
- B16 (brutos do #97), ORG-D03 (nome do APK), falhas herdadas de CI (#91/#92), DEV-009/DEV-010 (merge/APK dependem de autorização), PRs de organização #78–#83 ainda abertos.

## 6.1 Regras de jogo pendentes de decisão (uma por vez)
Resolvidas: treinos 2×35 (D45) e acidentes (já na D33). HIST-02 resolvida na D46 (inspeção automática de 20 min, só peças novas, qualquer carro). P-LOG-02 resolvida na D47 (mesma empresa, pacotes E1–E5 por GP, troca sem custo, fechamento no início do 1º treino, sem contrato). Interface decidida na D48 (avisos a cada turno, sem compras automáticas). **As 6 regras de jogo pendentes estão resolvidas (D44–D48).** Decisões novas de regra de jogo vão em `ECO-003-REGRAS-DE-JOGO.md` enquanto a SIM-ECO-004 estiver congelada.

## 7. Próxima ação sugerida
1. Criador avisa a entrega do Codex; coordenador confere SHA, CI e relatório no GitHub.
2. Se a causa for desvio da especificação, corrige e repete só A0; se for lacuna de regra, vira decisão do criador.
3. Piloto passando D26-B → pedir autorização para a rodada integral. Não antes.

## 8. Onde está o quê
- Decisões: `docs/coordenacao/ECO-003-DECISOES.md`. Especificação: `docs/coordenacao/sim-eco-004/ESPECIFICACAO.md` (rev. 2.0). Comandos: `sim-eco-004/COMANDOS.md`.
- Painel: Central de Acompanhamento (Google Sheets), editado pelo coordenador. Drive: só imagens e APKs.
