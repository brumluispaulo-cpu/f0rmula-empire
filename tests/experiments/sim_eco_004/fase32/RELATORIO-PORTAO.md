# IND32 · Estado anterior ao portão

**Portão integrado pendente.** O controle e os casos sintéticos abaixo não substituem o ensaio 5→6. Não há reprovação econômica, aprovação técnica ou autorização inferida de regra em aberto.

| Verificação | Resultado |
|---|---|
| [Fontes e controles](evidencias/auditoria.txt) | Índice sem lacunas, 26 documentos, 31 arquivos de código, dois catálogos, 35 tabelas, 67 arquivos da auditoria e 20 da suíte conferidos. |
| [Regressão IND30](evidencias/regressao.txt) | Uma temporada em cada semente. Nove fluxos originais por semente conferidos pelos hashes da fase30. Arquivos disponíveis na fase30 comparados byte a byte. |
| [Controle instrumentado](evidencias/retencao.txt) | 18 arquivos por semente idênticos ao controle curto. Caixa reconciliado movimento a movimento, IDs de unidades únicos, cargas e sessões ligadas aos IDs, totais de sessões por carro e nascimentos conferidos. |
| [Testes locais e PR 99](evidencias/testes.txt) | 59 locais, incluindo os herdados da IND30. 957 da suíte independente contra o modelo de controle e as exportações financeiras já existentes da IND30. |
| Casos sintéticos | Exercitam, entre outros, vencimentos, margem, cobertura, preços, faixas, risco, primeira peça, turnos, biblioteca, adaptação, liquidação suficiente e recuperação. |
| IND32 pré-temporada, GP1, ano 1 e 5→6 | Não executados. Dependem dos critérios da matriz. |
| Insolvência e recuperação integradas, promoção e rebaixamento | Não executados no novo cenário. |
| IND32 100 temporadas | Não iniciada. |

## Localização e verificação

A partir de tests/experiments/sim_eco_004, os dados estão em fase32/brutos/{curto,instrumentado}/IND30/{530001,530002}. O [manifesto dos brutos](evidencias/brutos.sha256) usa caminhos relativos a fase32. O arquivo IND32-controles.zip disponibilizado separadamente inclui os dados e o manifesto. Não contém os controles históricos de 100 anos.

O diário diario.jsonl.zst traz semente, sequência, ano, relógio de simulação, equipe, divisão, evento e campos do evento. O relógio da IND30 pode diferir da data contábil. Faturas trazem também o vencimento. Sessões trazem GP e sessão com índices iniciados em zero, carro, IDs e condições antes do incidente, condições antes do desgaste, km, multiplicador de desgaste, risco, temperatura, agressividade, quebra, falha e condições finais. A ordem do diário é a referência para conciliar o caixa. Os arquivos ano-1.pkl.zst guardam equipes, mercado e vínculos ao fim do ano. Verificação em memória de caixa, IDs vivos, gerador da IA, alocações e contador de profissionais. Só desserializar cópias locais confiáveis após verificar a origem e o hash.

A coleta de um ano por mundo ocupou 5.573.095 e 5.849.140 bytes incluindo o checkpoint. Uma extrapolação linear simples para 100 anos de ambos daria 1,14 GB, sem margem para novos eventos ou repetição. Não é previsão de volume da IND32. Há cerca de 275 MiB disponíveis. Não foram removidos nem consolidados arquivos anteriores.

## Reprodução

Usar Python 3.12, numpy, scipy, pandas, matplotlib, zstandard e pytest. Restaurar os dados locais de controle nos caminhos do [inventário](tabelas/controles.csv), a suíte do PR 99 ao lado de sim_eco_004 e os documentos do PR 98 em fase32/fontes mantendo caminhos relativos a docs/coordenacao. O verificador de origem usa REPO para localizar um repositório com os commits. A partir de sim_eco_004, executar os comandos abaixo. O executor curto preserva pastas existentes e verifica seus hashes. Uma reprodução independente deve usar outro diretório de trabalho.

```sh
python fase32/auditar.py
python fase32/src/controle.py curto
python fase32/src/controle.py instrumentado
bash fase32/testar.sh
python fase32/comparar.py
(cd fase32 && sha256sum -c SHA256SUMS && sha256sum -c evidencias/brutos.sha256)
```
