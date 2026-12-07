# TEC-002 — Relatório: APK experimental de validação do DEV-006

Revisão 1.0 | 07/12/2026 | Branch `tech/002-dev006-preview`, criada a partir de `docs/tec-002-spec` (`5652a42`, especificação [`TEC-002.md`](TEC-002.md), base `main` `11b3e56`) | Status: **APROVADO TECNICAMENTE como prévia experimental para teste físico** (parecer do ChatGPT de 07/12/2026, §11). Sem merge; aguardando o teste físico (P01, P02) e a especificação do TEC-003

**Resumo**
- **Entrega:** um APK de teste instalável que abre direto na tela **real** de criação da equipe (DEV-006), numa sessão nova só em memória, com a faixa "TESTE DEV-006 — sem salvamento".
- **APK:** `formula1000-tec002-preview-debug.apk`, SHA-256 `2d2beda055e92eab455bac27a8af213caf2892299605ab014f01f7867e84fe72`, 84.023.429 bytes, compilado do commit `7d58bf6` com a árvore limpa. Entregue diretamente ao criador e **não versionado**.
- **Isolamento:** pacote próprio `dev.formula1000.tec002preview`, instalado ao lado do bootstrap do TEC-001. Sem mudanças no boot, no código de produção nem nos presets 0 e 1.
- **Pendente:** a instalação e a abertura em Android real não foram feitas, porque não há aparelho nem emulador ARM64 neste ambiente (§7). O teste físico segue o [roteiro](TEC-002-ROTEIRO-TESTE-FISICO.md).

## 1. O que foi feito

| Item | Arquivo | Descrição |
| --- | --- | --- |
| Entrada experimental | `preview/tec002_dev006/preview_main.gd`, `.tscn` | Cria a sessão por `CareerComposition.create_new` (composição de produção) com ID `career:tec002-preview` e seed `20261207`, ambos de teste e exibidos na faixa. Injeta a sessão em `TeamCreationScreen.setup()`. A prévia não tem dados preenchidos, sessão falsa, comandos próprios nem regra de negócio. |
| Reinício | idem | Botão "Reiniciar prévia" com diálogo de confirmação. O diálogo diz que tudo será perdido e que nada é salvo. Confirmar descarta a tela e a sessão e cria outras do zero; cancelar não muda nada. |
| Área segura | idem | Usa `SafeArea.from_display()` (DEV-003) aplicada a toda a prévia, com nova aplicação quando a tela muda de tamanho. A tela real recebe margem zero porque já fica dentro da área segura. |
| Ativação só no APK experimental | `project.godot` (+2 linhas) | `run/main_scene.tec002_preview=...preview_main.tscn`. A cena base continua `res://ui/boot/boot.tscn`, e a troca só acontece com a feature `tec002_preview` (§4). |
| Preset experimental | `export_presets.cfg` (+`[preset.2]`) | "Android Debug TEC-002 (prévia DEV-006)": cópia do preset 0 com `custom_features="tec002_preview"`, pacote `dev.formula1000.tec002preview`, nome "F1000 TESTE DEV-006" e versionName `0.0.1-tec002.1`. Exclui também os testes da prévia. Os presets 0 e 1 não mudaram. |
| Testes da prévia | `preview/tec002_dev006/tests/` | 6 testes com 125 asserções, executor próprio e driver de capturas. Ficam fora de `tests/` para não alterar a suíte oficial nem o verificador de arquitetura (§5). |
| Perfil de build | `tools/android/android_common.sh`, `build_android_apk.sh`, `verify_android_apk.sh` | `F1000_BUILD_PROFILE=tec002-preview` (§3). Vazio ou `bootstrap` mantém o TEC-001 inalterado; qualquer outro valor é recusado com o código 2. |
| Testes negativos | `tools/android/tests/test_android_tools.sh` | 9 casos novos (5 simulados e 4 de integração com APK real; §5). |

Não foram feitos, por estarem fora do escopo: DEV-007, DEV-008, DEV-010, TEC-003, salvamento, menus, mudanças na tela ou nas regras do DEV-006, ícone ou identidade visual, release oficial ou assinatura de produção.

## 2. Fonte e ambiente

`build-info.txt` em [`evidencias/TEC-002/`](evidencias/TEC-002/):

