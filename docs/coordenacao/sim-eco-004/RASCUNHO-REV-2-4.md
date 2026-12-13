# Rascunho da revisão 2.4 — D65–D84 comercialização de componentes e materiais

**Status:** INCORPORADO à `ESPECIFICACAO.md` como §23 em 13/12/2026 (ordem do criador, 16:21); histórico. Antes disso era RASCUNHO do coordenador (FEM-CCH), 13/12/2026; pendências O1–O12 todas resolvidas (O3 e O9 às 15:14 e 15:17; as demais às 16:11). **Não enviado ao Codex, não incorporado à `ESPECIFICACAO.md`** (os hashes da rev. 2.3 estão em uso no piloto em andamento). Só vira §23 da especificação quando o criador autorizar e o piloto rev. 2.3 terminar. **Nenhuma simulação, merge ou alteração de outras regras.**
**Fonte:** `../ECO-003-COMERCIALIZACAO.md` (texto exato do criador). Conferido contra: GDD-CONSOLIDADO, ECO-003-DECISOES, ECO-003-REGRAS-DE-JOGO (D53–D64), ESPECIFICACAO rev. 2.3 e o código do PR #100 (`model/__init__.py`, `sourcing.py`, `simulate.py`, `check_resale.py`).

## 1. Conferência contra o GDD e o simulador

| Regra anterior | Situação | Fonte |
| --- | --- | --- |
| Venda de peça = 60% do custo fab+materiais × condição, com desvalorização por antiguidade | **Substituída** pela D69 (10% a 60%, linear, sem antiguidade) | GDD §fabricantes externos; `resale_value = custo × 0,60 × condição/100` |
| Redução de 30/40/50% (peça de ano encerrado) no retorno de venda | **Eliminada para a venda** (D66) | GDD §estudo |
| Redução do XP de estudo de peça de ano encerrado (30/40/50%) | **Permanece** (criador, 15:17: "Sim") | GDD §estudo |
| Vender materiais a 70% do mercado | **Já era regra** (GDD e simulador `× 10.500`); D82 confirma e acrescenta lote, sem validade, proteção da IA | GDD §materiais; `simulate.py` |
| Peças antigas (regulamento anterior): só venda ou estudo | **Compatível**; muda só o preço (D67) | GDD; D54 |
| Mercado de usadas: preço 60%–75% linear, frete 5.000 × I(t), 2 dias, 8 ofertas/mês, sem motor/câmbio/ERS | **Confirmado** (D74/D75); fórmula idêntica à `used_price` | D50–D52 |
| Origem das ofertas: geradas pelo mercado, condição U(50,75), atributos pela D59 | **Alterada**: ofertas vêm **primeiro das vendas das equipes**; a geração só complementa (D75) | D52/D59 |
| Venda de usadas pela IA (`liquidate_used`) a `0,60 × condição` | **Substituída** pela D69 com condição comercial | `sourcing.py` |

## 2. Conflitos e riscos identificados

