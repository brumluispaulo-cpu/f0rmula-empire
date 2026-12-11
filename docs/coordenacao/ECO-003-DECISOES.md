# ECO-003 — Registro de decisões do criador para a próxima rodada econômica

**Status:** [E] decisões autorizadas para simulação experimental. **Sem efeito normativo de produção.** Não altera GDD, DECISOES-VIGENTES nem código. Sem merge sem autorização específica do criador.
**Coordenação:** Claude Chat (FEM-CCH), por decisão do criador de 11/12/2026 (ver `TRANSFERENCIA-COORDENACAO-CLAUDE.md`). ChatGPT passa a apoio/auditoria quando solicitado.
**Base consultada:** main `1cff3aa8c739a1915582a625268d15b18a5e3f9a`; PRs #78–#97 abertos, sem merge, SHAs iguais aos do dossiê de transferência.

## Decisões

| ID | Data | Decisão | Estado | Fonte |
|---|---|---|---|---|
| ECO-003-D01 | 11/12/2026 | Estreantes Bronze (2 rivais + jogador): +US$ 5 mi ao capital de giro, uma única vez; teto US$ 27 mi só no 1º ano, depois 25 mi. Mesma regra jogador/IA; não renova por promoção, descida, recuperação ou troca de dono. Contabilização separada de receita operacional. | [E] | Central, aba Decisões, linha 16 |
| ECO-003-D02 | 11/12/2026 | Distribuição de idade das equipes (Bronze 0:3, 1:1, 2:2, 3:1, 4:3, 5:2, 6:1, 7:2, 8:1; Silver 1–5:3, 6–10:4, 11–20:5, 21–30:2; Gold 1–5:1, 6–10:2, 11–20:4, 21–30:3, 31–50:2); cada ano = 1 incremento de instalação. Idade não dá profissionais, carro ou caixa melhores. | [E] | linha 17 |
| ECO-003-D03 | 11/12/2026 | Abertura com 60% dos componentes disponíveis (medianos), pessoal contratado, pequeno capital de giro, investidor e patrocinadores contratados no início. | [E] | linha 18 |
| ECO-003-D04 | 11/12/2026 | Fornecedor externo: normal 7 dias, expresso 4 dias; adicional expresso B/S/G US$ 5/10/25 mil. | [E] | linha 19 |
| **ECO-003-D05** | **11/12/2026** | **Capital de giro inicial = 8% do teto normal da categoria, igual para todos os portes: Bronze US$ 2,0 mi; Silver US$ 6,0 mi; Gold US$ 16,0 mi. Substitui (não se soma a) a dotação 20/25/30% por porte do braço S3/G1. O bônus D01 (+US$ 5 mi) permanece separado, só para estreantes Bronze (abertura total 7,0 mi). Lançado como patrimônio/caixa de abertura, não como receita operacional. Mesma regra jogador/IA.** | **[E]** | Resposta do criador nesta sessão: "Vamos seguir com suas orientações" (11/12/2026 18:58 BRT), aprovando a recomendação do coordenador |
| **ECO-003-D06** | **11/12/2026** | **No primeiro contrato de investidor de cada equipe, o redutor por caixa livre desconsidera o capital de abertura (D05 + bônus D01). A partir da renovação, todo o caixa conta normalmente. Mesma regra jogador/IA.** | **[E]** | Resposta do criador: "Sim, aprovo" (11/12/2026 19:00 BRT), aprovando a recomendação P02 do coordenador |
| **ECO-003-D07** | **11/12/2026** | **Custos percentuais (logística, combustível, marketing e demais rubricas % do teto) sempre sobre o teto normal da categoria × I(t); o teto extra da D01 é só margem de gasto. Para equipe fundada na temporada t (GDD §2: vaga preenchida por equipe nova se necessário), bônus D01, teto extra e capital D05 são multiplicados por I(t)=1,03^(t−1). Mesma regra jogador/IA.** | **[E]** | Resposta do criador: "Aprovo" (11/12/2026 19:01 BRT), aprovando a recomendação P03 |
| **ECO-003-D08** | **11/12/2026** | **Ativos de abertura: equipes com idade ≥1 (D02) recebem instalações, 60% dos componentes (D03) e pessoal já existentes, sem desembolso no dia 1; instalações no patrimônio pelo custo de construção acumulado, venda pela regra de 60%. Estreantes (idade 0, incluindo o jogador) pagam as instalações mínimas com o próprio caixa no dia 1 (GDD §4: "criação inicial paga instalações escolhidas"; Bronze 1,4 mi × I(t)); D03 também se aplica a elas. Todas começam sem dívidas/empréstimos, almoxarifado vazio e sem contrato de fornecedor de materiais (contratado no início). Mesma regra jogador/IA.** | **[E]** | Resposta do criador: "Aprovado vamos seguir" (11/12/2026 19:04 BRT), aprovando a recomendação P04 |
| **ECO-003-D09** | **11/12/2026** | **Componentes de abertura (D03) contados por carro: Bronze 8 de 13 disponíveis (5 faltantes), Silver/Gold 9 de 15 (6 faltantes). Lista fixa e igual para todas as equipes: faltam asa dianteira, asa traseira, assoalho, sidepods e cobertura; Silver/Gold também freios. Os demais (chassi, motor, câmbio, suspensões, escape, radiador; ERS e turbo em S/G) já disponíveis. Faltantes comprados (D04) ou fabricados com capacidade e projeto válido. Mesma regra jogador/IA.** | **[E]** | Resposta do criador: "Aprovo a mais transparente" (11/12/2026 19:05 BRT), escolhendo a lista fixa em vez de sorteio |
| **ECO-003-D10** | **11/12/2026** | **Atributos dos componentes de abertura (substitui a proposta de valores iguais, recusada pelo criador): valores com casas decimais, variando entre equipes, abaixo do topo e equilibrados, aceitando que não seja 100% justo. Físicos entre 92% e 104% da referência da categoria, nunca acima do ponto médio referência–máximo (faixa invertida para atributos em que menor é melhor). Confiabilidade e durabilidade entre 55,0 e 75,0. Complexidade entre 40,0 e 60,0 (proposta não contestada). Precisão: 1 casa nos 0–100; precisão natural da unidade nos físicos. Média dos desvios por equipe entre −1,5% e +1,5%. Dois carros com a mesma versão, variação por unidade até 3% (GDD). Peças novas, sem desgaste, condição 100%. Sorteio por semente; jogador = IA.** | **[E]** | Criador, 11/12/2026 19:08: "os atributos devem ser em números quebrados, mas não devem ser os melhores atributos, de forma balanceada, mas entendo que não vai ser 100% justo para todos"; 19:10: "confiabilidade e durabilidade ser um pouco mais alto entre 55 e 75. Peças sem desgastes novas condição em 100%"; 19:11: "Foi aprovado com aquelas ressalvas" |
| **ECO-003-D11** | **11/12/2026** | **Altera D02: idade máxima Bronze 8, Silver 15, Gold 20 anos. Idade inteira sorteada dentro da faixa. Instalações partem dos mínimos B1/S3/G5; cada ano = 1 incremento escolhido por pesos do perfil oficial (básicas/centros/túnel+SC/treinamento): inovadora 20/40/35/5; conservadora 50/30/15/5; agressiva 25/40/30/5; formadora 25/30/15/30; comercial 40/30/20/10; equilibrada 30/35/25/10; dentro do grupo 50% nova instalação/50% +1 nível; sem opção válida, sorteia outro grupo. Teto de nível na abertura: B3/S5/G7 (almoxarifado ≤5); só centros úteis na categoria. Manutenção desde o dia 1. Medir no piloto o desempenho por idade nas 5 primeiras temporadas. Distribuição: Silver 1–5:3, 6–10:4, 11–15:7; Gold todas acima de 5 anos: 6–10:3, 11–15:4, 16–20:5 (a equipe da antiga faixa 1–5 foi para 6–10, faixa mais próxima; interpretação do coordenador).** | **[E]** | Criador, 11/12/2026 19:14: "Diminuir as idades máximas Bronze 8 anos, Silver 15 anos, Gold 20 anos. Além da suas orientações"; 19:16: "Gold são todas acima de 5 anos. Restante aprovado" |
| **ECO-003-D12** | **11/12/2026** | **Entrega externa (complementa D04): adicional expresso cobrado por peça; adicional dentro do teto de gastos; compra normal e expressa disponíveis o ano todo; cancelamento antes da entrega recupera 50% do valor da peça e perde o adicional. Vaga do almoxarifado reservada no pedido (GDD); pedidos valem só para a temporada corrente. Mesma regra jogador/IA.** | **[E]** | Criador, 11/12/2026 19:17: "Sim aprovado" (recomendação P08) |
| **ECO-003-D13** | **11/12/2026** | **Atributos de funcionários (0–100, 1 casa, potencial individual por atributo com estimativa ±5, sem nota geral). Engenheiro de projeto: aerodinâmica, carroceria, potência, híbrido, transmissão, chassi/suspensão, auxiliares, Inovação, Precisão, Produtividade. Engenheiro de corrida: Acerto, Estratégia, Análise de dados, Comunicação. Técnico de fabricação: Precisão, Velocidade, Montagem, Reparo. Mecânico: Velocidade, Precisão, Trabalho em equipe, Manutenção. Comercial: Negociação, Relacionamento, Imagem. Administrativo: Planejamento, Contratos. Desenvolvimento de pilotos: Treinamento, Observação, Mentoria. Princípio: todo atributo tem efeito definido no jogo; intensidade dos efeitos fixada na especificação congelada.** | **[E]** | Criador, 11/12/2026 19:19: "Aprovado" (recomendação P09) |
| **ECO-003-D14** | **11/12/2026** | **Mercado de profissionais e pilotos: mercado único para as 42 equipes, cada pessoa existe uma vez; no início de cada ano, gerar novos profissionais até que os disponíveis de cada função somem ≥20% dos empregados nela; novos: 80% jovens (20–28; pilotos 18–21) com atributos atuais 20–55 e potencial acima, 20% experientes (30–45); potencial >85 em ~5% dos novos; pessoal inicial com média de atributos ~40 Bronze, ~52 Silver, ~62 Gold, com dispersão individual; estreantes seguem Bronze; jogador vê estimativas com erro dependente de Observação. Parâmetros validados no piloto com critério de mercado ativo nos anos 5/30/100. Jogador = IA.** | **[E]** | Criador, 11/12/2026 19:19: "Aprovado" (recomendação P10) |
| **ECO-003-D15** | **11/12/2026** | **Salário de referência: valor de mercado interno (nunca exibido) = média ponderada dos atributos da função (engenheiro de projeto: 40% melhor área, 20% segunda, 40% média Inovação/Precisão/Produtividade; piloto: média ponderada dos 16, maior peso velocidade/classificação/consistência). Funcionários: interpolação linear valor 30→inicial, 60→intermediário, 90→especialista; abaixo de 30 até 70% do inicial em 0; acima de 90 = especialista. Pilotos: valores 45/60/70/80/90 → 10/25/60/150/350 mil; reserva 40%. Até 23 anos: valor + 25% × (potencial estimado − atual). Oferta 80–150% da referência, efetivamente paga; inflação só em novos contratos.** | **[E]** | Criador, 11/12/2026 19:20: "Aprovado" (recomendação P11) |
| **ECO-003-D16** | **11/12/2026** | **Aceitação de propostas: nota = 60% salário (oferta/referência) + 25% reputação (0,75+0,005R) + 15% duração (preferida: ≤27 anos 2 temporadas, 28–33 3, ≥34 a mais longa; −15% por ano de diferença); vaga de reserva ×0,8 para pilotos. Livre aceita a melhor proposta se nota ≥85% de uma oferta neutra; empregado só muda se nova nota ≥110% do contrato atual. Propostas do mesmo turno de 3 dias comparadas juntas e respondidas no turno seguinte. Desempate: salário, reputação, ordem fixa da semente. Variação de circunstância ±3% por avaliação (não é personalidade). Sem taxa para livres; rival paga apenas a multa de rescisão do GDD à equipe de origem.** | **[E]** | Criador, 11/12/2026 19:21: "Aprovado" (recomendação P12) |

