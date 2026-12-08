# DEV-009 — Relatório de entrega: Configurações, preferências e localização

Status: CORREÇÕES DA AUDITORIA (rodada 1: C01–C03) — aguardando aprovação final do ChatGPT | Alvo: v0.1.0 | Data: 08/12/2026
Branch: `dev/009-settings` | Base: `main` @ `1cff3aa` (DEV-008 integrado em `b0bf6ae` e especificação DEV-009 em `1cff3aa`) | Executor: Claude
Contrato técnico: [docs/PREFERENCIAS-E-LOCALIZACAO.md](../PREFERENCIAS-E-LOCALIZACAO.md)

## 1. Resumo

| Item | Situação |
| --- | --- |
| Configurações | Ativa no menu, inclusive com carreira em memória; ida e volta sem tocar sessão, slot, rascunho, sequência, RNG nem estado de salvamento |
| Preferências | Idioma (pt-BR, en), tamanho do texto (pequeno, normal, grande), limite de 30/60 FPS e três volumes 0..100 (motores, interface, alertas), editados num rascunho e aplicados só com "Aplicar" |
| Arquivo | `user://preferences/settings.json`, separado dos saves: JSON canônico estrito, protocolo temporário → releitura → rename → releitura, cópia anterior e preservação de arquivo inválido ou de versão desconhecida |
| Localização | Tabelas pt-BR/en em `localization/`, fachadas `AppText`/`TeamCreationText` mantidas, nomes de catálogo pelo `nameEn`, moeda e data no formato do idioma, motivos técnicos sempre traduzidos |
| Efeitos | `Engine.max_fps` e barramentos `Engines`/`Interface`/`Alerts` só pelo adaptador `platform_effects.gd`; nenhum som, música ou motor de som |
| R-DEV008-02 | Corrigido: estado indeterminado de salvamento exige confirmação ao sair ou trocar de carreira, mesmo com snapshot igual |

**Fora do escopo:** APK e medições em aparelho (DEV-010), integração do diagnóstico TEC-002.1, sons reais, modo bateria, conta, rede e telemetria, e mudança de marca, `applicationId`, ícone ou splash.

**Resultado:**

| Item | Valor |
| --- | --- |
| Testes | **454/454**: os 424 do DEV-008 preservados e 30 novos |
| Asserções | **9.971**, das quais 1.209 nos testes novos |
| Smoke | SUCESSO |
| Catálogos | 92 registros; PCK dos dois presets, agora conferindo também os arquivos do DEV-009, com controle negativo |
| Mutações | 24 de 24 detectadas |
| Capturas reais | 10 |

## 2. Integrações prévias

| Item | Registro |
| --- | --- |
| **DEV-008** | Parecer final (comentário 7526262993) registrado em `DEV-008-AUDITORIA.md`, com as ressalvas para o DEV-010, no commit `c1c191c` (só documentação). CI do PR 48137266082 success; merge `b0bf6ae`; CI da `main` 48137973892 success |
| **Especificação DEV-009** | PR nº 41, aberto a partir da branch `docs/dev-009-specification`. Revisão documental feita, CI do PR 48137998441 success, merge `1cff3aa` |
| **Divergência** | Nenhuma normativa. A especificação deixava o formato do arquivo e a semântica de Aplicar como propostas técnicas; as decisões estão no §3 |

## 3. Implementação

| Requisito | Onde |
| --- | --- |
| §1 Preferências, domínio e padrões | `core/contracts/preferences.gd` (contrato puro, conjunto fechado) |
| §1 Tela, rascunho, Aplicar, Voltar, Restaurar | `ui/screens/settings/settings_screen.gd`; rota `settings` em `ui/navigation/app_router.gd`; fluxo e diálogos em `ui/composition/app_root.gd` |
| §1 Semântica de Aplicar, sem armazenamento, indeterminado | `ui/composition/preferences_coordinator.gd` |
| §1 30/60 FPS e volumes | `ui/composition/platform_effects.gd` (único ponto com `Engine.max_fps` e `AudioServer`) |
| §2 Arquivo e protocolo | `persistence/preferences/preferences_store.gd` (usa `LocalSaveFs` e o decodificador JSON estrito dos catálogos) |
| §3 Tabelas e idioma | `localization/pt_br.gd`, `localization/en.gd`; `ui/screens/ui_locale.gd`; `ui/composition/localization_setup.gd` |
| §3 Fachadas, catálogo, moeda, motivos | `ui/screens/app_text.gd`, `team_creation_text.gd`; criação, Início e cartões de slot usam `catalog_name`; estado de salvamento e erros de carga usam `Text.reason` |
| R-DEV008-02 | `SaveCoordinator.is_dirty` devolve verdadeiro com `indeterminate` |

