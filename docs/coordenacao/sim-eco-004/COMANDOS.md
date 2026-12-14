# SIM-ECO-004 — Comandos de atribuição (Fase 1)

**Autorização:** criador, 11/12/2026 20:55 BRT ("Autorizo"): envio dos dois comandos; rodada integral somente após conferência do piloto pelo coordenador.

Base: branch `docs/coord-eco-003-decisoes` (PR #98), no commit informado na mensagem de comando do coordenador. Especificação rev. 2.1 (D50–D56).
Hashes da **rev. 2.1** (commit `3d6522f`, continuação 13; a rev. 2.2 tem hashes próprios no bloco da continuação 15):
- `ESPECIFICACAO.md` `60e123b0ed9da04cb606951cb9e5a11a62895cd56cf4524bc33faf29570d3ebf`
- `catalogo-atributos.json` `d10ae9352de1dcc25470c93b9fc3681debfd426c1787de618d1ca54e0642e014`
- `catalogo-pistas.json` `55b4200fe7c95cfaf4fd9e1cdba8934828397afe5fccdac9098c229a6baa1a06`
- `ECO-003-DECISOES.md` `a37fd9df326d2a309cb6c9a343922f02fd5197845687ef7033e85cb881054a21`
- `ECO-003-REGRAS-DE-JOGO.md` `d39582ba215961fc3daa63902d3898f2dae2ab8e643178ee3ffd73cd6fa16e39` (D53–D56, texto do criador)

---

## FEM-CDX — continuação 20 — rev. 2.4 (D65–D84) e rodada "todas as regras" (braço T) — **comando entregue ao criador em 13/12/2026**
**Sessão:** a MESMA do Codex. **Autorização:** criador, 13/12/2026 16:21 ("Vamos rodar com Codex com todas as regras alteradas"). **Commit:** `93db542d06d7c3e050635b10223b9b82cb48516c` (branch `docs/coord-eco-003-decisoes`, PR #98). Hashes: `ESPECIFICACAO.md` `6810af5f378dd707e14148f7b268b8b90fa2cc186de1bd261020919156e67666`; `ECO-003-COMERCIALIZACAO.md` `f00233afe6f283824ff2bf178321c3254110002a6d7074f4dcd8410ee9fe6200`; `ECO-003-REGRAS-DE-JOGO.md` `1b75848becfa71fd4e3171317c7a63b4dc3e0d2ae825a09efa2751246760dcc4`; `ECO-003-DECISOES.md` `a37fd9df326d2a309cb6c9a343922f02fd5197845687ef7033e85cb881054a21`. **Escopo:** §23 da especificação (braço T, 8 mundos 530001–530008). **Ordem:** a continuação 19 (B2, 6 mundos) primeiro; depois a 20.

---

## FEM-CDX — continuação 19 — B2 diagnóstico das ausências da Bronze (D85–D86) — **comando entregue ao criador em 13/12/2026; executar depois da continuação 18**
**Sessão:** a MESMA do Codex. **Autorização:** criador, 13/12/2026 16:18 ("Sim e vamos fazer simulação com CODEX"). **Escopo:** `sim-eco-004/B2-DIAGNOSTICO.md` (6 mundos: 530123, 530081, 530046, 530084, 530003, 530106; instrumentação neutra sobre `324dcb5`; sem contrafactuais; sem alterar regras). Registro: `ECO-003-LONGEVIDADE.md` (D85–D86).

---

## FEM-CDX — continuação 18 — rev. 2.3 (D62–D64), base C4, 32 mundos por braço — **comando entregue ao criador em 13/12/2026; sem PDF (09:29)**
**Sessão:** a MESMA do Codex (continuação 17, reprodução 530097–530128). **Autorização:** criador, 13/12/2026 09:27. **Commit da especificação:** `754bf163fc7045a4f9d256de2951d44a34e604b9` (branch `docs/coord-eco-003-decisoes`, PR #98). Hashes: `ESPECIFICACAO.md` `6323ea68dfe34bf87121001e95f3ad9fda5f3dc3e85d6cfe06784651757898e7`; `ECO-003-REGRAS-DE-JOGO.md` `1b75848becfa71fd4e3171317c7a63b4dc3e0d2ae825a09efa2751246760dcc4`; `ECO-003-DECISOES.md` `a37fd9df326d2a309cb6c9a343922f02fd5197845687ef7033e85cb881054a21`; catálogos inalterados (`d10ae935…`, `55b4200f…`). **Escopo:** §21 e §22 da especificação (D57–D64; braços R4, F1, F2, F3, F123; portão em 530001–530002; depois 32 mundos no total (4 braços × 8, 530001–530008; R4 só no portão)). **Prioridade:** se o zip GPT-INT-A0 chegar, a conferência dos lotes (§20) vem antes. Não alterar os arquivos de `324dcb5` usados na consolidação. Sem merge.

---

## FEM-CDX — continuação 13 — rev. 2.1 (D53–D56) e rodada integral A0
**Sessão:** a MESMA sessão do Codex (continuação 12). **Autorização:** criador, 12/12/2026 16:58 ("Aprovado / Vamos rodar teste integral, todas as regras completas…"; "Além do relatório para você"). **Escopo, portão, parâmetros do relatório e entregas:** `ESPECIFICACAO.md` §19 e §20. Resumo: implementar D53–D56; piloto C3 (A0 × 530001–530002, V2) como portão; se os verificadores e o critério A passarem, rodar A0 × 128 mundos (530001–530128) em lotes verificados e retomáveis; entregar o relatório do coordenador (resumo de 10 linhas no topo) e o PDF do criador. Falha em critério B não interrompe. Sem merge, main, APK, permissões, outros braços nem ajuste de parâmetros.

---

## FEM-CDX — continuação 15 — rev. 2.2 (D57–D61) e piloto C4 — **SUBSTITUÍDO pela continuação 18** (o C4 virou o braço R4 da rev. 2.3)
**Sessão:** a mesma do Codex. Base: PR #98, commit a informar na mensagem de comando. Hashes da rev. 2.2: `ESPECIFICACAO.md` `84c2e0b8ed01878e014bf31aae22bc9da2c1d17e031e920e7cc49b7b74b9990d`; `ECO-003-REGRAS-DE-JOGO.md` `e7f7f00994ae1c82a811e74405171674e6105151eb3f87f2088be27f5db0afaf`; `ECO-003-DECISOES.md` `a37fd9df326d2a309cb6c9a343922f02fd5197845687ef7033e85cb881054a21`; catálogos inalterados. **Escopo:** §21 da especificação: implementar D57–D61 e rodar só o piloto C4 (A0 × 530001–530002, V2, 100 anos), comparando com o C3 de `fase13/piloto`. Sem rodada integral, outros braços, merge, main, APK, permissões nem ajuste de parâmetros fora da §21.

---

## FEM-CDX — SIM-ECO-004-IMPL — implementação e execução
**Sessão:** NOVA sessão do Codex.

**Objetivo único:** implementar o modelo da SIM-ECO-004 exatamente como especificado e executar Fase 2 (piloto). Não executar a amostra integral sem autorização do coordenador.

**Fontes obrigatórias (ler integralmente antes de codificar):** `docs/coordenacao/sim-eco-004/ESPECIFICACAO.md`, `catalogo-atributos.json`, `catalogo-pistas.json`, `docs/coordenacao/ECO-003-DECISOES.md` no commit acima; código do #87 (`1a751df`) apenas como referência de estrutura e controle C0. Conferir os hashes; divergência = parar e reportar.

**Escopo permitido:** `tests/experiments/sim_eco_004/` (código, testes próprios, relatório). Branch exclusiva `exp/sim-eco-004-cdx` a partir da main atual. PR em rascunho.

**Escopo proibido:** main, produção, GDD, catálogos oficiais, CI, APK, merge, permissões; alterar parâmetros fora do §9 da especificação; consultar ou copiar trabalho do FEM-CCD; reexecutar o controle C0.

**Entregáveis Fase 1–2:** pacote `model/` com o contrato §7 (funções puras, centavos inteiros); simulador; verificadores (conservação, limites, igualdade jogador/IA, cadeia produtiva, determinismo byte a byte); piloto 2 sementes (530001–530002) × 100 anos × braços A0–A3; relatório do piloto com indicadores D26 e calibrações registradas (valor anterior/novo/motivo/evidência); `requirements.txt` com versões fixas; SHA256SUMS; log de execução.

**Testes obrigatórios:** testes próprios do contrato; os 14 testes originais do #87 aplicáveis (declarar inaplicáveis com motivo); regressão Godot e CI do branch, separando falhas herdadas (7 conhecidas) de novas. Quando a suíte do FEM-CCD (branch `exp/sim-eco-004-ccd-testes`) estiver publicada, o coordenador enviará comando de continuação nesta MESMA sessão para executá-la.

**Aceite da fase:** todos os critérios A da D26 no piloto; determinismo comprovado; nenhum parâmetro alterado sem registro.

**Formato da entrega:** ID, branch, SHA, PR, arquivos, testes executados × resultados (separar executado de alegado), CI, calibrações, limitações, hashes. Encerrar após a entrega.

---

## FEM-CCD — SIM-ECO-004-TESTES — suíte de contrato independente
**Sessão:** NOVA sessão do Claude Code.

**Objetivo único:** escrever, sem acesso à implementação do FEM-CDX, a suíte de testes de contrato da SIM-ECO-004, cobrindo cada decisão ECO-003-D01..D33 com casos de entrada e saída esperada calculados de forma independente (oráculo próprio na própria suíte, nunca importando o modelo para calcular o esperado).

**Fontes obrigatórias:** as mesmas do FEM-CDX, no mesmo commit; conferir hashes; divergência = parar e reportar.

**Escopo permitido:** `tests/experiments/sim_eco_004_contract/` (pytest), README de execução (`pytest --model-path <pasta>`), matriz decisão → testes. Branch exclusiva `exp/sim-eco-004-ccd-testes` a partir da main atual. PR em rascunho.

**Escopo proibido:** ler, buscar ou importar código da branch `exp/sim-eco-004-cdx` ou de qualquer PR do FEM-CDX; implementar o simulador; main, produção, CI, APK, merge, permissões; instalar o framework CCGS no repositório.

**Requisitos da suíte:** para cada função do §7: casos nominais, fronteiras (ex.: redutor em 25,00% e 25,01%; insolvência dia 29/30/119/120; idade 33/34/35/40; multa 7 e 8+ posições; pneus 6/7/10/11 jogos), arredondamento a centavo, inflação em t = 1, 2, 15; propriedades estatísticas com amostra e tolerância declaradas para funções com RNG (D10, D11, D14); testes de invariantes para os verificadores (conservação, igualdade jogador/IA). Marcar cada teste com o ID da decisão. Funções ausentes no modelo devem falhar com mensagem clara, não ser puladas silenciosamente.

**Revisão complementar (CLAUDE.md, REF-001):** aplicar `code-review` à suíte; registrar no relatório e no "Registro de uso". Se o zip do CCGS não estiver disponível na sessão, registrar a limitação.

**Formato da entrega:** ID, branch, SHA, PR, arquivos, número de testes por decisão, como executar, limitações. Encerrar após a entrega. A auditoria do código do FEM-CDX será uma tarefa POSTERIOR em NOVA sessão.

## FEM-CDX — continuação 21 — retomada da continuação 20 (respostas A1–A3) — 13/12/2026
Mesma sessão do Codex. Leia `docs/coordenacao/sim-eco-004/ERRATA-REV-2-4.md` (hash e commit no comando entregue ao criador). A errata prevalece sobre o §23: T4 com 11 estados (A1); D89, condição zero sempre sucata (A2); D88, últimos 6 GPs sem meta D63, fabricar só pela projeção (A3). Retome a continuação 20 sem outras mudanças. Ambiguidade nova: pare e reporte.

## FEM-CDX — continuação 22 — publicação do pacote reduzido da rodada T — 13/12/2026 18:33
Mesma sessão do Codex. Autorização do criador (18:33, "Sim"): publicar no PR #100 (branch `exp/sim-eco-004-cdx`) **somente o pacote reduzido** (relatório do coordenador, tabelas, evidências, SHA256SUMS), sem os 420 MB de dados brutos e sem merge.
- Informar: commit, SHA-256 do relatório, resultado do CI, e qual leitura da A5 foi aplicada (D91, Leitura 2).
- Informar se a continuação 19 (B2) foi executada; se não, dizer.
- Sem calibração, sem PDF, sem alterar arquivos de fases anteriores.

## FEM-CDX — continuação 23 — rodada T2 (todas as regras vigentes) — 13/12/2026 18:46
Mesma sessão do Codex, depois da continuação 22 (publicação do pacote T) e do B2 (19), se este ainda não foi executado. Ver `sim-eco-004/REV-2-5-T2.md` (hash e commit no comando entregue ao criador) e `ECO-003-EXTERNAS.md`.
- **Autorização do criador (13/12/2026 18:49, "Sim autorizado"):** publicar o pacote reduzido da T2 (relatório do coordenador, tabelas, SHA256SUMS; sem dados brutos) no PR #100, sem merge. Esclarecimento D98 incluído no comando 23.

## FEM-CDX — continuação 24 — retomada da continuação 23 (A12 resolvida por D99/D100) — 13/12/2026 19:01
Mesma sessão do Codex. A T2 passa a incluir D99–D100 (`ECO-003-OFERTAS-EXTERNAS.md`, leituras R1–R8 confirmadas, testes E11–E15). Substitui a recomendação da A12. Resto da continuação 23 inalterado (portão, repetição byte a byte, pacote reduzido no PR #100, sem merge).

## FEM-CDX — continuação 26 — resposta à A13 (teste de oferta no supercomputador) — 13/12/2026 19:05
Leitura do coordenador, sob a instrução do criador na D99 ("respeitando as regras já em vigor"): onde a D99 é omissa, vale o GDD. Resultado: resultado ao fim do 3º dia (GDD, "teste de supercomputador 3"), vaga única por instalação, sem filas; 1 dos 7 testes internos por nível/ano e 1 da cota comum; custo da tabela vigente de teste próprio; **teste externo permitido** após esgotar a capacidade interna, na tabela externa, dentro da cota (GDD); XP: não concede (sem projeto nem engenheiro; hipótese); a IA não inicia teste que não termine antes de a oferta expirar; o valor real fica conhecido até a oferta ser comprada ou expirar.

## FEM-CDX — continuação 27 — rodada T3 (T2 + D104, piso de qualidade) — 14/12/2026 06:55
**Autorização do criador (14/12, 06:50):** "Vamos pedir simulação com as regras da última e com adição dessas regras ao codex". Mesma sessão do Codex. Sem calibração, sem merge, sem APK.
1. **Base:** PR #100, branch `exp/sim-eco-004-cdx`, commit `c24aa41` (T2). **Documentos:** branch `docs/coord-eco-003-decisoes` (PR #98); ler `docs/coordenacao/ECO-003-QUALIDADE-FABRICADAS.md` (D104, texto exato no anexo) e `docs/coordenacao/sim-eco-004/REV-2-6-PISO-QUALIDADE.md` (especificação) no HEAD informado pelo coordenador ao enviar este comando.
2. **Braço T3 = T2 + D104.** Nenhuma outra regra muda. Mundos 530001–530008, 100 temporadas, 42 equipes, portão em 530001–530002 com repetição byte a byte. Comparar lado a lado com T2, C3, T e F123.
3. **Implementar** `apply_quality_floor` conforme a rev. 2.6 (piso 40 em confiabilidade, durabilidade e cada desempenho normalizado; complexidade livre; condição física e comercial 100%; piso após o desenvolvimento e após as variações individuais da fabricação; sem retroatividade; mesma regra para jogador e IA). **Exceção D54:** projetos adaptados e suas unidades ficam sem piso até a conclusão de um novo desenvolvimento do componente.
4. **Leitura provisória da A1 (aberta a veto do criador):** projetos iniciais da D10 **isentos** do piso até o primeiro desenvolvimento concluído do componente. Se o criador decidir de outro modo, o coordenador avisa antes da execução.
5. **Leituras A2–A5** da rev. 2.6 valem como escritas. Em ambiguidade nova, **parar e perguntar**; não decidir.
6. **Testes:** TQ1–TQ13 como testes unitários; rodar a suíte completa. **Regressão obrigatória:** com o piso desligado, o braço reproduz a T2 **byte a byte** nos mundos 530001–530002. Registrar versão do código e hashes.
7. **Medições (rev. 2.6 §5 e ECO-003-QUALIDADE-FABRICADAS §5):** fração de resultados de desenvolvimento e de unidades no piso, por atributo, categoria e posição do ciclo; levantamento médio causado pelo piso; unidades abaixo de 40 por exceção D54 e por exceção D10; confiabilidade e desempenho normalizado da fabricada contra a nova externa por posição do ciclo; MED-02 com `piso_aplicado` e `excecao`.
8. **Entrega:** relatório do coordenador (semáforo D26-A e D26-B, M1–M3, D85, lado a lado), tabelas e `SHA256SUMS`; publicar o **pacote reduzido** na branch do PR #100, como na T2. Não calibrar, não ajustar parâmetros, não recomendar mudança de regra; só medir e reportar. Encerrar após a entrega.

## FEM-CDX — continuação 28 — rodada T4 integral (T3 + D105–D112) — 14/12/2026 12:04
**Autorização do criador (14/12, 12:04):** "O criador autoriza nova simulação integral pelo FEM-CDX." Mesma sessão do Codex. Sem merge, build, APK ou alteração de código de produção.
1. **Base:** PR #100, branch `exp/sim-eco-004-cdx`, commit `78b952b932acaa14f158e7a85eade55ff7e76857` (T3). **Documentos:** PR #98, branch `docs/coord-eco-003-decisoes`, no HEAD informado pelo coordenador: `docs/coordenacao/ECO-003-T4.md` (D105–D112, texto exato no anexo, leituras R1–R9) e `docs/coordenacao/sim-eco-004/REV-2-7-T4.md` (especificação; prevalece quanto à T4).
2. **Braço T4 = T3 + D105–D112**, cada decisão atrás de interruptor próprio; **todos desligados = T3 byte a byte**. Nada mais muda.
3. **Escala:** A0 V2, **128 mundos**, 100 temporadas, 42 equipes, sementes **530001–530128**.
4. **Portão (530001–530002), nesta ordem:** (a) regressão T3 (interruptores desligados, byte a byte contra `fase27`); (b) determinismo T4 (ligados, duas execuções idênticas); (c) D26-A verde. Portão aprovado → **rodada integral automática**, em lotes com retomada. Portão reprovado → parar e reportar.
5. **Durante a integral:** falhas em D26-B e M1–M3 são **reportadas, sem interromper e sem recalibrar**. Sem ajuste de parâmetro, sem recomendação de regra.
6. **Leituras R1–R9** do `ECO-003-T4.md` valem como provisórias. Ambiguidade nova fora delas: registrar no relatório e adotar a leitura mais conservadora (a que preserva a T3), sem parar a integral.
7. **Testes:** TT1–TT24 e a suíte completa; versão do código e hashes registrados.
8. **Entrega:** relatório do coordenador, tabelas, medições (REV-2-7 §5), `SHA256SUMS`; publicar o **pacote reduzido** na branch do PR #100, com relatório parcial a cada lote concluído. Encerrar após a entrega.