### ECO-003-D05 — fundamentação e critérios de teste

Necessidade de caixa até a primeira corrida, calculada com as fórmulas do SIM-ECO-001 (#87, `1a751df`) e parâmetros S4 (logística e combustível no nível médio, marketing nível 1), salários na faixa inicial, instalações mínimas B1/S3/G5, 40% dos componentes de dois carros a adquirir (D03), 5 testes de pista com pneus, 2 meses de folha + manutenção e reserva de 2 GPs. Script: `eco003_d05_necessidade_abertura.py`.

| Categoria | Necessidade (fabricação–compra externa) | ≈ % do teto | D05 |
|---|---|---|---|
| Bronze | 1,78–2,10 mi | ~8% | 2,0 mi |
| Silver | 4,85–5,67 mi | ~7,5% | 6,0 mi |
| Gold | 11,98–13,93 mi | ~7% | 16,0 mi |

O porte (pequena/média/grande) altera a necessidade em ~5%; por isso não há diferenciação por porte. Diferenças entre equipes vêm de D02 (idade/infraestrutura).

Pendências derivadas: P02 resolvida por ECO-003-D06; P03 por ECO-003-D07; P04 por ECO-003-D08; P05 por ECO-003-D09. P07 por ECO-003-D11; P08 por ECO-003-D12; P09 por ECO-003-D13; P10 por ECO-003-D14; P11 por ECO-003-D15; P12 por ECO-003-D16. Ainda **não decididas**: indexação das demais rubricas, TV e prêmios (P27).

Critérios de teste na rodada experimental:
1. Caixa inicial = 2,0/6,0/16,0 mi por categoria (+5,0 mi só estreantes Bronze), em centavos inteiros, sem variação por porte.
2. Capital de abertura não aparece em receita operacional; identidade contábil fecha.
3. Braço S3 com dotação 20/25/30% não é combinado com D05.
4. Reportar separadamente a insolvência até a 1ª corrida (abertura) e a insolvência anual (fluxo), para não atribuir ao capital inicial problemas de fluxo (ex.: desgaste de peças, P25).

### ECO-003-D06 — fundamentação e critérios de teste

Caixa livre na abertura (caixa − folha do mês − 2 GPs): Bronze estabelecida ~1,65 mi (~7% do teto), estreante Bronze ~6,65 mi (~27%, redutor 90%), Silver ~5,4 mi, Gold ~14,7 mi (~7%). Sem D06, a estreante perderia US$ 0,8–2,4 mi do investidor S4 (8–24 mi), anulando 16–48% do bônus D01.

Critérios de teste:
1. No 1º contrato: caixa livre para o redutor = caixa livre − min(caixa livre, D05 + D01 da equipe); estreantes Bronze recebem redutor 100% quando o restante ≤ 25% do teto.
2. Renovações e novos contratos posteriores usam o caixa livre integral.
3. Registrar por equipe o redutor aplicado no 1º contrato e o valor desconsiderado.

### ECO-003-D07 — exemplo (temporada 15, I(15)=1,03^14≈1,5126)

Teto normal Bronze 37,82 mi (custos percentuais sobre este valor); estreante Bronze fundada na T15: teto 40,84 mi no 1º ano, bônus 7,56 mi, D05 3,03 mi. Silver D05 9,08 mi; Gold 24,20 mi. Arredondamento a centavo com o arredondamento bancário já usado no simulador, a confirmar na especificação congelada.

Critérios de teste: custo por GP idêntico para estreante e não estreante da mesma categoria, nível e ano; valores de abertura em T>1 = valor base × I(t) em centavos.

### ECO-003-D09 — custo de referência dos faltantes (2 carros, material médio US$ 15 mil, T1)

Bronze: compra externa ~0,77 mi; fabricação ~0,64 mi. Silver: ~1,94 mi; ~1,50 mi. Gold: ~4,29 mi; ~3,13 mi. Preço externo = 1,5 × fabricação + materiais (GDD §6.4); valores reais variam por atributos e qualidade (P06).

### ECO-003-D10 — efeito esperado

Vida teórica = vida base × (0,5 + durabilidade/100): com durabilidade 55–75, 1,05–1,25 × vida base (antes, com 50, 1,0×). Reduz a frequência de substituição na 1ª temporada. Valores de referência de atributos físicos sem número no GDD serão fixados no catálogo da especificação congelada e apresentados ao criador se houver questão de design.

Critérios de teste: todos os valores dentro das faixas; média de desvios por equipe em [−1,5%, +1,5%]; condição inicial 100; determinismo por semente; nenhuma regra diferente para o jogador.

## Pendências de registro

- A Central de Acompanhamento e o Caderno no Drive não puderam ser editados pelo conector desta sessão (`canEdit=false`). Texto de registro entregue ao criador; não declarar como salvo na planilha até confirmação.
- Auditoria SIM-ECO-003-A1 não localizada em PRs nem no Drive em 11/12/2026.
