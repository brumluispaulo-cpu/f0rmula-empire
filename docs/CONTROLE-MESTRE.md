# CONTROLE-MESTRE — ORG-002

## Estado vigente em 21/12/2026 · revisão 1.4 proposta

Base main `c4fc1c0a5a67735187b9a28138d82777178bdafa` (corte após #112). Este quadro substitui o estado de 10/12 nos itens abaixo. O inventário anterior fica como histórico, sem renovar autorizações. Documento de acompanhamento, sem início automático de tarefas.

### Fundação Android 0.1.0

DEV-001 a DEV-009 integradas (9 das 10 entregas da fundação). DEV-010 só conclui com o aceite do APK.

| Evidência na main | SHA de integração | Alcance |
|---|---|---|
| [#43](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/43) | `2ca301c9b35efb929cfdec07093ff7ba5807f7fd` | DEV-009 · preferências e localização |
| [#48](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/48) | `9a9054618fbcb6a62bc16d789ab51114c5651487` | Decisões DEV-010 |
| [#55](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/55) | `aa72f1dd51c3922eea0a4b425114ca9b9daa1e3c` | Complementos DEV-010 |
| [#53](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/53) | `9667a669247d03f87b4c630e1511505c3397feab` | DEV-010 rev. 1.4 · especificação do APK |
| [#101](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/101) | `7418f5f37b1b327734dc98b98c69b00109692610` | GDD consolidado 1.3.0 · rodadas 62–87 |
| [#104](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/104) | `8687367e319b08210ebcf1ee92e7e46864424c75` | Motorsport Empire, carreiras e Android 13+ somente em paisagem |
| [#106](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/106) | `9d0b0d65bb16d704d29065dcd20f487276f27821` | PEND-104-01 · precedência do mínimo Android 13. Merge concluído |
| [#110](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/110) | `5a07237f464793c0535b731c84f1fe5bc8a8e52d` | DEV-010 F3 · 0.1.0, API mínima 33, pacote `com.motorsportempire.manager` (D1-b). HEAD auditado `edd7785`, CI verde e parecer FEM-CCH favorável. |
| [#108](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/108) | `408f021bc9daad003e12064cb5108117dda9fad5` | DEV-010-M · especificação da marca, antes da F4 |
| [#113](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/113) | `ee826dc96dd7b02f4343e51b4a48316bc73fbb4a` | Ambiente F4 · C05, C06, C08 e PEND-DEV010-02 |
| [#114](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/114) | `adba8b940bd5cbb2c1872ba4da1934df841b8d30` | IA-001 · especificação das equipes, sem implementação de produção |
| [#115](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/115) | `e20d5c0251d3cdf9c5c9eac121d0eda690465aea` | DEV-010-M · Motorsport Empire no aplicativo, version/code=1 |
| [#116](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/116) | `1a504fb2b47cab7febfbaf1c62bde15537c43eb9` | DEV-010 rev. 1.5 · roteiro pelo celular e base da compilação 0.1.0 |
| [#119](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/119) | `3730699d8bf064eb3d24a930fe8093a9fe3536c1` | 0.1.1 · BUG-COR-01 e UX-COR-01, persistência e normalização da cor |
| [#112](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/112) | `c4fc1c0a5a67735187b9a28138d82777178bdafa` | P1-2 · checkout esparso e medição de disco na CI |

[**APK 0.1.0 · #117**](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/117) aberto em `b15e091`. C09 autorizou a compilação da main `1a504fb`. F4 compilada, teste físico em curso segundo o criador. SHA-256 do APK `7340cf7c72372b670e436e2bfb2a295e00cd9c7b527b36f65f25ca16e000b491`. Registrar matriz C/A/N, manter itens N em PEND-DEV010-F4-ADB e conferir PEND-DEV010-F4-01. Aceite pendente.

**0.1.1 em andamento.** [#121](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/121) aberto em `9b6ae58` com UX-INV-01 e UX-UI-01/02. Ambicioso 30 e Elite 50 na proposta. Avaliar PEND-INV-01/02 e auditar o PR. A correção de cor de #119 foi integrada após a compilação acima. Conferir gravação ao sair, confirmar ou avançar, normalização e teclado no aparelho (C10, PEND-COR-01-01). Nenhuma compilação adicional autorizada por este registro.

**Marca.** [Parecer A1–A6](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/108#issuecomment-7896249227) atendido na sequência #108 → #115 → F4. A3, A6 e calendário A de 20/12 preservados. `application/config/name="Motorsport Empire"`. DEV-011 continua com [#84](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/84) e [#86](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/86), aguardando aceite da fundação.

### Experimentos e auditoria

| Trabalho | Evidência e limite |
|---|---|
| [#102](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/102) · SIM-ECO-005 · `807ca3aeb5a1cae2da523f80bc3bf84680136b55` | [Parecer](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/102#issuecomment-7892233659) · 86.1 recupera presença no ano inicial. M1 no século passa de 39,50% a 92,47%. |
| [#105](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/105) · SIM-ECO-006 · `2a7c4e0ad5f96408dc1b444d539c8f0cde079a4d` | [Parecer](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/105#issuecomment-7892233473) · 87.1 elimina extremos finais na amostra. Falta de caixa logístico em 166.556 de 250.511 ausências. |
| [#107](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/107) · Rodada 88 aprovada | SIM-ECO-007-DIAG · HEAD `3fadeb836ea7a9acfe00a10be00403b6977d9bd4` sem execução de CI (`[skip ci]`). [P0-1, P0-2, P1-1 e P1-2 aprovados](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/107#issuecomment-7895928815) como recomendações, sem autorização de implementação nesse registro. |
| [#111](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/111) · SIM-ECO-008 · Codex (FEM-CDX) | Rodada 89 publicada em `2513a21`, sem execução de CI nesse HEAD. Referência +50% reutilizada pelo #120. |
| [#118](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/118) · CONS-001 | GDD 1.4.0 proposto em `6bacf73`, rodadas 88–91. [Segundo parecer](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/118#issuecomment-7902043489) com pendências. GDD 1.3.0 segue na main. |
| [#120](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/120) · SIM-ECO-009 | [Matriz publicada](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/120#issuecomment-7904402126) em `77f8d6d` para IA-001. 8 mundos históricos e 40 novos segundo FEM-CDX. Resultado experimental, sem validação de produção. |

CI smoke verde nos HEADs consultados de #117, #118 e #120. Os três PRs seguem abertos.

#102 e #105 têm indicadores consistentes com os CSVs consultados. Nenhum braço cumpre D97 integralmente. Auditoria sem reprodução longitudinal integral. A aprovação da rodada 88 não equivale à validação do experimento nem à integração de código no jogo.

As falhas anteriores de CI de #102, #105 e #107 decorreram de falta de disco no runner (`No space left on device` durante `run_tests.sh`). Não indicam falha de teste nem comprovam aprovação. [#112](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/112) · P1-2, Claude Code, HEAD `ed24eed` com CI verde após atualização da base. O [parecer favorável do FEM-CDX](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/112#issuecomment-7902085378) cobre `5902fd3`. Integrado em `c4fc1c0`. Não reclassificar execuções antigas. [Parecer sobre este controle](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/109#issuecomment-7896256396).

### Decisões posteriores à rodada 89

Rodada 90 aprovada pelo criador em 20/12/2026 no [registro contínuo](https://docs.google.com/document/d/10rY-gCtASQM5YhTPZJ6BdX3ceU5ffDZjBO2oLSPgtMA/edit). A reserva de pneus D43 passa de 50% para 100%. Aprovado o aditivo de IA A2–A11. Cada carro passa a ter um piloto reserva. Piloto em desenvolvimento pode ser usado como última opção. Registro de decisão, sem atestar implementação.

Ver [fila](FILA-DE-TAREFAS.md). ORG #78–83 permanecem abertos. Inventário de 12–15/12 em [#122](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/122), sem promoção normativa. Conflito de caminhos com #79 e #82. Reconciliar os dois documentos antes de integrar, preservando o histórico.

---

## Histórico de 10/12/2026 · [#79](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/79) em `f0d644734a3c72daa58b0cd4a403145547c1b4d9`

As filas, contagens e pendências abaixo retratam a revisão anterior.

Revisão 1.2 | 10/12/2026 | Repositório brumluispaulo-cpu/F-rmula-1000-manager
1.1 (ORG-CORR-001, AUD-ORG-001 #83): M03 fontes vigentes e bloqueios 0.2.0 do plano revisado; M04 trilhas independentes e critérios DEV-010; B01 inventário único com a classe da triagem.
Snapshot da main: 1cff3aa8c739a1915582a625268d15b18a5e3f9a. Inventário de 58 PRs abertos antes deste PR. Documento operacional para revisão; não autoriza código, merge, build ou nova tarefa.

1.2 (COORD-001): equipe ativa de quatro agentes por decisão expressa do criador em 10/12/2026; Grok retirado definitivamente, histórico preservado.

## 1. Ponto de entrada e fontes
Antes de qualquer atribuição, conferir este controle contra main/HEAD/PR/CI atuais no GitHub; este documento é retrato histórico, não estado vivo. Fontes vigentes, por caminho no repositório: [GDD-CONSOLIDADO](GDD-CONSOLIDADO.md), [REGISTRO-DE-DECISOES](REGISTRO-DE-DECISOES.md), [DECISOES-VIGENTES](DECISOES-VIGENTES.md) (ORG-001), [FILA-DE-TAREFAS](FILA-DE-TAREFAS.md) (ORG-005), [AGENTS.md](../AGENTS.md) e [REGRAS-OBRIGATORIAS](REGRAS-OBRIGATORIAS.md) (ORG-003) e a especificação do módulo. Até a integração, esses arquivos ORG estão nos PRs #78, #80 e #82; não fixar leitura em branch de transição. ORG-003 consolida AGENTS/manual de coordenação #46, GROK #47, protocolo visual #75 e AGENTS #44, com o conteúdo absorvido registrado em REGRAS-OBRIGATORIAS §10. Não usar status histórico do PLANO-DE-DESENVOLVIMENTO como estado atual. Se este controle divergir do estado real, registrar divergência e não agir por suposição. Não inferir autorização por PR aberto, disponibilidade de IA ou proposta.

## 2. Estado e caminho crítico
Versão atual 0.1.0 Fundação. DEV-001–008 integrados; DEV-009 implementado e auditado no SHA e1eeebf8c95d69f8b7dbdae32d85c7be6119b350; DEV-010 especificação e decisões em PRs documentais. 465 testes/10.132 asserções e 41 testes dirigidos/1.370 asserções relatados pela auditoria #65; não reexecutados em ORG-002. Não há APK integrado 0.1.0 confirmado. APKs experimentais não equivalem ao marco. 8/10 é contagem de entregas da fundação, não percentual do jogo.

Duas trilhas independentes. Nenhuma etapa de uma é pré-condição técnica da outra; não executar em paralelo atos que alterem os mesmos documentos.

**Trilha F — fundação Android (caminho crítico do produto).** Disponível desde já pelo procedimento manual vigente ([PROCEDIMENTO-PROTECAO-MAIN](PROCEDIMENTO-PROTECAO-MAIN.md)), mediante autorização expressa do criador para cada ato. Não depende de ORG-001–005, do piloto ORG-004 nem de modo enforce.
| Ordem | Ação | Responsável proposto | Condição |
|---|---|---|---|
| F1 | DEV-009 #43: vincular #65, verificar CI no HEAD, merge commit e CI main | Executor autorizado | Autorização expressa do criador |
| F2 | DEV-010 #48 e #55, depois #53 | Coordenação/executor autorizado | Revisão, CI, autorização por PR. Critérios de #53, #64 e #66 aplicados em conjunto; o adendo #66 prevalece nos pontos que revisou (A03/A05/A06 e estado dos portões) |
| F3 | DEV-010 implementação (§7 do #53) e auditoria | Claude Code (proposto) | Main resultante, especificação e autorização. Antes de alterar launcher e textos, decisão do criador sobre o alcance da marca ORG-D03; até lá valem D02/PD-01/PD-02 |
| F4 | APK 0.1.0 e teste físico | Claude Code + criador | Autorização C09 do SHA exato, host efetivo, chave de teste estável, aceite da exposição transitória A05, critérios A03/A06; sem segredos. PD-08 aprovada: registrar o aceite efetivamente executado no host, só dos termos aplicáveis |
| F5 | Liberar produção 0.2.0 | Criador | Fundação validada; decisões e dependências da 0.2.0 resolvidas |

**Trilha O — organização.** Revisão e integração de ORG-001 #78, ORG-002 #79 e ORG-003 #80 nessa ordem, depois ORG-005 #82, cada uma com autorização, revisão de links e CI. ORG-004 #81 é piloto separado, em observação, integrado só com autorização própria e sem condicionar a Trilha F. Parecer vigente: AUD-ORG-001 #83.

Sequência DEV conforme AUD-DEV-010-R2 #66. Nenhum comando de merge/build emitido.

## 3. Fila e responsáveis
Retrato de 09/12/2026, sem valor de estado atual. Autorização observada então: ChatGPT ORG-002 documental apenas. ORG-001 publicado #78, aguardando revisão e integração. Não há autorização adicional inferida neste snapshot. Não é possível verificar atividade em sessões externas. Responsáveis futuros abaixo são propostas, não tarefas liberadas. Antes de redistribuir, consultar execução em andamento e seu resultado real.

| Frente | Responsabilidade vigente | Próxima ação proposta | Estado |
|---|---|---|---|
| ChatGPT | Coordenação, especificação, visual e auditoria | ORG-003 após autorização | ORG-002 em publicação |
| Claude Chat / FEM-CCH | DEV funcional e interfaces | Reaproveitar plano #60, resolver bloqueios pertinentes | Sem nova atribuição |
| Claude Code / FEM-CCD | TEC, integração Android, DEV atribuído | DEV-010 após portões #66 | Sem nova atribuição |
| Codex / FEM-CDX | LABs, cálculos, auditoria e DEV atribuído | Parecer dirigido quando necessário; não repetir #65 | Sem nova atribuição |
| Criador | Regras, prioridades, aceite e autorização | Aprovar ou corrigir registros e liberar próximas etapas | Decisão necessária |

Grok está fora da equipe ativa desde 10/12/2026. Os PRs #47, #50, #51, #54 e #56 permanecem como histórico/evidência, sem novas atribuições. Auditorias independentes ficam com Codex ou ChatGPT, desde que não sejam autores da entrega auditada.

## 4. Releases e entregas
| Versão | Estado | Escopo / marco |
|---|---|---|
| 0.1.0 | Atual | Fundação DEV-001–010; APK e aceite físico |
| 0.2.0 | Planejada | Gestão e pessoas DEV-011–030; Q07 só documentação antecipada |
| 0.3.0 | Planejada | Engenharia, materiais, pesquisa, fabricação, garagem, acertos; detalhar quando necessário |
| 0.4.0 | Planejada | Circuitos, treinos, classificação, corrida, IA esportiva, temporadas, transições, relatórios, tutorial e áudio; mapa 2D |
| 1.0.0 | Planejada | Calibração, validação integrada, desempenho Android, direitos e aceite final |
| Após 1.0.0 | Futuro | Windows/Linux após Android completo funcional testado; não antecipar portabilidade |

| ID | Escopo | Evidência | Estado / próxima ação |
|---|---|---|---|
| DEV-001 | Bootstrap Godot | #1, relatório/auditoria na main | Integrado |
| DEV-002 | Arquitetura modular | #3 | Integrado |
| DEV-003 | Tema/componentes | #6 | Integrado |
| DEV-004 | Catálogos mínimos | #9 | Integrado |
| DEV-005 | Estado central | #14 | Integrado |
| DEV-006 | Criação equipe | #19 | Integrado |
| DEV-007 | Navegação e menu | #30 | Integrado |
| DEV-008 | Persistência | #36 | Integrado; ressalvas físicas DEV-010 |
| DEV-009 | Preferências/localização | #41 especificação integrada; #43 código; #65 parecer | Aprovado tecnicamente, integração pendente |
| DEV-010 | Integração/APK | #48/#55 decisões, #53 especificação, #58 ambiente, #66 auditoria | Bloqueado por sequência operacional; não gerar APK |

### 0.2.0 — bloqueios atuais (V020-PLAN #60, revisões §14 e §19)
Fonte das dependências: [V020-PLANO-TECNICO.md](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/52568992e73d471e2c241e2f89eb2189a0d315c2/docs/entregas/V020-PLANO-TECNICO.md) §14.1 (dura, de interface e de decisão), §14.3 (dependências documentais) e §19 (o que impede início e aceite). Consultar o plano antes de cada tarefa; esta seção não reproduz suas tabelas e não aprova propostas [P]. DEV-011–030 com produção bloqueada por G0 (conclusão e aceite da fundação); Q07 permite só documentação antecipada.
| Bloqueio atual além de G0 | Entregas |
|---|---|
| Registro das diretrizes I08 (D-CORE) antes da especificação | DEV-011 |
| V2-B03, V2-B04 (inflação) e revisão do PR #44 por D-SECT e D-ID antes do merge dele (condiciona A.3) | DEV-012 |
| PR #44 (visual) | DEV-027, DEV-028, DEV-029 |
| Demais decisões V2-B01–B14 | Por entrega, conforme §14.1 e §19 |
O PR #61 é da linha 0.4.0 e não é dependência de entrega da 0.2.0 (§14.3). Escopos: 011 base modular; 012 catálogos v2; 013 calendário; 014 núcleo econômico; 015 comercial; 016 fluxo de caixa; 017 crédito; 018 instalações; 019 funcionários; 020 mercado; 021 contratos; 022 pilotos; 023 academia; 024 evolução; 025 IA administrativa; 026 persistência; 027 Empresa; 028 Pessoas; 029 Mercado; 030 integração e aceite.
Não atribuir IDs DEV posteriores a 030 sem especificação aprovada; o plano geral já define escopo das releases.

## 5. Arte e experimentos
Prioridade: ótima jogabilidade, interface simples, Android. Não produzir ativos sem tela consumidora ou necessidade de versão. Não gerar novas imagens/labs por ocupação. VIS-01–05 aprovados conceitualmente pelo criador; não implica integração técnica. VIS-06 R02 três conceitos e prévia R01 presentes no [Drive](https://drive.google.com/drive/folders/1lQR9Co9JwiksO6_9aUIyyiaomN5tac_W), listagem verificada, aprovação pendente. Pasta geral [Drive](https://drive.google.com/drive/folders/1GyY_42rXKSdtUm7tIxGbkru0qOc3uOpc). VIS-07 capacetes, 08 uniformes, 09 retratos, 10 instalações, 11 circuitos, 12 troféus, 13 UI gerencial, 14 UI esportiva, 15 ícones, 16 revisão: pendentes no fluxo de revisão, podem ter material anterior; retomar somente por necessidade/autorização. Preservar originais. Entrega visual exige upload e conferência, não só geração.
TEC-VIS-ESCOPO #76 propõe composição administrativa 2D por camadas, ainda não aprovada tecnicamente. VIS-LAB-003 #77 corrige corrida para mapa 2D, círculos numerados, 3/5 setores, 24/28/32 marcadores; relatório do executor informa 12 testes/244 asserções, 8 mutações, regressão 424/8551; movimentação sintética, sem Android físico, sem geometria final aprovada. Não reexecutado aqui. 3D interrompido e preservado. Não usar como motor definitivo.
LAB-001–018: PRs experimentais abertos, preservar e reutilizar apenas quando módulo consumidor for especificado. Não fechar, apagar, mesclar nem reexecutar indiscriminadamente. TEC-001 #15 e TEC-003 #33 integrados; diagnóstico TEC-002.1 adiado; REF-001 e CLAUDE.md integrados #4/#7.

## 6. Inventário verificável dos PRs abertos
Retrato histórico único dos PRs abertos (58, todos abertos antes da publicação ORG-002), mantido só aqui; a fila ORG-005 preserva prioridade, bloqueio, próximo ato e links e remete a esta tabela. A classe vem da triagem ORG-005 (#82), com #64 reclassificado de SUPERSEDIDO para EVIDENCIA porque seu checklist complementa #53/#66 (AUD-ORG-001 M04). Classe e encaminhamento são triagem operacional, não decisão de merge/fechamento. SHA completo identifica evidência; consultar estado atual no GitHub antes de agir. PR aberto não comprova testes, execução atual ou conclusão.
| PR | Título | Branch | HEAD | Classe (triagem ORG-005) | Encaminhamento |
|---|---|---|---|---|---|
| [#10](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/10) | LAB-001 — Protótipo experimental do motor de corrida | `lab/001-race-engine` | `7ed70297d551859c9e53f1ab9ca45a5d739362a6` | EXPERIMENTO | LAB experimental publicado; não integrar automaticamente; revisar no módulo consumidor |
| [#12](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/12) | LAB-002 — Laboratório de circuitos vetoriais 2D | `lab/002-circuit-designer` | `5560b985bf2d2f465ac10e1093be0f4e7cc0bbe7` | EXPERIMENTO | LAB experimental publicado; não integrar automaticamente; revisar no módulo consumidor |
| [#13](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/13) | LAB-003 — Laboratório experimental de balanceamento econômico | `lab/003-economic-balance` | `9328941581733931ca81aec405ddf4cd8aab3588` | EXPERIMENTO | LAB experimental publicado; não integrar automaticamente; revisar no módulo consumidor |
| [#16](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/16) | LAB-004 — Administração experimental das equipes adversárias | `lab/004-team-ai` | `44e3d1979f0e8f107b47596d61b4ba8f9a1f318b` | EXPERIMENTO | LAB experimental publicado; não integrar automaticamente; revisar no módulo consumidor |
| [#18](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/18) | LAB-005 — Calendário, passagem do tempo e eventos | `lab/005-calendar-engine` | `1873d3d09e5322ecf1e32a1b567ed73ca09b3ba0` | EXPERIMENTO | LAB experimental publicado; não integrar automaticamente; revisar no módulo consumidor |
| [#20](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/20) | ART-001: proposta técnica de organização dos recursos gráficos | `docs/art-001-recursos-graficos` | `576e907c3eca09eb92ef4147168cc9cd52a75b9d` | ARTE | Proposta de organização gráfica; reaproveitar quando necessário |
| [#22](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/22) | LAB-006 — Núcleo experimental de contratos profissionais | `lab/006-personnel-contracts` | `2c3df8859b7aa696f81a189e2337aee43c0956c9` | EXPERIMENTO | LAB experimental publicado; não integrar automaticamente; revisar no módulo consumidor |
| [#23](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/23) | TEC-002: APK experimental de validação do DEV-006 (prévia — não integrar) | `tech/002-dev006-preview` | `07169917c463fc6e69bc937241013fbb929e40b3` | EXPERIMENTO | APK experimental; não integrar |
| [#24](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/24) | LAB-007 — Evolução e envelhecimento dos pilotos | `lab/007-driver-development` | `267346a76fc4960a94b76feb6d4aeec5615c800a` | EXPERIMENTO | LAB experimental publicado; não integrar automaticamente; revisar no módulo consumidor |
| [#25](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/25) | LAB-008 — Experiência individual dos pilotos por circuito | `lab/008-track-experience` | `83ad7071ef8ac7e56583a78f085d12eef9c55fc4` | EXPERIMENTO | LAB experimental publicado; não integrar automaticamente; revisar no módulo consumidor |
| [#26](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/26) | LAB-009 — Adaptação ao carro e conhecimento do acerto | `lab/009-car-adaptation` | `7fa653a05b7ed1e8461658e78863ae3f10681a58` | EXPERIMENTO | LAB experimental publicado; não integrar automaticamente; revisar no módulo consumidor |
| [#27](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/27) | TEC-002.1 — Diagnóstico local de utilização no APK experimental (não integrar) | `tech/002.1-diagnostico` | `084041520290c2a6efdfc51e50f2b694c51f0535` | EXPERIMENTO | Diagnóstico experimental adiado |
| [#28](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/28) | LAB-010 — Fadiga e recuperação física dos pilotos | `lab/010-driver-fatigue` | `74763a7221a0aa32622a8e2362ab568d103631b1` | EXPERIMENTO | LAB experimental publicado; não integrar automaticamente; revisar no módulo consumidor |
| [#29](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/29) | LAB-011 — Combustível, autonomia e massa | `lab/011-fuel-consumption` | `99afdb9d35a870d33ad135f1b9867032bf0cb20b` | EXPERIMENTO | LAB experimental publicado; não integrar automaticamente; revisar no módulo consumidor |
| [#31](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/31) | LAB-012 — Sistema híbrido, bateria e recuperação de energia | `lab/012-hybrid-energy` | `08b07bcd4853d93b6681a931bad5384dbd98eadf` | EXPERIMENTO | LAB experimental publicado; não integrar automaticamente; revisar no módulo consumidor |
| [#32](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/32) | LAB-013 — Pneus, desgaste e temperatura por eixo | `lab/013-tyre-wear` | `ab3abc5ba0a089b0f7cb9374a5fef8c96d1ce2f0` | EXPERIMENTO | LAB experimental publicado; não integrar automaticamente; revisar no módulo consumidor |
| [#34](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/34) | LAB-014 — Meteorologia, água na pista e secagem dinâmica | `lab/014-weather-track` | `1dcccd383f0cfb216a467e36c33b5cff59686571` | EXPERIMENTO | LAB experimental publicado; não integrar automaticamente; revisar no módulo consumidor |
| [#37](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/37) | LAB-015 — Vida útil, desgaste e reparações de componentes | `lab/015-component-wear` | `0dcdcc1624baf54461c16dc22525f25fecb1ceeb` | EXPERIMENTO | LAB experimental publicado; não integrar automaticamente; revisar no módulo consumidor |
| [#38](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/38) | LAB-016 — Falhas mecânicas probabilísticas por distância | `lab/016-mechanical-failures` | `70e21e03e6d4fce40c210cd2792b3fd0793bcafd` | EXPERIMENTO | LAB experimental publicado; não integrar automaticamente; revisar no módulo consumidor |
| [#39](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/39) | Plano técnico: integração do diagnóstico TEC-002.1 na v0.1.0 (proposta, não integrar) | `docs/tec-002.1-plano-integracao-v010` | `2c9c0fe020886c1e23e603a571f1821959d8aa0d` | SUPERSEDIDO | Diagnóstico adiado PD/D08; não integrar |
| [#40](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/40) | LAB-017 — Comportamento térmico e sobrecarga dos freios | `lab/017-thermal-management` | `2d49b24846226a93dc989718a596c4558cf4a9e6` | EXPERIMENTO | LAB experimental publicado; não integrar automaticamente; revisar no módulo consumidor |
| [#42](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/42) | LAB-018 — Desempenho relativo por setor | `lab/018-sector-performance` | `a20393a402721332707147f1b994852ed2594a0b` | EXPERIMENTO | LAB experimental publicado; não integrar automaticamente; revisar no módulo consumidor |
| [#43](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/43) | DEV-009 — Configurações, preferências e localização | `dev/009-settings` | `e1eeebf8c95d69f8b7dbdae32d85c7be6119b350` | P0 | Implementado e auditado favoravelmente; autorização/CI/merge pendentes |
| [#44](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/44) | DESIGN-001 — Consolidação das aprovações visuais e regras | `docs/design-consolidacao-2026-12-08` | `714815df257ab9f10d6ee5031429b5e80c421331` | P1 | Design e decisões; compatibilizar ORG-001; não integrar versão conflitante |
| [#45](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/45) | DEV-010 — Verificação de prontidão para o primeiro APK v0.1.0 (documental, não integrar sem autorização) | `docs/dev-010-prontidao` | `e787196e8e50b56edad291206379e3bd7de0e8dd` | SUPERSEDIDO | Prontidão documental histórica; consultar #66 |
| [#46](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/46) | docs: instruções permanentes do ChatGPT e do Codex | `docs/instrucoes-chatgpt-codex` | `41af7c345c0e62da2cb1b82eb4afcb69f2436329` | SUPERSEDIDO | AGENTS e coordenação; consolidar ORG-003 |
| [#47](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/47) | docs: instruções permanentes para Grok Free | `docs/grok-auditor-instructions` | `0846d019f1b401685f684b9c8d575185b59e85bd` | SUPERSEDIDO | Manual histórico; preservar, sem novas atribuições |
| [#48](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/48) | docs: decisões aprovadas para DEV-010 | `docs/dev-010-approved-decisions` | `bac2fa0914c79524a27bbd84513aed3599d34a6e` | P0 | Decisões aprovadas; integrar após #43 conforme #66 |
| [#49](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/49) | DEV-010 — Etapa preparatória do ambiente de compilação Android (documental, não integrar sem autorização) | `docs/dev-010-ambiente` | `c7230caf3d19ada9d9e04f2bf40e6a09472c8aab` | SUPERSEDIDO | Preparação documental; reaproveitar sem repetir |
| [#50](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/50) | docs: relatório AUD-GROK-001 | `audit/grok-001` | `252920336e14dacf4deafb71f740f1df5237b36f` | EVIDENCIA | Auditoria consultiva; preservar |
| [#51](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/51) | docs: relatório AUD-GROK-002 | `audit/grok-002` | `db0938cca50fe3824d2ecc2b1bfdcf7f219f3b6b` | EVIDENCIA | Auditoria consultiva; preservar |
| [#52](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/52) | docs: decisões Q01–Q07 aprovadas para versão 0.2.0 | `docs/v020-approved-decisions` | `ea06817f665f5f3e66a4d7107c630b86f5bc7df9` | P1 | Decisões aprovadas; integração documental pendente |
| [#53](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/53) | DEV-010 — Especificação técnica do APK de teste v0.1.0 (documental, não integrar sem autorização) | `docs/dev-010-specification` | `4ba08badf0a3077bab6417ae4bf7ce82b0822d1b` | P0 | Especificação DEV-010; integrar após #48/#55 conforme #66 |
| [#54](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/54) | docs: relatório AUD-GROK-003 | `audit/grok-003` | `92f8bcdbd297eb3407f889d593da0d15b1ad60a1` | EVIDENCIA | Auditoria consultiva; preservar |
| [#55](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/55) | docs: decisões complementares aprovadas do DEV-010 | `docs/dev-010-complementary-decisions` | `01e0cdee6cd8cb1e3d7e98ed7a9e551970bb15dd` | P0 | Decisões aprovadas; integrar após #43 conforme #66 |
| [#56](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/56) | docs: relatório AUD-GROK-004 | `audit/grok-004` | `6afb56081afd07069807aea0912fd8eb83b7f985` | EVIDENCIA | Auditoria consultiva; preservar |
| [#57](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/57) | docs: decisões GP-01–GP-06 aprovadas para gestão de pessoas v0.2.0 | `docs/v020-people-approved-decisions` | `043959c10db8973a335927275717e6075cffe648` | P1 | Decisões aprovadas; integração documental pendente |
| [#58](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/58) | TEC-ANDROID-READY — Preparação do ambiente Android (rev. 1.3, encerramento; merge proibido) | `tech/android-ready` | `f8213d1936ff5e7a00d2b802d7517e1166a490f0` | EVIDENCIA | Evidência de preparação; merge proibido |
| [#59](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/59) | AUD-DEV-009-FINAL — Auditoria técnica independente | `audit/dev-009-final` | `4aa65f824eeada211b166d1e3e572c0b5d490082` | SUPERSEDIDO | Parecer anterior DEV-009; sucedido por #65 |
| [#60](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/60) | V020-PLAN — Plano técnico da versão 0.2.0 (documental, não integrar sem autorização) | `docs/v020-development-plan` | `52568992e73d471e2c241e2f89eb2189a0d315c2` | P1 | Plano v0.2.0; propostas não aprovadas; documentação permitida por Q07 |
| [#61](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/61) | TEC-SETORES-VARIAVEIS — Especificação de circuitos com três e cinco setores (merge proibido) | `docs/variable-track-sectors` | `cb19bf1bc63c57102dbabe521eed76e8a3628ad3` | ARTE | Especificação; merge proibido; compatibilizar antes da fase esportiva |
| [#62](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/62) | AUD-TEC-SETORES-VARIAVEIS — auditoria técnica independente | `audit/variable-track-sectors` | `b6d4c48f81108c876add12a3828eb7b37d6cd808` | EVIDENCIA | Auditoria de setores; preservar até fase esportiva |
| [#63](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/63) | PROD-003: símbolos das equipes — 30 vetores, PNG Android e máscaras (rascunho para auditoria) | `art/prod-003-simbolos-equipes` | `6eccee6142e2a29b85b55f9c8b991be574e6e1bd` | ARTE | Vetores preliminares; não confundir com aprovação VIS |
| [#64](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/64) | AUD-DEV-010 — Auditoria de prontidão do primeiro APK v0.1.0 | `docs/aud-dev-010` | `c9822dbd0a75a6b30be72a5b48e3cd9bdd6d093b` | EVIDENCIA | Parecer anterior; ler com #66 |
| [#65](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/65) | AUD-DEV-009-R2 — Parecer final das correções A01 e A02 | `docs/aud-dev-009-r2` | `780deda1c96b7722db2d3086ab32b8184fae254b` | P0 | Parecer favorável DEV-009 no SHA fixado; vincular ao #43 |
| [#66](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/66) | AUD-DEV-010-R2 — Encerramento documental da prontidão do APK v0.1.0 | `docs/aud-dev-010-r2` | `2120b09ad592f02648d2d18fba91103d97b9ddd2` | P0 | Parecer vigente DEV-010; aplicar critérios |
| [#67](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/67) | PROD-004: padrões de pintura dos carros — atlas 2D preliminar, máscaras e pranchas (rascunho para auditoria) | `art/prod-004-pinturas` | `0c3c14b1913f07c14964a21a8b992cc3b38aef07` | ARTE | Ativos preliminares; reaproveitar sob demanda |
| [#68](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/68) | VIS-LAB-001 — Laboratório experimental de personalização gráfica (merge proibido) | `lab/vis-001-customizacao` | `4fa850527a64b7513859f68bdcd6d3b94ac846bb` | EXPERIMENTO | Experimental; merge proibido |
| [#69](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/69) | AUD-VIS-001 — parecer independente da personalização gráfica | `audit/aud-vis-001` | `b32327d87a168022f135f180b2dd7d9e60daf93b` | Rascunho | Evidência de auditoria; preservar |
| [#70](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/70) | PROD-005: capacetes e uniformes — atlas 2D preliminar, máscaras e pranchas (rascunho para auditoria) | `art/prod-005-capacetes-uniformes` | `bf2107805d03250e4e386bf3bee409198cd345c0` | Rascunho | Ativos preliminares; adiar até consumidor |
| [#71](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/71) | VIS-LAB-002 — Protótipo de geometria 3D e UV dos monopostos (experimental, merge proibido) | `lab/vis-002-car-models` | `d7f0d55a69fa6c6290b1bf27bf2bbe55ae905999` | EXPERIMENTO | Experimental preservado; merge proibido |
| [#72](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/72) | PROD-006: sistema de produção de retratos — especificação, pipeline e manifesto (rascunho para auditoria) | `art/prod-006-retratos` | `92fcc99dd963f63247b42b176fb88d9c2c350c7d` | Rascunho | Pipeline proposto; adiar até consumidor |
| [#73](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/73) | AUD-VIS-002 — parecer independente dos modelos 3D, capacetes e uniformes | `docs/aud-vis-002` | `8dc5eeedeec5e6b2ac34dc037452b215de7a928b` | Rascunho | Evidência de auditoria visual; consultar quando necessário |
| [#74](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/74) | VIS-CORR-001 — correções experimentais de decalques, pintura e UV | `lab/vis-corr-001` | `d2f9dd8758d7216691b03de84f568ebf8f83ffcd` | Rascunho | Experimento preservado; fora do caminho crítico |
| [#75](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/75) | docs: protocolo obrigatório de produção visual para todos os agentes | `docs/protocolo-visual-agentes` | `8b9bffb23b7e2d9a619debf6cad2c47d63194cde` | Rascunho | Consolidar em ORG-003; não integrar isoladamente |
| [#76](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/76) | TEC-VIS-ESCOPO — apresentação administrativa e marcadores de pista | `docs/tec-vis-escopo` | `373e12eee0d656cfa8a5d656ad25cf612bf6db0e` | Rascunho | Proposta técnica; aguarda decisão |
| [#77](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/77) | VIS-LAB-003: mapa 2D das sessões (correção de escopo; 3D interrompido e preservado) | `lab/vis-003-race-rendering` | `79f403af20a116e564c7f741ee00dcb44a8db85a` | EXPERIMENTO | Experimental 2D publicado; auditoria pendente; preservar 3D interrompido |
| [#78](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/78) | ORG-001 — Consolidar decisões aprovadas e precedências normativas | `docs/org-001-decisoes-vigentes` | `dc89addb297cc911b5a1aa4cd22ae9b0f028aa3d` | Rascunho | ORG-001 publicado; auditoria e integração pendentes |

## 7. Estados de controle e atualização
Estados propostos: planejada; especificada; bloqueada; autorizada; em execução; publicada; em auditoria; aprovada tecnicamente; autorizada para integração; integrada; validada; experimental preservada; suspensa. Não confundir aprovação visual, CI, teste físico e integração. Só mudar estado com evidência e autorização aplicável. Cada tarefa futura registra ID, versão, agente destinatário, finalidade/consumidor, escopo permitido, dependências, especificação e SHA, autorização, branch/PR, testes, parecer e próxima ação. Atualização deste controle por branch/PR conforme proteção; na ausência de atualização consultar fontes reais e declarar desatualização. ORG-004 poderá automatizar verificações; nenhuma automação criada nesta entrega. Atualizações posteriores do estado vivo ficam no GitHub e na fila; não reemitir este inventário a cada mudança.
## 8. Limites da conferência
Consulta de metadados GitHub (main, 58 PRs abertos, PRs fechados integrados, árvore documental), ORG-001, plano geral, mapa DEV-011–030, auditoria #66, descrição #77 e listagem Drive VIS-06. Não inspecionados integralmente código, CI atual de todos os PRs, branches sem PR, sessões locais dos agentes, arquivos visuais ou testes independentes. Não é auditoria de código. Nenhuma alteração em runtime, merge, fechamento de PR, exclusão, APK ou nova tarefa. 