**Decisões técnicas**, detalhadas no contrato:

- **Formato:** JSON canônico em ASCII. O documento passa pelo decodificador estrito já revisado e ainda precisa ser idêntico à forma canônica; isso recusa duplicatas, `60.0`, `1e2` e variações. A forma canônica garante números inteiros exatos.
- **Arquivo inválido ou de versão desconhecida:** nunca é apagado. Gravar exige confirmação, e ele vira `settings.rejected.json`. "Restaurar padrões" confirmado vale como essa autorização.
- **Aplicar:**
  - falha antes do commit mantém as preferências anteriores e o rascunho;
  - indeterminado relê o arquivo: se confere, é sucesso; senão aplica na sessão com aviso explícito e deixa "Aplicar" ativo;
  - sem armazenamento, só "Aplicar sem gravar", com aviso.
- **Idioma:**
  - estado explícito em `ui_locale.gd`, instalado pela composição e reinstalado em pt-BR pelo runner antes e depois de cada teste;
  - nada usa o locale do sistema nem o TranslationServer;
  - a UI não carrega `localization/` (camada de recursos); só a composição o faz, sem relaxar o verificador.
- **Reconstrução:** aplicar idioma ou tamanho remonta só a tela atual, preservando foco e rolagem; modais são invalidados. As demais telas já nascem com o idioma e o perfil vigentes.
- **Composição:** `localization_setup.gd`, `platform_effects.gd` e `preferences_coordinator.gd` entraram na lista exata de arquivos autorizados, sem exceção por pasta.
- **Testes sem efeitos globais:** `configure()` sem preferências usa um coordenador sem armazenamento e nenhum efeito. Os testes de efeitos reais restauram `Engine.max_fps` e removem os barramentos criados; o runner reprova qualquer teste que deixe `Engine.max_fps` alterado.

## 4. Testes

| Teste | Arquivo | Testes / asserções | Cobertura |
| --- | --- | --- | --- |
| T01 | runner completo | 424 anteriores | regressão (§5) |
| T02 | `test_dev009_t02_preferences_store.gd` | 7 / 95 | Padrões sem criar arquivo; JSON canônico exato e reinício; recusa estrita de tipos, domínio, chave extra e ausente sem gravar; 11 variantes corrompidas, NUL, não ASCII, tamanho e versão desconhecida; corrompido, desconhecido e recuperado preservados byte a byte, com substituição só confirmada e cópia guardada; **falha injetada em cada operação crítica** (pasta, escrita parcial, leitura atual, conferência do temporário, backup, commit, releitura final indeterminada); temporário interrompido; **cinco slots de carreira com bytes idênticos** |
| T03 | `test_dev009_t03_settings_ui.gd` | 8 / 58 | Configurações com carreira viva salva e alterada; voltar com alteração e cancelar; aplicar idioma com foco restaurado, arquivo gravado, sessão, slot e estado de salvamento idênticos e **nenhuma escrita de save**; Continuar depois; descartar; falha antes do commit com texto traduzido e nova tentativa; indeterminado comprovado e persistente; sem armazenamento; versão desconhecida com cancelar, restaurar padrões e cópia guardada; reinício sem carreira; R-DEV008-02 |
| T04 | `test_dev009_t04_localization.gd` | 4 / 58 | Paridade de chaves e marcadores; fallback (en → pt-BR → ""), idioma inválido recusado, motivos desconhecidos genéricos, moeda, data e catálogo; **varredura dos textos visíveis e acessíveis** de menu, créditos, carregar com estados mistos, diálogo de recuperação, nova carreira, os quatro passos da criação, Início, configurações e diálogo de descarte, nos dois idiomas (nada de chave crua, marcador sem valor ou português na interface em inglês); cinco trocas de idioma com estado, sequência, RNG, slot e nome Unicode do jogador intactos e nenhuma operação de save |
| T05 | `test_dev009_t05_effects.gd` | 4 / 34 | Três perfis na tela presente e na seguinte, com fonte efetiva crescente; 30 → 60 → 30 FPS reais sem tocar física, escala de tempo nem carreira; barramentos nomeados e idempotentes; 0/50/100 com mute e dB corretos, independentes, Master intacto; nenhum reprodutor de áudio |
| T06 | `test_dev009_t06_layout.gd` | 3 / 93 | Matriz DEV-003 (1280×720, 1440×720, 1600×720, 1920×1080, 960×540) em ambos os idiomas e nos três tamanhos, com aviso de recuperação: sem estouro de largura, rodapé na área segura, só rolagem vertical, foco inicial e após editar, último bloco alcançável; insets assimétricos, modal na área segura com foco preso, troca de idioma sem modal obsoleto; slots e criação em inglês com texto grande em 960×540 |
| T07 | `test_dev009_t07_architecture.gd` | 4 / 871 | Telas sem arquivo, Engine, AudioServer, OS, TranslationServer, JSON nem persistência; tabelas só com constantes e carregadas só pela composição; `max_fps`/`AudioServer` só no adaptador; nada de física, escala de tempo, locale do sistema ou rede; preferências separadas dos saves e fora do núcleo e da simulação |
| T08 | este relatório e o contrato | — | — |

