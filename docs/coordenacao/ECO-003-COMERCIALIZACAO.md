# ECO-003 — Comercialização de componentes e materiais (D65–D84)

**Origem:** documento "FÓRMULA EMPIRE — REGRAS DE COMERCIALIZAÇÃO DE COMPONENTES E MATERIAIS", Luis Paulo, 13/12/2026, recebido às 15:03. **Status do criador:** decisões aprovadas, aguardando formalização, implementação e validação experimental. **Status no repositório:** decisões experimentais [E]; sem efeito normativo no GDD até resultados e promoção expressa. **Fora do piloto rev. 2.3 em andamento** (D57–D64 rodam sobre as regras de venda atuais); entram numa base futura (rascunho `sim-eco-004/RASCUNHO-REV-2-4.md`).

**Numeração:** cada seção do documento do criador é uma decisão: seção *n* = D(64 + *n*). O texto exato está no anexo abaixo; a tabela é resumo fiel, com o que substitui e as pendências.

| ID | Seção | Tema | Decisão (resumo fiel) | Relação com regras anteriores |
| --- | --- | --- | --- | --- |
| **ECO-003-D65** | 1 | Valor de venda dos componentes | Referência = **custo equivalente de fabricação com materiais**, na categoria de origem. O preço original de aquisição **não** influencia a revenda. | Substitui a base "60% custo fab+materiais × condição" do GDD (§ fabricantes externos) apenas quanto à fórmula; a base "custo equivalente" já era do GDD |
| **ECO-003-D66** | 2 | Sem desvalorização por antiguidade | Eliminada a desvalorização comercial por antiguidade; reduções de 30%, 40% e 50% deixam de ser aplicadas ao **valor de venda**. | Substitui a redução 30/40/50% de venda do GDD (§ estudo, linha "redução de retorno de venda e XP de estudo"). **Esclarecimento do criador (13/12/2026 15:17, "Sim"): a redução de 30/40/50% do XP de estudo de peça de ano encerrado continua valendo** (O9 resolvida) |
| **ECO-003-D67** | 3 | Mudança regulamentar | Componentes incompatíveis podem ser vendidos ou estudados, quando elegíveis; **sem penalidade comercial adicional**. | Compatível com D54 e com o GDD ("antigas apenas venda/estudo"); muda só o preço |
| **ECO-003-D68** | 4 | Venda de danificados | Danificados podem ser vendidos **independentemente da condição**; condição zero: sucata ou estudo, quando elegíveis. | Novo; hoje a venda no simulador é `0,60 × condição` |
| **ECO-003-D69** | 5 | Fórmula definitiva de venda | `valor_venda = custo_fabricacao_com_materiais × (0,10 + 0,005 × condicao_comercial)`, linear de 10% (condição 0) a 60% (condição 100); contínua, sem degraus nem mínimos adicionais. | **Substitui** `resale_value = custo × 0,60 × condição/100` (`model/__init__.py`) e a regra do GDD. Em condição 100 coincidem (60%); abaixo disso a nova vale mais (piso de 10%) |
| **ECO-003-D70** | 6 | Condições comerciais da venda | Venda imediata; recebimento integral e imediato; sem comissão, frete ou taxa; individual ou em lote; vaga do almoxarifado liberada na hora; **a receita não recompõe o teto orçamentário consumido**; mesmas regras para jogador e IA. | Novo |
| **ECO-003-D71** | 7 | Permissões de venda | Permitida: novo, usado, danificado, condição zero e obsoleto em estoque; transportado para o GP **após retornar à sede**; instalado **após retirada**. Proibida: em fabricação, aguardando entrega, em reparo, em estudo tecnológico. | Novo; liga com D39 (logística) e D40 (troca obrigatória) |
| **ECO-003-D72** | 8 | Inteligência da IA para comercialização | A IA avalia **diariamente** oportunidades de venda, considerando corridas próximas, estoque estratégico, desgaste previsto, utilidade esportiva e tecnológica, caixa, almoxarifado, mudança regulamentar, compatibilidade com a categoria e peças superiores. **Não vender peça necessária para readquirir equivalente.** Proibida a fabricação exclusiva para revenda como geração artificial de receita. | Novo; compatível com D63/D64 (ver rascunho rev. 2.4) |
| **ECO-003-D73** | 9 | Destino das peças vendidas | Compatível 50–75%: mercado de usados, quando elegível. Compatível >75%: mercado, **limitada a 75%**. 0% < condição < 50%: reciclagem. Condição 0: sucata. Incompatível: reciclagem. Peças no mercado preservam **atributos técnicos reais e histórico comercial**; a vendedora recebe o valor da condição comercial **antes** da transferência. | Altera a origem das ofertas da D52 (ver D75). **Esclarecimento do criador (13/12/2026 15:14, "Ela não vai aparecer no mercado"): a peça compatível com condição acima de 75% não é oferecida no mercado de usados**; a condição física não é reduzida (O3 resolvida). Leitura do coordenador: a venda ao valor da D69 continua permitida e a peça sai de circulação, sem oferta. **Pendência O4 (reciclagem)** |
| **ECO-003-D74** | 10 | Preço de aquisição de usadas | Condição ofertada entre 50% e 75%; mantém a tabela D52: `preco_usada = preco_nova_externa × (0,60 + 0,006 × (condicao_fisica − 50))`; frete US$ 5.000 corrigido pela inflação; prazo de 2 dias. | **Confirma a D52/D51**: a fórmula é idêntica à `used_price` do simulador (60% a 75%, linear) |
| **ECO-003-D75** | 11 | Funcionamento do mercado de usados | 8 ofertas/mês por equipe; **priorizar peças vindas de vendas das equipes**, complementando com peças geradas pelo mercado; ofertas válidas até o fim do mês; mesma categoria; sem motor, câmbio e ERS; cada peça física adquirida **uma vez**, sem duplicação. | **Altera a D52/D59**: a geração U(50,75) com atributos da D59 passa a só **complementar**. Pendência O6 (ordem entre equipes) |
| **ECO-003-D76** | 12 | Reparos e condição comercial | Dois indicadores por peça: **condição física** (pode subir com reparo) e **condição comercial** = menor condição física já registrada, nunca aumenta: `min(anterior, física_atual)`. O histórico acompanha a peça para sempre, inclusive após vendida e comprada por outra equipe. O reparo não aumenta a revenda. **Validar matematicamente** a ausência de ciclos de lucro (compra, fabricação, reparo, revenda). | Novo campo de estado e de save; ver conflito de tamanho de save (rascunho rev. 2.4, C9) |
| **ECO-003-D77** | 13 | Mudança de categoria | Promoção/rebaixamento: incompatíveis podem ser vendidas ou estudadas; sem desvalorização extra; referência = custo equivalente **da categoria de origem**; a IA avalia vender incompatíveis para financiar a transição. | Novo; risco de ganho no rebaixamento Gold→Silver (teste T9) |
| **ECO-003-D78** | 14 | Atributos não influenciam o preço | Confiabilidade, durabilidade, complexidade e desempenho **não** alteram a fórmula comercial. | Compatível com D57–D61 (atributos valem esportivamente e na escolha de compra, não na revenda) |
| **ECO-003-D79** | 15 | Planejamento antes da mudança regulamentar | Na última temporada do ciclo: início, gestão normal; **últimos 6 GPs**: reduzir fabricação de reservas desnecessárias; **últimos 3 GPs**: avaliar venda de excedentes; após o último GP: avaliar venda ou estudo dos incompatíveis; novo regulamento: formar novo estoque. Preservar peças para todas as corridas restantes. | Compatível com D63/D64; **tem precedência sobre a meta D63 de 26/30/30 nos últimos 6 GPs** (leitura do coordenador) |
| **ECO-003-D80** | 16 | Inflação | O custo equivalente usado na fórmula é atualizado pela inflação **vigente no momento da venda**; sem desvalorização por antiguidade; a condição comercial independe da inflação. | Novo; peça em estoque mantém valor real constante |
| **ECO-003-D81** | 17 | Aproveitamento de componentes retirados | Nenhuma peça retirada do carro pode desaparecer ou ser descartada automaticamente. Destinos: estoque, reutilização, reparo, venda, estudo, sucata. Almoxarifado cheio: o **jogador escolhe** o que vender; a **IA vende automaticamente a de menor utilidade futura**. Toda movimentação e destinação é registrada. | Pode mudar o tratamento atual de peças desgastadas no simulador (a verificar pelo Codex). Conflito de registro × tamanho do save (C9) |
| **ECO-003-D82** | 18 | Venda de materiais | Materiais vendidos a **70% do valor de mercado atualizado**, qualquer qualidade (baixa, média, alta, muito alta, rara); venda e recebimento imediatos; correção por inflação; sem antiguidade nem validade; individual ou em lote; vagas liberadas; sem recompor teto; mesmas regras para jogador e IA. A IA preserva materiais de projetos e fabricação planejada. | **Já era regra do GDD** ("vender materiais 70% preço de mercado") e do simulador (`× 10.500` = 70% de 15.000); a decisão confirma e acrescenta lote, sem validade e a proteção da IA |
| **ECO-003-D83** | 19 | Recuperação financeira | Antes de novos empréstimos, a IA avalia vender ativos excedentes, nesta ordem: (1) condição zero; (2) incompatíveis com o regulamento; (3) incompatíveis com a categoria; (4) excedentes de menor utilidade; (5) materiais excedentes; (6) reservas não essenciais. Vende só o necessário para regularizar obrigações e recompor a reserva essencial; preserva peças das corridas e materiais comprometidos; **não espera a insolvência**. | Complementa D37/D38/D43 e o GDD ("IA ... venda permitida"). Pendência O8 (gatilho de "não esperar") |
| **ECO-003-D84** | 20 | Projetos e conhecimento | Proibido comercializar projetos, licenças de fabricação, conhecimento tecnológico, resultados de testes e dados de desenvolvimento. Comprar usada **não transfere o projeto**; a peça pode ser estudada conforme as regras vigentes. | Compatível com D53. **Pendência O10** (o GDD diz "estudar próprias somente") |

