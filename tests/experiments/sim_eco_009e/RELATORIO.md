# SIM-ECO-009E · Validação independente da SEL

**Confirmação no agregado, com duas exceções por semente.** Em oito mundos novos a SEL superou a presença da A0 por equipe e por vaga em todos. Reduziu as insolvências de 926 para 856 no total (−70, ou −7,56%). O critério conjunto passou em seis dos oito pares. Na 530103 e na 530106, houve mais insolvências que na A0.

Recomendo manter SEL como candidata experimental preferida à FIX e investigar a Prata antes de propor uso em produção. Se o requisito for nenhuma piora por semente, a SEL ainda não atende. Não houve nova calibração.

## Comparação

Base 9b86c10 do #120. Sementes 530101 a 530108, diferentes das 530001 a 530008 da série anterior. São 24 execuções novas, com 100 anos, 42 equipes e 6.451.200 sessões de vaga possíveis por braço. [Protocolo e reprodução](README.md).

| Braço | Presença por equipe | Presença por vaga | M2 | Insolvências | Anos fora de M3 | Mundos M3 | Crédito / entradas |
|---|---:|---:|---:|---:|---:|---:|---:|
| A0 | 94,12% | 90,77% | 46,85% | 926 | 5 | 4/8 | 8,90% |
| FIX | 95,44% | 94,12% | 71,39% | 1.060 | 7 | 3/8 | 7,33% |
| SEL | 95,22% | 93,94% | 71,11% | 856 | 3 | 6/8 | 6,90% |

Insolvências contam equipes-ano em 33.600 por braço. M3 exige menos de 10% de insolvências em cada ano. A SEL ultrapassou o limite nos anos 26 e 66 da 530105 (5/42 em ambos) e no ano 51 da 530107 (6/42). A diferença de insolvências acumuladas contra A0 e o pico anual de M3 respondem a perguntas distintas.

## Pares

As três colunas centrais contam insolvências. As diferenças de presença em pontos percentuais foram calculadas antes do arredondamento.

| Semente | A0 | FIX | SEL | SEL − A0 casos | SEL − A0 equipe (p.p.) | SEL − A0 vaga (p.p.) |
|---|---:|---:|---:|---:|---:|---:|
| 530101 | 121 | 129 | 112 | -9 | +0,816 | +2,803 |
| 530102 | 114 | 135 | 105 | -9 | +1,289 | +3,364 |
| 530103 | 107 | 136 | 112 | +5 | +1,406 | +3,585 |
| 530104 | 129 | 137 | 103 | -26 | +1,332 | +3,438 |
| 530105 | 124 | 135 | 105 | -19 | +1,323 | +3,401 |
| 530106 | 101 | 141 | 109 | +8 | +0,342 | +2,352 |
| 530107 | 116 | 118 | 102 | -14 | +1,065 | +3,199 |
| 530108 | 114 | 129 | 108 | -6 | +1,180 | +3,202 |

- **SEL contra A0.** Ganho de 1,09 ponto por equipe e 3,17 pontos por vaga, ou 204.376 sessões de vaga recuperadas. A presença por vaga melhorou de 2,35 a 3,59 pontos conforme a semente. Foram 99.681 sessões perdidas após início contra 270.529 na A0. O comparativo inclui as diferenças de política e de quadro entre os braços.
- **SEL contra FIX.** A regra seletiva manteve a prioridade de fabricação e reduziu as insolvências em todas as sementes (16 a 34 a menos por mundo, 204 no total). A presença média diminuiu 0,18 ponto por vaga, ou 11.562 sessões. Restaram 94,65% do ganho da FIX sobre A0. A participação de empréstimos nas entradas também caiu, sob os mesmos limites.
- **Categorias.** Frente à A0, Bronze passou de 520 para 387 casos, Prata de 305 para 373 e Ouro de 101 para 96. O aumento na Prata já aparecera na 009D. A própria FIX teve 382 casos na Prata. A seletividade reduziu nove desse total. O próximo diagnóstico deve separar os compromissos fixos e a liquidez da Prata nos três braços. Estes totais não identificam sozinhos a causa.

A 009D encontrou ganho de 3,25 pontos por vaga e 77 insolvências a menos frente à A0. A direção dos dois resultados se repetiu sem reutilizar as sementes. A amostra de oito pares não garante o mesmo resultado em todo mundo futuro. Nenhum braço satisfez simultaneamente M1 de 99%, M2 de 50% e M3 em todos os mundos.

Os testes de fronteira da revisão passaram. Conferidos os 448 hashes dos arquivos novos e as conciliações descritas no protocolo.

[Resumo](tabelas/resumo.csv) · [Mundos](tabelas/mundos.csv) · [Pares](tabelas/pares.csv) · [Categorias](tabelas/categorias.csv) · [Anos fora de M3](tabelas/fora_M3.csv) · [Hashes](tabelas/SHA256SUMS)