**Isolamento:** preferências e saves de teste ficam em `user://_test_saves/<id>/` e são apagados. Nenhum teste usa `user://preferences` nem `user://careers` reais.

## 5. Regressão (T01)

Comparação com a `main` `1cff3aa`: os 424 testes passam. Os testes de varredura ganharam asserções porque percorrem os arquivos novos.

**Ajustes de expectativa ditados pela especificação** (todos documentados no próprio teste):

| Teste | Ajuste | Motivo |
| --- | --- | --- |
| DEV-007-T02 menu (3 testes) | "Configurações" disponível e na ordem de foco; só o Tutorial bloqueado | §1: ativar Configurações |
| DEV-003-T10 | Lista exata de composição com os três arquivos novos | Composição autorizada por arquivo |
| DEV-007-T09 | `user://` permitido também na raiz de produção das preferências | §2: arquivo próprio |
| T11 | Allowlists de `persistence/` e `localization/` | §2 e §3 |
| DEV-008-T04 | Texto de falha traduzido, sem o código `publish_failed` | §3: não vazar `reason` interno |

**Saída da regressão oficial:**

```
[smoke] RESULTADO: SUCESSO
[tests] RESUMO: 78 arquivos, 454 testes, 454 aprovados, 0 falhos, 9971 asserções, 0 erros fora de testes, 0 avisos
[catalogs] TOTAL: 9 catálogos, 92 registros
[pck] RESULTADO: SUCESSO (dois presets)
[pck] controle negativo: falha detectada pelo motivo esperado
```

**Comando:** `GODOT=godot tools/run_tests.sh` (Godot 4.7.2-stable, headless).

## 6. Mutações dirigidas

Executadas sobre os 30 testes do DEV-009.

| ID | Mutação | Detectada por |
| --- | --- | --- |
| M1 | Aceita JSON não canônico | T02 decodificação |
| M2 | Sobrescreve arquivo inválido sem confirmação | T02 preservação |
| M3 | Apaga o arquivo inválido em vez de guardar | T02, T03 |
| M4 | Não confere o temporário | T02 falhas injetadas |
| M5 | Releitura final falha vira sucesso | T02, T03 |
| M6 | Ignora a cópia anterior válida | T02 (2 testes) |
| M7 | Aceita `maxFps` float | T02 validação |
| M8 | Aceita volume acima de 100 | T02 (2 testes) |
| M9 | Indeterminado vira falha comum | T03 |
| M10 | Sem releitura de reconciliação | T03 |
| M11 | Falha descarta o rascunho | T03 |
| M12 | Sem confirmação para substituir | T03 |
| M13 | Idioma não aplicado | T03 (2 testes) |
| M14 | Rascunho nunca editado | T03 (2 testes) |
| M15 | Voltar sem confirmar descarte | T03, T06 |
| M16 | Zero não silencia | T05 |
| M17 | Barramento sem nome | T05 |
| M18 | Texto em português na tabela inglesa | T03 |
| M19 | Marcador removido numa tradução | T04 (2 testes) |
| M20 | Nome de catálogo sempre em pt-BR | T04 (2 testes) |
| M21 | R-DEV008-02 desfeita | T03 |
| M22 | Motivo técnico cru na tela | T03, T04 |
| M23 | Idioma gravado ignorado na abertura | T03, T04 |
| M24 | Foco perdido ao editar | T06 |

## 7. Capturas reais

Geradas por `tools/capture_settings.sh` (Xvfb, OpenGL 3, cena `tests/fixtures/app_preview`), em `docs/entregas/evidencias/`:

