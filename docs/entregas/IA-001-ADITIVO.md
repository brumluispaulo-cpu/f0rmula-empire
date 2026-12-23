> **Anexo da IA-001 (fonte rastreável).** Cópia integral, sem alteração de conteúdo, do documento "Aditivo de Inteligência Artificial das equipes" mantido no Projeto do Claude (`claude/ADITIVO-IA-SIM-ECO-009.md`), versão de 20/12/2026 após a aprovação. A Rodada 90 do registro contínuo (Google Docs `10rY-gCtASQM5YhTPZJ6BdX3ceU5ffDZjBO2oLSPgtMA`) aprovou A1 como decisão e A2–A11 como comportamento experimental. Incluído por solicitação do achado 10 da AUD-IA-001 (PR nº 114). Nota de leitura: "segundo piloto reserva por carro" na §4, item 3, significa o segundo reserva da equipe — um reserva por carro, dois por equipe (Rodada 90.3; IA-001 §8).

> [NOME-001](../NOME-001.md) · Resultados experimentais anteriores preservam as formas curtas Bronze, Silver e Gold para Empire Bronze, Empire Silver e Empire Gold.

# Aditivo de Inteligência Artificial das equipes — proposta consolidada para a SIM-ECO-009

Motorsport Empire | 20/12/2026 | Claude Chat (FEM-CCH)
**Situação: APROVADO pelo criador em 20/12/2026 (Rodada 90 do registro contínuo).** A1 altera a D43; A2–A11 valem como comportamento experimental da IA até o resultado da SIM-ECO-009. Não autoriza implementação nem a execução da simulação.

