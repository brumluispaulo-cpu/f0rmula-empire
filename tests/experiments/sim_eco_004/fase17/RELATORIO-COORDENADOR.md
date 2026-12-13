# FEM-CDX · SIM-ECO-004 · Piloto D57–D64

1. Continuação 17, autorização do criador em 13/12/2026 às 09h27 e 09h30, revisão 2.3.
2. Branch exp/sim-eco-004-cdx, [PR #100](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/100) em rascunho.
3. Código isolado em 875967874f6a80a1f59c2f31bcbdab75f793fa11, base 62e5b1b, dados até dbea3c9.
4. Dez mundos de portão repetidos byte a byte, 957/957 testes do contrato por braço e oito testes locais aprovados.
5. D26-A verde nos cinco braços. D26-B com falhas em todos. [CI por commit](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/100/checks).
6. Quatro braços F × oito sementes, 134.400 registros financeiros. R4 separado, duas sementes. C3 só foi lido.
7. F1 liderou a fabricação nos braços F com 23,43%, abaixo dos 39,34% de C3 nas oito sementes.
8. Os três principais desvios foram crise anual, baixa utilização da capacidade e menor confiabilidade média da fabricada frente à nova.
9. A comparação com R4 tem dois pares por braço. O C3 não tem as medições físicas completas da revisão atual.
10. Encaminhar os resultados ao criador. Sem calibração, merge, PDF ou autorização implícita de ampliação.

## Escala e validação

O [§22 da especificação](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/754bf163fc7045a4f9d256de2951d44a34e604b9/docs/coordenacao/sim-eco-004/ESPECIFICACAO.md) fixa **32 mundos ao todo** no texto da escala, apesar do título anterior. Os três documentos e dois catálogos passaram na conferência de [fontes](fontes.sha256). O Drive não continha ZIP pendente. Os 1.082 itens da consolidação anterior passaram no manifesto original. Nenhum arquivo anterior foi alterado.

V2, A0, 42 equipes, 100 anos por mundo. Os cenários R4 e F usam a infraestrutura econômica C3 com as mudanças de peças isoladas em src. R4 incorpora D57–D61. F1 acrescenta capacidade, F2 reserva, F3 planejamento diário e F123 as três regras. A0 permanece no campo braco do financeiro. O campo cenario distingue os braços.

O portão executou 530001 e 530002 em cada braço e repetiu cada par. A comparação incluiu os sete CSVs comprimidos e o manifesto de cada mundo. Os tempos ficaram fora das pastas comparadas. Foram 48 min 25 s de processamento dos pares. A estimativa para os doze pares adicionais foi de 58 min 38 s. O tempo observado foi de 60 min 28 s, somando o processo mais lento de cada par. Não se repetiram as oito observações F aprovadas na primeira passagem. Os únicos mundos adicionais foram 530003–530008 em F1, F2, F3 e F123. R4 só tem as duas sementes do portão.

Os verificadores incluíram caixa e continuidade, limites de contratos, idade, atributos, estoque e teto, decisão do jogador comparada à de uma equipe equivalente, instalação física, custos de fabricação, compras, testes e adaptadas. A suíte intacta do PR #99 em a2f28f5 verificou também D01–D25. Seu teste financeiro de bytes compara a exportação com uma projeção direta. A evidência independente do determinismo do simulador vem das dez reexecuções em [portao.log](portao.log). Os 32 mundos finais tiveram 4.200 chaves únicas por mundo e saldos reconciliados. [CSV financeiro](tabelas/financeiro32.csv) em centavos.

## Semáforo D26

Cada célula B conta mundos que cumpriram a meta. Verde significa todos, amarelo significa parte e vermelho significa nenhum. O critério A é obrigatório. O C3 usa o portão anterior. Oito mundos em cada coluna, exceto R4 com dois.

|Critério|C3|R4|F1|F2|F3|F123|
|---|---|---|---|---|---|---|
|A · integridade|🟢|🟢|🟢|🟢|🟢|🟢|
|Insolvência inicial <2%|🟢8|🟢2|🟢8|🟢8|🟢8|🟢8|
|Pequenas Bronze em crise até T5 ≤30%|🟢8|🟢2|🟢8|🟢8|🟢8|🟢8|
|Crise anual desde T5 ≤10%|🔴0|🔴0|🔴0|🔴0|🔴0|🔴0|
|Mediana Bronze ≥22 GPs|🟡7|🟢2|🟢8|🟢8|🟢8|🟢8|
|Bronze à Gold entre 25% e 70%|🟢8|🟢2|🟢8|🟡2|🟢8|🟡4|
|HHI Gold ≤0,25|🟢8|🟢2|🟢8|🟢8|🟢8|🟢8|
|Campeãs Gold ≥6|🟢8|🟢2|🟢8|🟢8|🟢8|🟢8|
|Concentração por perfil ≤40%|🟢8|🟢2|🟡7|🟡7|🟡7|🟢8|
|Contratações T5|🟢8|🟡1|🟡3|🟡7|🟡7|🟡4|
|Contratações T30|🟢8|🟢2|🟢8|🟢8|🟢8|🟢8|
|Contratações T100|🟢8|🟢2|🟢8|🟢8|🟢8|🟢8|
|Correlação idade × pontos cai à metade em B|🟡3|🟡1|🟡1|🟡1|🟡2|🟡6|
|Idem Silver|🔴0|🟡1|🟡4|🟡1|🟡2|🟡3|
|Idem Gold|🟡1|🔴0|🟡1|🟡2|🟡1|🟡4|

Contratações exigem pelo menos um funcionário e 0,3 piloto por equipe. Critérios por semente em [metas](tabelas/metas.csv), [saúde](tabelas/saude.csv) e [idade](tabelas/idade.csv).

## Produção, estoque e desempenho

Médias entre mundos. A fatia usa todas as unidades pedidas, incluindo motor, câmbio e ERS. A ociosidade pondera posições-dia. Atendimento é a fração dos dias por tipo e equipe com duas reservas utilizáveis. Não mede a presença simultânea do conjunto inteiro. O pico é a maior ocupação simultânea observada. Traço significa dado indisponível.

|Braço|Fabricadas|Compradas|Fatia|Ociosidade|Pico|Meta atendida|Obsoletas|Valor nominal perdido em US$ bi|
|---|---:|---:|---:|---:|---:|---:|---:|---:|
|C3|214.602|330.997|39,34%|—|—|—|—|—|
|R4|76.487|490.203|13,50%|92,54%|5|5,47%|2.090|2,99|
|F1|131.744|430.476|23,43%|97,18%|19|5,40%|2.000|2,68|
|F2|38.296|542.061|6,60%|95,90%|5|36,42%|9.209|14,99|
|F3|82.476|484.408|14,55%|91,96%|5|5,75%|2.061|2,88|
|F123|38.221|545.507|6,55%|99,11%|18|36,15%|9.460|15,58|

F1 aumentou a fabricação em 10,85 pontos percentuais sobre R4 nos dois pares, mas perdeu 15,90 pontos frente a C3 nas oito sementes. F2 e F123 mantiveram mais reservas. A maior parte dos pedidos estratégicos foi externa. Em F123 houve 2.166.845 compras normais de reserva e 17.678 fabricações de reserva nos oito mundos. A perda mede o desembolso original das reservas descartadas na virada de regulamento, sem reavaliação de mercado.

|Braço|Confiabilidade fabricada|Durabilidade fabricada|Confiabilidade usada|Desempenho fabricada|Nova normal|Usada|
|---|---:|---:|---:|---:|---:|---:|
|R4|46,70|60,09|40,46|0,317|0,478|0,460|
|F1|48,51|61,19|40,42|0,340|0,476|0,460|
|F2|41,74|59,10|40,40|0,291|0,478|0,463|
|F3|46,47|60,58|40,32|0,315|0,478|0,460|
|F123|46,18|61,44|40,39|0,322|0,477|0,464|

A nova externa tem confiabilidade e durabilidade 50. Nas aquisições, a fabricada superou a nova em durabilidade, mas ficou abaixo em confiabilidade e desempenho normalizado. A usada teve confiabilidade inferior a 50 em todos os braços. A distribuição de componentes varia por origem. A redução de 5% da usada incide por atributo sobre a referência equivalente, não sobre a média de todas as compras.

## Finanças e crises

Gasto médio por mundo em bilhões de US$ do ano 1, deflator de 3% ao ano. Dívida média por equipe e ano em milhões de US$ do ano 1. Os totais de crise são anos-equipe em 4.200 observações por mundo. GPs são a média da Bronze em 24, distinta da mediana usada no aceite.

|Braço|Fábrica|Normal|Expressa|Usada|Emergência|Dívida|Crises|GPs|
|---|---:|---:|---:|---:|---:|---:|---:|---:|
|C3|51,582|40,239|6,695|24,823|7,347|4,59|199,38|15,98|
|R4|16,746|118,027|17,252|0,035|5,421|5,41|338,50|21,78|
|F1|28,868|101,535|15,363|0,031|5,332|5,07|327,75|21,89|
|F2|8,527|140,235|9,885|0,556|2,556|5,10|288,13|22,05|
|F3|17,915|116,868|16,781|0,034|5,408|5,22|329,63|21,81|
|F123|8,445|142,490|8,849|0,775|2,596|4,84|285,50|22,06|

A participação média melhorou, mas nenhum mundo cumpriu o limite de crise em todos os anos. F123 apresentou menos crises entre os quatro braços F e ainda excedeu C3 em 86,13 anos-equipe por mundo. O acesso à Gold ficou mais baixo nos braços com reserva. A amostra não permite atribuir causalidade a cada mecanismo.

|Braço|Δ fatia vs C3 em pp|Δ crises vs C3|Δ projetos vs C3|Δ fatia vs R4 em pp|Δ crises vs R4|Δ projetos vs R4|
|---|---:|---:|---:|---:|---:|---:|
|R4|−26,10|+128,50|−7.107,5|—|—|—|
|F1|−15,90|+128,38|−4.730,1|+10,85|−6,5|+3.970,5|
|F2|−32,74|+88,75|−15.008,1|−6,45|−48|−6.895,5|
|F3|−24,79|+130,25|−6.430,1|+1,03|+4,5|+761|
|F123|−32,79|+86,13|−15.203,3|−6,65|−60|−7.960,5|

Cada diferença subtrai a referência na mesma semente. R4 participa somente nos dois primeiros mundos. [Dados pareados](tabelas/pareado.csv) e [médias das diferenças](tabelas/deltas.csv).

## Hipóteses e limites da implementação

- D57 reserva 20 pontos ao pior índice e divide os outros 80 entre prioridades de desempenho. Complexidade menor é melhor, com limite zero. Índices sem prioridade variam entre −1 e +1. São hipóteses do coordenador.
- D58–D60 usam referências externas de 50, retirada uniforme de 5 a 15 em confiabilidade e durabilidade da usada, desempenho normalizado multiplicado por 0,95, condição de 50 a 75 e divisores de utilidade 65 e 1,15. Nenhuma meta de participação foi imposta.
- D62 usa 2 × nível + 2. D63 considera reserva além dos carros, ordena por substituições previstas em seis GPs e desconta pedidos em trânsito. D64 avalia posições diariamente e considera três GPs. A previsão usa 495 km por GP. A gestão de reserva compra na abertura e depois dos GPs, com antecipação diária de fabricação em F123. A fábrica antecipada exige materiais já disponíveis. A data final para encomendas estratégicas é o fim do ano, inclusive nos anos sem troca de regulamento, pois a base reinicia a fila anualmente. Essa convenção restringe a antecipação na virada do ano.
- O estoque é observado no fechamento diário. Os custos seguem os lançamentos de caixa, sem cobrar duas vezes materiais já pagos. As taxas por km usam a condição no último registro anual de uso da unidade, ponderada pela distância anual, sem interpolar desgaste dentro da sessão. Geração e aquisição de uma unidade contratada são representadas pelo mesmo evento físico no modelo. O registro de falha identifica a primeira condição zero. Abertura é uma origem separada.
- Não há MED-02/03 completo para C3. O campo vazio no pareamento não equivale a zero. Os resultados não alteram o GDD.

## Arquivos e reprodução

O manifesto [SHA256SUMS](SHA256SUMS) cobre o piloto, exceto o próprio manifesto. Em dados/BRAÇO/SEMENTE ficam os CSVs Zstandard e um manifesto unitário. unidades registra equipe, serial, componente, projeto, versão, aquisição, instalação, falha e exposição anual. A lista de atributos normalizados segue a ordem do componente no catálogo. projetos registra antes e depois do desenvolvimento e de cada revisão. eventos contém as origens e motivos. Os arquivos financeiro-BRAÇO cobrem apenas o portão.

- [Mundos](tabelas/mundos.csv) e [médias](tabelas/medias.csv) incluem custos nominais e reais, dívida, crédito, projetos e saúde.
- [Fábrica](tabelas/fabrica.csv) e [estoque](tabelas/estoque.csv) trazem os cortes anuais por divisão, nível ou tipo. [Perdas e crises](tabelas/perdas_divida_crises.csv) preserva centavos nominais.
- [Pedidos por ano](tabelas/pedidos.csv) e [motivos](tabelas/motivos.csv) incluem quantidade e desembolso. [MED-02 anual](tabelas/med02_ano.csv), [janelas](tabelas/med02_janela.csv) e [atributos](tabelas/atributos.csv) usam os pesos de unidade, instalação, falha ou km. Janelas de 1–5, 6–20 e 21–100.

Linux, Python 3.13.5 para simulação e testes locais, 3.12.14 para tabelas e contrato. NumPy 2.3.5, pandas 2.2.3, zstandard 0.25.0, matplotlib 3.10.8 para análise. Contrato em ambiente separado com NumPy 2.5.5 e pytest 9.2.0. Rodar da raiz de sim_eco_004. Para verificar sem repetir o piloto, usar os dois primeiros comandos. Para regenerar as tabelas, usar cópia descartável.

```sh
(cd fase17 && sha256sum -c SHA256SUMS)
python3.13 -B fase17/src/test17.py
python3.12 -B fase17/resumo.py
python3.12 -B fase17/complemento.py
```

O controlador usado foi python3.13 -B fase17/src/run17.py gate. O contrato usa SUITE apontando para a extração do #99 com venv e bash fase17/src/contrato.sh. Só após conferir testes e a comparação de todos os pares foi registrado PORTAO e executado python3.13 -B fase17/src/run17.py final. Não executar novamente sobre os dados entregues.
