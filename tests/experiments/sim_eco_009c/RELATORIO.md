# SIM-ECO-009C · origem da perda e teste da correção

**A perda de presença vem principalmente de usar a curva de 90 dias de A2 como compromisso anual.** Manter a curva para avaliar liquidez e preservar a previsão anual com reposição por desgaste recuperou presença no pacote testado. Recomendo manter a separação no próximo experimento e **não promover o pacote completo para produção**. A correção superou A0 em presença nas oito sementes, mas teve mais insolvências em sete delas.

## Desenho e resultado

Base 82d2aa7 do #120. Oito sementes pareadas, 530001 a 530008, com 42 equipes e 100 anos por mundo. São 40 execuções novas (A0, A2, A3, A4 e FIX) e 24 referências da 009B (A, F e C). A0 é a comparação solicitada. A mantém dois reservas como em C e serve para isolar o efeito de cada mecanismo sem mudar a folha simultaneamente.

| Braço | M1 equipe | M1 vaga | M2 fabricação | Perdas após início¹ | Insolvências² | Anos fora de M3 | Mundos que passam M3 |
|---|---:|---:|---:|---:|---:|---:|---:|
| A0 · um reserva | 94,04% | 90,66% | 46,83% | 272.564 | 904 | 2 | 6/8 |
| A · dois reservas | 93,98% | 90,58% | 46,78% | 274.647 | 913 | 4 | 6/8 |
| A2 · curva como compromisso | 86,15% | 80,52% | 51,16% | 620.733 | 2.189 | 95 | 0/8 |
| A3 · faixa de risco | 94,06% | 90,63% | 48,29% | 275.769 | 1.057 | 3 | 6/8 |
| A4 · dívida logística | 93,98% | 90,58% | 46,78% | 274.647 | 913 | 4 | 6/8 |
| F · A2–A4 | 86,63% | 81,10% | 51,91% | 607.602 | 2.117 | 95 | 0/8 |
| C · financeiro anterior | 85,11% | 79,77% | 51,42% | 566.639 | 2.468 | 145 | 0/8 |
| **FIX · correção** | **95,44%** | **94,13%** | **71,29%** | **101.725** | **1.014** | **4** | **4/8** |

¹ Sessões de vaga perdidas após iniciar o GP, ponderadas por sessões restantes. Cada braço tem 6.451.200 sessões de vaga e 3.225.600 sessões de equipe pelo máximo dos carros. M2 é a média das frações de unidades fabricadas sobre unidades obtidas por mundo.

² Equipes-ano insolventes em 33.600 por braço. M3 exige menos de 10% das 42 equipes em cada um dos 100 anos de cada mundo. Cinco ou mais casos no ano reprovam o mundo. Nenhum braço atingiu simultaneamente M1 de 99%, M2 de 50% e M3.

## O que cada mecanismo fez

- **A2** reduziu M1 por vaga entre 9,43 e 10,62 pontos percentuais contra A em cada semente. Contra A0, foram 348.169 sessões adicionais perdidas após início e 1.285 insolvências adicionais. A curva substituiu o planejamento do restante do ano, retirando da previsão o custo de reposição por quilometragem. O mínimo de execução continuou protegendo compromissos mais longos. A2 sozinho reproduziu a deterioração de F.
- **A3** usou a mesma curva para informar o risco, mantendo o compromisso anual. M1 por vaga ficou 0,03 ponto abaixo de A0, com 153 insolvências adicionais. Frente a A houve de 3 a 34 insolvências extras por semente. A3 merece revisão financeira mesmo sem uma perda comparável de presença.
- **A4** repetiu A nos 33.600 registros anuais, em todos os campos comuns, e nos demais arquivos de resultados. Houve 16.952 avaliações no marco de 2,8 GPs. Os três contadores adicionais alteraram o arquivo anual e seu manifesto. Os marcos foram atingidos, mas não mudaram os resultados neste controle com abatimento automático. Isso não exclui interações com outros mecanismos.

## Correção testada

FIX conserva o corte por caixa antes do despacho, a proteção integral de pneus líquida das sobras por carro e composto, A3, A4, A7 e as regras de crédito de C. A curva de até 90 dias informa o risco. O orçamento anual inclui salários, manutenção, parcelas, operação e desgaste dos dois carros a 990 km por GP. A proteção integral substitui a D43 e seu complemento, sem somar a curva curta ao compromisso.

Antes da fila opcional, o motor verifica as peças que não suportariam os próximos dois GPs, respeitando as datas de chegada, o saldo de desgaste, o mínimo operacional, o teto, os materiais e a capacidade instalada. A produção prioritária usa fábrica própria, sem nova linha de crédito. O [método](README.md) detalha esta escolha experimental.

**Contra A0**

- O ganho médio de presença foi de 1,39 ponto por equipe e 3,46 pontos por vaga. O ganho por vaga variou de 3,19 a 3,72 pontos nas oito sementes. Foram recuperadas 223.507 sessões de vaga no total, das quais 170.839 após o início do GP, redução de 62,68% nessa parcela.
- A participação dos empréstimos nas entradas caiu de 8,96% para 7,20% e diminuiu nas oito sementes. O limite ordinário continuou em 30% da garantia. O crédito efetivamente tomado não é a capacidade autorizada.
- Houve 110 insolvências extras. Os mundos 530001, 530003, 530005 e 530006 falharam em M3 uma vez cada. O pico chegou a 6/42 em FIX e a 5/42 em A0.

**Contra C**

- A perda por caixa no mesmo estágio de corte caiu de 476.848 para 149.656 sessões (−68,62%). Em A0, 125.044 foram perdidas exclusivamente por caixa na compra posterior ao despacho. Esses estágios não são diretamente equivalentes.
- As perdas após início caíram de 566.639 para 101.725 sessões. As insolvências caíram de 2.468 para 1.014 e os anos fora da meta de 145 para 4.

## Limites e recomendação

Foram registradas 2.665.645 fabricações prioritárias. **Nenhuma foi autorizada com o congelamento já ativo.** A proteção atuou antes da restrição. O teste unitário mostra a possibilidade de usar a provisão durante o congelamento quando ainda há margem, mas não houve esse caso nos mundos simulados. Não se deve atribuir a recuperação a uma exceção acionada durante a crise.

FIX combina a separação dos horizontes com a prioridade de reposição. O aumento de M2 reflete também a escolha de fabricar internamente as peças protegidas. A matriz não mede a contribuição individual dessas duas mudanças. O próximo teste recomendado é manter o compromisso anual e o corte, variar apenas a prioridade de fabricação e medir as insolvências por semente, com atenção a A3. O objetivo é preservar os ganhos de presença sem ultrapassar as 904 insolvências de A0 e sem aumentar o crédito. A referência de 904 é um critério proposto para o próximo experimento, não substitui a meta M3.

## Conferência

As oito repetições de A0 reproduziram os arquivos da 009 byte a byte antes da inclusão da observação adicional. Os quatro testes de isolamento e fronteira passaram. Foram verificados os 744 hashes dos arquivos novos e as conciliações de caixa, teto, crédito, frete e presença. Os arquivos brutos permanecem fora do Git.

[Resumo](tabelas/resumo.csv) · [Mundos](tabelas/mundos.csv) · [Pares](tabelas/pares.csv) · [Diagnóstico](tabelas/diagnostico.csv) · [Curvas](tabelas/curvas.csv) · [Gatilhos A4](tabelas/gatilhos_A4.csv) · [Hashes](tabelas/SHA256SUMS)
