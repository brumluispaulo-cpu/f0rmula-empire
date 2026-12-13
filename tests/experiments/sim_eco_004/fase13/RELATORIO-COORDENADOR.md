1. FEM-CDX · SIM-ECO-004 · continuação 16 · parcial de 96 mundos
2. Branch `exp/sim-eco-004-cdx`
3. Lotes até `3e4dd0e`, modelo de referência `324dcb5`
4. [PR #100 em rascunho](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/100)
5. 107/107 testes próprios e 957/957 da suíte #99 intacta
6. [CI do PR](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/100/checks)
7. Critério A aprovado no C3. Metas B parciais em parcial96/aceite.csv
8. Principais problemas observados foram crises anuais, persistência da correlação idade × pontos e contratações no ano 5.
9. Faltam 32 lotes do ChatGPT. Resultados abaixo limitados a 530001–530096.
10. Receber GPT-INT-A0, validar e conferir 530097 e 530128 antes dos relatórios finais.

## O que foi conferido

Telemetria separada dos diretórios de dados. O portão C3 passou em duas execuções independentes. Os hashes dos arquivos do piloto são iguais aos da fase anterior. PORTAO, piloto/pares.sha256, proprios.log, contrato.log e verificacao.log registram o aceite. O relatório histórico de parada foi preservado em telemetria/anterior. O executor termina em 530096. Cada diretório de lote tem manifesto próprio. Os tempos em telemetria/original indicam segundos de execução, segundos de CPU e pico de memória do processo em KiB. A soma do tempo de CPU dos 96 lotes completos foi 29.099,1 segundos, sem a repetição, os trechos incompletos ou a consolidação.

A releitura dos 403.200 registros confirmou as contagens, os SHA-256, os limites anuais, a conservação de caixa e a conciliação de ausências, peças adaptadas, despesas por origem e custos dos testes. O aviso de tipos mistos na coluna 31 do pandas corresponde ao campo career. A leitura para consolidação usa low_memory=False. A verificação adicional terminou com OK 403200 em parcial96.log.

## D26-B nos 96 mundos locais

A mediana das medianas de participação da Bronze foi 23 GPs. Em 90 mundos o indicador atingiu pelo menos 22. Todos os mundos ultrapassaram 10% de equipes em crise ao menos uma vez a partir do ano 5. O número mediano de anos acima do limite foi cinco, com extremos de um e doze. A meta de redução pela metade da correlação absoluta entre idade e pontos passou em 25 mundos na Bronze, 20 na Silver e 24 na Gold. O mercado atingiu ambas as metas de contratação em 77 mundos no ano 5, 96 no ano 30 e 95 no ano 100.

As metas de insolvência inicial, pequenas da Bronze, acesso à Gold, HHI e diversidade de campeãs passaram em todos os mundos. O limite de concentração por perfil passou em 89. Nenhuma divisão excedeu 80% de usadas nas reposições elegíveis em um ano de qualquer mundo. Não houve calibração.

## Dados e limites

Ver PROGRESSO.md para a divisão e retomada. As tabelas em parcial96 incluem curvas, marcos, trajetórias, origens, títulos, perfis e dados por mundo. A comparação pareada com C2 em piloto/pareado.csv usa apenas dois pares e não permite extrapolar os intervalos à série inteira. Os relatórios finais da §20 dependem dos 32 lotes restantes e da reprodução das duas extremidades.
