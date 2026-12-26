# LEV-030X — Engenharia e garagem (0.3.0): levantamento

**26/12/2026 · FEM-CCD · documental** · Insumo para o plano e as especificações da 0.3.0. Não altera regra, parâmetro nem código. As recomendações são **propostas**; nenhuma vale sem decisão do criador. Valores em US$.

Marcas: **[D]** decidido · **[E]** experimental, aprovado só para teste ou ainda sem promoção ao GDD.

## 1. Resumo

- **O GDD já define quase todos os números de prazo, custo e quantidade.** Faltam as contas que ligam engenheiros, materiais e testes ao resultado de uma peça.
- **Essas contas existem, mas fora da `main`.** O [PR nº 98](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/98) tem as fórmulas e um catálogo com os 77 atributos específicos, com mínimo, referência e máximo por categoria. Tudo ali é [E].
- **No código não há nada de engenharia.** Existem as instalações, as vagas de pessoal, o dinheiro, o calendário e os menus bloqueados. Não há peça, projeto, material, estoque nem carro.
- **Os quatro centros dos componentes exclusivos são obrigatórios na prática a partir da 2ª temporada.** Os projetos valem só para o ano, e asas, assoalho, sidepods, cobertura, chassi e motor não podem ser comprados (§6.2).
- **A 0.3.0 cabe em 14 entregas, DEV-031 a DEV-044**, mais um catálogo de nomes e uma simulação curta (§8).

**Decidir primeiro:** D01 (fórmulas), D02 (modalidade do projeto), D03 (peças com que a equipe começa), D04 (centros obrigatórios) e D05 (carro em 2D ou 3D). As demais podem esperar a especificação da entrega indicada.

## 2. Fontes

| Fonte | Versão | Peso |
| --- | --- | --- |
| [`GDD-CONSOLIDADO.md`](../GDD-CONSOLIDADO.md) | 1.5.1, `main` `f80c9d7` | Regra vigente |
| [`REGISTRO-DE-DECISOES.md`](../REGISTRO-DE-DECISOES.md), F1000-005 a 031B | `f80c9d7` | Regra, salvo o que as rodadas posteriores substituíram |
| Registro contínuo do criador, rodadas 48 a 91 | Lido até 25/12/2026 | Regra, com as marcas de cada rodada |
| [`PLANO-DE-DESENVOLVIMENTO.md`](../PLANO-DE-DESENVOLVIMENTO.md) | `f80c9d7` | Escopo e aceite da 0.3.0 |
| Código, catálogos e [`modules/README.md`](../../modules/README.md) | `f80c9d7` | Estado real |
| ECO-003 e SIM-ECO-004 (PR nº 98) | `c70b857` | [E]; só vale o que foi promovido ao GDD |
| [`LEV-023-024.md`](LEV-023-024.md), [`LEV-025.md`](LEV-025.md), [`IA-001.md`](../entregas/IA-001.md) | `f80c9d7` | Pendências herdadas |
| PRs visuais nº 71, 73, 74, 75 e 76 | `d7f0d55`, `8dc5eee`, `d2f9dd8`, `8b9bffb`, `373e12e` | Protótipos e pareceres; não integrados |
| LAB-009 (PR nº 26) e LAB-015 (PR nº 37) | `7fa653a`, `0dcdcc1` | Provas de conceito; só a descrição do PR foi lida |

**Limites:** leitura documental e estática. Nenhum teste foi rodado. As contas da §6 são estimativas com material médio, e não uma simulação. O PR nº 178 (DEV-021+022) está aberto e pode mudar `people`.

## 3. O que já está decidido

### 3.1 Centros e projetos

