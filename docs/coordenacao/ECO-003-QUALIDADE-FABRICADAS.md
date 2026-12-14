# ECO-003 — Piso de qualidade das peças fabricadas (D104)

14/12/2026. Origem: auditoria do ChatGPT sobre a rodada T2, **aprovada pelo criador**; texto recebido na conversa em 14/12/2026 (06:43) e reproduzido sem alteração no anexo. Decisão **experimental [E]**, sem efeito normativo no GDD. **Não autoriza implementação, calibração, nova simulação nem merge** (item final do texto). Arquivo novo; nenhum documento, código, resultado ou hash anterior foi alterado.

## 1. Decisão

| ID | Conteúdo |
| --- | --- |
| **D104** | Toda **peça nova fabricada** respeita o **piso de 40** em confiabilidade, durabilidade e em **cada** atributo de desempenho normalizado (máximo 100). Condição física e condição comercial iniciais 100%. O 40 é piso, não valor inicial. **Complexidade fica livre (0–100), sem piso**, mantidos sentido (menor é melhor) e mecânicas. Pisos aplicados **após o cálculo do desenvolvimento e após as variações individuais da fabricação**. |

**Exceção única, registrada expressamente — D54 preservada integralmente:** projetos adaptados após mudança de regulamento (metade dos status, confiabilidade × 0,6) e as unidades fabricadas a partir deles **podem ficar abaixo de 40**; os pisos voltam a valer após a conclusão de um novo desenvolvimento do componente.

**Liberdade da complexidade, registrada expressamente:** complexidade não está sujeita ao piso e pode ficar abaixo de 40.

Preservados: fórmulas de desenvolvimento (engenheiros 40%, materiais 25%, conhecimento 15%, modalidade 10%, variação 10%; sem multiplicadores adicionais), influência da precisão dos técnicos, variações positivas e negativas (inclusive em atributos não priorizados), D10, igualdade jogador/IA, Bronze/Silver/Gold, projetos, revisões, testes, custos, prazos, externas novas e usadas, desgaste, danos, reparos, condição comercial, incompatibilidade de peças antigas e critérios de escolha entre fabricar e comprar. **Sem efeito retroativo** sobre unidades existentes. A meta M2 (≥ 50% de fabricação) permanece **indicador**, sem ser imposta às decisões da IA.

## 2. Conferência de compatibilidade

| Decisão / GDD | Resultado |
| --- | --- |
| **D54** | Compatível: a exceção e seu fim ("conclusão de um novo desenvolvimento") coincidem com a validade da adaptada na D54 ("até a equipe concluir o desenvolvimento da versão nova"). Nada da D54 muda. |
| **D10** | **Conflito parcial, ver A1.** Confiabilidade e durabilidade iniciais (55–75) e complexidade (40–60) não são afetadas. Já os atributos físicos, entre 92% e 104% da referência, ficam abaixo de 40 normalizado em parte do catálogo (números em A1). |
| **D57** | Compatível. Com o piso, a variação negativa (U(−1,+1) ou U(−2,+1) sem prioridade) deixa de reduzir peças que já estão em 40: a média das peças perto do piso sobe um pouco (efeito do truncamento, a medir). |
| **D58, D92, D93, D99** (externas) | Compatíveis e inalteradas. A fabricada passa a ter piso 40, acima da média da externa nova (38,70) e da compra semanal medida em T2 (39,60). |
| **D59, D60** | Compatíveis; a fórmula de utilidade não muda. A decisão fabricar × comprar usa os atributos reais das fabricadas. |
| **D62–D64, D88** | Sem conflito. |
| **D65–D84** | Compatível: condição física e comercial iniciais de 100% (D70/O2) coincidem com o texto. |
| **D85, D97** | Compatível: M2 continua indicador, sem imposição à IA. |
| **D90** | Relevante: motor, câmbio e ERS só se obtêm fabricando; o piso e a exceção da D54 os afetam diretamente. |
| **GDD-CONSOLIDADO (linha 224)** | Fatores 40/25/15/10/10 e "não duplicar efeito de modalidade" preservados. O GDD **não tem piso**: nova divergência experimental a registrar junto com D53, D54, D62 e D65–D84, a resolver só se houver promoção ao GDD. |
| **Especificação (variação por unidade)** | `±3% × (1 − precisão/100)` preservada; o piso vem depois dela. |

## 3. Evidência da rodada T2 (publicada em `fase26`, PR #100, commit `c24aa41`; apenas contexto)

