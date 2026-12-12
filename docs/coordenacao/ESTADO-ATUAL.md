# ESTADO-ATUAL — Fórmula Empire (coordenação)

Atualizado: 12/12/2026 09:30 BRT | Responsável: Claude Chat (FEM-CCH, coordenador) | Natureza: operacional, não normativo. Em divergência, valem os documentos oficiais e `ECO-003-DECISOES.md`.

Regra de uso: ler este arquivo antes de reler o histórico. Atualizar só nos marcos (decisão, entrega, parecer). Não duplicar aqui o conteúdo das especificações.

## 1. Papéis atuais
- **Luis Paulo:** criador e autoridade; aprova decisões, merge, build e aceite.
- **Claude Chat (FEM-CCH):** coordenação geral desde 11/12/2026, decisões em formato de aprovação (uma por vez), especificações dos experimentos, Central de Acompanhamento.
- **Codex (FEM-CDX):** implementa e roda a SIM-ECO-004.
- **Claude Code (FEM-CCD):** testes de contrato independentes (PR #99) e auditoria do código do Codex. **Parado por limite de franquia** (12/12).
- **ChatGPT:** auditoria independente quando solicitada (parecer parcial AUD-SIM-ECO-004 no PR #100) e consulta ao histórico das conversas antigas. Ver `INSTRUCOES-CHATGPT.md`.

## 2. Decisões
- **ECO-003-D01..D40** registradas em `docs/coordenacao/ECO-003-DECISOES.md` (texto exato, data, fonte). Todas **[E] experimentais**: valem só para simulação, sem efeito normativo no GDD. Promoção ao GDD só com aprovação expressa e depois dos resultados.
- Última: **D40** (12/12 09:48): troca obrigatória de componente com condição zero ou quebrado, com peça do estoque (base) ou transportada (circuito). Antes: D39 (transportadoras E1–E5).
- Não pedir de novo decisões já aprovadas.

## 3. PRs e SHAs (conferir HEAD atual antes de usar)
| PR | Conteúdo | Estado |
|---|---|---|
| #98 | Registro de decisões, especificação rev. 1.7, comandos, este estado | rascunho; HEAD = ver GitHub |
| #99 | Suíte de contrato (Claude Code), 957 casos, 120/120 mutantes | SHA `a2f28f5c93f590a43fd393ce56646eb265617407`, congelada |
| #100 | Código do Codex (`tests/experiments/sim_eco_004/`) | rascunho; SHA `e5883718352ef1fc7d7036e79cff22a2a4f8b4f2`; CI smoke ok |
Nenhum merge, build ou APK autorizado. Rodada integral (128 mundos) **bloqueada** até o piloto passar e o criador autorizar.

## 4. Resultado do último piloto (A0, sementes 530001/530002, 100 temporadas)
| Indicador | Meta | 40d95be | 302114e | e588371 (D39) |
|---|---|---|---|---|
| Participação Bronze (mediana, GPs) | ≥22 | 14–14,5 | 14 | **21** |
| Anos com >10% de equipes em crise | 0 | ~80 | ~80 | 14 e 10 |
| Bronze inicial que chega à Gold | 25–70% | 75% | 75–94% | 62,5% e 93,75% |
Dentro da meta: mercado, HHI, campeãs, perfil líder (A0). Suíte #99: 957/957; determinismo e conservação de caixa ok.
Causa que restou: ~19,5 mil de ~25,8 mil ausências Bronze são "interrupção em treino/classificação" (antes ~1,1 mil). Peças extras não influem na largada no código atual (hipótese do criador em verificação).

## 5. Em andamento
- Diagnóstico das ausências "Sessão" entregue pelo Codex (PR #100, `6672a71`): 88% por desgaste até zero, 12% quebra sorteada, acidentes 0. Criador decidiu a D40. **Falta:** Codex implementar a D40 e repetir o piloto A0 (porta da rodada integral).

## 6. Pendências abertas
- P-LOG-01: pit 12/16/20 × garagem 6 mecânicos por nível (GDD). P-LOG-02: prazos, limite de seleção, troca, envio emergencial e contrato das transportadoras (não localizados).
- Regra de troca de componente com peças extras no fim de semana: a decidir após o diagnóstico.
- Auditoria do código do Codex pelo Claude Code (nova sessão, quando houver franquia); atualizar suas funções à rev. 1.6 (D34–D39).
- B16 (brutos do #97), ORG-D03 (nome do APK), falhas herdadas de CI (#91/#92), DEV-009/DEV-010 (merge/APK dependem de autorização), PRs de organização #78–#83 ainda abertos.

## 7. Próxima ação sugerida
1. Criador avisa a entrega do Codex; coordenador confere SHA, CI e relatório no GitHub.
2. Se a causa for desvio da especificação, corrige e repete só A0; se for lacuna de regra, vira decisão do criador.
3. Piloto passando D26-B → pedir autorização para a rodada integral. Não antes.

## 8. Onde está o quê
- Decisões: `docs/coordenacao/ECO-003-DECISOES.md`. Especificação: `docs/coordenacao/sim-eco-004/ESPECIFICACAO.md` (rev. 1.7). Comandos: `sim-eco-004/COMANDOS.md`.
- Painel: Central de Acompanhamento (Google Sheets), editado pelo coordenador. Drive: só imagens e APKs.