| Regra | Fonte |
| --- | --- |
| Sete centros: aerodinâmica (asas, assoalho), carroceria (sidepods, cobertura), potência (motor, turbo, escapamento), híbrido (ERS), transmissão (câmbio), chassi e suspensões, auxiliares (freios, radiador) | GDD §3 |
| Níveis 1 a 10. Engenheiros por centro: 5 por nível. Projetos ao mesmo tempo: 1/1/1/3/3/3/4/4/4/5 | GDD §3; 018F.01–02 |
| O nível do centro não muda prazo nem qualidade. Sem engenheiro livre, não há projeto nem fila | 018F.16, 018F.18 |
| 1 a 5 engenheiros por projeto; prazo −0/12/20/26/30% | GDD §5; 031B.06 |
| 100 pontos de prioridade, livres entre os atributos. Podem ir todos para um só | 018A.1.22–23 |
| Resultado: engenheiros 40%, materiais 25%, conhecimento 15%, modalidade 10%, variação 10%. Pode sair pior que o anterior | 029E.1.05, 029E.1.27 |
| Modalidade rápida/normal/prolongada: prazo 0,60/1/1,60; custo 0,80/1/1,50; potencial de melhoria 0,75/1/1,25 | GDD §5 |
| Custos ×1/×3/×8 por categoria. Pagamento integral no início de cada etapa | GDD §5 |
| Projeto entrega o desenho e a primeira unidade. Primeira unidade: +50% do prazo de fabricação, sem taxa [E] | GDD §11.1 |
| Cancelar o projeto devolve 50% da taxa, proporcional às horas que faltam; durante a construção, US$ 0 em dinheiro e 50% do material ainda não usado [D] | GDD §11.1 |
| Só valem os projetos do ano e os destinados ao próximo. Guardar cinco projetos por tipo e ciclo [D] | 018A.1.20; GDD §11.5 |
| Na virada, um projeto adaptado por tipo pode iniciar fabricação até 31/1. Depois, só projeto novo [E] | GDD §13D.7 |

### 3.2 Componentes

| Regra | Fonte |
| --- | --- |
| 15 tipos; 13 na Bronze, sem turbo e ERS. 77 atributos específicos, mais confiabilidade, durabilidade, peso, condição, complexidade e custo. Sem nota geral | GDD §5 |
| Cada unidade é única por dentro; a tela mostra modelo e versão | 031A.16 |
| Unidades do mesmo projeto variam até 3% | 031B.05 |
| Limites: potência máxima 500/800/1150 cv; elétrica 100/200 kW; bateria 5/10 kWh | GDD §5 |
| Cotas por temporada Bronze/Silver/Gold: motor 5/5/4, turbo —/5/4, ERS —/5/4, câmbio 6/5/4, escapamento 8, chassi 4 | GDD §5 |
| A unidade só conta na cota no primeiro uso em sessão oficial | 018E.15 |
| O desempenho não cai com o desgaste; o que cresce é o risco de falha | 018A.1.10 |
| Vida = base × (0,5 + durabilidade/100). Condição zero impede o uso | GDD §6 |

### 3.3 Materiais e fornecedores

| Regra | Fonte |
| --- | --- |
| Seis classes: desconhecido 5 mil, baixa 8, média 15, alta 25, muito alta 40, raro 70. Preço igual nas três categorias | GDD §6 |
| Desconhecido: 40/30/20/9/1% de chance entre as cinco qualidades. Análise: 5 mil por unidade, 3 dias. A qualidade é sorteada uma vez só | 029E.1.02–03 |
| Um fornecedor principal, contrato anual, entrega e pagamento no início do ano, até 20% abaixo do mercado, sem contraproposta | 019.09–14 |
| Mercado mensal, preço fixo mais inflação, entrega imediata. Raro só em ofertas e contratos | 019.15–17 |
| Mistura livre de classes; vale a média ponderada. Débito total ao iniciar a fabricação | 029E.1.04; 019.25 |
| Venda de material a 70% do mercado | 029C.28 |
| Conteúdo previsto: 12 fornecedores de materiais e 5 fabricantes de peças por categoria | GDD §1 |

### 3.4 Produção e estoque

| Regra | Fonte |
| --- | --- |
| A fábrica tem **2 × nível + 2 postos**, de 4 a 22 [D] | GDD §11.1 |
| **Há fila de fabricação**, limitada à capacidade, sem reservar caixa nem material [D] | GDD §11.1 |
| Antes de confirmar, a prévia verifica nesta ordem: projeto, caixa, teto, antecipação, materiais, almoxarifado, profissionais e posto [D] | GDD §11.1 |
| Almoxarifado: 145 vagas por nível, até 725. Materiais e peças dividem o espaço | GDD §3; 020.02 |
| Peça montada não ocupa vaga. Peça em fabricação reserva a sua | 019.22; 031B.26 |
| Vender peça: custo equivalente com materiais × (0,10 + 0,005 × condição comercial) [D] | GDD §11.5 |
| Não se vende peça instalada, reservada, essencial ou futura válida [D] | GDD §11.5 |