Precedência (do próprio documento): as decisões prevalecem sobre as propostas anteriores da mesma revisão expressamente substituídas.

## Esclarecimentos do criador (após o documento)

- **15:14 — O3:** "Ela não vai aparecer no mercado" (peça compatível acima de 75% não é oferecida no mercado de usados; condição física não é reduzida).
- **15:17 — O9:** "Sim" (a redução de 30/40/50% do XP de estudo de peça de ano encerrado continua valendo).
- **16:11 — "Sim"**, confirmando as leituras do coordenador O1, O2, O4, O5, O6, O7, O8, O10, O11 e O12, conforme a seção 3 de `sim-eco-004/RASCUNHO-REV-2-4.md`: F = custo médio de fabricação com materiais, o mesmo da compra externa (O1); condição comercial inicial 100 para peça fabricada ou externa nova e igual à física para peça de abertura ou gerada pelo mercado (O2); reciclagem retira a peça de circulação sem devolver materiais (O4); condição zero recebe a fórmula, 10% (O5); disputa por peça física: ordem do dia, depois ID da equipe (O6); a IA vende para liberar vaga no dia em que ela faltar, antes de nova entrega (O7); gatilho de recuperação: projeção de caixa em 30 dias abaixo de obrigações mais reserva essencial (O8); peça comprada pode ser estudada, sem o projeto (O10); lote arredonda por peça em centavos e soma (O11); materiais usam o mercado mensal de preço fixo por classe do GDD (O12).

