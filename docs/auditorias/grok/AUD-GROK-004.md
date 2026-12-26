**AUD-GROK-004 — Regras de gestão de pessoas, contratos e pilotos**

Encaminhar ao ChatGPT (coordenação). Parecer consultivo. Não altera código, GDD, catálogo, parâmetro nem documento existente. Não implementa, não integra laboratório e não realiza merge. Nenhuma convenção de cálculo proposta neste texto é regra aprovada.

| Campo | Valor |
|---|---|
| `main` consultada | `1cff3aa8c739a1915582a625268d15b18a5e3f9a` |
| GDD mestre | `docs/GDD-MESTRE.md`, F1000-008, 009, 016, 017, 018F, 029B, 029D e 031B |
| GDD consolidado | `docs/GDD-CONSOLIDADO.md`, rev. 1.2.0, seções 3 e 4. Decisões mais recentes prevalecem |
| Plano | `docs/PLANO-DE-DESENVOLVIMENTO.md`, 0.2.0 inclui contratos, funcionários, mercado, pilotos, formação e evolução. Corrida, sessões e peças ficam na 0.3.0 ou na 0.4.0 |
| Decisões 0.2.0 | PR [#52](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/52) @ `ea06817f665f5f3e66a4d7107c630b86f5bc7df9`, aberto |
| Auditorias usadas | PR [#51](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/51) e PR [#54](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/54) |
| Testes nesta sessão | Nenhum. Números de asserção citados abaixo são os que os relatórios de laboratório declaram, não uma execução desta auditoria |

**Parecer:** contratação, duração, folha, rescisão de 25%, vagas de instalação e os 16 atributos do piloto estão aprovados e alinhados entre o mestre e o consolidado. Não há lista oficial dos atributos físicos elegíveis. Q06 nomeia reflexos e resistência física, e o GDD não confirma esse recorte. A compatibilidade pedida por Q06 não está demonstrada. Faixas salariais têm âncoras em dólares e não têm limiar de atributo. A multa com mês parcial continua sem contagem de dias e sem arredondamento. As convenções da seção 7 são alternativas para o criador, não decisão. Nenhum P0. Isto não autoriza implementação.

## 1. Regras aprovadas de contratação

Funcionário e piloto seguem o mesmo tipo de vínculo comercial, com tabelas diferentes.

- Contratar para um setor. São seis departamentos: engenharia, fabricação, operação esportiva, administração, comercial e desenvolvimento de pilotos (016.16). A distribuição automática não tira a pessoa do setor nem a coloca em duas atividades incompatíveis (016.20, 031A.20).
- O jogador só aceita ou recusa. Não há contraproposta (017.11, 015.26).
- Duração de uma a cinco temporadas (016.23, 017.10). Não há renovação automática. O mestre manda não presumir renovação (pendência de 017). Depois da promoção, pode haver proposta nova às mesmas pessoas sem obrigar a rescisão do contrato ativo (016.27). A execução da promoção em si fica na 0.4.0 (Q02).
- Livre não paga taxa. Contratar alguém de outra equipe paga a essa equipe a multa de rescisão aplicável (029B.23, 029D.07–08).
- A pessoa escolhe entre propostas por salário, duração e reputação. A maior oferta não está garantida (031B.17). Os pesos dessa escolha não foram aprovados.
- Folha no dia 1, proporcional ao período contratado quando necessário (029B.21).
- Rescisão antecipada = 25% dos salários restantes (029B.22, 029D.06). Q05 acrescenta que o restante inclui meses parciais e mantém os 25%. Não define o calendário dos dias nem o centavo.
- Sem moral, satisfação ou personalidade (016.25, 017.09). Sem nota geral (016.18, 017.02).
- Na promoção ou no rebaixamento, o contrato de piloto e de funcionário permanece. Encerram sem multa só os contratos comerciais e os de fornecedores (016.26, 029A.32).
- Elenco do jogador: dois titulares e um reserva (008, 017 consolidado). Idade mínima de 18 anos na categoria principal, sem idade máxima obrigatória (017.06). O reserva substitui antes do primeiro treino, assume o lugar pelo fim de semana e não troca no meio do evento (017.15, 024.19). Treinos livres oficiais são dos titulares (021.12). Pré-temporada admite reserva (024.20).
- Adversários usam as mesmas regras administrativas (Q01). Isso inclui contratação, folha, capacidade e rescisão. Não inclui resultado esportivo sintético nem a transição de temporada (limite do PR #52).

O texto oficial não usa a frase “no máximo um contrato ativo”. A transferência, o setor único e o pagamento à equipe anterior só fecham se a pessoa não tiver dois vínculos. O invariante foi testado no LAB-006, não numerado no GDD. Tratar “um vínculo” como regra de implementação ainda pede uma linha explícita na especificação, sem mudar o percentual.

## 2. Inventário

Funções com salário mensal de referência da primeira temporada, em dólares (029B). A mesma referência vale em qualquer categoria para habilidade equivalente (029B.20).

| Função | Inicial | Intermediário | Especialista | Departamento |
| --- | ---: | ---: | ---: | --- |
| Engenheiro | 4.000 | 10.000 | 25.000 | Engenharia |
| Técnico de fabricação | 2.500 | 6.000 | 12.000 | Fabricação |
| Mecânico | 2.500 | 6.000 | 12.000 | Fabricação, também montagem e manutenção, sem duplicar a pessoa |
| Engenheiro de corrida | 5.000 | 12.000 | 30.000 | Operação esportiva |
| Administrativo | 2.000 | 4.000 | 8.000 | Administração, vaga compartilhada com o comercial na sede |
| Comercial | 3.000 | 7.000 | 15.000 | Comercial |
| Desenvolvimento de pilotos | 3.000 | 8.000 | 18.000 | Desenvolvimento de pilotos |

Há cinco faixas, não três. 029B.19 manda intercalar duas faixas entre esses três marcos. Os valores intermediários não estão na tabela. 031B.16 manda interpolar pelas atributos relevantes e variar a oferta por resultado, potencial e mercado. A lista de atributos do funcionário não foi aprovada. 016 ainda pede cargos e atributos por setor. Engenheiro pode ser generalista ou especialista (016.19). A evolução do engenheiro vai para atributos ligados à atividade (018F.23), sem nomear quais.

Capacidade de gente, não de projeto (029B e 018F). Não é obrigatório preencher a vaga.

| Instalação | Vagas de pessoal |
| --- | --- |
| Sede | 4 por nível, administração e comercial juntos, até 40 no nível 10 |
| Fábrica | 3 por nível, até 30 |
| Garagem | 6 por nível, operação esportiva, até 60 |
| Centro de treinamento | 2 por nível, máximo 8 profissionais |
| Cada centro de pesquisa | 5 engenheiros por nível, até 50; os sete centros chegam a 350 |

Jovens financiados, à parte do quadro: 1 por nível do centro de treinamento, máximo 4 (018F.04). Do nível 4 em diante o máximo permanece 4. Projetos, fabricação, testes e almoxarifado limitam serviço, não esta tabela de pessoas. Centro e fábrica não melhoram qualidade nem prazo só por serem de nível alto (018F.16–17).

Pilotos, 16 atributos de 0 a 100, sem nota geral (017.01): velocidade, classificação, consistência, ultrapassagem, defesa, frenagem, reflexos, controle de pneus, gestão de combustível, gestão de energia, chuva, resistência física, concentração, feedback técnico, adaptabilidade e aprendizado. Potencial individual por atributo. O valor mostrado tem incerteza de até cinco pontos (029D.11). O valor interno não pode ser ultrapassado pelo ganho (029D.10).

Salário mensal de referência do piloto, titular / reserva (029D). O reserva é 40% da referência equivalente de titular (029D.03). As linhas fecham com essa conta. Fora do teto orçamentário, como os demais salários que não são de engenharia, fabricação ou operação (029A.27).

| Faixa | Titular | Reserva |
| --- | ---: | ---: |
| Iniciante | 10.000 | 4.000 |
| Promessa | 25.000 | 10.000 |
| Experiente | 60.000 | 24.000 |
| Elite | 150.000 | 60.000 |
| Excepcional | 350.000 | 140.000 |

Bônus sobre o salário mensal, depois do resultado oficial, e pódios da mesma corrida não se somam (029D.04–05): pole 10%, vitória 30%, segundo 20%, terceiro 10%, título de pilotos 200%, título de construtores 100%. Q03 impede usar vitória, pódio ou título sem corrida real, e impede resultado fictício. Na 0.2.0 esses bônus ficam sem gatilho oficial.

Ganho anual máximo por atributo (029D.09): 16–20 anos, 6; 21–25, 4; 26–30, 3; 31–35, 2; 36 ou mais, 1. O ganho não é automático. Depende de atividade, aprendizado e potencial restante. 031B.02 diz que a margem de melhoria diminui perto do limite. 031B.15 distribui o ganho ao longo das atividades. Não há equação numérica aprovada para essa produtividade. 031B.28 delega a equação e proíbe mudar o parâmetro já aprovado.

Declínio: a partir dos 33 anos, 1 a 3 pontos por ano nos atributos físicos elegíveis, com variação individual (017.08, 029D.12–13). A lista desses atributos não está no GDD. Aposentadoria com probabilidade crescente desde os 35, por idade e desempenho, sem idade obrigatória (029D.14). A curva não tem número.

Estados que não são atributo e não entram nesta conta: experiência de circuito, 0–100, só de piloto; adaptação ao carro, 0–100; conhecimento do acerto; fadiga. Sem lesão e sem morte (024.17–18).

Promoção e rebaixamento, dados para a 0.4.0 (Q02): atributos técnicos dos engenheiros multiplicados por 0,8 (029D.33, 018F.24–25). Não reduzir piloto nem os outros funcionários por inferência (018F.24). Arredondamento, quais atributos técnicos entram e a frequência fina continuam abertos em 018F.24, embora 029D.33 situe o evento em cada transição.

## 3. Contratação, renovação, transferência e rescisão

| Ato | Regra que já vale | O que não está fechado |
| --- | --- | --- |
| Contratar livre | Sem taxa, só o salário do contrato | Quem aparece no mercado e com que oferta |
| Contratar de rival | Paga-se à equipe anterior a multa de 25% do que faltava | A mesma lacuna de mês parcial da rescisão |
| Recusar | Não altera vínculo | — |
| Renovar | Não é automática. Exige proposta nova, que o jogador aceita ou recusa | Fórmula da proposta |
| Encerrar no prazo | Sem multa. A vaga libera | O instante exato dentro do calendário gerencial |
| Rescindir | 25% do salário do período que falta, com mês parcial (Q05) | Contagem dos dias e arredondamento |
| Promover a categoria | O contrato de pessoa continua | A transição não roda na 0.2.0 |

O LAB-006 calculou `(salário mensal / 4) × meses inteiros`, com salário múltiplo de 4 centavos, e registrou que data parcial fica para depois. Essa conta é o relatório do laboratório, não Q05. Q05 exige o mês parcial. A AUD-GROK-003 (PR #54) já separou a alíquota, que está aprovada, da convenção, que não está.

## 4. Q06 e os documentos oficiais

Q06, no PR #52: considerar reflexos e resistência física como atributos sujeitos ao declínio a partir dos 33 anos, depois de confirmar compatibilidade com o GDD. O mesmo PR diz que Q06 é condicional e que a divergência, se houver, deve ser registrada antes de implementar.

O que o GDD confirma:

- Os dois nomes existem na lista de 16 (017.01). Não são atributos inventados.
- Há declínio de atributos físicos desde os 33 anos, de 1 a 3 pontos por ano (029D.12–13).
- Resistência física também entra na fadiga, que é outro estado (017.17, 031B.20). Fadiga não altera o atributo permanente (consolidado, seção 4).
- Reflexos entram na largada (022.10). Isso não os declara o único atributo físico que envelhece.

O que o GDD não confirma:

- Não há frase que diga que os atributos físicos elegíveis são só reflexos e resistência física.
- A pendência de 029D pede para definir o declínio elegível. “Elegíveis” significa que a lista ainda não foi fechada.
- O consolidado repete “declínio físico” sem os dois nomes.
- 017.08 fala em atributos físicos no plural e não os enumera.

O LAB-007 usa exatamente esses dois e avisa que a seleção é hipótese experimental, não definição. O relatório repete que a seleção e a ordem do fechamento são hipóteses. Q06 coincide com o laboratório. Não coincide com uma lista já escrita no GDD.

Conclusão: os nomes são compatíveis com a lista de atributos. O recorte fechado não é compatível com o GDD, porque o GDD não tem esse recorte. Implementar Q06 como se a confirmação já tivesse ocorrido criaria o parâmetro que a própria decisão mandou verificar antes. Enquanto o criador não disser, em texto próprio, que a lista elegível fica restrita a esses dois, Q06 não está apto a ir para código. Não é divergência numérica. É ausência da lista.

## 5. Academia e jovens

Aprovado e repetido no consolidado:

- Faixa de 16 a 23 anos (017.23). Aos 24 o financiamento acaba e o piloto fica disponível para contrato profissional (029D.22). Antes dos 18 não entra na categoria principal.
- Categorias juvenis simplificadas, estatísticas, abaixo da F3000. Não são uma categoria jogável extra (017.24 e a regra consolidada de 017).
- Até um jovem por nível do centro, e nunca mais de quatro (018F.04, 029D.19).
- 15.000 dólares por mês, 180.000 por ano, por jovem (029D.19).
- O jogador escolhe até três atributos prioritários ao mesmo tempo (029D.21).
- Prioridade na contratação do piloto financiado (017.25). A compensação se ele for transferido é 150% do investimento acumulado (029D.20).
- O centro de treinamento também tem quadro próprio, dois profissionais por nível, teto oito. Esse quadro não é o jovem.

Ainda sem número: como o resultado juvenil estatístico vira atributo, o que conta como investimento acumulado além das mensalidades, e se a prioridade de contratação é uma oferta obrigatória ou só uma preferência na fila. 017 pedia essas regras; 029D fechou custo, vaga, idade de saída e os 150%, e não fechou o algoritmo da prioridade.

## 6. Dependências

- Instalação antes da vaga. Sem nível, não há engenheiro, mecânico nem jovem. A vaga é a da tabela, não uma fila (018F.18–19 para projeto e fabricação; para gente, a capacidade é teto de cadastro).
- Economia antes do pagamento. Folha, multa, jovem e bônus são lançamentos do mesmo razão. Pilotos ficam fora do teto. A falha não pode debitar pela metade. Catálogos desses valores ainda não existem; a AUD-GROK-003 pediu criá-los antes do código (Q04).
- Calendário antes do dia 1, do mês parcial, do aniversário e do fechamento do ano. 031A.30 ordena o fim de temporada: classificação, prêmios, multas, bônus, envelhecimento, transições, contratos novos, abertura. Q02 tira a transição da 0.2.0 e manda preparar a dependência. O envelhecimento e a folha não dependem da corrida. O bônus de resultado depende.
- Equipes adversárias, Q01. O mercado é um só. Se o adversário usar outra multa, outra vaga ou a probabilidade do LAB-004, a regra deixa de ser a mesma.
- Sessão e peça. Experiência de pista, adaptação, conhecimento de acerto e fadiga precisam de volta ou de componente. Isso é 0.3.0 ou 0.4.0 no plano. Não são entrega de contratação da 0.2.0. Os dados podem ser previstos no estado, sem fórmula de laboratório.

## 7. Convenções de cálculo para mês parcial

Não são regras. Não substituem Q05. Servem para o criador escolher depois. Até lá, a rescisão com mês parcial não deve ser implementada. A AUD-GROK-003 já deixou o teste correspondente bloqueado.

O que já vale e qualquer convenção tem de preservar: alíquota de 25%; base igual ao salário do período contratual que ainda falta; meses parciais entram; dinheiro em centavos inteiros; falha não muda o estado; a mesma conta para demissão e para a taxa paga à equipe anterior.

**Alternativa A, recomendada só como candidata.** O mês é o do calendário simulado, com a duração que esse calendário tiver quando ela for aprovada. O trecho parcial vale os segundos simulados que faltam naquele mês divididos pelos segundos do mês. Os meses seguintes, inteiros, valem o salário mensal cheio. A multa é 25% dessa soma. Esta alternativa acompanha 031A.21, que manda contar o tempo efetivo, e Q05, que manda incluir o mês parcial. Ela não escolhe se fevereiro tem 28 dias. Isso continua em aberto. Também não escolhe o arredondamento.

**Alternativa B.** Contar dias inteiros que faltam, cada um como salário mensal dividido pelos dias daquele mês, e ignorar a hora. É mais simples e desobedece o tempo efetivo de 031A.21: rescindir de manhã ou à noite daria a mesma multa.

**Alternativa C, incompatível com Q05.** Só meses inteiros, como no LAB-006: `(salário / 4) × meses cheios`. Não deve ser reapresentada como opção de produção.

Para o centavo, duas opções também não aprovadas, as duas aplicadas uma única vez no valor final da multa:

- R1, truncar em direção a zero. Não cria fração de centavo. O pagador nunca paga mais que a proporção exata.
- R2, centavo mais próximo, empate afastado de zero. É a política que o LAB-003 declarou como de laboratório na economia, não uma regra de rescisão.

Nem A, nem B, nem R1, nem R2 ficam adotadas por este parecer.

## 8. Faixas salariais

O que está aprovado é a âncora, não a classificação.

No staff há três colunas e a ordem de intercalar duas faixas. Não há o valor dessas duas faixas nem o atributo que escolhe a coluna. Sem a lista de atributos do funcionário, 031B.16 não tem o que interpolar.

No piloto há cinco nomes e dez salários, e o reserva a 40%. Não há limiar do tipo “velocidade acima de 80 é elite”. A pendência de 029D pede a fórmula e os limiares internos. Oferta ainda varia por resultado, potencial e mercado, sem coeficiente.

Consequência: nenhuma pessoa pode ser classificada hoje de forma única. Um implementador que usar média dos 16 atributos, ou só os três prioritários da academia, estaria criando parâmetro. Para a 0.2.0, a especificação pode obrigar a oferta a trazer o salário já escrito, dentro dos valores de referência se o criador quiser esse limite, e deixar a interpolação bloqueada até existirem atributos relevantes e limiares. Isso não revoga 031B.16. Adia a aplicação ao momento em que a conta for possível.

## 9. Riscos de exploração e de evolução

Não houve simulação nesta sessão.

- Pilotos e vários salários ficam fora do teto. A multa é 25% do que faltava, não 100%. Uma equipe com caixa, em especial a que começa com capital alto, pode tirar piloto de rival pagando um quarto do restante. Isso está na regra. O risco é de equilíbrio, não de texto contraditório. Sem fórmula de oferta, não dá para medir o estrago.
- Se a maior oferta ganhar sempre, o jogo desobedece 031B.17. Se usar os percentuais do LAB-004, obedece ao laboratório e não ao GDD. Os dois caminhos exploram o mercado de um jeito diferente. Nenhum está autorizado.
- O potencial mostrado pode errar até cinco pontos. Mostrar o potencial exato, ou a semente dele, permite contratar só quem vai chegar a 100. A interface não pode revelar o valor interno.
- O teto anual é por atributo. De 16 a 20 anos são 6 pontos em cada um dos 16, 96 pontos no ano, se todas as atividades existirem. 029D.09 diz que o ganho não é automático. 029D.21 limita a academia a três prioridades, não o profissional. Não há número de sessões de treino. Um botão que aplica o teto inteiro em todos os atributos transforma o limite em progresso grátis. A especificação precisa de custo de atividade antes de existir ganho.
- 031B.02 reduz a melhoria perto do potencial e não dá a curva. Copiar “ganho pedido pela fixture”, como o LAB-007 faz de propósito, não serve de produção.
- Se no futuro só reflexos e resistência caírem, os outros quatorze atributos não envelhecem. O piloto velho perde largada e fadiga estrutural e conserva ritmo, chuva e aprendizado. Pode ser o desejado. Não está escrito. O relatório do LAB-007 mostra, na hipótese, frenagem e feedback a subir enquanto reflexos caem. Isso não é balanceamento oficial.
- Aposentadoria sem curva deixa o piloto no grid para sempre, só com o declínio que vier a ser aprovado.
- Experiência de pista, adaptação e fadiga, se somadas ao atributo, duplicam efeito. Os laboratórios 008, 009 e 010 separam esses estados. A produção tem de manter a separação.
- Jovem a 15.000 por mês durante vários anos, com prioridade de contrato, é barato perto de um excepcional a 350.000. O equilíbrio depende do atributo que a categoria juvenil entrega. Essa entrega não tem fórmula. Não dá para afirmar que a academia quebra ou que é inútil.
- Engenheiro × 0,8 na transição, com arredondamento aberto, pode descer ou não um ponto conforme a convenção. É matéria da 0.4.0, e a dependência não deve escolher o arredondamento agora.

## 10. Oficial e hipótese de laboratório

| Laboratório | Pode informar a especificação | Não é regra |
| --- | --- | --- |
| LAB-006, PR #22 | Um comando de contrato falha sem mudar estado; livre, expiração, rescisão e transferência são atos distintos; a multa vai à equipe anterior na transferência | Meses inteiros, salário múltiplo de 4 centavos, `(salário / 4) × meses`, quadro e idades sintéticos. O relatório declara 241 asserções e caixa de fixture em 1.500.000 centavos. Não reexecutei |
| LAB-007, PR #24 | 16 atributos, teto etário, não passar do potencial, declínio no fechamento anual, potencial preservado no declínio | Só reflexos e resistência caem; a redução de 1 a 3 vem da fixture; pontos inteiros; sem aposentadoria. O próprio texto chama a seleção de hipótese |
| LAB-008, PR #25 | Experiência só de piloto, por circuito, com a fórmula já aprovada `base × (0,75 + 0,005 × aprendizado)`, teto 100 | Precisão em milésimos e a identidade do evento são hipótese técnica. Sem sessão oficial, não há ganho na 0.2.0 |
| LAB-009, PR #26 | Adaptação e conhecimento de acerto são estados separados do atributo | A fórmula de milésimos e a perda por peça são hipótese. Peça é 0.3.0 |
| LAB-010, PR #28 | Fadiga é curva à parte; penalidade temporária não muda atributo; alertas de referência 60 e 80 coincidem com 031B.23 | Coeficientes por metro e por segundo de descanso são hipótese. Corrida é 0.4.0 |

Nenhum desses PRs está autorizado a merge. O PR #52 diz isso de novo.

## 11. Decisões pendentes e alternativas

Alternativas não adotadas.

| ID | Pendência | Alternativas fundamentadas |
| --- | --- | --- |
| P-A | Mês parcial e centavo | A com o calendário simulado, ou B por dia inteiro. R1 truncar, ou R2 meio centavo para fora. A é a que cabe em Q05 e em 031A.21. C está fora porque ignora o mês parcial |
| P-B | Lista do declínio | Manter a lista vazia até o criador a escrever. Ou fechar Q06 nos dois nomes, registrando que o GDD não os isolava. Não há terceiro nome com a palavra “físico” na lista de 16. Incluir frenagem ou concentração seria invenção |
| P-C | Faixa salarial | Não classificar na 0.2.0: a oferta traz o salário. Ou, depois, interpolar quando existirem atributos e limiares, como 031B.16 pede. Não usar média dos 16 nem os percentuais dos laboratórios |
| P-D | Aceitação da oferta | Não gerar oferta até haver pesos aprovados. Ou o criador aprova pesos de salário, duração e reputação. 031B.17 impede “sempre a maior” |
| P-E | Um vínculo só | Escrever o invariante na especificação, porque transferência e setor único já o exigem na prática. Não é parâmetro novo de dinheiro |
| P-F | Produtividade do treino | Não aplicar ganho sem atividade que consuma tempo do calendário e respeite o teto anual. A curva perto do potencial continua delegada |
| P-G | Aposentadoria | Sem fórmula, o evento não dispara. Não copiar uma probabilidade |
| P-H | Atributos do funcionário | Continuar sem lista. Generalista e especialista não bastam para salário nem para o × 0,8 |
| P-I | Prioridade do jovem e base dos 150% | Tratar as mensalidades pagas como o único acumulado já quantificado. O que mais entra no “investimento acumulado” precisa de frase do criador. A prioridade não deve virar contratação obrigatória sem essa frase |
| P-J | Bônus de corrida na 0.2.0 | Deixar dormente, pelo mesmo motivo de Q03. Não pagar pole, vitória ou título com resultado fictício |

## 12. Aceite e cenários

Proposta de teste. Não executada. Onde a decisão falta, o teste é bloqueado, não aprovado por omissão.

| ID | Cenário | Aceite |
| --- | --- | --- |
| T01 | Contratar acima da vaga do nível | Recusa. Quadro, caixa e contrato iguais ao estado anterior |
| T02 | Dois titulares, um reserva, e uma quarta vaga de piloto | A quarta é recusada |
| T03 | Livre e, em outro caso, piloto de rival | Livre não gera taxa. O rival debita 25% e credita a equipe anterior, no caso de meses inteiros |
| T04 | Mês parcial | Bloqueado até P-A ser aprovada. Não usar a fórmula do LAB-006 como coringa |
| T05 | Oferta com salário escrito, sem classificador | O contrato guarda esse salário. Nenhum atributo é convertido em faixa |
| T06 | Ganho que estoura o teto etário ou o potencial | O excedente não entra. O ano seguinte não herda sobra |
| T07 | Fechamento aos 33 sem lista física aprovada | Nenhum atributo cai. Não aplicar reflexos e resistência por conta própria |
| T08 | Potencial apresentado | A diferença para o valor interno não passa de cinco pontos, e o valor interno não aparece no estado de leitura |
| T09 | Jovens | No máximo um por nível e quatro no total. Aos 24 o financiamento cessa. Menor de 18 não assina vaga principal |
| T10 | Mesma operação no jogador e no adversário | O mesmo delta de vínculo, caixa e vaga |
| T11 | Bônus de vitória sem resultado oficial | Recusado. Reputação de vitória, pódio e título também não sobe |
| T12 | Experiência, adaptação e fadiga | Não alteram os 16 atributos neste recorte |

## Achados

| ID | Pri. | Evidência | Esperado × observado | Confiança |
|---|---|---|---|---|
| H01 | P1 | 029D.12–13, pendência de 029D, Q06, LAB-007 | A lista física elegível deveria estar no GDD para Q06 ser confirmação. O GDD não a tem. O laboratório avisa que o par é hipótese | Alta |
| H02 | P1 | 029B.19, 031B.16, pendência de 016 e de 029D | Daria para classificar a faixa pelo atributo. Não há atributo de funcionário nem limiar de piloto | Alta |
| H03 | P1 | Q05 e o limite do PR #52; relatório do LAB-006 | Mês parcial está aprovado. A conta do laboratório é mês inteiro. Usá-la cumpre o laboratório e falha Q05 | Alta |
| H04 | P2 | 031B.17 e LAB-004 | A pessoa não aceita só a maior oferta. Não há peso oficial. O laboratório tem percentuais próprios | Alta |
| H05 | P2 | 029D.09–10, 031B.02 e 031B.15 | O ganho é limitado e não é automático. A produtividade não tem equação. Um comando que aplica o teto anual inteiro seria exploração | Alta para a lacuna |
| H06 | P2 | 017.25, 029D.20 e 029D.22 | Custo, idade e 150% existem. A prioridade contratual e o que entra no investimento acumulado, além da mensalidade, não têm algoritmo | Alta |
| H07 | P3 | 016.20, 029D.07 e LAB-006 | Dois vínculos ao mesmo tempo não cabem na transferência, mas o GDD não escreve o invariante | Média. É leitura do conjunto, não um ID numerado |

Nenhum P0. Não há módulo de pessoas na `main`. O risco é implementar cedo demais, não um save já corrompido.

## Limitações

Não reexecutei os cinco laboratórios nem o CI. Não li de novo o motor de corrida além das remissões de substituição, fadiga e largada. Não abri o código em `tests/experiments/`. Os resultados numéricos do LAB-007 são os da tabela do relatório, não uma corrida minha. PRs #51, #52 e #54 foram lidos; #52 e #54 não estão mergeados. Nenhuma alternativa da seção 7 ou da seção 11 foi aplicada a documento do repositório.

## Próximos passos sugeridos

1. Não implementar contratação nem envelhecimento, e não mergear LAB-006 a LAB-010.
2. O criador decide P-B por escrito se quiser destravar Q06. Sem essa frase, a lista continua aberta.
3. Especificação da 0.2.0, se Q07 for usada, só com salário vindo da oferta, rescisão parcial bloqueada, declínio bloqueado e mercado sem probabilidade de laboratório.
4. Deixar experiência de pista, adaptação e fadiga fora do código de pessoas desta versão.

**CONTINUAR NO CHAT ATUAL** para esclarecer este parecer. **NOVO CHAT** para outra auditoria.