### 3.5 Testes

| Regra | Fonte |
| --- | --- |
| Limite por ano Bronze/Silver/Gold: supercomputador 50/60/70; túnel 10/15/20; pista 5 | GDD §5 |
| Capacidade própria: 7 testes por nível no supercomputador e 2 no túnel, um por vez | 018F.05–06, 018F.15 |
| Teste externo só depois de esgotar o próprio, dentro do mesmo limite | 018F.07 |
| 3 dias por teste; pista, 1 dia. Custos próprios e externos por categoria | GDD §5 |
| O túnel testa só o carro completo; o supercomputador, também a peça | 018B.15–16 |
| Teste não melhora a peça: melhora o conhecimento e a estimativa. Revisão: 20% do custo e 25% do prazo | GDD §5 |
| Combinação de peças ainda não usada aparece como "Sem teste" [E]; prevalece sobre as regras antigas sem índice | GDD §13D.2 e §13D |

### 3.6 Peças externas

| Regra | Fonte |
| --- | --- |
| **Só fabricação própria:** asas, assoalho, sidepods, cobertura, chassi e motor. As demais podem ser compradas [D] | GDD §11.6 |
| Toda equipe começa com projeto próprio válido de cada exclusivo [D] | GDD §11.6 (86.1) |
| O comprador vê uma estimativa fixa no mês; o valor real só aparece após a compra ou um teste de 3 dias no supercomputador [D] | GDD §11.6 |
| Peça nova 1,75 × fabricação × (0,90 + 0,002 × reputação); 2 dias; frete de 5 mil [E] | GDD §11.6 |
| Dez ofertas por mês | GDD §11.6 |
| Peça comprada não pode ser desmontada para estudo | 018A.19 |

### 3.7 Garagem e manutenção

| Regra | Fonte |
| --- | --- |
| Serviços ao mesmo tempo: 1/3/4/5 nos níveis 1–3/4–6/7–9/10. Sem fila | GDD §3; 020.15 |
| Os técnicos da fábrica também montam e reparam | 020.12 |
| O jogador escolhe cada peça; nada é montado sozinho. Carro incompleto não corre | 020.06, 020.21 |
| Montagem de 0,5 a 8 horas por peça, ±20%, sem custo | GDD §6; 029E.1.23 |
| Reparo só em motor, turbo, câmbio, suspensões e radiador, até duas vezes. Recupera 15 a 20% da condição perdida, tira 5 pontos de confiabilidade, custa 25% de fabricação mais materiais e leva metade do prazo, no mínimo 1 dia | GDD §6 |
| Estudar uma peça própria consome a unidade, leva 50% do prazo de desenvolvimento e dá experiência | 029C.31–32 |

### 3.8 Acertos

| Regra | Fonte |
| --- | --- |
| **Onze ajustes** de 0 a 100, nove na Bronze, com faixa ideal escondida [D] | GDD §11.4 |
| Dois treinos de 45 minutos; ajustes dentro da sessão com fila | GDD §11.4 |
| Engenheiros sugerem o acerto inicial. Depois da classificação, fica travado | 020.25–26 |
| O conhecimento do acerto cresce com voltas válidas | 031B.12 |

### 3.9 Modelos

| Regra | Fonte |
| --- | --- |
| Peças low-poly que mudam com a evolução do projeto; carro montado com as peças disponíveis; câmera fixa | 027.10–12, 018B.20 |
| Na corrida, só mapa 2D com círculos | 027.17–18 |
| O plano da 0.3.0 pede "modelos 3D modulares" | Plano |
| Recomendação técnica do PR nº 76: 2D em camadas, com vistas fixas, para as telas administrativas | PR nº 76, sem decisão |

## 4. O que já existe no código