## Anexo — texto exato do criador (13/12/2026)

```text
FÓRMULA EMPIRE — REGRAS DE COMERCIALIZAÇÃO DE COMPONENTES E MATERIAIS

Data: 13/12/2026
Criador: Luis Paulo
Status: decisões aprovadas pelo criador, aguardando formalização documental, implementação e validação experimental.

1. Valor de venda dos componentes

O valor de referência será o custo equivalente de fabricação do componente, incluindo materiais, na sua categoria de origem.

O preço original de aquisição não influencia o valor de revenda.

2. Desvalorização por antiguidade

Fica eliminada a desvalorização comercial por antiguidade.

As reduções anteriores de 30%, 40% e 50% deixam de ser aplicadas ao valor de venda.

3. Mudança regulamentar

Componentes incompatíveis com o novo regulamento poderão ser vendidos ou destinados ao estudo tecnológico, quando elegíveis.

Não haverá penalidade comercial adicional pela mudança regulamentar.

4. Venda de componentes danificados

Componentes danificados poderão ser vendidos independentemente da sua condição.

Componentes com condição zero poderão ser vendidos como sucata ou destinados ao estudo tecnológico, quando elegíveis.

5. Fórmula definitiva de venda

A venda será proporcional à condição comercial da peça, variando linearmente entre 10% e 60% do custo equivalente de fabricação com materiais.

Fórmula:

"valor_venda = custo_fabricacao_com_materiais × (0,10 + 0,005 × condicao_comercial)"

Condição comercial| Percentual de venda
100%| 60%
90%| 55%
80%| 50%
70%| 45%
60%| 40%
50%| 35%
40%| 30%
30%| 25%
20%| 20%
10%| 15%
0%| 10%

A fórmula é contínua, sem degraus ou valores mínimos adicionais.

6. Condições comerciais da venda

- Venda imediata.
- Recebimento integral e imediato.
- Sem comissão, frete ou taxa de venda.
- Venda individual ou em lote.
- Liberação imediata da vaga ocupada no almoxarifado.
- A receita não recompõe o teto orçamentário consumido.
- Mesmas regras para jogador e IA.

7. Permissões de venda

Situação do componente| Permissão
Novo em estoque| Permitida
Usado em estoque| Permitida
Danificado| Permitida
Condição zero| Permitida
Obsoleto| Permitida
Transportado para o GP| Após retornar à sede
Instalado no carro| Após retirada
Em fabricação| Proibida
Aguardando entrega| Proibida
Em reparo| Proibida
Em estudo tecnológico| Proibida

8. Inteligência da IA para comercialização

A IA deverá avaliar diariamente os componentes disponíveis e identificar oportunidades de venda.

Deverá considerar:

- Necessidades das próximas corridas.
- Estoque estratégico.
- Desgaste previsto.
- Utilidade esportiva e tecnológica.
- Disponibilidade financeira.
- Capacidade do almoxarifado.
- Mudanças regulamentares.
- Compatibilidade com a categoria.
- Disponibilidade de componentes superiores.

Não vender peças necessárias para depois adquirir componentes equivalentes desnecessariamente.

A fabricação exclusivamente para revenda não deverá ser utilizada como estratégia de geração artificial de receitas pela IA.

9. Destino das peças vendidas

Condição ou situação| Destino
Compatível, condição entre 50% e 75%| Mercado de usados, quando elegível
Compatível, condição superior a 75%| Mercado de usados, limitada a 75%, quando elegível
Condição superior a zero e inferior a 50%| Reciclagem
Condição zero| Sucata
Incompatível com o regulamento| Reciclagem

Componentes destinados ao mercado de usados deverão preservar seus atributos técnicos reais e histórico comercial.

A equipe vendedora receberá o valor correspondente à condição comercial da peça antes da transferência ao mercado.

10. Preço de aquisição de componentes usados

Nenhuma peça oferecida no mercado de usados poderá apresentar condição inferior a 50% ou superior a 75%.

Manter a tabela D52:

Condição física ofertada| Percentual do preço externo novo
75%| 75%
70%| 72%
65%| 69%
60%| 66%
55%| 63%
50%| 60%

Fórmula:

"preco_usada = preco_nova_externa × (0,60 + 0,006 × (condicao_fisica - 50))"

Acrescentar frete de US$ 5.000, corrigido pela inflação.

Prazo de entrega: dois dias.

11. Funcionamento do mercado de usados

- Oito ofertas mensais por equipe.
- Priorizar componentes provenientes das vendas realizadas pelas equipes.
- Complementar as ofertas com componentes gerados pelo mercado, quando necessário.
- Ofertas válidas até o final do mês.
- Componentes da mesma categoria.
- Motor, câmbio e ERS permanecem indisponíveis no mercado de usados.
- Cada componente físico poderá ser adquirido apenas uma vez por oferta, sem duplicação.

12. Reparos e condição comercial

Cada componente deverá possuir dois indicadores independentes:

Condição física: determina a condição operacional e pode aumentar após reparos.

Condição comercial: representa a menor condição física registrada durante a vida do componente e nunca aumenta.

"condicao_comercial = min(condicao_comercial_anterior, condicao_fisica_atual)"

Exemplo de componente com custo de fabricação de US$ 100.000:

Evento| Condição física| Condição comercial| Valor de venda
Novo| 100%| 100%| US$ 60.000
Desgaste| 50%| 50%| US$ 35.000
Reparo| 60%| 50%| US$ 35.000
Desgaste| 55%| 50%| US$ 35.000
Desgaste| 50%| 50%| US$ 35.000
Desgaste| 49%| 49%| US$ 34.500

O histórico comercial deverá acompanhar permanentemente o componente, inclusive após sua comercialização e aquisição por outra equipe.

O reparo não poderá aumentar o valor de revenda.

Validar matematicamente a inexistência de ciclos artificiais de lucro envolvendo compra, fabricação, reparo e revenda.

13. Mudança de categoria

Na promoção ou no rebaixamento:

- Componentes incompatíveis poderão ser vendidos ou estudados, quando elegíveis.
- Não haverá desvalorização adicional.
- O valor de referência continuará sendo o custo equivalente de fabricação da categoria de origem.
- A IA deverá avaliar a venda dos componentes incompatíveis para financiar sua transição.

14. Influência dos atributos técnicos

Os atributos técnicos não influenciarão o valor de venda recebido pela equipe.

Confiabilidade, durabilidade, complexidade e desempenho não alteram a fórmula comercial.

O desenvolvimento tecnológico deverá gerar vantagens esportivas, e não valorização artificial para revenda.

15. Planejamento anterior à mudança regulamentar

Durante a última temporada do ciclo regulamentar, a IA deverá:

Período| Comportamento
Início da temporada| Gestão normal
Últimos seis GPs| Reduzir fabricação de reservas desnecessárias
Últimos três GPs| Avaliar venda de excedentes
Após o último GP| Avaliar venda ou estudo dos incompatíveis
Novo regulamento| Iniciar formação do novo estoque

Preservar componentes suficientes para disputar todas as corridas restantes.

16. Inflação

O custo equivalente de fabricação com materiais utilizado na fórmula será atualizado pela inflação vigente no momento da venda.

Não haverá desvalorização por antiguidade.

A condição comercial permanece independente da inflação.

17. Aproveitamento de componentes retirados

Nenhum componente retirado do carro poderá desaparecer ou ser descartado automaticamente.

Destinos permitidos, conforme elegibilidade:

- Estoque.
- Reutilização.
- Reparo.
- Venda.
- Estudo tecnológico.
- Venda como sucata.

Quando o almoxarifado estiver cheio, o jogador deverá escolher quais componentes vender para liberar espaço.

A IA deverá selecionar automaticamente os componentes de menor utilidade futura, preservando as necessidades esportivas.

Toda movimentação e destinação deverá ser registrada.

18. Venda de materiais de fabricação

Materiais poderão ser vendidos por 70% do valor de mercado atualizado, independentemente da qualidade.

Aplicável aos materiais de qualidade baixa, média, alta, muito alta e rara.

Condições:

- Venda e recebimento imediatos.
- Correção pela inflação.
- Sem desvalorização por antiguidade.
- Sem prazo de validade.
- Venda individual ou em lote.
- Liberação imediata das vagas ocupadas.
- Sem recomposição do teto orçamentário.
- Mesmas regras para jogador e IA.

A IA deverá preservar os materiais necessários aos projetos e à fabricação planejada.

19. Recuperação financeira

Antes de recorrer a novos empréstimos, a IA deverá avaliar a venda de ativos excedentes.

Ordem de prioridade:

1. Componentes com condição zero.
2. Componentes incompatíveis com o regulamento.
3. Componentes incompatíveis com a categoria.
4. Componentes excedentes de menor utilidade.
5. Materiais excedentes.
6. Componentes de reserva não essenciais.

A IA deverá vender somente o necessário para regularizar obrigações e recompor a reserva financeira essencial.

Preservar componentes necessários às corridas e materiais comprometidos com projetos e fabricação.

Não aguardar a insolvência para iniciar medidas de recuperação.

20. Projetos e conhecimento tecnológico

É proibida a comercialização de:

- Projetos de componentes.
- Licenças de fabricação.
- Conhecimento tecnológico.
- Resultados de testes.
- Dados de desenvolvimento.

A aquisição de um componente usado não transfere automaticamente seu projeto original.

O componente adquirido poderá ser estudado conforme as regras vigentes de estudo tecnológico.

---
```