## 1. Origem e objetivo
- Problema: presença média de 92,47% contra a meta de 99% (SIM-ECO-007, PR #107, `3fadeb8`).
- Causas das 70.851 faltas:

| Causa | Faltas | % |
|---|---:|---:|
| Caixa para pneus | 26.648 | 37,6 |
| Estoque | 17.164 | 24,2 |
| Bloqueio logístico | 15.029 | 21,2 |
| Custo de peças | 5.155 | 7,3 |
| Teto | 3.980 | 5,6 |
| Quebras | 2.444 | 3,5 |

- Há casos em que a equipe tinha caixa e fábrica livre e mesmo assim perdeu o GP por erro de prazo (Gold, equipe 39, chassi).
- Fontes da proposta: ChatGPT (propostas 01–06) e Grok (revisão 2), conferidas e corrigidas pelo Claude Chat.
- Princípios:
  - Só comportamento da IA, sem mudar valores aprovados (receitas, preços, juros, teto, capacidade, durabilidade).
  - Mesma informação do jogador e sem capital gratuito.
  - Dificuldade única (012.07).
- Exceção: o item A1 altera a D43 e depende de decisão expressa.

## 2. Mecanismos

### A1. Reserva financeira de pneus — ALTERA D43
- Hoje a D43 reserva 50% da demanda, mas o consumo observado é de 47,9 a 48 de 48 pacotes.
- Proposta: reservar no caixa 100% da demanda prevista de pneus dos GPs restantes, recalculada após cada GP.
- **A reserva é financeira, não compra antecipada.** Os pneus continuam escolhidos e pagos por evento e descartados no fim (GDD, pneus).
- Correção aplicada sobre o Grok (seção 8A), que propunha comprar antecipadamente.
- Variante, se a D43 ficar em 50%: verificação antes da viagem (A4).

### A2. Fluxo de caixa projetado
- Base: 015.24–25, 031A.01–02, Rodada 88, 015.15, 015.22.
- Horizonte: mín(90 dias, fim da temporada), na faixa 60–120.
- Entradas garantidas: transmissão e contratos vigentes sem meta.
- Receitas condicionadas (prêmios, receita de GP) nunca entram no caixa garantido (A9).
- Saídas: salários, manutenção, faturas de logística, juros, reserva de pneus (A1) e logística prevista.
- Ordem de aplicação de qualquer entrada:
  1. salários;
  2. abatimento automático da Rodada 88 (juros, depois principal);
  3. demais obrigações.
- Recálculo: mensal e antes de cada compra, viagem ou fabricação.

### A3. Classificação de risco financeiro
- Margem = menor saldo projetado no horizonte ÷ despesas obrigatórias restantes.
- O menor saldo já é líquido das despesas. **Correção sobre o Grok (seção 9)**, que descontava as despesas duas vezes.

| Faixa | Margem | Ação da IA |
|---|---|---|
| Saudável | ≥ 20% | Operação normal; desenvolvimento conforme perfil |
| Atenção | 10–20% | Investimentos seletivos; gastos adiáveis −30 a −50%; ECO-V1-03 informativo |
| Risco | 0–10% | Suspende projetos novos e compras não críticas; prioridade a salários, dívida logística, pneus e reposição |
| Crítica | < 0 | Só o que preserva a capacidade de correr; avalia crédito permitido; recuperação |

- Os limiares variam de ±2 a 5 p.p. conforme o perfil (A10).
- O jogador vê os mesmos indicadores: faixa, projeção, dívida logística em GPs e teto restante.

### A4. Dívida da logística (Rodada 88), sem trava antecipada
- A IA viaja sempre até o limite de 3 GPs da regra. Escalonamento:

| Dívida | Ação |
|---|---|
| 1 GP | Plano de regularização |
| 2 GPs | Prioridade máxima para reduzir a dívida (após salários) |
| 2,5 GPs | Suspende gastos adiáveis |
| ≥ 2,8 GPs | Avalia pagamento, crédito permitido e corte de despesas |

- Antes de viajar: projeta o caixa na data de compra dos pneus, incluindo as entradas garantidas até lá.
- Só desiste da viagem se ficar comprovado que nenhum carro poderá correr.
- Correção sobre o Grok rev. 1, que bloqueava a viagem com 2,5 GPs.

### A5. Planejamento industrial retroativo
- Base: 11.1 (Fila V1), 018F, 020, Rodada 64, 11.2 e a P0-1 aprovada (prazos unificados).
- Análise por unidade física e por carro, nunca pela média.
- Prazo total = fabricação + fila estimada + entrega + montagem + margem de 1–3 dias.
- Para quando a peça precisa estar disponível: 12 h antes do 1º treino.
- Data limite de início = data de necessidade − prazo total.
- A programação parte do próximo GP que precisa da peça e anda para trás.
- Peça que chegar depois do prazo não conta para aquele GP.
- Manter, por carro, 1 unidade utilizável de cada componente crítico antes de liberar a fábrica para versões futuras.

### A6. Estoque por tempo de reposição
- Estoque-alvo[c] = consumo esperado × (prazo de reposição ÷ 30) × fator de estoque + reserva mínima.
- Reserva mínima: 1 para os componentes críticos (motor, chassi, ERS quando aplicável) e 0 para os demais.
- Cobertura de planejamento: Empire Bronze 2 GPs, Empire Silver 3 GPs, Empire Gold 4 GPs, contando os dois carros. Não significa fabricar 4 unidades de cada componente.
- Peças de compra externa (Rodada 75) usam o prazo do fornecedor.
- O planejamento de até 6 GPs já aprovado é preservado.

### A7. Teto restante até o fim da temporada
- Base: 015.18–19 e 031A.01.
- Teto disponível para desenvolvimento = teto anual − gastos já contabilizados − compromissos não contabilizados − operação restante sujeita ao teto.
- A IA checa caixa **e** teto antes de cada gasto, sem contar a mesma despesa duas vezes.
- Prefere reparo ou reuso a uma fabricação nova quando o teto está apertado.

### A8. Competir agora × desenvolver
- U_agora = peso de presença × (1 − risco de falta) + peso de resultado × pontos esperados.
- U_futuro = peso de desenvolvimento × ganho esperado × temporadas restantes do regulamento.
- A IA prioriza o presente se U_agora > U_futuro × fator do perfil.
- Só desenvolve se o estoque crítico estiver ≥ reserva mínima.

### A9. Receitas condicionadas
- Prêmios esperados nunca pagam salários, dívida ou pneus.
- Servem só para decidir se vale correr. Valor de correr = prêmio esperado − custo marginal; se for positivo e A4 estiver ok, a IA favorece a viagem.

### A10. Perfis (parâmetros experimentais; o ponto médio é o valor inicial)

| Perfil | Segurança de caixa | Fator de estoque | Dívida para prioridade máxima (GPs) | Peso do futuro |
|---|---|---|---|---|
| Conservadora | 1,15–1,25 | 1,5–1,8 | 1,5–2,0 | 0,6–0,8 |
| Equilibrada | 1,10–1,15 | 1,3–1,5 | 2,0–2,3 | 0,9–1,1 |
| Comercial | 1,12–1,18 | 1,2–1,4 | 1,8–2,2 | 0,7–0,9 |
| Formadora | 1,08–1,12 | 1,4–1,6 | 2,0–2,4 | 1,2–1,4 |
| Inovadora | 1,05–1,10 | 1,2–1,4 | 2,2–2,6 | 1,3–1,6 |
| Agressiva | 1,03–1,08 | 1,1–1,3 | 2,4–2,8 | 0,8–1,0 |

### A11. Multas
- A provável origem dos ~10% da receita é a meta do investidor (015.08): multa de 5/10/20/30/40/50% do valor anual por 1 a 6+ posições abaixo da meta.
- As penalidades de corrida (5 s, 10 s, grid) não custam dinheiro.
- IA: se a projeção dos construtores ficar abaixo da meta − 1, aumenta o peso do resultado imediato (A8) e evita cortes que reduzam a competitividade de curto prazo.
- **Não altera o valor das multas.** A confirmação da origem vem da SIM-ECO-008 (89.1); uma eventual calibração é decisão do criador.

## 3. Plano de teste — SIM-ECO-009 (depois da SIM-ECO-008)
- Base: a melhor configuração de receita da Empire Bronze que sair da SIM-ECO-008.
- Mesmas 8 sementes, 42 equipes e 100 anos.

| Cenário | Conteúdo |
|---|---|
| A | Controle (base SIM-ECO-008) |
| B | Correções técnicas (P0-1, P0-2, P1-1) |
| C | B + financeiro (A1–A4, A7, A9) |
| D | B + industrial (A5, A6) |
| E | Integrado (todos, com A8, A10 e A11) |

- Métricas:
  - M1 ≥ 99%, também por carro individual;
  - M2 ≥ 50%;
  - M3 < 10% de insolvência por temporada;
  - faltas por causa;
  - multas em % da receita;
  - presença e insolvência por perfil;
  - competitividade.
- Mantidos sem alteração: investidores, patrocínios, preços de pneus e peças, juros, limite de 3 GPs, capacidade das fábricas, durabilidade e teto.

## 4. Decisões do criador
1. A2–A11 aprovados como comportamento experimental da IA (Rodada 90.2).
2. A1 aprovado: D43 passa de 50% para 100%, como reserva financeira (Rodada 90.1).
3. Pendente: autorizar a SIM-ECO-009 depois da SIM-ECO-008. A simulação também deve incluir o segundo piloto reserva por carro (Rodada 90.3) na folha de todas as equipes.