| Área | Existe | Falta |
| --- | --- | --- |
| Módulos | `commercial`, `economy`, `facilities`, `people`, `market`, `calendar` | Engenharia, estoque, fábrica, garagem e carro |
| Instalações | 14 tipos, preços, obras, melhorias, venda e almoxarifado até o nível 5 | Uso real das capacidades. O catálogo só traz engenheiros por centro; não traz projetos, postos, serviços, vagas de estoque nem testes |
| Pessoas | Sete funções, contratos, salários e vagas | **Atributos dos funcionários**, reservados para a 0.3.0 (H1). As vagas dos centros são **um grupo só**, sem dizer quem está em qual centro |
| Dinheiro | Tipo `development`, classe de engenharia no teto e reservas | Tipos para fabricação, materiais, testes, reparo, peça externa, vendas e reembolso |
| Identificadores | Equipe, pessoa, contrato, obra, oferta e outros | Projeto, peça, ordem, serviço, teste e fornecedor |
| Tempo | Hora inteira; fases de renda, folha, obra e outras | Conclusão de projeto, fabricação, teste e serviço |
| Telas | Destinos "Engenharia", "Garagem" e "Mercado" na tela inicial, bloqueados | As telas |
| Modelos | Nenhum na `main` | Tudo; há protótipos no PR nº 71, com correção no nº 74 |
| Saves | Teto de 100 mil valores por seção e migrações por versão | Seções novas e migração das carreiras sem peças |

O que ajuda: o contrato de módulos aceita um módulo novo sem mudar o núcleo; a venda de instalação já prevê a recusa por capacidade ocupada; o `market` já tem o fluxo de proposta e resposta.

## 5. Divergências

| Nº | Divergência | Tratamento |
| --- | --- | --- |
| DIV-01 | Cinco ajustes (031B.11) × onze (GDD §11.4) | Vale a §11.4 |
| DIV-02 | GDD §3 mostra 1/1/1/3… unidades na fábrica e "sem fila"; §11.1 traz 2n+2 e fila | Vale a §11.1. Corrigir a §3 na próxima consolidação |
| DIV-03 | Venda a 60% × condição, com perda por idade (029C.29–30) × fórmula da §11.5 | Vale a §11.5. A redução 30/40/50% fica só na experiência do estudo |
| DIV-04 | Peça externa com atributos reais (019.32) × estimativa (§11.6) | Vale a §11.6 |
| DIV-05 | Preço externo de 150% com materiais (029C.23) × 1,75 × "custo de fabricação" (77.1), sem dizer se inclui materiais | **D09** |
| DIV-06 | "Sem centro, comprar" (GDD §5) × exclusivos sem venda | Vale a §11.6; a consequência é a **D04** |
| DIV-07 | Compra imediata antes do calendário (029C.24) × entrega em 2 dias; o GDD deixa a conciliação aberta | **D03** |
| DIV-08 | Modalidade pesa 10% **e** multiplica por 0,75/1/1,25; 031B.03 manda não contar duas vezes | **D02** |
| DIV-09 | Material no resultado do projeto (GDD) × só na unidade fabricada (ECO-003 D116/D141, [E]) | **D06** |
| DIV-10 | Limite anual de projetos (018A.1.20) × "cinco por tipo e ciclo" (74) | Ler juntas: até cinco por tipo, só do ano e do seguinte. Confirmar na **D07** |
| DIV-11 | ECO-003 muda números do GDD: desenvolvimento pela metade (D113), centros grátis no nível 1 (D117), engenheiros por centro (D115), almoxarifado de 200 vagas (D50); SIM-ECO-004 usa ×3,3 e ×9,2 no desenvolvimento | Vale o GDD, enquanto não houver promoção expressa |
| DIV-12 | Montagem de 0,5 e 0,75 hora, com ±20% × relógio de hora inteira | **D10** |
| DIV-13 | "Modelos 3D modulares" (plano) × 2D em camadas (PR nº 76) | **D05** |
| DIV-14 | Engenheiros por centro (018F.01) × grupo único no código | **D08** |
| DIV-15 | Pesos das peças no catálogo da SIM-ECO-004 (asa dianteira da Bronze: 8 kg) × GDD §11.3 (9 kg) | Valem os pesos do GDD. Recalcular os limites do catálogo sobre eles |