| Arquivo | Cenário |
| --- | --- |
| DEV-009-01-configuracoes-1280x720 | Tela com o arquivo gravado; "Aplicar" sem alterações, com motivo |
| DEV-009-02-configuracoes-editadas-1600x720 | Rascunho editado |
| DEV-009-03-settings-en-grande-rolado-960x540 | Inglês, texto grande, rolado até o fim (volumes e aviso de sons) |
| DEV-009-04-falha-ao-gravar-1280x720 | Falha antes do commit, com texto traduzido |
| DEV-009-05-modal-descartar-1920x1080 | Modal de descarte com insets |
| DEV-009-06-arquivo-recuperado-1440x720 | Arquivo atual danificado, valores do anterior, texto pequeno |
| DEV-009-07-menu-en-1280x720 | Menu em inglês com carreira |
| DEV-009-08-inicio-en-1600x720 | Início em inglês, com nomes de catálogo `nameEn` |
| DEV-009-09-criacao-en-grande-960x540 | Criação em inglês, texto grande, digitação real |
| DEV-009-10-slots-en-1600x720 | Slots com estados mistos em inglês |

As capturas do DEV-008 e anteriores não foram repetidas: as telas em português só mudaram nos textos de erro, que estão cobertos por teste.

## 8. Revisão complementar (REF-001)

O zip do CCGS 1.3.0 não estava disponível nesta sessão; nenhum arquivo do pacote foi lido nem executado (limitação registrada em REFERENCIAS-EXTERNAS.md). A revisão seguiu os eixos dos recursos autorizados:

| Eixo | O que foi revisado e aplicado |
| --- | --- |
| `security-audit` | Validação estrita antes de aplicar; arquivo desconhecido nunca destruído; nenhum efeito global fora do adaptador; preferências isoladas da carreira |
| `localize` | Paridade e marcadores; nada de chave ou motivo cru; nomes de catálogo sem invenção |
| `ux-review` | Seleção por texto ("✓" e "selecionado"), valor do volume em texto, "mudo" no zero, motivo de "Aplicar" desabilitado. A primeira captura mostrou o motivo longo quebrando o rodapé em coluna estreita; ele foi encurtado ("Sem alterações.") e a captura refeita |
| `code-review` e GDScript tipado | Verificador de camadas sem exceção nova |
| Motor | Comportamento conferido no binário 4.7.2: o `JSON.parse` aceita duplicata e vírgula final (por isso o decodificador estrito), e `linear_to_db(0.5)` dá cerca de −6,02 dB |

## 9. Limites e pendências

| ID | Pendência | Prazo |
| --- | --- | --- |
| R-DEV009-01 | 30/60 FPS, consumo, volumes e tamanhos de texto medidos em aparelho Android físico. Nenhuma meta de FPS ou RAM é afirmada | DEV-010 |
| R-DEV009-02 | Durabilidade do arquivo de preferências sem fsync (mesma classe de R-DEV008-01) | DEV-010 |
| R-DEV009-03 | Cursor, IME e colagem com troca de idioma no aparelho; no desktop, o texto digitado é preservado por teste | DEV-010 |
| R-DEV009-04 | Aplicar a identidade "Fórmula Empire Manager" (nome, ícone, splash, `applicationId`), a partir dos textos de marca centralizados | DEV-010, com registro normativo do criador |
| R-DEV009-05 | O subtítulo da criação ("nova carreira na Fórmula 3000") usa o ID provisório da categoria, não o nome do catálogo ("Fórmula Horizonte"). Já era assim no DEV-006 e não foi alterado por escopo | Decisão do criador |
| R-DEV009-06 | Alguns nomes próprios do catálogo têm `nameEn` igual ao português (por exemplo, "Velmora Participações"), por decisão dos dados oficiais | Registrado |
| Saves | Pendências do DEV-008 preservadas (R-DEV008-01, 03, 04 e 05) | Conforme DEV-008-AUDITORIA |

Sem APK, sem integração do diagnóstico e sem alteração de parâmetros oficiais, do GDD, de catálogos ou de simulação.

## 10. Correções da auditoria — rodada 1 (C01–C03)

