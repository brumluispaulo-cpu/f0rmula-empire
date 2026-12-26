# IND32 · Continuação 33

**Portão bloqueado.** Nenhum dos oito controles foi recuperado. A integração das políticas com o motor de temporadas está incompleta. Não houve execução histórica, portão, recalibração, alteração de produção, merge, APK ou início dos dois mundos. Este registro complementa o relatório anterior e preserva seus arquivos e hashes.

## Restauração e integridade

| Fonte | Revisão | Arquivos verificados |
|---|---|---:|
| PR 100, código experimental e seleção de dados auxiliares, incluindo toda a fase32 | 87a096625c82859424f4d008f94fbeda790e9c4a | 331 |
| PR 98, docs/coordenacao | c70b8578c4a16a1aea032b8e95a629f0a38ad1c3 | 46 |
| PR 99, sim_eco_004_contract | a2f28f5c93f590a43fd393ce56646eb265617407 | 22 |

[Inventário por arquivo](origem.csv). Para cada arquivo o identificador Git recalculado confere com a árvore fixada. SHA-256 calculado para os 399 arquivos. Também conferem os 66 hashes publicados em fase32/SHA256SUMS. Para arquivos sem digest SHA-256 prévio, o valor calculado constitui a referência desta restauração. O snapshot do PR 100 inclui os Python e JSON de sim_eco_004, os arquivos de texto da raiz, .gitignore e as fases 30–32 completas conforme publicadas. Não inclui o histórico completo de dados. A documentação e suíte foram extraídas separadamente e não foram duplicadas no PR 100.

[Controles e hashes esperados](controles.csv) · [Pré-verificação](preflight.txt) · [Execuções de CI consultadas](ci.csv).

| Caminho relativo a sim_eco_004 | 530001 | 530002 |
|---|---|---|
| fase29/dados/T3/{seed}/anual.csv.zst | ausente | ausente |
| fase28/dados/T4/{seed}/anual.csv.zst | ausente | ausente |
| fase29/dados/EXP-AB/{seed}/anual.csv.zst | ausente | ausente |
| fase30/dados/IND30/{seed}/anual.csv.zst | ausente | ausente |

Busca por nomes e caminhos nos históricos alcançáveis de 128 branches, 536 commits. Os arquivos anual.csv.zst encontrados pertencem às fases 13 e 17. Nenhum pacote ZIP, TAR, TGZ, TAR.GZ, TAR.ZST ou 7Z identificado pelos sufixos. Os hashes em fase29/tabelas/manifestos_mundos.csv referem-se a manifestos de mundos. Nenhum artefato nas nove execuções de CI listadas. Busca no Drive por cenários, sementes, fases, controles, brutos, SIM-ECO e formatos de pacote sem cópia identificada. Nenhum pacote nas áreas locais de arquivos compartilhados, biblioteca ou downloads. Esta busca não exclui cópias renomeadas, privadas ou em outro ambiente.

Também não localizados IND32-controles.zip, os 80 brutos do manifesto da fase32, os respectivos dois checkpoints, exportações financeiras e replay da fase30. O ZIP indicado em evidencias/pacote.sha256 não inclui os controles históricos de 100 anos segundo o relatório anterior. Não substituir pelos controles curtos. Para desbloquear a comparação, restaurar os oito arquivos, seus manifestos e evidências auxiliares de origem e conferir os hashes antes de usar.

## Auditoria de armazenamento

| Momento | Total em bytes | Usado | Disponível |
|---|---:|---:|---:|
| Inicial, overlay | 8417406976 | 868352 | 7970267136 |
| Após restauração e testes, antes da publicação | 8417406976 | 506564608 | 7464570880 |

Na auditoria anterior aceita, a imagem apresentava /usr 8,7 GiB, /opt 5,8 GiB e /var 124 MiB. Os maiores arquivos eram Chromium (315,9 MiB), Codex (305,4 MiB) e SimpleITK (259,5 MiB). Entre 216.104 arquivos inventariados foram encontrados 12.107 grupos de SHA-256 repetido, 32.933 arquivos e 787.039.434 bytes de redundância lógica, com 92 ocorrências de acesso/leitura indisponível. Dependências da imagem são de preservação obrigatória. Cache Node de 440 KiB sem escrita, nenhum cache descartável do projeto. Ganho seguro confirmado de 0 bytes. No manifesto externo há 80 entradas e 44 hashes únicos. Os checkpoints das duas sementes são distintos. Preservar brutos, controles, checkpoints, fontes, regras e resultados. Qualquer limpeza de cópias excedentes exigiria restauração externa validada e autorização. Nenhuma limpeza realizada.