- **C1 — Definição da base de preço.** "Custo equivalente de fabricação com materiais" precisa de uma definição única: o simulador usa `fab + 15.000 × unidades de material` (preço médio) na revenda, e a compra externa usa `1,5 × fab + materiais`. Adotar o **mesmo `F`** nos dois lados, por tipo, categoria e ano (× I(t)). *(hipótese; ver O1)*
- **C2 — Ganho no rebaixamento.** Peça de Gold vale `F_Gold` (≈ 8× a Bronze, 2,7× a Silver) mesmo depois do rebaixamento. Uma equipe rebaixada Gold→Silver vende peças de Gold por até 60% de `F_Gold` (4,8) contra o custo de uma nova da Silver (≈ 1,5 × 3 = 4,5 + materiais). Não é lucro (a peça custou ≥ `F_Gold`), mas é **transferência de riqueza no rebaixamento**, intencional segundo a D77. Medir e testar que nenhuma sequência promoção → compra → rebaixamento → venda gere lucro (T9).
- **C3 — Caixa livre e investidor.** A receita de venda aumenta o caixa livre, e o redutor do contrato de investidor (D05/D06, `reducer_pct`) depende do caixa livre na renovação. Risco de a IA "inflar" caixa vendendo estoque antes da renovação. A D72 já veda venda de peça necessária; **medir** vendas nos 60 dias antes de renovações (MED-04).
- **C4 — Fabricar para vender.** Fabricar custa `F` e a venda paga no máximo `0,6 F`: prejuízo certo em qualquer condição. A vedação da D72 vira **medição**, não regra extra (fração de fabricadas vendidas sem uso).
- **C5 — Comprar usada para revender.** Compra: ≥ `0,60 × P_nova + frete`, com `P_nova = 1,5 fab + mat ≥ F`; venda: ≤ `60% × F` em qualquer hipótese (condição comercial 100) e, para peça usada comprada (condição física ofertada ≤ 75 pela resolução da O3), a condição comercial inicial é ≤ 75 e a venda é ≤ `47,5% × F`. Como `0,60 × P_nova ≥ 0,60 F` e o frete é positivo, a compra custa **sempre mais** que a venda máxima, e a margem é negativa. Reparo não sobe a condição comercial (D76). Sem ciclo; precisa de teste automatizado com limites (T2).
- **C6 — Estoque guardado.** Sem antiguidade e com ajuste pela inflação (D80), peça parada mantém valor real constante. Não gera ciclo, mas torna segurar estoque neutro financeiramente; o custo de guardar é a vaga do almoxarifado. Relevante para a D63 (reserva 26/30/30).
- **C7 — Retirada obrigatória sem descarte (D81).** O simulador hoje pode tratar peça gasta de forma automática; pela D81 toda peça retirada tem destino e **ocupa vaga** até ser vendida, reparada ou estudada. Com 200 vagas na Bronze nível 1 e a reserva da D63, o almoxarifado pode encher de sucata. A IA vende automaticamente a de menor utilidade futura; **definir quando** (no momento da retirada? no fim do dia?) é a pendência O7.
- **C8 — Rastreabilidade × tamanho do save.** "Histórico comercial permanente" e "toda movimentação registrada" (D73/D76/D81) podem conflitar com a meta do GDD de ≤ 50 MB para 30 temporadas com cópias e com o Android. **Requisito proposto:** por peça, só campos compactos (ID, condição física, condição comercial, categoria de origem, temporada de criação, nº de transferências); movimentações em registro agregado e em *ring buffer* por equipe; log detalhado só em modo diagnóstico.
- **C9 — "Estudar próprias somente" (GDD) × D84.** A peça comprada passa a ser da equipe; a D84 diz que pode ser estudada "conforme as regras vigentes". Leitura do coordenador: pode, como peça em estoque da equipe, sem receber o projeto (O10).
- **C10 — Meta D63 × D79.** Nos últimos 6 GPs do ciclo, a D79 manda reduzir reservas; a D63 mantém a meta de reserva. Leitura: **D79 prevalece** sobre a D63 nesse período.
- **C11 — Duas "vendas" diferentes.** Venda comercial ≠ estudo tecnológico de peça (XP de conhecimento do GDD) ≠ teste no supercomputador (D55). Manter nomes distintos nos registros.

## 3. Pendências operacionais (não decididas; não assumir)

