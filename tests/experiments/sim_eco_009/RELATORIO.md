# SIM-ECO-009 · FEM-CDX

**Nenhum braço atende às três metas.** A0 teve a maior presença e o menor total de insolvências. C atingiu a meta de fabricação própria, mas perdeu presença e teve 2.468 insolvências. A queda do número total de aquisições explica por que a fração fabricada em C cresceu mesmo com menos unidades fabricadas.

Não recomendo promover os parâmetros para produção. A execução da matriz terminou. A comprovação da IA-001 §9 é parcial, com as lacunas discriminadas em [Alcance da prova](LIMITES.md).

## Matriz e resultados

As sementes 530001 a 530008 são pareadas entre braços. Cada braço cobre 33.600 equipes-ano em 800 temporadas-mundo, com 42 equipes e 100 anos por mundo. Os 8 mundos H foram recuperados do #111 sem imputação de sessões por vaga. Os 40 mundos novos foram executados em processos independentes. Cinco repetições ficam fora das médias.

| Braço | M1 equipe | M1 vaga | M2 médio | Pico M3 | Anos fora / 800 | Mundos aprovados em M3 / 8 | Insolvências | Multa / entradas |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| H | 93,344% | indisponível | 47,018% | 14,29% | 16 | 2 | 1.154 | 10,00% |
| A0 | 94,043% | 90,663% | 46,825% | 11,90% | 2 | 6 | 904 | 8,89% |
| A | 93,979% | 90,583% | 46,779% | 11,90% | 4 | 6 | 913 | 8,77% |
| C | 85,108% | 79,774% | 51,419% | 23,81% | 145 | 0 | 2.468 | 8,20% |
| D | 93,872% | 90,468% | 47,175% | 11,90% | 4 | 5 | 946 | 8,89% |
| E | 89,404% | 84,904% | 46,181% | 21,43% | 122 | 0 | 2.300 | 9,12% |

M1 exige 99% por equipe e por vaga. Em cada mundo são 403.200 sessões da equipe pelo máximo das vagas e 806.400 sessões de vaga contando as vazias. M2 exige pelo menos 50% das unidades adquiridas. A tabela segue o #111 e usa a média dos oito quocientes. O quociente dos totais em C é 51,415%. M3 exige menos de 10% das 42 equipes insolventes em cada temporada de cada mundo. Com cinco ou mais casos no ano, o mundo falha. Multa é a média por mundo da multa integral gerada sobre a entrada nominal, incluindo crédito e excluindo abertura.

## Comparações

- **A0 contra H.** A limitação da multa reduziu o total de insolvências em 250 e as temporadas fora de M3 em 14. A presença de equipe aumentou 0,699 ponto percentual. As duas exceções de M3 ficaram em 530007 e 530008.
- **A contra A0.** Com dois reservas, as sessões de vaga perdidas por falta de piloto caíram de 9.796 para 5.376. A presença de vaga agregada caiu 0,081 ponto percentual. O ganho na escalação não compensou o conjunto das outras causas.
- **C contra A.** As unidades fabricadas caíram de 2.060.117 para 1.898.116 e as obtidas de 4.403.901 para 3.691.727. Em C, 476.848 sessões de vaga foram perdidas no corte por caixa e 566.639 por interrupção em sessão. O corte precede o despacho em C/E. A classificação de pneus após o transporte nos braços legados impede uma equivalência direta de estágio.
- **D contra A.** A fração fabricada cresceu 0,396 ponto percentual. Houve 33 insolvências a mais e a presença por vaga caiu 0,115 ponto percentual.
- **E contra C e D.** E recuperou 5,13 pontos percentuais de presença por vaga em relação a C, mas ficou 5,56 pontos abaixo de D. Não há braço com os dois pacotes sem A8/A10/A11 para isolar o efeito desses mecanismos.

O desvio padrão médio dos pontos por categoria e ano foi 50,58 em A, 52,45 em C, 50,76 em D e 53,04 em E. Em E, a Formadora teve 86,48% de presença por vaga e 5,39% de insolvência por equipe-ano. A Equilibrada teve 82,45% e 8,23%. Perfis podem mudar no encerramento. A comparação é descritiva.

## Versões e evidências

O [pré-registro](README.md) foi publicado no PR antes dos mundos novos, em e9496f0. Base histórica 2513a21 do #111 com P0-1, P0-2 e P1-1, especificação adba8b9 e GDD do #118 em 6bacf73. As políticas e o executor estão em 217813d. O segundo reserva usa IDs separados para preservar os demais indivíduos da abertura. A exploração inicial com IDs deslocados foi descartada.

Em todos os mundos, Bronze +50% em TV e patrocínio. A0 a E usam multa de até 50%. H mantém D24. O motor já trazia patrocínio por categoria, marketing fora do teto, capital inicial Bronze com US$ 5 milhões adicionais e teto inicial de US$ 27 milhões. O bônus permanece no capital inicial, fora das entradas operacionais. A sobra D32 permanece por carro e composto. A0/A/D conservam D43 de 50%. C/E projetam a demanda financeira remanescente líquida das sobras. Na compra real permanece o mínimo de sete secos e oito molhados por piloto e GP do #111.

- [Indicadores e competitividade](tabelas/resumo.csv), [48 mundos](tabelas/mundos.csv) e [diferenças pareadas](tabelas/pares.csv).
- [Perfis ponderados](tabelas/perfis_resumo.csv), [perfis por semente](tabelas/perfis.csv), [faltas por estágio e motivo](tabelas/faltas_resumo.csv) e [faltas por semente](tabelas/faltas.csv).
- [Conciliação](tabelas/conciliacao.csv) dos 40 mundos novos e [repetições](tabelas/repeticoes.csv) de 530001. As cinco repetições coincidiram byte a byte. Foram recalculados os mínimos de 305.085 curvas em C e 298.094 em E na amostra.
- [Hashes dos mundos](tabelas/SHA256SUMS) e [das trilhas de repetição](tabelas/TRACES.sha256). Os 711 arquivos foram conferidos localmente. Os dados brutos são reproduzíveis pelo roteiro do README e ficam fora do Git.
