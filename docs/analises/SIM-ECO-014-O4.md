# SIM-ECO-014-O4 — Caixa livre na abertura da carreira

**24/12/2026 · FEM-CCD · documental** · Responde à observação O4 do parecer AUD-DEV-014 ([PR nº 139](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/139)) e serve de insumo à rev. 1.2 da DEV-014. Não altera regra, parâmetro nem código. Valores em US$.

## 1. Resposta

**Com a equipe mínima, o caixa livre não fica negativo em nenhum mês, com nenhum dos três investidores.** O receio da O4 não se confirma nesse caso.

| Investidor | Caixa após instalações | Livre na abertura, sem receitas | Livre em 31/12, sem receitas | Livre em 31/12, com receitas de referência |
| --- | ---: | ---: | ---: | ---: |
| Conservador | 8.600.000 | **7.238.000** | 7.238.000 | 15.838.000 |
| Moderado | 13.600.000 | **12.238.000** | 12.238.000 | 20.838.000 |
| Competitivo | 18.600.000 | **17.238.000** | 17.238.000 | 25.838.000 |

- **Quanto sobra para gastar:** o valor em negrito, já no primeiro dia e sem contar receita.
- **Em que mês ficaria negativo:** se ficar, é **no ato da contratação**, e não ao longo do ano. Pagar uma obrigação reduz o caixa e a reserva no mesmo valor; por isso, sem receita nem gasto novo, o caixa livre é constante.
- **Só uma folha muito cara o torna negativo.** No Conservador, a partir de 688.667 por mês, oito vezes a folha mínima (§4).

## 2. Premissas

**Dos catálogos v2 e do GDD**
- Capital de 10, 15 e 20 milhões. Ambicioso e Elite exigem reputação 30 e 50; a inicial é 10.
- Quatro instalações obrigatórias no nível 1: 1.400.000 de construção e 28.000 por mês de manutenção.
- Receitas de referência: transmissão de 2.000.000, integral em 1º de janeiro; sete patrocínios somando 6.600.000 por ano, aqui em 12 parcelas de 550.000.
- Teto anual de 25.000.000.

**Equipe mínima (hipótese desta análise).** Nenhuma fonte normativa define o quadro mínimo.

| Função | Qtd. | Salário mensal | Total mensal | Base da quantidade |
| --- | ---: | ---: | ---: | --- |
| Piloto titular, Iniciante | 2 | 10.000 | 20.000 | GDD §12.2 (90.3) |
| Piloto reserva, 40% | 2 | 4.000 | 8.000 | GDD §12.2 (90.3) |
| Mecânico | 12 | 2.500 | 30.000 | GDD §12.2B |
| Engenheiro de corrida | 2 | 5.000 | 10.000 | Um por carro (ECO-003-D18, experimental) |
| Técnico de fabricação | 3 | 2.500 | 7.500 | Capacidade da fábrica nível 1 |
| Administrativo | 2 | 2.000 | 4.000 | Sede nível 1 tem 4 vagas; divisão 2 + 2 suposta |
| Comercial | 2 | 3.000 | 6.000 | Idem |
| **Folha** | | | **85.500** | 1.026.000 por ano |

Sem engenheiro de projeto, porque não há centro de pesquisa entre as instalações mínimas.

**Cálculo**
- Caixa livre = caixa − obrigações em aberto até 31/12 (DP-01, com a vencida incluída, como propõe o B1).
- Contratação em 1º de janeiro, antes do primeiro pagamento. Folha e manutenção no dia 1, 12 parcelas de cada, todas registradas na abertura (A11). A data da manutenção é suposta.
- Ordem do dia: receita, folha, manutenção (DEV-013 §4.5).
- Obrigações na abertura: 1.026.000 + 336.000 = **1.362.000**.

## 3. Ao longo da temporada

Conservador, depois dos vencimentos do dia 1. Para o Moderado, somar 5.000.000 a cada valor; para o Competitivo, 10.000.000.

| Mês | Caixa, sem receitas | Livre, sem receitas | Caixa, com receitas | Livre, com receitas |
| --- | ---: | ---: | ---: | ---: |
| Jan | 8.486.500 | 7.238.000 | 11.036.500 | 9.788.000 |
| Fev | 8.373.000 | 7.238.000 | 11.473.000 | 10.338.000 |
| Mar | 8.259.500 | 7.238.000 | 11.909.500 | 10.888.000 |
| Abr | 8.146.000 | 7.238.000 | 12.346.000 | 11.438.000 |
| Mai | 8.032.500 | 7.238.000 | 12.782.500 | 11.988.000 |
| Jun | 7.919.000 | 7.238.000 | 13.219.000 | 12.538.000 |
| Jul | 7.805.500 | 7.238.000 | 13.655.500 | 13.088.000 |
| Ago | 7.692.000 | 7.238.000 | 14.092.000 | 13.638.000 |
| Set | 7.578.500 | 7.238.000 | 14.528.500 | 14.188.000 |
| Out | 7.465.000 | 7.238.000 | 14.965.000 | 14.738.000 |
| Nov | 7.351.500 | 7.238.000 | 15.401.500 | 15.288.000 |
| Dez | 7.238.000 | 7.238.000 | 15.838.000 | 15.838.000 |

No cenário com receitas, cada uma só conta **quando entra**, como manda a DP-01. Se a regra contasse desde a abertura a receita garantida futura, o livre já começaria em 15.838.000.