| Item | Valor |
| --- | --- |
| Commit / árvore | `7d58bf60c5ae519ead219a337dab394ab0eb3bd2`, limpa; manifesto SHA-256 da fonte `5245f473…3b60bce` |
| Godot | 4.7.2.stable.official.ed1daf0bf (binário com SHA-256 fixado, executado só a partir da cópia conferida) |
| JDK / Gradle / AGP | OpenJDK 17.0.21.1 / 8.11.1 (distribuição local conferida) / 8.6.1 |
| SDK | build-tools 36.1.0, platform android-36, NDK 29.0.14206865 |
| Assinatura | debug v2. Certificado `CN=Android Debug, O=Android, C=US`, SHA-256 `57d76e65…a8af22`, o **mesmo** do APK do TEC-001. Keystore em `ANDROID_WORK`, fora do repositório e não versionado. Não é a assinatura de produção. |

Diferenças de configuração em relação ao APK do TEC-001, todas exclusivas do preset 2:
- pacote;
- nome exibido;
- versionName;
- feature `tec002_preview`;
- filtro que exclui `preview/tec002_dev006/tests/*`.

Nenhuma outra opção difere.

## 3. Ajuste das ferramentas do TEC-001 (só nesta branch)

O pacote distinto exigiu ajustar o verificador, como prevê a especificação: ajuste "isolado e rastreável", com checagem explícita e teste negativo. O ajuste:

- **Um único ponto:** um único `case` em `android_common.sh` escolhe o perfil. O perfil `tec002-preview` muda só preset, pacote, nome do APK, feature exigida e cena da prévia exigida. API 29, arm64-v8a, paisagem, Compatibility, ausência de permissões, catálogos, integridade, staging e redação dos logs **continuam iguais**.
- **Mais rígido, não mais frouxo:**
  - o perfil oficial passou a exigir `custom_features` vazio;
  - o perfil da prévia exige o override da cena **e** que a cena base continue sendo o boot;
  - o verificador do perfil da prévia exige a cena no APK, a feature em `project.binary` e a ausência dos testes da prévia.
- **Rastreável:** `build-info.txt` registra `perfil=` e `pacote=`.
- **Comportamento do perfil oficial:** o pacote e o nome do APK não mudaram, e os 35 casos e 348 verificações originais da parte simulada continuam aprovados. A única mudança é mais rígida: a nova exigência de `custom_features` vazio.

## 4. Como a prévia vira a cena principal só no APK experimental

A documentação oficial do Godot 4.7 (`tutorials/export/feature_tags.rst`, "Overriding project settings") permite trocar configurações por feature tag. A prova completa está em [`cena-principal-por-feature.log`](evidencias/TEC-002/cena-principal-por-feature.log):

1. O `project.binary` do APK contém `_custom_features=tec002_preview` e `application/run/main_scene.tec002_preview`.
2. Um PCK exportado com o preset experimental, executado no desktop, abre a prévia.
3. O PCK do preset oficial, compilado da mesma fonte, abre o boot.
4. Sem a feature (editor, headless, testes), `application/run/main_scene` continua sendo o boot.

A confirmação final no Android real depende do teste físico.

## 5. Testes

| Suíte | Resultado | Evidência |
| --- | --- | --- |
| Oficial `tools/run_tests.sh` (importação, smoke, testes, catálogos, PCK) | **343/343** aprovados, 5.865 asserções, 0 erros, 0 avisos. Aprovado nos commits `ba683ea` e `7d58bf6` | CI do PR |
| Prévia (`run_preview_tests.gd`) | **6/6**, 125 asserções | [`testes-previa.log`](evidencias/TEC-002/testes-previa.log) |
| Ferramentas Android: simulada e integração com SDK, JDK, Godot e os dois APKs reais | **51 casos, 442/442** | [`testes-ferramentas-android.log`](evidencias/TEC-002/testes-ferramentas-android.log) |
| `shellcheck -x` em `tools/android` | sem achados | — |

**Testes da prévia:**
- sessão real nova e vazia, sem preenchimento automático (8 campos e centros conferidos);
- fluxo completo pela tela real até "Equipe criada";
- reinício: cancelar mantém a sessão; confirmar cria uma sessão e uma tela novas, com uma única tela ativa;
- área segura assimétrica (faixa e tela dentro dela, sem sobreposição; botão de reinício com 48 px ou mais);
- margem definida antes da montagem;
- configuração isolada (cena base, presets 0 e 1 e preset 2 com API 29, arm64 e nenhuma permissão);
- a prévia não usa `tests/`, sessão falsa, arquivos, rede, comandos próprios nem aleatoriedade, e nenhum arquivo fora de `tests/` e `preview/` faz referência a ela.