| ID | Dúvida | Leitura provisória do coordenador (rotulada) |
| --- | --- | --- |
| O1 | Quais materiais entram no `F` (qualidade e mistura)? | Preço médio de referência, igual ao da compra externa | **CONFIRMADA** (criador, 13/12/2026 16:11, "Sim") |
| O2 | Condição comercial inicial de peça nova fabricada, nova externa, usada gerada pelo mercado e peça de abertura | Fabricada e externa: 100; gerada e de abertura: igual à condição física inicial | **CONFIRMADA** (criador, 13/12/2026 16:11, "Sim") |
| O3 | **RESOLVIDA** (criador, 13/12/2026 15:14: "Ela não vai aparecer no mercado"): peça compatível com condição acima de 75% **não é oferecida** no mercado de usados; condição física não é reduzida | Venda pela D69 continua permitida; a peça sai de circulação, sem oferta (leitura a confirmar junto com a O4) |
| O4 | "Reciclagem": a peça sai de circulação, sem devolver materiais? | Sai, sem materiais; a vendedora recebe a fórmula | **CONFIRMADA** (criador, 13/12/2026 16:11, "Sim") |
| O5 | Condição zero "sucata" recebe a fórmula (10%)? | Sim, 10% do `F` | **CONFIRMADA** (criador, 13/12/2026 16:11, "Sim") |
| O6 | Ordem de compra de peças físicas únicas entre equipes no mesmo mês | Ordem do dia e, em empate, ID da equipe | **CONFIRMADA** (criador, 13/12/2026 16:11, "Sim") |
| O7 | Quando a IA vende para liberar vaga | No dia em que a vaga faltar, antes de receber nova entrega | **CONFIRMADA** (criador, 13/12/2026 16:11, "Sim") |
| O8 | Gatilho de "não esperar a insolvência" | Projeção de caixa < obrigações + reserva essencial em 30 dias | **CONFIRMADA** (criador, 13/12/2026 16:11, "Sim") |
| O9 | **RESOLVIDA** (criador, 13/12/2026 15:17, "Sim"): a redução de 30/40/50% do XP de estudo de peça de ano encerrado permanece | Só a venda foi alterada |
| O10 | Peça comprada pode ser estudada? | Sim, como peça da equipe | **CONFIRMADA** (criador, 13/12/2026 16:11, "Sim") |
| O11 | Arredondamento da venda em lote | Por peça, em centavos, soma das peças | **CONFIRMADA** (criador, 13/12/2026 16:11, "Sim") |
| O12 | "Venda de materiais pelo valor de mercado atualizado": usa o mercado mensal de preço fixo por classe do GDD? | Sim | **CONFIRMADA** (criador, 13/12/2026 16:11, "Sim") |

## 4. Requisitos técnicos propostos para o Codex (quando autorizado)

1. **Estado por peça:** `condicao_fisica`, `condicao_comercial` (mín. histórico, nunca sobe), categoria de origem, ID único, origem (fabricada, nova, usada), estado (estoque, instalada, transportada, em fabricação, aguardando entrega, em reparo, em estudo, em oferta, reciclada, sucata) e dono.
2. **Funções puras (centavos inteiros):** `valor_venda(F, cond_comercial) = round(F × (10 + cond/2) / 100)` para `cond` em 0..100 (equivale a `0,10 + 0,005 × cond`; arredondar ao centavo uma vez); `condicao_comercial_apos(anterior, fisica)`; `destino(condicao, compativel)`; `venda_permitida(estado)`; `preco_usada` e `frete` já existentes.
3. **Livro de peças:** registro único de IDs; cada peça em exatamente um estado e um dono; transferência atômica (vendedora → mercado → compradora); sem duplicação; conservação de caixa (receita = soma dos valores).
4. **Mercado de usadas:** ofertas por equipe e mês, primeiro peças das vendas das equipes (D75), complemento gerado como na D52/D59; validade até o fim do mês; sem motor/câmbio/ERS; exclusão mútua entre equipes.
5. **IA:** avaliação diária (D72) com candidatos limitados; ordem de venda da D83; preservação de peças das corridas restantes, de materiais comprometidos e da reserva da D63 (exceto D79). Sem ler informação oculta; mesmas funções de validação do jogador.
6. **Instrumentação MED-04 (neutra):** vendas por destino, receita, vendas antes de empréstimo, recompra do mesmo tipo em até 60 dias, fabricadas vendidas sem instalar, composição do almoxarifado (nova, usada, danificada, sucata), peças vindas de equipes × geradas, receita por venda nos 60 dias antes de renovação de investidor, valor de estoque a preço de revenda.
7. **Testes próprios e #99:** a suíte de 957 casos está no contrato antigo; atualizar para rev. 2.0–2.4 antes de servir de oráculo (tarefa do Claude Code).