## 6. Contas

Mil US$, com material médio (15) e sem inflação.

### 6.1 Quanto custa

| | Bronze | Silver | Gold |
| --- | --- | --- | --- |
| Desenvolver todos os tipos, normal | 2.030 | 7.530 | 20.080 |
| Fabricar e montar material de 2 carros | 2.080 | 5.250 | 11.410 |
| **Tudo, com a primeira unidade sem taxa** | **3.655** | **11.085** | **26.970** |
| Parte do teto anual | 14,6% | 14,8% | 13,5% |
| Repor peças em 24 corridas de 305 km, durabilidade 50 | 5.325 | 13.561 | 29.424 |
| Parte do teto anual | 21,3% | 18,1% | 14,7% |
| Unidades gastas por ano | 75 | 86 | 86 |

A reposição conta só a distância da corrida. Treinos, classificação e testes aumentam o valor. **Na Bronze, repor pesa mais que desenvolver.** O limite de 25 milhões aguenta, mas o caixa inicial é o ponto a simular.

### 6.2 Centros obrigatórios

Os seis tipos exclusivos dependem de quatro centros: aerodinâmica 350, carroceria 300, potência 500 e chassi 350, **1.500 na Bronze**. No primeiro ano, os projetos iniciais bastam. Na virada, o projeto adaptado só inicia fabricação até 31 de janeiro. Sem os quatro centros, a equipe não consegue repor essas peças a partir de fevereiro, e pode ficar sem carro.

O jogador precisa de tempo para isso: três projetos em série no centro de chassi, no nível 1 e com um engenheiro, levam 54 dias.

### 6.3 Peças do começo

A ECO-003 D09 [E] propõe entregar 8 dos 13 tipos na Bronze; faltam asas, assoalho, sidepods e cobertura. Como a regra 86.1 já dá os projetos, o jogador teria de fabricar dez peças: 250 de taxa, 26 materiais (390) e 22 dias somados, ou **cerca de 6 dias com os quatro postos** do nível 1. São **640 mil** e cabem com folga antes de março.

### 6.4 Modalidade

Se a modalidade entrar só com peso de 10% (fórmula da SIM-ECO-004), o projeto prolongado rende **4% a mais** por 50% a mais de custo e 60% a mais de prazo. O GDD promete 25%. A fórmula precisa mudar para a escolha valer a pena.

### 6.5 Capacidades

- **Almoxarifado nível 1 (145):** um conjunto reserva dos dois carros mais os materiais de outro ocupam 104 vagas. Sobram 41. É suficiente na Bronze.
- **Supercomputador e túnel:** na Bronze, o limite anual já é coberto no nível 8 e no nível 5. Níveis acima só servem nas categorias de cima. A tela deve avisar.
- **Testes, todos externos na Bronze:** 1.750 por ano, contra 700 na capacidade própria, sem contar a pista.
- **Montar um carro:** 26,75 horas na Bronze. Com um serviço por vez, dois carros levam pouco mais de 2 dias.

## 7. Lacunas

| Nº | O que falta | Onde resolver |
| --- | --- | --- |
| LAC-01 | Conta do ganho por atributo e do que acontece com os não priorizados | **D01** |
| LAC-02 | Mínimo, referência e máximo dos 77 atributos | **D01**: o catálogo da SIM-ECO-004 tem os 77, mais o peso |
| LAC-03 | Quais atributos cada função tem e o que fazem | **D01**: ECO-003 D13 |
| LAC-04 | Peças, condição e atributos do começo; carreiras já salvas sem peças | **D03** |
| LAC-05 | Quanto cada teste reduz o erro da estimativa | **D01**: ECO-003 D25 |
| LAC-06 | Efeito dos técnicos em prazo, variação e reparo | **D01**: SIM-ECO-004 §3.1 |
| LAC-07 | Quantos técnicos uma ordem ou um serviço ocupa. No nível 1 há 4 postos e só 3 técnicos | **D11** |
| LAC-08 | Nomes, países e perfis dos fornecedores e fabricantes | CONT-004 |
| LAC-09 | Texto da compatibilidade (05F) só está no registro contínuo (PEND-CONS002-02) | **D12** |
| LAC-10 | Estado das peças das 41 rivais | **D13** |
| LAC-11 | Histórico de peças gastas no save: 75 a 86 por ano, só do jogador | DEV-033: guardar resumo e descartar o detalhe |
| LAC-12 | Salário ligado aos atributos (016.17–19, 031B.16) | DEV-032 |
| LAC-13 | Origem e direitos dos modelos | Antes de levar qualquer arquivo a `assets/` |