Médias por posição do ciclo em T2 (inclui unidades de projetos adaptados): confiabilidade fabricada **18,1 → 27,8**; desempenho normalizado fabricado **10,4 → 17,9**; durabilidade 58,5 → 57,4; complexidade ≈ 45. A nova externa fica em 39,5–39,7 e a usada em ≈ 29,8. Sem calibração, sem recomendação: **mede-se, não se corrige**.

Consequência que o criador deve conhecer: onde o piso se aplica, **qualquer valor calculado abaixo de 40 vira 40**, e nessa faixa o investimento em engenheiros e materiais deixa de diferenciar a peça. Isso pesa contra o objetivo econômico do item 10 ("valorizar os investimentos") se a maioria das unidades estiver no piso. A medição proposta em §5 mostra o tamanho do efeito.

## 4. Ambiguidades (leituras adotadas na especificação, a confirmar)

- **A1 — projetos iniciais da D10.** As unidades iniciais já existem e não são tocadas. Mas, antes do primeiro desenvolvimento, as novas unidades fabricadas saem do projeto inicial, cujo desempenho normalizado, com a D10, fica abaixo de 40 em parte do catálogo: no sentido "+", 23 de 185 combinações (atributo × categoria) já têm o limite inferior de 92% da referência abaixo de 40; no sentido "−" (leitura minha da faixa invertida, 108% da referência), 48 de 86. Pelo texto, "o piso não substitui os atributos iniciais da D10", mas a D54 é a "única exceção". **Opções:** (a) o piso levanta também as unidades fabricadas dos projetos iniciais; (b) os projetos iniciais ficam isentos até o primeiro desenvolvimento concluído (é uma segunda exceção, necessária para preservar a D10). Recomendação do coordenador: **(b)**.
- **A2 — onde o piso incide.** Leitura adotada pelo texto ("após o cálculo do desenvolvimento e após as variações individuais"): o piso incide no **resultado do desenvolvimento** (valor gravado no projeto) **e** na **unidade fabricada**. Isso faz um desenvolvimento concluído levar a base a 40 mesmo que o ganho tenha sido pequeno.
- **A3 — estimativas e testes (D55).** Leitura: a estimativa do teste mostra o valor real já com o piso aplicado, com a margem habitual.
- **A4 — "novo desenvolvimento".** Leitura: conclusão de qualquer desenvolvimento do componente (qualquer modalidade), como na D54; teste de supercomputador e estudo não contam.
- **A5 — desempenho com piso e sentido "−".** O piso 40 vale no espaço normalizado (posição); convertido ao físico, o limite regulamentar e o sentido de cada atributo prevalecem (peso e arrasto: normalizado = (max − valor)/(max − min)).

## 5. Medições a pedir ao Codex (sem alterar regra)

Fração de unidades e de resultados de desenvolvimento que ficam no piso, por atributo, categoria e posição do ciclo; levantamento médio causado pelo piso; unidades abaixo de 40 apenas por exceção da D54 (e da D10, conforme A1); confiabilidade fabricada contra nova externa por posição do ciclo; M2 e as metas D26; MED-02 com marcação `piso_aplicado` e `excecao_d54`.

## Anexo — texto exato recebido (14/12/2026)

FÓRMULA EMPIRE — Nova decisão aprovada pelo criador

Assunto: Qualidade mínima das peças fabricadas
Data: 14/12/2026
Destinatário: FEM-CCH — Coordenação geral
Origem: Auditoria do ChatGPT sobre os resultados da rodada T2.
Status: Aprovada pelo criador, aguardando registro e especificação técnica.

1. Atributos mínimos das peças fabricadas

Toda peça nova fabricada pela equipe deverá respeitar os seguintes limites:

Atributo| Mínimo| Máximo
Confiabilidade| 40| 100
Durabilidade| 40| 100
Desempenho normalizado por atributo| 40| 100
Complexidade| 0| 100
Condição física inicial| 100%| 100%
Condição comercial inicial| 100%| 100%

O valor 40 representa o piso mínimo obrigatório, não o valor inicial fixo de todos os projetos.

2. Complexidade

A complexidade não está sujeita ao piso de 40.

Manter os limites, o sentido de melhoria e as mecânicas vigentes. Quanto menor a complexidade, melhor, conforme as regras anteriormente aprovadas.

3. Mudança de regulamento — Única exceção

Preservar integralmente a D54.

Os projetos adaptados após uma mudança de regulamento poderão apresentar atributos inferiores a 40, respeitando as penalidades regulamentares anteriormente aprovadas.

