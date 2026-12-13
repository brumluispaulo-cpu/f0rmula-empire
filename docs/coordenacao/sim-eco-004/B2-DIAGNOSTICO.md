# B2 — Diagnóstico das ausências da Bronze por "prazo" (D85–D86)

**Status:** especificação do coordenador, 13/12/2026. **Execução:** só depois do piloto rev. 2.3 (continuação 18) e por ordem do criador (autorizada em 16:18 para este fim). **Nenhuma regra, parâmetro ou calibração muda.**

## 1. Objetivo
Medir a cadeia causal que leva a Bronze, depois do ano 40, a faltar a GPs com o motivo `prazo`, e dizer por que Silver e Gold não sofrem o mesmo efeito. Entregar causa **medida**, não hipótese.

## 2. Base e sementes
Modelo e executor de `324dcb5` (C3, rev. 2.1), **sem alteração dos arquivos usados na consolidação**: o rastreamento entra por observador opcional (como o MED-01), sem consumir aleatoriedade. Seis mundos, 100 anos, as três categorias registradas: **530123 e 530081** (piores, 2,9 e 4,0 GPs no fim), **530046 e 530084** (medianos, ≈ 8 GPs), **530003 e 530106** (melhores, ≈ 14–15 GPs). Silver e Gold dos mesmos mundos como comparação.

## 3. Portão de neutralidade
A saída dos seis mundos, com o observador ligado, deve ter `anual.csv.zst` e `eventos.csv.zst` com o **mesmo SHA-256** dos lotes publicados em `fase13/lotes/<semente>/SHA256SUMS`. Falha: parar e reportar.

## 4. O que registrar (para cada ausência "prazo" e para uma amostra de GPs sem ausência, mesma equipe)
- Equipe, categoria, ano, GP, componente, dias até o GP, `assembly`, momento da avaliação (D41, sete dias antes).
- Para cada origem: se estava **elegível** e por que não foi escolhida (projeto/versão válida; capacidade da fábrica livre; duração > dias disponíveis; prazo normal 7 d, expressa 4 d, usada 2 d, `ready` versus `next_gp − assembly`; oferta de usada inexistente; limite de gasto; caixa; teto). Código de bloqueio final e a ordem em que cada filtro eliminou a opção.
- Estado da equipe: caixa e teto livres; peças em estoque, vagas e encomendas em andamento; conhecimento por componente; projetos válidos; nível da fábrica e do almoxarifado; idade e habilidade dos técnicos e mecânicos; pilotos contratados; histórico de rebaixamento/promoção; condição e vida útil das peças instaladas.
- Se já havia pedido feito antes da janela e chegou atrasado, ou se o pedido nunca foi feito (planejamento tardio).

## 5. Tabelas obrigatórias
1. Fração de cada causa final de ausência por janela (1–5, 6–20, 21–50, 51–100) para Bronze, Silver e Gold.
2. Para as ausências "prazo" da Bronze: distribuição do primeiro filtro que eliminou cada origem e de dias disponíveis × dias necessários.
3. Trajetória (ano a ano) das variáveis de estado da seção 4 para a Bronze × Silver/Gold.
4. Participação da Bronze por janela e mundo (D85).
5. Resumo de 10 linhas no topo do relatório (ID, branch, SHA, PR, testes, CI, causa medida, limitações).

## 6. Hipóteses a testar (rotuladas; do coordenador, não decididas)
- **H1 — Planejamento tardio:** a avaliação ocorre sete dias antes do GP e o prazo normal já consome sete dias; peças que quebram ou vencem perto do GP não têm origem possível.
- **H2 — Fabricação lenta:** a duração depende do conhecimento e da habilidade dos técnicos; o conhecimento cai de 40 para ≈ 32 e a equipe envelhece, e a fabricação passa a não caber no prazo.
- **H3 — Projeto ou versão inválida** depois de mudanças de regulamento (D53/D54), apesar de caixa.
- **H4 — Capacidade da fábrica baixa** na Bronze (nível 1–3) com muitas peças a fabricar em paralelo.
- **H5 — Mercado de usadas** sem oferta compatível (8 ofertas por mês) quando a Bronze mais precisa.
- **H6 — Efeito de composição:** equipes que ficam na Bronze por muitos anos acumulam perda de qualificação (idade, rotatividade) e não saem.

## 7. Limites
Sem contrafactuais: **não** rodar mundos com regra alterada nesta tarefa. Se o rastreamento apontar uma causa, o Codex descreve o experimento contrafactual necessário (braço, mudança mínima, mundos) e **para** para decisão do criador. Sem merge, sem calibração, sem PDF. Não usar o piloto rev. 2.3 como base.