## 5. Testes obrigatórios (T)

- **T1 Conservação:** soma de caixa e de peças fecha em cada operação; nenhuma peça duplicada ou perdida (zero "desaparecimento" por D81).
- **T2 Sem lucro por revenda (D76):** prova por limites em centavos para todo tipo, categoria e ano, estendendo `check_resale.py`: `max(venda) = 0,6 F` e `compra_usada ≥ 0,60 × P_nova + frete`; para peça usada comprada, `venda ≤ 47,5% F < 60% F < compra`; fabricar e vender perde; comprar material a 100% e vender a 70% perde.
- **T3 Monotonicidade:** em sequências aleatórias de desgaste e reparo, a condição comercial nunca aumenta e o valor de venda é não decrescente em `cond`.
- **T4 Permissões:** tabela de 12 estados × venda (D71).
- **T5 Destinos (D73):** tabela de condição × compatibilidade × destino.
- **T6 Mesmas regras para jogador e IA:** mesma função de preço e validação.
- **T7 Determinismo e arredondamento:** lote = soma dos valores unitários; igual entre execuções.
- **T8 Inflação:** valor usa `I(t)` do dia da venda; condição comercial independe da inflação.
- **T9 Mudança de categoria:** promoção e rebaixamento sem lucro em ciclo; medir transferência.
- **T10 Salvar/carregar:** histórico da peça preservado após venda e compra por outra equipe; tamanho de save dentro do orçamento.
- **T11 Firewall de informação da IA:** decisão de venda não muda ao alterar dado oculto.

## 6. Compatibilidade

- **D50–D52:** almoxarifado, frete e mercado mantidos; origem das ofertas muda (D75).
- **D53/D54:** peça adaptada e antigas seguem; preço novo (D67/D69).
- **D55:** teste por projeto no supercomputador é diferente de estudo de peça (C11).
- **D57–D61:** atributos não entram na revenda (D78); entram na escolha de compra (D60) e na utilidade do estoque.
- **D62–D64:** capacidade e planejamento não mudam o preço; a D79 ajusta a D63 no fim do ciclo (C10).
- **FEM-AI-001:** a venda vira função do módulo Produção/Comercial; precisa do `Ledger` com reserva de peças (para não vender e recomprar), do firewall de informação e de orçamento de processamento diário limitado (26–30 componentes + materiais por equipe). Sem conflito com a arquitetura; o conflito C8 (registro × save) precisa de decisão antes da fase Android.

## 7. Medição do impacto (sem executar agora)

Comparar contra a base de referência anterior (C4 ou o piloto rev. 2.3 concluído): crises anuais e endividamento; participação da Bronze **por janela** (1–5, 6–20, 21–50, 51–100); fatia de fabricadas × compradas; compras externas por motivo; ocupação e composição do almoxarifado; estoque × meta D63; desenvolvimento; receita de revendas × despesas; ciclos de lucro (esperado zero). Braços propostos: **S1** = D65–D80 (preço, destinos, mercado, reparo), **S2** = S1 + D81–D84 (comportamento da IA e retirada). Escala e execução dependem de decisão do criador.

## 8. Decisões que o criador precisa dar

1. ~~O3~~ resolvida (15:14).
2. ~~O9~~ resolvida (15:17).
3. ~~Leituras provisórias O1, O2, O4–O8, O10–O12~~ confirmadas pelo criador em 13/12/2026 16:11 ("Sim"). Sem decisão pendente nesta revisão.