### Orientações do criador ao FEM-CCH (mesmo documento)

```text
ORIENTAÇÕES PARA O FEM-CCH

1. Conferir estas decisões contra o GDD, decisões vigentes e especificações experimentais.
2. Identificar e substituir expressamente as regras anteriores que entrarem em conflito.
3. Registrar as 20 decisões aprovadas no GitHub e na Central de Acompanhamento.
4. Formalizar os requisitos técnicos para implementação pelo Codex.
5. Identificar detalhes operacionais ainda não decididos, sem assumir novas regras.
6. Verificar a compatibilidade com D50–D64 e com a arquitetura FEM-AI-001.
7. Preparar testes de conservação financeira, rastreabilidade física, ausência de duplicações e impossibilidade de lucro artificial por revenda.
8. Medir o impacto sobre crises financeiras, endividamento, fabricação, compras externas, estoque, desenvolvimento e participação esportiva.
9. Preservar as simulações anteriores como referência.
10. Não executar nova simulação, realizar merge ou modificar outras regras sem autorização específica do criador.

As decisões aqui registradas prevalecem sobre as propostas anteriores desta revisão que foram expressamente substituídas.
```

## Ordem de execução (D87)

**ECO-003-D87 — 13/12/2026 16:21 — Criador: "Vamos rodar com Codex com todas as regras alteradas".** Leitura do coordenador: braço único **T = R4 (D50–D61) + D62–D64 + D65–D84**, 8 mundos (530001–530008), comparado com C3, R4 e F123; especificação em `sim-eco-004/ESPECIFICACAO.md` §23; sem calibração, merge ou PDF. Experimental [E].
