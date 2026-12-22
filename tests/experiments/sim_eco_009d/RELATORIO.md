# SIM-ECO-009D · Prioridade de fabricação e A3

**Recomendação experimental — manter a prioridade da FIX e levar SEL a uma validação independente.** SEL reduz as insolvências de 1.014 para 827, 77 abaixo de A0. Conserva 209.579 das 223.507 sessões de vaga adicionais da FIX frente a A0 (93,8%). Nenhuma variante igualou a presença média da FIX com até 904 insolvências.

Base 77d0db3. Oito sementes pareadas, 530001 a 530008, 42 equipes e 100 anos. São 24 mundos novos e 16 referências da 009C. [Desenho, parâmetros e reprodução](README.md).

| Braço | M1 equipe | M1 vaga | M2 fabricação | Insolvências | Anos fora | Mundos M3 | Crédito / entradas |
|---|---:|---:|---:|---:|---:|---:|---:|
| A0 | 94,04% | 90,66% | 46,82% | 904 | 2 | 6/8 | 8,96% |
| FIX | 95,44% | 94,13% | 71,29% | 1.014 | 4 | 4/8 | 7,20% |
| SEM | 94,44% | 91,14% | 48,57% | 1.057 | 6 | 3/8 | 7,93% |
| REV | 94,85% | 93,53% | 71,56% | 794 | 3 | 5/8 | 7,02% |
| SEL | 95,22% | 93,91% | 71,25% | 827 | 2 | 6/8 | 6,89% |

Insolvências contam equipes-ano em 33.600 por braço. M3 exige menos de 10% de insolventes em cada ano de cada mundo. Cinco ou mais casos em 42 equipes reprovam o ano. Nenhum braço atingiu em conjunto M1 de 99%, M2 de 50% e M3. M2 e crédito são médias das razões por mundo.

## Efeito da prioridade

Com a mesma A3, acrescentar a prioridade (FIX menos SEM) recuperou 192.893 sessões de vaga, ou 2,99 pontos. O ganho ocorreu nas oito sementes, entre 2,62 e 3,50 pontos. As perdas após início caíram de 251.818 para 101.725 e as de caixa no corte de 188.784 para 149.656. As insolvências diminuíram em cinco sementes e aumentaram em três, com saldo de −43. Retirar a prioridade agrava o excesso frente a A0 de 110 para 153. O ensaio não atribui todo esse excesso à A3, pois SEM e A0 também diferem em outras regras.

## Revisão da A3

Com a prioridade mantida, REV veta o orçamento de obras quando folha, manutenção e parcelas anualizadas excedem 60% da garantia. Reduz as insolvências nas oito sementes contra FIX, sem superar A0 em nenhuma. Perde 38.288 sessões de vaga contra FIX (−0,59 ponto). É a alternativa se o critério for nunca superar A0 por semente.

SEL restringe as opções nesse patamar a fábrica e almoxarifado, respeitando o orçamento permitido. Frente a REV recupera 24.360 sessões ao custo de 33 insolvências. Frente a FIX reduz as insolvências nas oito sementes e perde 13.928 sessões (−0,22 ponto). A semente 530008 responde por 7.725 delas. As perdas de caixa no corte caem para 127.744 e as após início para 100.829. Outras causas de ausência compensam esses ganhos. O crédito autorizado não mudou.

| Semente | A0 | FIX | SEM | REV | SEL | Presença por vaga SEL − FIX (pontos) |
|---|---:|---:|---:|---:|---:|---:|
| 530001 | 120 | 124 | 127 | 95 | 100 | +0,062 |
| 530002 | 114 | 133 | 145 | 97 | 107 | -0,085 |
| 530003 | 108 | 125 | 142 | 90 | 112 | -0,069 |
| 530004 | 119 | 138 | 137 | 107 | 105 | -0,358 |
| 530005 | 114 | 124 | 127 | 102 | 100 | +0,020 |
| 530006 | 107 | 130 | 127 | 92 | 107 | +0,002 |
| 530007 | 110 | 130 | 119 | 110 | 98 | -0,342 |
| 530008 | 112 | 110 | 133 | 101 | 98 | -0,958 |

As cinco colunas centrais contam insolvências. SEL excede A0 em quatro casos na 530003 e empata na 530006. Falha em M3 uma vez na 530002 e uma na 530003, com pico de 5/42. O saldo favorável concentra-se em Bronze (368 contra 506 de A0). Prata sobe de 313 para 372 e Ouro de 85 para 87. Frente a FIX, SEL reduz o gasto agregado em obras em 15,2% e em manutenção em 4,4%.

O limite de 60% é uma hipótese experimental. SEL foi escolhido após observar parte dos resultados de REV. Recomendo confirmar em sementes novas e investigar Prata e a perda na 530008 antes de propor alteração de produção.

## Verificação

Foram conferidos os hashes de A0 e FIX da 009C e os 456 arquivos novos, com conciliação de presença, fabricação prioritária, teto, caixa, frete e crédito. Os testes de fronteira e seleção passaram.

[Resumo](tabelas/resumo.csv) · [Mundos](tabelas/mundos.csv) · [Pares](tabelas/pares.csv) · [Custos por categoria](tabelas/custos.csv) · [Hashes](tabelas/SHA256SUMS)