## 8. Proposta de divisão

### 8.1 O que fica para a 0.4.0

Desgaste em pista, cotas, falhas, faixa ideal do acerto, testes de pista, transporte e compra de emergência no GP precisam de sessões, que são da 0.4.0. A 0.3.0 entrega **as regras e os campos prontos**, com testes automáticos por distância simulada. A virada de temporada também é da 0.4.0, mas a peça e o projeto já nascem com a temporada de destino.

### 8.2 Entregas

| Ordem | Entrega | Conteúdo | Depende de |
| --- | --- | --- | --- |
| 0a | **CONT-004** | 12 fornecedores e 15 fabricantes, com busca de marcas reais | — |
| 0b | **SIM-030** | Simulação curta: ganho de projeto, custo do ano 1, caixa da Bronze | D01, D02, D03, D06 |
| 1 | **DEV-031** | Catálogos técnicos e regras puras: componentes, atributos, materiais, testes e capacidades | SIM-030 |
| 2 | **DEV-032** | Atributos e experiência dos funcionários; engenheiros por centro; salário por atributos; migração | DEV-031, DEV-021+022 |
| 3 | **DEV-033** | Peças, versões, estoque, almoxarifado, conjunto inicial e carreiras antigas | DEV-031 |
| 4 | **DEV-034** | Materiais, análise, fornecedor anual e mercado mensal | DEV-033, CONT-004 |
| 5 | **DEV-035** | Projetos: centros, prioridades, modalidade, cancelamento e biblioteca | DEV-032, DEV-034 |
| 6 | **DEV-036** | Fábrica: postos, fila, primeira unidade, variação e prévia | DEV-035 |
| 7 | **DEV-037** | Testes de supercomputador e túnel, estimativas e revisão | DEV-035 |
| 8 | **DEV-038** | Garagem: montar, trocar, reparar, estudar e vender | DEV-036 |
| 9 | **DEV-039** | Mercado de peças externas | DEV-033, DEV-037, CONT-004 |
| 10 | **DEV-040** | Acertos: onze ajustes, salvar e sugerir, sem efeito em pista | DEV-038 |
| 11 | **DEV-041** | Engenharia das rivais | DEV-025B, DEV-036, DEV-039 |
| 12 | **DEV-042** | Telas de Engenharia | DEV-037 |
| 13 | **DEV-043** | Telas de Garagem e Mercado, com o visual do carro | DEV-039, DEV-040, D05 |
| 14 | **DEV-044** | Desempenho, saves grandes, extremos, aceite e APK 0.3.0 | Todas |

**Em pares, como na 0.2.0:** 033+034, 035+036 e 039+040. **Em paralelo:** 037 com 036; 042 pode começar quando a 036 fechar; CONT-004 pode começar já. A 0.3.0 só entra em código depois do aceite da 0.2.0 (DEV-030). As especificações da 031 à 033 podem sair antes.

### 8.3 Aceite de cada parte do plano

| Aceite do plano | Entrega |
| --- | --- |
| Quotas e limites | 031 (regra), 035 e 037; cota de uso ativa na 0.4.0 |
| Estoque reservado | 033 e 036 |
| Versionamento | 033 e 035 |
| Reparações, custos e prazos | 036 e 038 |
| Montagem manual | 038 |
| Testes de extremos | Cada entrega e 044 |

### 8.4 Riscos

- **Save:** as peças das rivais em detalhe podem estourar o teto por seção. Medir na DEV-041 antes de fixar o formato.
- **Mudança de número:** quase toda fórmula é [E]. Manter tudo em catálogo, para calibrar sem mexer no código.
- **Dinheiro:** cada tipo novo de receita ou despesa exige revisar a tabela do razão. Fazer uma vez só, na DEV-033, com todos os tipos da 0.3.0.