A medição atual inclui cerca de 445 MiB do pacote parcial de uma transferência Git integral interrompida após a restauração seletiva. Os 6,95 GiB disponíveis não certificam capacidade após repor os controles. A referência anterior de 11.422.235 bytes por ano para dois controles instrumentados não prevê o custo da IND32. Sem medição durante o portão porque ele não foi executado. Medir antes e depois de cada etapa, incluindo diários, checkpoints e repetição, sem descartar registros.

## Compatibilidade e implementação

[Matriz D01–D226](matriz.csv) com validação de sequência, fontes e precedências. As 14 pendências de critério da matriz anterior foram relacionadas às novas decisões. A matriz documenta regras e não atesta execução. Mantidas as exclusões experimentais da IND30, inclusive T4 como comparador.

[Política experimental](politica.py) usa os módulos originais da fase32 sem alterar o controle.

| Decisões | Implementação exercitável | Integração pendente |
|---|---|---|
| D126–151, D177–192 | Reserva por vencimentos, custo de estoque separado de caixa, empenho, consumo, primeira peça, prazos e turnos na oficina | Agenda diária real de compras, dois carros, gestão de sobressalentes e montagem |
| D152–159, D206–213 | Referências, comparação opcional, agenda de 90 dias, picos, propostas e fluxo incremental de três anos | Obter agenda e propostas do mercado real, aplicação dos contratos e obras |
| D160–167, D214–219 | Piso 1 distinto de elegibilidade, escolha da venda e parada por saldo | Alimentar proteções e preferências da equipe, ligar ao ciclo de dívida e rebaixamento |
| D168–176, D193, D200–205 | Bibliotecas por tipo e ciclo, anúncio, histórico, versão capturada no início e adaptação | Associar ordens reais, descarte por incompatibilidade e montagem ao calendário |
| D194–199, D220–226 | Pesos, expectativa limitada, risco variável, custo/km, filtros, jogador e desempate | Gerar cenários físicos completos, restrições e candidatos reais por equipe |

Premissas técnicas para revisão. Desempenho é a média dos atributos orientados e normalizados, conforme materiais30. Custo econômico genuinamente zero recebe 100 e os positivos recebem zero se houver opção gratuita. Último desempate por identificador estável. A ordem começa com consumo efetivo e ocupação de vaga. O cenário de risco recebe danos e sessões previstos, sem sortear qualidade futura. Não estima por si só a distribuição de acidentes. A liquidação recebe preferência da IA e ativos elegíveis do chamador, preservando os grupos 1–3 antes do grupo comum de instalações. Não há novos pesos de liquidação.

## Evidência e reprodução

[Resultado completo](testes.txt) · [Casos novos](test_c33.py). Python 3.12.14, numpy 2.3.5, scipy 1.17.0, pandas 2.2.3, zstandard 0.25.0 e pytest 9.2.0. Dos 76 testes locais, 59 são herdados e 17 novos. A suíte independente sobre o modelo de controle passou em 953 e ignorou quatro por falta de dados. Integração, conservação, determinismo e retomada foram exercitados em casos sintéticos. Não houve regressão histórica byte a byte nem validação do motor IND32 completo.

Na raiz de sim_eco_004, com os snapshots dispostos conforme a tabela de restauração, executar em cópia de trabalho separada para regenerar os CSVs. O diagnóstico retorna 2 com controles ausentes ou divergentes. Mesmo retorno zero não autoriza o portão.

```sh
python fase32/c33/restaurar.py
bash fase32/c33/testar.sh
python fase32/c33/preflight.py
```

Na pasta c33 da publicação, conferir os artefatos originais com `sha256sum -c SHA256SUMS` antes de regenerar qualquer saída. A execução integral continua condicionada à aprovação do portão e confirmação de armazenamento.