A fabricação de unidades desses projetos adaptados poderá ocorrer abaixo do novo piso.

Essa será a única exceção ao piso de qualidade das peças novas fabricadas.

Após a conclusão de um novo desenvolvimento do componente, os pisos obrigatórios voltam a valer.

4. Desenvolvimento e qualidade

Preservar as fórmulas vigentes, incluindo os seguintes fatores de qualidade do desenvolvimento:

- Qualidade dos engenheiros: 40%.
- Qualidade dos materiais: 25%.
- Conhecimento tecnológico: 15%.
- Modalidade de desenvolvimento: 10%.
- Variação aleatória: 10%.

Não criar multiplicadores adicionais que contabilizem novamente os benefícios desses fatores.

Preservar também a influência da precisão dos técnicos na fabricação.

5. Variação dos atributos

Manter as variações positivas e negativas previstas nas regras vigentes, inclusive nos atributos não priorizados durante o desenvolvimento.

Aplicar os pisos obrigatórios após o cálculo do desenvolvimento e após as variações individuais da fabricação, exceto nos projetos adaptados pela D54.

6. Atributos iniciais

Preservar integralmente a distribuição inicial definida na D10.

O novo piso não substitui os atributos iniciais já aprovados nem determina que todas as equipes comecem com peças de qualidade 40.

7. Normalização do desempenho

O piso de 40 deverá ser aplicado individualmente a cada atributo de desempenho normalizado do componente, respeitando:

- Limites físicos e regulamentares da categoria.
- Sentido de melhoria de cada atributo.
- Conversão entre valores normalizados e unidades físicas.
- Atributos em que valores menores representam desempenho superior, como peso e arrasto.

8. Regras preservadas

- Igualdade entre jogador e IA.
- Aplicação nas categorias Bronze, Silver e Gold.
- Mecânicas de projetos, revisões, testes e conhecimento tecnológico.
- Custos e prazos de desenvolvimento e fabricação.
- Preços, características e prazos das peças externas novas e usadas.
- Desgaste, danos, reparos e condição comercial.
- Incompatibilidade de peças antigas após mudanças regulamentares.
- Critérios de escolha entre fabricação e compra.

Não aplicar o novo piso retroativamente às unidades físicas já existentes.

9. Testes obrigatórios

1. Fabricação convencional respeita os pisos.
2. Projetos adaptados podem gerar peças abaixo de 40.
3. Complexidade pode ser inferior a 40.
4. Toda unidade recém-fabricada possui condição física e comercial de 100%.
5. Novo desenvolvimento após adaptação restabelece os pisos.
6. Variações individuais respeitam os limites aplicáveis.
7. Atributos físicos permanecem dentro dos limites regulamentares.
8. Nenhuma peça existente é modificada retroativamente.
9. Jogador e IA seguem as mesmas regras.
10. Fórmulas e regras não relacionadas permanecem inalteradas.

10. Objetivo econômico

Tornar a fabricação própria mais competitiva e valorizar os investimentos em engenheiros, materiais, projetos e instalações.

A meta de fabricação mínima de 50% permanece como indicador de avaliação, sem impor artificialmente essa proporção às decisões da IA.

11. Atribuição ao coordenador

- Atribuir o próximo ID oficial disponível à decisão.
- Conferir sua compatibilidade com todas as decisões vigentes e com o GDD.
- Registrar expressamente a exceção da D54 e a liberdade da complexidade.
- Atualizar o registro de decisões, a especificação experimental e a Central de Acompanhamento.
- Preservar os documentos, códigos, resultados e hashes das rodadas anteriores.
- Apresentar eventuais ambiguidades adicionais ao criador.
- Preparar a especificação para futura implementação pelo Codex.

Não autorizar ainda implementação, calibração, nova simulação ou merge.

Estamos acumulando e analisando as correções necessárias identificadas na rodada T2 antes de autorizar uma nova rodada experimental.
## Atualização de 14/12/2026 12:04 — D111
A **D111** (`ECO-003-T4.md`) elimina a exceção provisória da D10 para novas peças fabricadas: a A1 está **resolvida pelo criador** (opção "o piso levanta as novas unidades dos projetos iniciais"); as unidades iniciais existentes não mudam; só a D54 permite abaixo de 40. A leitura provisória "projetos iniciais isentos" (rev. 2.6 §2 item 3 e continuação 27) fica **substituída**. Texto acima preservado por rastreabilidade.