**Testes novos das ferramentas:**
- **Diagnóstico:** perfil `tec002-preview` conforme com o preset e o projeto reais.
- **Perfis desconhecidos:** quatro valores (`tec002`, maiúsculas, espaço final, `release`) recusados com código 2 antes de qualquer verificação, também no verificador e no build.
- **Preset e projeto adulterados** no perfil da prévia: sem feature, pacote do bootstrap, permissão, API 24, ABI x86_64, override ausente e prévia como cena incondicional.
- **Perfil oficial:** feature experimental no preset 0 recusada.
- **Build simulado do perfil:** preset, pacote e nome do APK corretos.
- **Integração com os APKs reais:**
  - o APK da prévia é aceito no perfil da prévia e recusado no oficial;
  - o APK do TEC-001 (`2431a1d1…`) é recusado no perfil da prévia (pacote, prévia e feature ausentes);
  - um APK da prévia com os testes injetados é recusado.

**Detecção de falhas:** as checagens negativas dependem da linha exata de diagnóstico. Também removi de propósito a proteção da margem segura: o teste `test_insets_before_entering_tree` reprovou e voltou a passar com a correção restaurada.

**Testes oficiais de arquitetura e preset:** rodaram **inalterados e aprovados** nesta branch. Não foi preciso declarar exceção experimental, porque a prévia fica fora das pastas que o verificador de arquitetura analisa e os presets 0 e 1 estão intactos.

## 6. Verificação do APK

Fonte: [`verificacao-apk.log`](evidencias/TEC-002/verificacao-apk.log). Resultado **CONFORME**:
- ZIP íntegro e assinatura v2;
- pacote `dev.formula1000.tec002preview`;
- minSdk 29 e targetSdk 36;
- nenhuma `uses-permission`;
- somente arm64-v8a;
- paisagem (`screenOrientation=0`);
- OpenGL ES 3.0 e `gl_compatibility`;
- 84.023.429 bytes, dentro da meta de 250 MB;
- zipalign 16 KB e segmentos LOAD de 16 KB ou mais;
- 10 catálogos idênticos aos do repositório;
- sem `tests/`, `tools/` ou `docs/`;
- prévia presente, sem os testes dela, e feature presente;
- leitor de produção a partir do APK: catálogo 1.0.0, **92 registros**, 5 ofertas iniciais.

O conjunto publicado (APK, `.sha256`, `SHA256SUMS`, `build-info.txt`, manifesto da fonte e logs com redação) foi conferido pelo próprio build. `SHA256SUMS` e `build-info.txt` estão copiados nas evidências.

## 7. Dispositivo

**Instalação e abertura em Android real: NÃO executadas.** O ambiente tem a mesma limitação registrada no TEC-001 (§6 daquele relatório): sem `/dev/kvm`, o emulador recusa a imagem ARM64 em host x86_64, e a imagem x86_64 não aceita um APK só arm64. Nenhum resultado de aparelho foi inventado.

No lugar disso, foram entregues:
- o [roteiro físico](TEC-002-ROTEIRO-TESTE-FISICO.md) com 28 passos, cobrindo:
  - instalação, abertura, orientação, área segura e toque;
  - nome inválido e válido, país, cores, símbolo e pintura;
  - 5 investidores;
  - quatro instalações obrigatórias (US$ 1,4 milhão) e os centros opcionais (até US$ 3,9 milhões);
  - caixa, confirmação única, reinício, ausência de salvamento, segundo plano e estabilidade;
  - registro de falhas, modelo do aparelho e versão do Android, sem identificadores pessoais;
- `device_smoke_test.sh`, que funciona no perfil da prévia (`F1000_BUILD_PROFILE=tec002-preview`) e só trata o pacote dela.

**Capturas reais da renderização Compatibility (OpenGL, xvfb):** 18 capturas em [`evidencias/TEC-002/capturas/`](evidencias/TEC-002/capturas/), em 1280×720 e em 1600×720 (20:9) com área segura simulada (40/0/24/12). As 9 etapas são: identidade vazia e preenchida, investidor, infraestrutura, resumo, confirmação, equipe criada, diálogo de reinício e tela depois do reinício. As ações foram feitas pelos controles reais da tela. As capturas **não substituem** o teste físico.

## 8. Instalação no aparelho e compatibilidade

- O pacote distinto evita substituir o bootstrap do TEC-001 e evita conflito de assinatura ou de dados: os dois apps convivem. Nada é desinstalado ou apagado pelo roteiro ou pelos scripts. Sem `--uninstall`, o `device_smoke_test.sh` não remove nada.
- O APK de depuração exige autorização para "fontes desconhecidas" e não serve para distribuição. Não foi publicada nenhuma release.

## 9. Revisão complementar (REF-001)

Recursos lidos como texto em `/root/ccgs-1.3.0-ref/` (fora do repositório; nenhum hook ou script executado):

