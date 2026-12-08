**AUD-GROK-001 — Parecer consultivo de prontidão para o primeiro APK jogável (v0.1.0)**

Encaminhar ao ChatGPT (coordenação). Escopo somente leitura. Nenhum arquivo, commit, merge ou APK foi produzido. Testes Godot não foram reexecutados nesta sessão.

| Campo | Valor |
|---|---|
| Repositório | [brumluispaulo-cpu/F-rmula-1000-manager](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager), privado |
| SHA auditado da `main` | `1cff3aa8c739a1915582a625268d15b18a5e3f9a` (08/12/2026 19:09:26Z) |
| Commit | Merge do PR [#41](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/41): especificação DEV-009 |
| CI nesse SHA | Check `smoke` **success** ([run 48138711597](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/actions/runs/48138711597/job/147734120405)). A API de status combinado veio vazia/`pending`; o que vale é o check do Actions |
| Versão no código | `0.0.1-dev.1` em [project.godot](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/1cff3aa8c739a1915582a625268d15b18a5e3f9a/project.godot) |

**Parecer:** a `main` não está pronta para o APK consolidado v0.1.0. A fundação DEV-001 a DEV-008 está integrada. Falta o DEV-009 na `main`, a especificação do DEV-010 e as decisões do criador antes de qualquer build. O “primeiro APK jogável” do plano é o shell da fundação (criar, navegar, salvar, idioma), não uma corrida. Nenhum P0 foi confirmado. Isto não é aprovação irrestrita.

## 1. Estado da `main`

Último commit: merge documental do DEV-009. O código de produto para nesse ponto é o DEV-008 (saves), mergeado em `b0bf6aee` pelo PR [#36](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/36).

Integrações observadas na `main` (PRs mergeados):

| ID | PR | O que entrou |
|---|---|---|
| DEV-001 | [#1](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/1) | Godot 4.7.2, Compatibility, cena principal |
| DEV-002 | [#3](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/3) | Núcleo, contratos, dispatcher |
| DEV-003 | [#6](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/6) | Tema e componentes |
| DEV-004 | [#9](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/9) | Catálogos v1 e validação |
| DEV-005 | [#14](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/14) | Estado da carreira, dinheiro inteiro, RNG |
| DEV-006 | [#19](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/19) | Criação da equipe |
| DEV-007 | [#30](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/30) | Menu, navegação, painel Início |
| DEV-008 | [#36](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/36) | Cinco slots, cópias, recuperação |
| TEC-001 | [#15](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/15) | Ferramentas de exportação Android |
| TEC-003 | [#33](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/33) | Validador de artes |
| Docs DEV-009 | [#41](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/41) | Só especificação |

Cena principal: `res://ui/composition/app_root.tscn`. `modules/` só tem README (vazio de código). `assets/` só tem README. `localization/` só tem README. `simulation/` tem apenas `rng_pm48271.gd` e `logical_clock.gd`. O próprio README diz que o motor esportivo não está ali.

O workflow [`.github/workflows/smoke.yml`](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/1cff3aa8c739a1915582a625268d15b18a5e3f9a/.github/workflows/smoke.yml) roda `tools/run_tests.sh` em push na `main`/`dev/**` e em todo PR. Não li o log; não confirmo a contagem 424/424 citada nos commits do DEV-008.

## 2. Entregas DEV e LAB

**Concluídas e na `main`:** DEV-001 a DEV-008 (especificação + implementação + relatórios/auditorias em `docs/entregas/`). TEC-001 e TEC-003. Especificações documentais DEV-002 a DEV-009.

**Especificada, não implementada na `main`:** DEV-009. O arquivo `docs/entregas/DEV-009.md` abre com “Especificado, não implementado.” A implementação está só no PR [#43](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/43) (`dev/009-settings` @ `6d5720e2`). Relatório dessa branch: correções C01–C03, “aguardando aprovação final do ChatGPT”. Check `smoke` success. `mergeable: MERGEABLE`, `mergeStateStatus: CLEAN` contra a `main` atual. +3579/−310, 67 arquivos. Não revisei o diff inteiro.

**Não especificada na `main`:** DEV-010. Não existe `docs/entregas/DEV-010.md`. Há verificação documental no PR [#45](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/45), que declara não ter compilado APK.

**LAB — todos abertos, nenhum mergeado.** Não há PR fechado sem merge na lista consultada. Amostra lida: LAB-001, LAB-005 e LAB-018 vivem em `tests/experiments/…`, fora de `core`, `ui` e `persistence`. Os outros PRs LAB também só marcam alterações em `tests/` e `docs/`.

| PR | Entrega | Base da `main` no PR | Situação |
|---|---|---|---|
| [#10](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/10) | LAB-001 motor de corrida | `e3b5ee05` | protótipo aberto |
| [#12](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/12) | LAB-002 circuitos 2D | `f5d7b133` | protótipo aberto |
| [#13](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/13) | LAB-003 economia | `9d0a78a4` | protótipo aberto |
| [#16](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/16) | LAB-004 IA de equipes | `9d0a78a4` | protótipo aberto |
| [#18](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/18) | LAB-005 calendário | `f4955ad6` | protótipo aberto |
| [#22](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/22) | LAB-006 contratos | `11b3e56a` | protótipo aberto |
| [#24](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/24)–[#26](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/26), [#28](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/28), [#29](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/29), [#31](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/31), [#32](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/32), [#34](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/34) | LAB-007 a LAB-014 | `11b3e56a` ou `f97992ec` | protótipos abertos |
| [#37](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/37) | LAB-015 desgaste | `92af4829` | protótipo aberto |
| [#38](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/38), [#40](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/40) | LAB-016 e LAB-017 | `8fb84094` | protótipos abertos |
| [#42](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/42) | LAB-018 setores | `1cff3aa8` (atual) | protótipo aberto |

**Em andamento no caminho da v0.1.0:** só o DEV-009 (PR #43). DEV-010 ainda não começou como entrega.

## 3. Pull requests abertos e dependências

27 PRs abertos. Nenhum é rascunho.

No caminho crítico, todos com base `1cff3aa8`:

- [#43](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/43) DEV-009 — depende de DEV-008, já na `main`. Bloqueia o DEV-010 segundo o plano.
- [#45](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/45) prontidão DEV-010 — documental; depende do DEV-009 aprovado e de decisões do criador. Não substitui `DEV-010.md`.
- [#44](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/44) DESIGN-001 — só docs (7 arquivos). Não li o conteúdo. O DEV-010 cita identidade ainda não registrada.
- [#20](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/20) ART-001 — só docs, base antiga `688f55bf`.
- [#39](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/39) plano do diagnóstico TEC-002.1 — só docs, base `8fb84094`. O próprio título diz para não integrar.
- [#46](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/46) e [#47](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/47) — instruções de agentes. Fora do jogo.

Fora da `main` e empilhados:

- [#23](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/23) TEC-002, APK experimental do DEV-006, base `11b3e56a`. Altera `project.godot`, `export_presets.cfg` e `tools/android/`. Título: não integrar.
- [#27](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/27) TEC-002.1 tem base `tech/002-dev006-preview`, não a `main`. Depende do #23. Título: não integrar.

Os LAB não dependem uns dos outros no código: cada um acrescenta a própria pasta em `tests/experiments/`. As bases, porém, estão atrás da `main`, exceto o LAB-018. Não executei merge de prova.

## 4. O que está implementado e testado

Observado no código da `main`, com testes no repositório e CI `smoke` verde. Eu não reexecutei a suíte.

- Abertura headless, arquitetura em camadas, tema/UI reutilizável.
- Catálogos v1: `career_defaults`, `categories`, `countries`, `facilities`, `facility_levels`, `identity_symbols`, `investor_profiles`, `investors`, `livery_templates`, `manifest`.
- Estado de carreira, IDs, dinheiro em inteiro, RNG `pm48271-v1`, relógio lógico (1 tick = 500 ms).
- Criação de equipe (nome, país, cores, símbolo) e painel Início.
- Navegação real: menu, créditos, slots, criação, Início. `docs/NAVEGACAO.md` rev. 1.3. Módulos futuros continuam fora dessas rotas; a rota `settings` ainda não existe na `main`.
- Saves locais: cinco slots, formato v1, transação por rename, cópias, exclusão. Contrato em `docs/SALVAMENTOS.md`.
- Ferramentas Android e validador de arte. `assets/` não tem arte final.

Telas em `ui/screens/`: créditos, menu, Início, slots, criação. Não há tela de corrida, calendário, oficina, pilotos ou configurações.

## 5. O que existe só na documentação (ou só em protótipo)

Na `main`, só como regra escrita (GDD consolidado rev. 1.2.0, plano, contratos): economia jogável, teto, empréstimos, reputação, contratos de pessoal e pilotos, instalações operando, engenharia, estoque, sessões, corrida, IA de campeonato, meteorologia, pneus, híbrido, combustível, falhas, temporadas e tutorial.

Os LAB repetem fatias disso em `tests/experiments/`, sem ligação com a sessão da carreira. São protótipos. Não são funcionalidade integrada.

Catálogos de instalações e investidores são dados de criação/cotação (DEV-004/006). O README de `core/` afirma que a validação não aplica regras econômicas. Não tratar esses JSON como economia implementada.

## 6. Requisitos mínimos do primeiro APK

Fonte: `docs/PLANO-DE-DESENVOLVIMENTO.md`, release **0.1.0 Fundação**, aceite de DEV-001–010.

O APK precisa de: Android 10+, navegação, criar/carregar/excluir com confirmação, cinco vagas, duas cópias e recuperação, offline, pt-BR/en, preferências persistentes, módulos futuros bloqueados, testes aplicáveis. Não exige corrida, calendário nem engenharia. Isso é 0.2.0 em diante.

Contra a `main` atual:

| Requisito do 0.1.0 | Situação |
|---|---|
| Godot, arquitetura, UI, dados mínimos, criação, saves | Presentes |
| pt-BR/en e preferências persistentes | Ausentes na `main`; prontos para auditoria no PR #43 |
| Módulos futuros bloqueados | Sim na navegação atual |
| APK de teste da fundação + relatório DEV-010 | Não existem |
| Aprovação do criador para compilar | Não consta neste repositório |

O PR #45 acrescenta impedimentos que o plano não resolve sozinho: `version` ainda `0.0.1-dev.1`, sem ícone/splash, pacote provisório `dev.formula1000.bootstrap`, keystore debug efêmero, SDK/Gradle ausentes na sessão em que aquele documento foi escrito, e nenhum aparelho. Não reexecutei `android_doctor.sh`. Esses itens são afirmação do PR #45, não medida desta auditoria.

## 7. Caminho crítico

1. ChatGPT encerra a auditoria do PR #43 e o criador autoriza o merge. Sem isso o aceite do 0.1.0 falha.
2. Confirmar o CI da `main` depois desse merge.
3. Criador decide, antes da especificação do DEV-010: versão e `versionCode`; keystore debug estável ou desinstalação entre builds; paisagem fixa ou `sensor_landscape`; se o APK de teste sai sem ícone/splash e com o nome “Fórmula 1000 DEV”; se o diagnóstico TEC-002.1 fica para depois (recomendado: adiar).
4. Especificar `docs/entregas/DEV-010.md` e autorizar a sessão de build. Aceite explícito das licenças do Android SDK, se o setup precisar baixar o SDK.
5. Na sessão autorizada: doctor com saída 0, preset 0 (`minSdk` 29, arm64), `verify_android_apk.sh`, APK fora do repositório com SHA-256.
6. O criador testa no aparelho e o resultado volta ao relatório. Sem isso o APK não está verificado.

Não colocar LAB, TEC-002, TEC-002.1 nem ART-001 nesse caminho.

## 8. Gargalos e riscos

- O DEV-010 é serial: uma entrega, um ambiente efêmero, licenças e aparelho na mão do criador.
- O APK do TEC-002 não é o APK da v0.1.0. A base é o DEV-006, anterior a saves e navegação atuais. Instalá-lo não mede a `main`.
- Keystore debug que muda a cada sessão impede atualizar por cima (risco registrado no PR #45; não reproduzido aqui).
- Trocar `applicationId` depois não migra saves (aviso já citado pelo DEV-008 no PR #45).
- Vários PRs abertos convidam merge fora de ordem. Os títulos já dizem “não integrar”; o risco é operacional.

## 9. O que pode andar em paralelo

Sem conflito de caminho observado:

- Auditoria do PR #43 (única frente de código do 0.1.0).
- PRs só de instrução #46 e #47, desde que não editem os mesmos arquivos do #43.
- LAB em pastas próprias de `tests/experiments/`, sem merge na `main`.
- Leitura do DESIGN-001 (#44) e do ART-001 (#20) para a decisão de marca. Não bloqueiam um APK de teste se o criador mantiver nome e ícone provisórios.

Não em paralelo com o #43, no mesmo arquivo:

- PR #45 também altera `docs/REFERENCIAS-EXTERNAS.md`, no mesmo trecho em que o #43 acrescenta linhas. Merge dos dois sem rebase tende a conflito. Confirmei os dois patches; não fiz o merge.

Não paralelizar com o DEV-010:

- #23 e #27, porque editam `export_presets.cfg`, `project.godot` e `tools/android/`.

## 10. Lacunas GDD × código

O GDD consolidado (rev. 1.2.0, blob `22e8d88d`, 436 linhas, seções 1–10) descreve o jogo inteiro. Na `main` há fundação de carreira e casca de UI. O plano reparte o resto:

| Release | No GDD | No código da `main` |
|---|---|---|
| 0.1.0 | Saves, idiomas, preferências, APK | Falta idioma/preferência e o APK |
| 0.2.0 | Calendário, economia, contratos, instalações, funcionários, pilotos, reputação | Só dados de catálogo e protótipos LAB-003 a LAB-010 |
| 0.3.0 | Projetos, materiais, fábrica, estoque, manutenção, 3D | LAB-015 a LAB-018 são experimentos; `assets/` vazio |
| 0.4.0 | Circuitos, corrida, IA, temporada, tutorial, áudio | LAB-001, LAB-002, LAB-004, LAB-011 a LAB-014 isolados; sem áudio |
| 1.0.0 | Calibração, 100 temporadas, três faixas Android | Não iniciado |

## Achados

Nenhum P0 confirmado. Não reexecutei testes nem procurei regressão linha a linha no DEV-008. “Sem P0” significa que esta leitura não achou bloqueio, perda de dados ou falha grave no código integrado.

| ID | Pri. | Evidência | Esperado × observado | Confiança |
|---|---|---|---|---|
| F01 | P1 | Plano, aceite DEV-009; `localization/README.md`; PR #43 aberto | v0.1.0 exige pt-BR/en e preferências na `main`. Hoje só a spec está na `main` | Alta |
| F02 | P1 | `docs/entregas/` vai até `DEV-009.md`; PR #45 cria `docs/tech/DEV-010-PRONTIDAO.md` e diz que falta a spec | Sem `DEV-010.md` não há entrega autorizável de APK | Alta |
| F03 | P1 | `project.godot` `0.0.1-dev.1`; PR #23 base `11b3e56a`, título “não integrar” | Não há APK consolidado da `main` atual. O APK experimental não representa DEV-007/008 | Alta |
| F04 | P1 | PR #45 R19; esta sessão não tem aparelho nem build | Teste físico do APK da fundação não foi feito e não pode ser feito aqui | Alta quanto à ausência; o detalhe do SDK é do PR #45 |
| F05 | P2 | Patches do #43 e do #45 em `docs/REFERENCIAS-EXTERNAS.md` | Os dois PRs documentais do caminho crítico editam o mesmo arquivo | Alta |
| F06 | P2 | Bases dos LAB e do #23/#27/#39/#20 diferentes de `1cff3aa8` | Branches experimentais desatualizadas. Conflito real não testado. Pastas de experimento parecem disjuntas | Média |
| F07 | P2 | `assets/README.md`; `application/config/icon` ausente em `project.godot`; PR #45 R10–R12 | APK sairia com ícone do motor e nome “Fórmula 1000 DEV”, salvo decisão contrária | Alta para o código; a marca é decisão aberta |
| F08 | P3 | Último parágrafo do plano: “DEV-001 especificado, aguardando implementação… Nenhum APK ou teste executado” | O texto está obsoleto: DEV-001–008 estão na `main` e o CI `smoke` passou | Alta |
| F09 | P3 | `docs/NAVEGACAO.md` §2: “o progresso se perde ao fechar” | Pode ser resíduo anterior ao DEV-008. Não li a tela para confirmar se a UI ainda diz isso | Baixa (hipótese) |

## Limitações

Não lidos por inteiro: GDD mestre (222 437 bytes), registro de decisões (115 288 bytes), diff completo do PR #43, corpos dos 18 LAB, conteúdo do DESIGN-001, logs do Actions. Não executei Godot, `run_tests.sh`, `android_doctor.sh` nem compilação. A busca de código da API devolveu resultado vazio/incompleto no repositório privado. A primeira leva de chamadas GitHub nesta conversa deu 404; a seguinte acessou o repositório.

## Próximos passos sugeridos

1. Auditar e, se o parecer fechar, autorizar o merge só do PR #43.
2. Não mergear LAB, #23, #27 nem #39 na frente do APK.
3. Criador responde às decisões da seção 7.
4. Especificar o DEV-010 com diagnóstico explicitamente adiado, salvo ordem contrária.
5. Só então autorizar a sessão de build.

**CONTINUAR NO CHAT ATUAL** para esclarecer este parecer. **NOVO CHAT** para a próxima auditoria independente.

## Complemento — decisões do PR #48

Acrescentado em 08/12/2026, depois do parecer acima, que permanece integral. Fonte lida, não alterada: PR [#48](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/48), branch `docs/dev-010-approved-decisions` @ `bac2fa0914c79524a27bbd84513aed3599d34a6e`, arquivo `docs/entregas/DEV-010-DECISOES.md` (23 linhas, PR aberto, não mergeado). O próprio registro diz que não substitui a especificação DEV-010 e não autoriza compilação, implementação ou merge.

“Resolvida” aqui significa que a escolha deixou de estar em aberto. Nenhuma decisão foi aplicada a código, preset ou `project.godot` por esta publicação.

### Resolvidas como escolha

| Decisão | Texto aprovado | Pendência da auditoria que a escolha encerra |
|---|---|---|
| D01 | Versão do APK: 0.1.0; versionCode 1 | O item 3 do caminho crítico e o R08 do PR #45, na parte “qual versão usar”. Não aplica o valor na `main` e não cria o APK |
| D02 | Nome exibido: Formula Empire Manager | A alternativa deixada em aberto de manter “Fórmula 1000 DEV” até haver marca. O nome provisório do preset deixa de ser a escolha |
| D03 | Orientação: horizontal fixa | A alternativa `sensor_landscape` (R09). Coincide com `window/handheld/orientation=0` já observado na `main`; não exige mudança para cumprir a escolha |
| D04 | Android mínimo: Android 10 / API 29 | Confirma o aceite do plano e o preset 0. Não havia escolha contrária em aberto no código auditado |
| D05 | Arquitetura: ARM64 (`arm64-v8a`) | Confirma o preset 0. Não havia escolha contrária em aberto no código auditado |
| D06 | Assinatura: keystore de teste estável, fora do GitHub | A alternativa do R07 entre desinstalar a cada build ou guardar keystore estável. Fica a opção estável, fora do repositório |
| D08 | Diagnóstico TEC-002.1: adiar integração | A pergunta do item 3 do caminho crítico. O adiamento recomendado no parecer passa a ser decisão. #23, #27 e #39 continuam fora desta entrega |

### Parciais

| Decisão | O que ficou decidido | O que o próprio PR #48 deixa pendente |
|---|---|---|
| D07 | Ícone e splash: identidade aprovada, se os recursos estiverem disponíveis | Tratamento da ausência dos recursos visuais. Não inventar substitutos definitivos. F07 permanece aberto quanto ao que o APK mostra se a arte não estiver disponível |
| D09 | Teste físico obrigatório no aparelho do criador | Não executa o teste. F04 continua aberto até haver evidência no relatório da entrega |

D06 encerra a escolha, não a operação: o keystore não está no GitHub e não deve ser versionado. Fornecê-lo na sessão de build continua pré-requisito, não decisão em aberto.

### Permanecem abertas

Não são resolvidas por D01–D09:

- F01 — DEV-009 fora da `main` (PR #43). O PR #48 mantém essa dependência e manda concluir a aprovação e a integração antes do build.
- F02 — não existe `docs/entregas/DEV-010.md`. O registro não substitui a especificação.
- F03 — não há APK consolidado da `main`. O número 0.1.0 está decidido e ainda não está em `project.godot` (`0.0.1-dev.1` no SHA auditado).
- F04 — teste físico não realizado.
- F05 — #43 e #45 editam `docs/REFERENCIAS-EXTERNAS.md`.
- F06 — bases experimentais atrás de `1cff3aa8`. Os LAB e o TEC-002.1 permanecem fora da integração, por D08 e pelo limite do PR #48.
- F08 — parágrafo final obsoleto de `docs/PLANO-DE-DESENVOLVIMENTO.md`.
- F09 — hipótese não verificada em `docs/NAVEGACAO.md` §2.
- `applicationId` definitivo.
- Aceite das licenças do Android SDK, quando o setup precisar.
- Autorização operacional de build, doctor com saída 0 e APK fora do repositório com SHA-256.
- CI da `main` depois de um eventual merge do DEV-009.
- Disponibilidade real das artes de ícone e splash.

Nenhum P0 novo. Esta seção não reexecuta testes, não altera código e não inicia a AUD-GROK-002.