## 9. Decisões para o criador

| Nº | Pergunta | Recomendação |
| --- | --- | --- |
| **D01** | Que fórmulas usar para projeto, testes e atributos? | Adotar como [E] o catálogo de 77 atributos e as fórmulas da SIM-ECO-004 (ECO-003 D13, D23, D25 e D30), em catálogo. Onde o GDD já tem número, vale o GDD. Calibrar na SIM-030 |
| **D02** | Como a modalidade conta sem dobrar? | Só como multiplicador do ganho, 0,75/1/1,25. Os outros quatro pesos são divididos por 0,90 para somar 100%, sem mudar a proporção entre eles |
| **D03** | Com que peças a equipe começa? | O conjunto da ECO-003 D09: 8 de 13 tipos na Bronze e 9 de 15 na Silver e na Gold, com projeto próprio dos seis exclusivos. Faltantes são fabricados. As liberadas que faltarem podem ser compradas com entrega imediata só antes do calendário. Carreiras salvas recebem o mesmo conjunto ao abrir |
| **D04** | O que fazer com quem não tem os quatro centros na 2ª temporada? | Manter a regra e avisar cedo: na criação da equipe, no GP 12 e em dezembro. Não dar centro grátis. Medir na SIM-030 se a Bronze consegue comprar os quatro no primeiro ano |
| **D05** | Carro em 2D ou 3D? | 2D em camadas com vistas fixas, geradas dos modelos já feitos. Atende à câmera fixa e pesa menos no celular. Trocar no plano "3D modulares" por "carro modular em vistas fixas" |
| **D06** | Onde a qualidade do material conta? | Nas duas etapas, sem dobrar: no projeto, com o peso de 25% do GDD; na unidade, só dentro da variação de até 3%. A primeira unidade usa a mesma mistura informada no projeto |
| **D07** | Quantos projetos guardar? | Até cinco por tipo, só do ano atual e do próximo. Os demais viram histórico |
| **D08** | Engenheiros presos a um centro? | Sim: cada engenheiro tem um centro, com 5 vagas por nível. Mudança grátis, bloqueada durante projeto |
| **D09** | O preço de 1,75 inclui materiais? | Sim, fabricação mais materiais médios. Sem eles, um câmbio novo sairia por 87,5 mil, abaixo dos 110 mil de fabricar um |
| **D10** | Como tratar meia hora na montagem? | Somar as peças do mesmo serviço e arredondar o total para cima, em hora inteira |
| **D11** | Quantos técnicos por ordem ou serviço? | Um técnico por ordem ou serviço. No nível 1, três técnicos limitam a três dos quatro postos; a tela explica |
| **D12** | Compatibilidade entra na 0.3.0? | Só o registro das combinações e o aviso "Sem teste". O efeito fica para a 0.4.0. Transcrever a 05F antes |
| **D13** | Rivais com peças em detalhe? | Só as da categoria do jogador; nas outras, valores resumidos |
| **D14** | Aprovar a divisão DEV-031 a DEV-044 e a ordem da §8? | Sim, com CONT-004 e SIM-030 primeiro |

## 10. Pendências

- **PEND-030X-01:** corrigir no GDD §3 e §5 os trechos superados (DIV-02, DIV-06).
- **PEND-030X-02:** transcrever a 05F para o repositório (herda PEND-CONS002-02).
- **PEND-030X-03:** levar à `main` só o que for aprovado da ECO-003, sem integrar o PR nº 98 inteiro.
- **PEND-030X-04:** registrar origem e direitos dos modelos dos PRs nº 71 e 74, e decidir o halo da Bronze, antes de usar qualquer arquivo.

## 11. Revisão documental

- Somente documentação; nenhum código, catálogo ou parâmetro alterado. Por isso o `code-review` não foi aplicado.
- O pacote CCGS 1.3.0 não está disponível nesta sessão; nenhum arquivo dele foi lido.
- As contas da §6 foram refeitas por script a partir das tabelas do GDD §5 e §6. O total de 77 atributos foi contado no catálogo da SIM-ECO-004.
- CI não disparado (OPS-CI-02). Nenhuma suíte rodada, pois não há código.