| Recurso | Aplicação | Achados |
| --- | --- | --- |
| `code-review` | GDScript, shell e configuração | **R1, corrigido:** chamar `set_insets_override` antes do `_ready` gerava erro de script, observado ao gerar as capturas. Foi corrigido com uma proteção e ganhou teste. **R2, nit não aplicado:** `_build()` da prévia tem cerca de 75 linhas, acima da meta de 40 do checklist. É o mesmo padrão de `TeamCreationScreen._build()` e não traz risco funcional; dividir exigiria recompilar o APK sem ganho para o teste. Fica registrado. **R3:** recursos liberados no reinício (tela e diálogo filho com `queue_free`; sessão RefCounted sem outras referências) e conexões com nós liberados desfeitas pelo motor. Sem achado. |
| `godot-gdscript-specialist` | `preview_main.gd`, testes | Tipagem explícita nos nós e contadores. `session` fica sem tipo, como em `TeamCreationScreen` (interface por duck typing). Sinais conectados por código. Sem achado novo. |
| `engine-reference/godot` + documentação oficial 4.7 | Feature tags, `get_setting` × `get_setting_with_override` | A referência do pacote não trata de override por feature. Prevaleceu a documentação oficial (`raw.githubusercontent.com/godotengine/godot-docs/4.7/…/feature_tags.rst`), confirmada empiricamente (§4). |
| `ux-review` | Faixa, reinício, toque e área segura | Contraste da faixa: título 8,15:1 e texto de apoio 7,28:1, acima do mínimo WCAG AA. Botão de reinício com 48 px ou mais (alvo secundário). Ação destrutiva com confirmação e texto de perda explícito. Os estados vazio, erro de composição e reinício estão documentados. |

## 10. Pendências e ressalvas

| ID | Descrição | Decisão |
| --- | --- | --- |
| TEC-002-P01 | Instalação e abertura em Android real e execução do roteiro físico | Criador (teste físico) |
| TEC-002-P02 | Confirmar no aparelho a troca da cena pela feature (§4, provada no desktop) e o comportamento real da área segura com notch ou furo | Junto com a P01 |
| TEC-002-P03 | A prévia mostra textos da identidade "Fórmula 1000" vindos da tela real do DEV-006, sem relação com o ART-001 | Nenhuma ação nesta entrega |
| TEC-002-P04 | Nit R2 (`_build()` longo) | Criador, se quiser exigir |

Lembrete de isolamento: esta branch (`preview/`, o preset 2, o override em `project.godot` e o perfil em `tools/android`) **nunca deve ser integrada à `main`**. A especificação proíbe integrar a entrada e a configuração experimental ao runtime definitivo.

## 11. Aprovação técnica e ressalvas

O parecer do ChatGPT no PR nº 23 ([comentário 7498134466](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/23#issuecomment-7498134466), 07/12/2026) aprovou tecnicamente o TEC-002 **como prévia experimental para teste físico, sem merge**. Ele foi emitido sobre o SHA `9ced99d`, com o CI do PR 47932473473 aprovado. O auditor confirmou que o diff depois da fonte do APK (`7d58bf6`) se restringe a documentação e evidências.

**O APK aprovado é o mesmo entregue.** Nada foi recompilado, porque a fonte não mudou desde `7d58bf6`:
- `formula1000-tec002-preview-debug.apk`;
- SHA-256 `2d2beda055e92eab455bac27a8af213caf2892299605ab014f01f7867e84fe72`;
- 84.023.429 bytes.

O arquivo exato e o `.sha256` foram reenviados diretamente ao criador depois do parecer, com o hash conferido antes do envio.

Ressalvas do parecer, preservadas sem alteração:

| ID | Ressalva |
| --- | --- |
| TEC-002-R01 | A conferência da feature no verificador procura uma string em `project.binary`. Isso não prova sozinho qual cena abre de fato. A prova por PCK no desktop (§4) também **não substitui** o Android. |
| TEC-002-R02 | Os testes da prévia ficam fora do verificador de arquitetura oficial e rodam separadamente (`run_preview_tests.gd`), não no CI. |
| TEC-002-R03 | Nesta branch, os presets oficiais (0 e 1, `all_resources`) também empacotariam `preview/`, mesmo com a cena inativa. **Não usar esta branch para distribuir os presets oficiais.** O isolamento definitivo é não integrar a branch. |
| TEC-002-R04 | O auditor não examinou o binário do APK nem as capturas, e não reexecutou SDK nem Godot. A entrega do arquivo ao criador é declarada pelo executor, não confirmada pelo auditor. |

As pendências TEC-002-P01 e P02 continuam abertas até o teste físico; P03 e P04 continuam preservadas.

O resultado físico só será registrado quando o criador enviá-lo. Um eventual bloqueio será corrigido numa rodada própria. Não houve release nem merge, e o TEC-003 não foi iniciado.

