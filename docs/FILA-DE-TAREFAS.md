# FILA-DE-TAREFAS — ORG-005

## Estado vigente em 21/12/2026 · revisão 1.4 proposta

Base main `c4fc1c0a5a67735187b9a28138d82777178bdafa` (corte após #112). Este quadro substitui o estado de 10/12 nos itens abaixo. O inventário anterior fica como histórico, sem renovar autorizações. Documento de acompanhamento, sem início automático de tarefas.

| Ordem ou frente | Estado | Próximo ato e condição de saída |
|---|---|---|
| Fundação concluída até DEV-009 | #43, #48, #55, #53, #101, #104, #106 e #110 integrados | A DEV-010 conclui com o APK aceito. SHAs no [controle mestre](CONTROLE-MESTRE.md). |
| 1 · DEV-010 | F3 #110 `5a07237`, pacote `com.motorsportempire.manager`, Android 13+ em paisagem. Pré-requisitos #113 e #116 integrados. | [#117](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/117) aberto, APK 0.1.0 compilado em `1a504fb` com C09. Teste físico em curso. Registrar matriz C/A/N e aceite, mantendo a pendência ADB. |
| 2 · 0.1.1 | Em andamento. #119 integrado em `3730699` após o APK 0.1.0. | Validar persistência, normalização e teclado da cor no aparelho (PEND-COR-01-01). [#121](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/121) em `9b6ae58` aberto para auditoria de investidores e interface. Novo build exige autorização própria. |
| 3 · DEV-010-M | [Parecer A1–A6](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/108#issuecomment-7896249227). #108 e #115 integrados antes da F4, conforme calendário A. | Preservar Motorsport Empire e version/code=1 da 0.1.0. DEV-011 reservado à base modular #84 e auditoria #86, após aceite. |
| CONS-001 | #118 aberto, GDD 1.4.0 proposto em `6bacf73` | Tratar segundo parecer e divergências de pit stop, transporte e chuva. Manter 1.3.0 como base integrada. |
| SIM-ECO-009 | IA-001 documental integrada em #114. #120 aberto, matriz publicada em `77f8d6d`. | Conferir resultados e limites da comparação com #111. Sem adoção automática. |
| SIM-ECO-007 · [#107](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/107) | SIM-ECO-007-DIAG · HEAD `3fadeb836ea7a9acfe00a10be00403b6977d9bd4` sem execução de CI (`[skip ci]`). [P0-1, P0-2, P1-1 e P1-2 aprovados](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/107#issuecomment-7895928815) como recomendações, sem autorização de implementação nesse registro. | Manter separado o acompanhamento da infraestrutura de CI. |
| [#111](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/111) · SIM-ECO-008 · Codex (FEM-CDX) | Rodada 89 publicada em `2513a21`, sem CI nesse HEAD | +50% reutilizado pelo #120. Não atribuir a este experimento as decisões posteriores. |
| Decisões de jogo | Rodada 90 aprovada pelo criador em 20/12/2026 no [registro contínuo](https://docs.google.com/document/d/10rY-gCtASQM5YhTPZJ6BdX3ceU5ffDZjBO2oLSPgtMA/edit). A reserva de pneus D43 passa de 50% para 100%. Aprovado o aditivo de IA A2–A11. Cada carro passa a ter um piloto reserva. Piloto em desenvolvimento pode ser usado como última opção. | A aprovação não comprova implementação. |
| Auditorias e CI | As falhas anteriores de CI de #102, #105 e #107 decorreram de falta de disco no runner (`No space left on device` durante `run_tests.sh`). Não indicam falha de teste nem comprovam aprovação. [#112](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/112) · P1-2, Claude Code, HEAD `ed24eed` com CI verde após atualização da base. O [parecer favorável do FEM-CDX](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/112#issuecomment-7902085378) cobre `5902fd3`. Integrado em `c4fc1c0`. Não reclassificar execuções antigas. | Preservar os pareceres de #102 e #105. Ver [auditoria da fila](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/109#issuecomment-7896256396). |
| Coordenação | ORG #78–83 abertos | Inventário de 12–15/12 em [#122](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/122), sem promoção normativa. Conflito de caminhos com #79 e #82. Reconciliar os dois documentos antes de integrar, preservando o histórico. |

---

## Histórico de 10/12/2026 · [#82](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/82) em `75074e972c63ff4fbc1684ea802455e66dff477c`

As filas, contagens e pendências abaixo retratam a revisão anterior.

Revisão 1.2 | 10/12/2026 | Main observada 1cff3aa8c739a1915582a625268d15b18a5e3f9a.
1.1 (ORG-CORR-001, AUD-ORG-001 #83): M04 trilha da fundação independente e disponível desde já, critérios DEV-010 conjuntos e #64 como evidência; B01 inventário único no CONTROLE-MESTRE §6, com esta fila restrita a prioridade, bloqueio, próximo ato e links.
Autorização expressa nesta conversa: ChatGPT, ORG-005, reorganização documental. Não concede autorização a outros agentes, implementação, merge, fechamento de PR, APK ou alteração de permissões. Este documento é proposta de fila para revisão e integração, não o registro de autorizações confiável do ORG-004.

1.2 (COORD-001): equipe ativa exclusiva de ChatGPT, Claude Chat, Claude Code e Codex. Grok retirado definitivamente por decisão do criador em 10/12/2026; preservar documentos históricos e não atribuir novas tarefas. Auditoria independente por Codex ou ChatGPT, sem auditar a própria implementação.

## Consulta e fontes
ORG-001 #78 (DECISOES-VIGENTES), ORG-002 #79 (CONTROLE-MESTRE), ORG-003 #80 (REGRAS-OBRIGATORIAS), ORG-004 #81 (especificação piloto), AUD-DEV-010-R2 #66, main e metadados atuais de 61 PRs abertos. Todos os ORG anteriores ainda em PR. CI ORG-004 no SHA 11ba1a23c7a61c5352dc12b00225a9b647da356b: [governance-selftest](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/actions/runs/48455582946) e [regressão](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/actions/runs/48455582870) concluídas com sucesso, conforme API. Não reexecutadas nesta tarefa. Não confundir selftest aprovado com auditoria ou fiscalização ativa. Proteção automática indisponível conforme ORG-004. Parecer AUD-ORG-001 [#83](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/83) emitido sobre ORG-001–005. Atualizar consulta antes de qualquer ação.

## Fila imediata proposta (uma tarefa por destinatário; não iniciar automaticamente)
Duas trilhas independentes. A Trilha F não depende de nenhuma etapa da Trilha O, do piloto ORG-004 ou de modo enforce, e pode seguir desde já pelo procedimento manual vigente ([PROCEDIMENTO-PROTECAO-MAIN](PROCEDIMENTO-PROTECAO-MAIN.md)), mediante autorização expressa do criador para cada ato. Não executar simultaneamente atos que modifiquem os mesmos documentos.

### Trilha F — fundação Android (prioridade de produto)
| Ordem | Ação | Destinatário proposto | Dependência / aceite |
|---|---|---|---|
| F1 | DEV-009 #43: vincular parecer #65, registrar auditoria exigida, conferir SHA e CI, integrar | Executor a designar | Autorização expressa; se código mudar, reauditá-lo. CI pós-merge. |
| F2 | DEV-010: integrar #48/#55, depois #53 | Coordenação e executor designado | Conforme PD-16, revisão, CI, autorização por PR. Aplicar em conjunto os critérios de #53, do checklist de geração e aceite do #64 e do adendo #66, que prevalece nos pontos que revisou (A03/A05/A06 e estado dos portões). PD-08 aprovada para os termos aplicáveis; não perguntar novamente. A descrição do #55 ainda diz PD-08 pendente; vale o arquivo versionado. Questão de senha transitória (A05) antes do ato afetado. |
| F3 | DEV-010 implementar somente §7 do #53, sobre main resultante | Claude Code (FEM-CCD) | Autorização específica, testes, auditoria SHA final, CI. Sem diagnóstico TEC-002.1. Antes de alterar launcher e textos, decisão do criador sobre o alcance da marca posterior (ORG-D03); até lá valem D02/PD-01/PD-02. |
| F4 | Compilar APK 0.1.0 e verificar artefato | Claude Code (FEM-CCD) | Autorização C09 do SHA, host preparado, chave estável local, aceite A05, manifesto A03, hashes A06, sem segredos. Registrar no host efetivo o aceite de licenças realmente executado (aceite interativo por pacote, I13 do #53), sem ampliá-lo. |
| F5 | Teste físico e aceite da fundação | Criador + executor autorizado | Criação, saves/recuperação, idiomas, preferências, offline, paisagem e critérios do #53/#64/#66. Não declarar jogo completo. |
| F6 | Liberar desenvolvimento 0.2.0 | Criador | Fundação validada e decisões/dependências pertinentes resolvidas |

### Trilha O — organização
| Ordem | Ação | Destinatário proposto | Dependência / aceite |
|---|---|---|---|
| O1 | Auditoria independente de ORG-001–005 | Codex (FEM-CDX) | Concluída: parecer #83. |
| O2 | Correções documentais A01, M03, M04 e B01 nos mesmos PRs | Claude Chat (FEM-CCH), ORG-CORR-001 | Autorizada pelo criador; demais achados do #83 aguardam autorização própria. |
| O3 | Integrar ORG-001 #78, ORG-002 #79 e ORG-003 #80 nessa ordem; depois ORG-005 #82 | Executor a designar | Autorização individual; CI final, parecer, merge commit, revisão de links e CI main. Preservar os PRs de origem #44/#46/#47/#75 e seus conteúdos únicos (REGRAS-OBRIGATORIAS §10). Nenhum fechamento automático. |
| O4 | Piloto ORG-004 #81 em observe, separado | Codex ou Claude Code, um único destinatário | Autorização específica, depois dos documentos de referência; PR piloto positivo/negativo sem alteração de runtime; conferir logs e SHA. Não ativar enforce automaticamente. Não condiciona a Trilha F. |

Não condicionar APK à conclusão de novos ativos, todos os laboratórios, documentos ORG ou enforce.

## Frente de gestão (v0.2.0)
Q07 permite preparação documental antes do aceite da fundação, mas nenhuma produção DEV-011–030. Usar plano #60 revisões §14/19 e matriz §20, Q01–07 #52 e GP01–06 #57. Não repetir perguntas aprovadas. Primeiras especificações úteis após autorização: DEV-011 base modular e DEV-012 catálogos; depois ondas do plano. Antes de cada atribuição, confirmar consumidor, regra, dependências, arquivos e aceite. DEV-013 calendário, 014 economia, 015 comercial, 016 fluxo, 017 crédito, 018 instalações, 019 funcionários, 020 mercado, 021 contratos, 022 pilotos, 023 academia, 024 evolução, 025 IA administrativa, 026 persistência, 027 Empresa, 028 Pessoas, 029 Mercado, 030 integração. Não criar novos IDs de versões 0.3/0.4/1.0 sem necessidade.

## Triagem de 61 PRs abertos
O retrato histórico único, com SHA, branch, classe e encaminhamento de cada PR, fica no [CONTROLE-MESTRE §6](CONTROLE-MESTRE.md#6-inventário-verificável-dos-prs-abertos) (58 PRs anteriores ao #79); #79–#81 são P0 desta triagem. Consultar o estado atual no GitHub antes de agir. Categorias mutuamente exclusivas nos 61: P0=10; P1=4; SUPERSEDIDO=7; EVIDENCIA=9; EXPERIMENTO=24; ARTE=7. #64 passou de SUPERSEDIDO a EVIDENCIA porque seu checklist de geração e aceite complementa #53/#66. São encaminhamentos, não estados de conclusão nem autorizações. #61 classificado como futuro junto de arte/circuitos pelo consumidor esportivo, não ativo gráfico; sua decisão de setores está em ORG-D02a. #65/#66 em P0 são evidências a utilizar, não ordens de merge. SUPERSEDIDO indica proposta de não repetir a função, não prova equivalência integral: conferir conteúdo único, referências, auditoria e autorização antes de fechar qualquer PR. Demais classes: EXPERIMENTO suspende expansão e reaproveita no módulo consumidor; ARTE adia até consumidor; EVIDENCIA preserva para consulta.

| PR | Classe | Trilha | Bloqueio atual | Próximo ato |
|---|---|---|---|---|
| [#43](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/43) | P0 | F1 | Autorização do criador | Vincular #65, CI no HEAD, merge commit, CI main |
| [#48](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/48) | P0 | F2 | Integração do #43 | Revisão, CI, autorização |
| [#55](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/55) | P0 | F2 | Integração do #43; descrição desatualizada sobre PD-08 | Revisão, CI, autorização |
| [#53](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/53) | P0 | F2 | #48/#55 integrados | Reconciliar com #64/#66; revisão, CI, autorização |
| [#64](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/64) | EVIDENCIA | F2–F5 | — | Aplicar checklist com #66 |
| [#65](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/65) | P0 | F1 | — | Evidência do #43 |
| [#66](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/66) | P0 | F2–F5 | — | Critérios A03/A05/A06 e portões |
| [#78](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/78) | P0 | O3 | Correções #83 e autorização | Integrar primeiro |
| [#79](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/79) | P0 | O3 | #78 integrado | Integrar |
| [#80](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/80) | P0 | O3 | #79 integrado | Integrar |
| [#81](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/81) | P0 | O4 | Achados A02/A03/M01/M02 do #83; autorização própria | Piloto em observe |
| [#44](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/44) | P1 | 0.2.0 | Revisão por D-SECT/D-ID antes do merge (V020-PLAN §14.3) | Compatibilizar; documentação antecipada Q07 |
| [#52](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/52) | P1 | 0.2.0 | Integração documental | Compatibilizar; Q07 |
| [#57](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/57) | P1 | 0.2.0 | Integração documental | Compatibilizar; Q07 |
| [#60](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/60) | P1 | 0.2.0 | Propostas [P] não aprovadas | Fonte de dependências §14/§19 |

## Trabalho suspenso por falta de consumidor imediato
Novos LABs, renderização 3D avançada, novas vistas de carros, novas imagens VIS, novas ferramentas gráficas, diagnóstico adiado, portabilidade desktop e auditorias repetidas de SHA inalterado. Não apagar nada. VIS-01–05 aprovados conceitualmente; VIS-06 R02 aguarda aprovação; VIS-07–16 retomados seletivamente conforme tela e versão. O mapa 2D #77 é experimento, reaproveitar quando necessário em 0.4.0; não refazer agora. Os 18 LABs funcionais permanecem disponíveis; usar fórmulas e testes apenas após verificar compatibilidade normativa.

## Autorizações e atualização
Nenhuma nova autorização de executor foi inferida. .project/authorizations.json permanece vazio no piloto #81. A inclusão de tarefa autorizada requer ato expresso do criador e PR administrativo específico, com referência real, destinatário, branch, ação, dependências, allow/deny e hashes das fontes na base; não inserir autorização hipotética nem modificar o registro para aprovar o próprio PR. Usar observe e procedimento manual até auditoria e ativação expressa. Uma aprovação de documentação não equivale a autorização de merge. ORG-005 atualiza o estado de fila do snapshot #79: ORG-001–005 publicados após criação deste PR, todos pendentes de revisão/integração; main permanece na fundação. Consultar main/PR/CI atuais antes de executar, atualizar controle por revisão autorizada.

## Próxima ação e limites
O próximo ato cabe ao criador: autorizar, se quiser, a Trilha F e a integração da Trilha O após revisão destas correções; outros agentes sem nova atribuição até necessidade. Não se conhece o estado de sessões externas. Nenhum PR fechado, merge realizado, APK gerado, código alterado ou ativo removido. Triagem baseada em metadados e documentos identificados; não auditoria integral de todos os diffs, branches sem PR, arte ou testes. Não declarar reorganização operacional ativa até integração e validação.