**O teto não limita:** a folha dentro do teto soma 570.000 por ano e deixa margem de 24.430.000. O limite efetivo é o caixa.

### Se as premissas mudarem (Conservador)

| Variação | Caixa livre |
| --- | ---: |
| Patrocínio × 0,80, multiplicador da reputação 10 | 14.518.000 em 31/12 |
| Só transmissão, nenhum patrocínio assinado | 9.238.000 em 31/12 |
| Patrocínio anual, pago em 1º de janeiro | 15.838.000 já em janeiro |
| 6 mecânicos (vagas da garagem nível 1) em vez de 12 | 7.418.000 na abertura |
| Folha paga no mês seguinte: 11 parcelas até 31/12 | 7.323.500 na abertura |

Na última linha, os 85.500 de dezembro vencem em 1º de janeiro seguinte e ficam **fora** da reserva da DP-01.

## 4. Quando fica negativo

Folha mensal que zera o caixa livre na abertura, já descontada a manutenção: **688.667** (Conservador), **1.105.333** (Moderado) e **1.522.000** (Competitivo).

Mesmas quantidades da equipe mínima, com profissionais mais caros. Livre na abertura:

| Funcionários e pilotos | Folha mensal | Conservador | Moderado | Competitivo |
| --- | ---: | ---: | ---: | ---: |
| Intermediários, Experiente | 304.000 | 4.616.000 | 9.616.000 | 14.616.000 |
| Especialistas, Experiente | 454.000 | 2.816.000 | 7.816.000 | 12.816.000 |
| Especialistas, Elite | 706.000 | **−208.000** | 4.792.000 | 9.792.000 |
| Especialistas, Excepcional | 1.266.000 | **−6.928.000** | **−1.928.000** | 3.072.000 |

São testes de limite: esta análise não verificou se tais profissionais aceitariam uma equipe de reputação 10.

- **Especialistas e Elite, Conservador:** sem receitas, o livre fica negativo o ano todo e a folha de **dezembro** vence sem caixa. Com as receitas de referência, volta a positivo já em 1º de janeiro.
- **Especialistas e Excepcional, Conservador:** sem receitas, a folha de **julho** vence sem caixa. Com as receitas, nada vence, mas o livre só fica positivo em **setembro**.
- **Especialistas e Excepcional, Moderado:** sem receitas, a folha de **novembro** vence sem caixa. Com as receitas, volta a positivo em 1º de janeiro.

## 5. O que o resultado não cobre

O saldo não é lucro da temporada. Faltam os custos de corrida e do carro, que não entram na 0.2.0. Ordem de grandeza na Empire Bronze, por ano:

| Custo | Valor |
| --- | ---: |
| Dois carros por compra externa (GDD-MESTRE, valor de referência) | 3.120.000 |
| Marketing nível 1 (5% do teto) | 1.250.000 |
| Transportadora E1 (3% do teto, experimental) | 750.000 |
| Pneus, compra mínima para dois carros em 24 GPs | 894.100 a 1.945.200 |
| **Total** | **6.014.100 a 7.065.200** |

Nos pneus, o menor valor supõe comprar jogos de chuva uma única vez; o maior, repor tudo a cada GP. Reservado o ano inteiro sem receita, o Conservador ficaria com apenas **172.800 a 1.223.900** livres. Convém repetir a conta antes da 0.4.0. Também ficam fora combustível, reparos, projetos, testes, bônus de pilotos e prêmios.

A decisão do GDD §12.2B (bônus de 5 milhões, capital de giro de 2 milhões e teto de 27 milhões na primeira temporada) ainda não está na criação da carreira e **não foi contada**. Os dois aportes somariam 7.000.000 a cada caixa livre.

## 6. Para a rev. 1.2 da DEV-014

1. **DP-01 e A11 podem conviver.** Com a equipe mínima, reservar o ano inteiro não bloqueia a abertura. Não é preciso contar receita futura no caixa livre.
2. **Trava ao assumir o compromisso: aprovada pelo criador em 24/12/2026.** A §4.5 diz que o caixa não é testado no registro da obrigação. Uma contratação pode, portanto, deixar o livre negativo, como na §4. Decisão: recusar o compromisso **voluntário** cujo total até 31/12 exceda o caixa livre, conforme a 031A.02, e manter sem recusa o obrigatório (B5). A rev. 1.2 deve ajustar a §4.5. A consequência é que a contratação cara só passa depois de a receita entrar.
3. **`can_charge` deve responder pelo total até 31/12**, e não pela primeira parcela, para a prévia de contratação.
4. **Definir caixa livre negativo.** Ele ainda pode ocorrer por obrigação obrigatória: não é insolvência (031A.07), só bloqueia gasto novo. Convém incluir um teste.
5. **Fixar se a folha paga o mês corrente ou o anterior.** Isso muda de 12 para 11 as parcelas reservadas e deixa dezembro para a temporada seguinte.

## 7. Método e revisão

- Script Python descartável, fora do repositório, lendo `data/catalogs/v2/` da `main` `75f3831`, em centavos inteiros. A simulação mês a mês confere, em todos os casos, com a conta fechada: caixa inicial + receitas − folha − manutenção. Não roda o jogo: a DEV-014 ainda não está implementada.
- DEV-014 lida na rev. 1.1 (`4531661`).
- **Revisão complementar:** documental. `code-review` não aplicado, por não haver alteração de código. Pacote CCGS 1.3.0 não lido nesta sessão.