Parecer: [PR nº 43, comentário 7530399496](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/43#issuecomment-7530399496). Base: `64ed51f`. Contrato atualizado em [PREFERENCIAS-E-LOCALIZACAO.md](../PREFERENCIAS-E-LOCALIZACAO.md), revisão 1.1.

| Item | Correção | Teste (oráculo) |
| --- | --- | --- |
| **C01** Nenhuma cópia destruída | A gravação não move mais o atual: a cópia de segurança é feita por **cópia conferida** e o commit é a substituição atômica do atual. Um anterior inválido ou de versão desconhecida nunca é sobrescrito. Arquivos inválidos substituídos com confirmação vão para três nomes fixos (`settings.rejected.json`, `.2`, `.3`), nunca sobrescritos; bytes idênticos são reaproveitados; com os três ocupados, a gravação é recusada (`rejected_full`). Uma falha ao guardar remove a cópia parcial que a própria tentativa criou | `test_c01_unknown_previous_is_never_overwritten` (atual válido + anterior desconhecido: bytes intactos); `test_c01_consecutive_authorized_replacements` (quatro substituições autorizadas consecutivas, reaproveitamento e recusa com tudo intacto); `test_c01_failure_while_preserving_keeps_current` (falha ao guardar e no commit: o arquivo desconhecido continua no lugar e o reinício avisa `unknown_version`); tabela de falhas injetadas refeita para o protocolo novo (10 operações, o atual sempre intacto) |
| **C01** Estado no reinício | Atual ausente com anterior inválido ou desconhecido guardado → estado `preserved` (padrões, com aviso), nunca `missing` | idem (primeiro teste) |
| **C02** Resultado da tentativa atual | `_settings_apply` decide pelo resultado desta tentativa (`indeterminate` do próprio resultado), não pela incerteza anterior. O coordenador guarda a gravação pendente e tenta comprová-la por releitura antes da tentativa nova. Falha antes do commit mantém o rascunho novo, mostra o erro dela e, se a anterior não foi comprovada, também o aviso da incerteza | `test_c02_indeterminate_then_precommit_failure_keeps_new_draft`: A indeterminada → edição B com falha antes do commit (mídia falhando e mídia de volta) → nova tentativa grava B |
| **C03** Só nesta sessão na rota real | Com o armazenamento de produção presente, mas inacessível, a falha de acesso oferece "Aplicar só nesta sessão", com confirmação. Não é oferecido para as recusas que pedem outra decisão. Os avisos do arquivo (versão desconhecida, recuperado) e a incerteza continuam visíveis, e gravar depois pede as mesmas confirmações | `test_c03_storage_failure_offers_session_only_apply` (pasta, escrita e rename negados; cinco slots com bytes idênticos); `test_c03_session_only_never_masks_unknown_version` |
| **C03** `_current_kind` atualizado | A situação do arquivo é relida depois de cada falha antes do commit, para que a confirmação de substituição nunca fique obsoleta | `test_c03_file_state_refreshed_after_failure` (arquivo surge por fora: a primeira tentativa recusa, a segunda pede confirmação e grava guardando o arquivo) |

**Testes:** 461/461 (os 454 anteriores + 7 novos), 10.044 asserções. T02 passou a 10 testes / 135 asserções e T03 a 12 / 91. Regressão oficial (`tools/run_tests.sh`): SUCESSO em todas as etapas, com o controle negativo do PCK falhando pelo motivo esperado.

**Mutações dirigidas às correções: 11 de 11 detectadas.**

| ID | Mutação | Detectada por |
| --- | --- | --- |
| MR1 | Sobrescreve o anterior desconhecido | C01 anterior |
| MR2 | Sobrescreve um nome de cópia ocupado | C01 consecutivas |
| MR3 | Sem reaproveitar bytes idênticos | C01 consecutivas |
| MR4 | Cópia parcial ocupa o nome | C01 falha ao guardar |
| MR5 | Estado `missing` com arquivo guardado | C01 anterior |
| MR6 | Decide pela incerteza anterior (`prefs.indeterminate`) | C02 |
| MR7 | Sem reconciliar a pendência | C02 |
| MR8 | Falha antes do commit apaga a incerteza | C02 |
| MR9 | Nunca oferece "só nesta sessão" | C03 (2 testes) |
| MR10 | Aplicar na sessão esconde o aviso do arquivo | C03 versão desconhecida |
| MR11 | Sem reler a situação depois da falha | C03 situação relida (o primeiro conjunto de testes não detectou; o teste foi acrescentado) |

**Capturas:** só a DEV-009-04 (falha ao gravar) foi refeita, porque agora mostra "Aplicar só nesta sessão"; as demais telas não mudaram.

As 24 mutações da entrega original continuam válidas. A M9 cobre o caso persistente, que a correção C02 preservou.
