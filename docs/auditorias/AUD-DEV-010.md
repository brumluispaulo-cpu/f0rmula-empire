# AUD-DEV-010 — Prontidão do primeiro APK consolidado v0.1.0

09/12/2026 · FEM-CDX · Fórmula Empire Manager · Branch `docs/aud-dev-010`

**Parecer — A especificação 1.2 reflete as 25 decisões registradas, com lacunas de verificação a fechar. O APK consolidado ainda está bloqueado.** Faltam o parecer final e a integração do DEV-009, a integração dos registros e da especificação, a implementação auditada dos parâmetros de exportação, a verificação da máquina efetiva e a chave de teste estável. O fallback gráfico está aprovado. O teste físico é obrigatório para aceite.

## Base da auditoria

Main remota `1cff3aa8c739a1915582a625268d15b18a5e3f9a`, merge do #41, correspondente à especificação do DEV-009. [CI da main](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/actions/runs/48138711597)

| PR | HEAD | Estado |
| --- | --- | --- |
| [#43](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/43) | `e1eeebf8c95d69f8b7dbdae32d85c7be6119b350` | Aberto |
| [#45](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/45) | `e787196e8e50b56edad291206379e3bd7de0e8dd` | Aberto |
| [#48](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/48) | `bac2fa0914c79524a27bbd84513aed3599d34a6e` | Aberto |
| [#53](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/53) | `4ba08badf0a3077bab6417ae4bf7ce82b0822d1b` | Aberto |
| [#55](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/55) | `01e0cdee6cd8cb1e3d7e98ed7a9e551970bb15dd` | Aberto |
| [#58](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/58) | `f8213d1936ff5e7a00d2b802d7517e1166a490f0` | Aberto |

- O #59 pediu ajustes A01/A02 no SHA `6d5720e`. O relatório do #43 registra as correções e o CI do HEAD posterior está verde. O parecer do SHA corrigido e a integração continuam pendentes. [#59](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/59) · [CI do HEAD do #43](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/actions/runs/48226360270)
- `AGENTS.md` retornou 404 na main. Foram consultadas as versões dos PRs #46 e #44, além de `CLAUDE.md`, GDD consolidado, registro de decisões, plano, arquitetura, contratos, padrões, sistema visual e proteção da main. [#46](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/46) · [#44](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/44) · [CLAUDE.md](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/1cff3aa8c739a1915582a625268d15b18a5e3f9a/CLAUDE.md)
- Auditoria estática pelo GitHub e busca de metadados no Drive. O clone HTTPS falhou no proxy do ambiente. Regressão, doctor, cache Maven e teste físico não foram reexecutados. REF-001 não foi usado. Resultados históricos são atribuídos aos SHAs respectivos. [CI #53](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/actions/runs/48191081773) · [CI #58](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/actions/runs/48211524571)

## Decisões consolidadas

| Decisões | Aplicação na v0.1.0 |
| --- | --- |
| D01, PD-04, PD-09 | `0.1.0` nos dois presets e em `application/config/version`. Code 1 no primeiro APK entregue e incremento a cada entrega subsequente, com novo SHA auditado. |
| D02, PD-01, PD-02 | `Formula Empire Manager` sem acento no launcher e textos de marca pt-BR/en. Preservar `config/name`, IDs internos e o complemento de categoria no subtítulo. |
| D03, D04, D05 | Paisagem fixa, Android 10/API 29, somente ARM64. Preset 0 Gradle para o APK de aceite. |
| D06, PD-06 | Chave de teste local e estável com senha própria, assinatura v2 ou superior. |
| D07, PD-05 | Prioridade para ícone e splash aprovados e validados. Recursos padrão temporários se indisponíveis. |
| D08, PD-13 | TEC-002.1 adiado. FPS pelas ferramentas Android. LABs, corrida jogável e redesign fora do APK. |
| D09, PD-10, PD-11, PD-12 | Teste físico no aparelho do criador. Medir 029F e registrar desvios informativos. Uso contínuo e migração quando viáveis. Cobertura adicional permanece pendente. |
| PD-03 | `com.formulaempire.manager` nos dois presets, constante `F1000_PACKAGE` e fixtures afetadas. Sintaxe válida segundo o verificador do Godot citado na §4. Disponibilidade em loja inconclusiva. |
| PD-07, PD-08, PD-15 | Ambiente autorizado com dependências acessíveis ou computador do criador. Aceite restrito dos termos aplicáveis. Manter versões verificadas e registrar limites do cache Maven. |
| PD-14 | Conversa como canal preferencial e Drive como alternativa. No caminho local o APK nasce com o criador e seguem as evidências, com binário encaminhado se necessário. |
| PD-16 | DEV-009, decisões e especificação passam por CI, auditoria, autorização e integração. Build condicionado aos portões C01–C10. |

A PD-08 está aprovada no arquivo do #55 em `01e0cdee`. A descrição do PR ficou desatualizada. O aceite técnico do #58 confirma `android-sdk-license` no SDK daquela sessão. O #45 é histórico e o #48 antecede as respostas complementares sobre licença, pacote e fallback. [#48](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/48) · [#55](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/55) · [Aceite restrito](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/f8213d1936ff5e7a00d2b802d7517e1166a490f0/docs/tech/evidencias/ANDROID-READY/04-aceite-restrito-sdkmanager.log)

## Achados

| ID | Impacto | Evidência e condição |
| --- | --- | --- |
| A01 | Bloqueio de geração | C01, C02, C04 e C09 abertos. Fechar a auditoria do #43, integrar conforme PD-16, autorizar implementação e build no SHA auditado. O #58 serve de evidência de ambiente, e seu destino documental segue separado. |
| A02 | Bloqueio de conformidade | Main mantém `dev.formula1000.bootstrap`, rótulo `Fórmula 1000 DEV` e versão `0.0.1-dev.1`. O code já é 1. Alterações limitadas à §7. A troca de pacote cria outro sandbox. Antes da remoção prevista em F01, preservar dados necessários do bootstrap. F21 cobre migração de formato com fixture no pacote novo. |
| A03 | Lacuna de aceite | Godot usa `window/handheld/orientation=0`, coerente com paisagem fixa. O #45 menciona sensor landscape. O verificador aceita quatro enums Android, inclusive sensor. Exigir evidência direta de `screenOrientation=0` na atividade principal e teste F03, sem alteração de ferramenta. |
| A04 | Bloqueio de ambiente e assinatura | #58 evidencia doctor PRONTO após reinício, 56 OK, saída 0, licença restrita e dependências naquela sessão. Falta comprovar o host efetivo, inclusive SDK/licença e doctor. WSL2 e USB em Windows real ainda precisam de confirmação. Falta atestar a chave estável, alias e impressão do certificado. |
| A05 | Critério de segurança inconsistente | K5 admite senha no argv transitório do Gradle, enquanto AC-13 exige ausência na linha de comando. Distinguir comando digitado/registrado de argv transitório, com concordância do criador sobre a exposição local antes de assinar. A inspeção de K6 deve evitar expandir a senha no argv e tratar erro de leitura separadamente de ausência de ocorrências. |
| A06 | Evidência de hash incompleta no caminho B | A §12 propõe validar o manifesto completo mesmo quando o APK fica no host. Conferir todos os arquivos no host de build. Na revisão remota, verificar o subconjunto recebido e conciliar hashes declarados. Verificação independente dos bytes requer o APK. Conferir a cópia instalada em F01. |
| A07 | Regressão a revalidar | O HEAD do #43 conserva as quatro chaves antigas e a asserção “nome de trabalho”. As trocas pontuais na asserção DEV-007 e fixtures de pacote são consequências de PD-02 e PD-03. A simulação de #53 em `6d5720e` demonstrou 1 falha de marca e 5 verificações de fixtures, devendo ser repetida após integração. |
| A08 | Arte sem comprovação, com fallback | A grafia acentuada de DESIGN-001 e DEV-009 diverge da PD-01, que governa o APK. Aplicar somente a marca nas quatro chaves. F Bronze/Silver/Gold, redesign e novas regras do #44 ficam fora. A fonte de VIS-001 e o lote PROD-002 não foram localizados para confirmar exigências específicas ou arquivos utilizáveis. |
| A09 | Compatibilidade a comprovar | Preset 0 declara minSdk 29, só arm64, rede desativada e target padrão do template (36 segundo a revisão). Godot usa GL Compatibility. A conformidade real depende do manifesto e APK. API 29 requer aparelho representativo. Aparelhos apenas 32-bit e emuladores x86 ficam fora. Registrar aviso de páginas de 16 KB e validar orientação em dispositivo, inclusive possíveis limitações de telas grandes no Android 16. |
| A10 | Limitação de cadeia de suprimentos | #58 reporta 548 artefatos Maven conferidos, 537 por SHA-1 e 11 por MD5. Nove dos 11 também com PGP válido. Dois jars dependem de MD5 e TLS. O cache do host efetivo ainda precisa de conferência. |

[Presets](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/1cff3aa8c739a1915582a625268d15b18a5e3f9a/export_presets.cfg) · [Godot](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/1cff3aa8c739a1915582a625268d15b18a5e3f9a/project.godot) · [Constantes](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/1cff3aa8c739a1915582a625268d15b18a5e3f9a/tools/android/android_common.sh) · [Verificador](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/1cff3aa8c739a1915582a625268d15b18a5e3f9a/tools/android/verify_android_apk.sh) · [Especificação 1.2 e evidências](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/53) · [Relatório e evidências 01–15](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/58)

## Ativos gráficos

A pasta do projeto e a estrutura MASTER foram localizadas. As listagens acessíveis de Conceitos Aprovados, Logotipos, Interface e Android retornaram zero arquivos. As buscas por PROD-002, VIS-001, splash e launcher não confirmaram um lote. A busca no GitHub e caminhos candidatos não retornaram os documentos identificados como PROD-002/VIS-001. A fonte visual disponível no #44 documenta tema, protótipos e grafia anterior. O #63 trata de símbolos de equipes, em área de rascunho excluída da importação. Os presets e `project.godot` não referenciam ícone/splash aprovado explicitamente.

**Estado do ícone legado/adaptativo e splash aprovado — indisponíveis para validação nesta auditoria.** Para aproveitamento de um lote, vincular aprovação, licença, origem, revisão e hashes, validar pelo TEC-003 e conferir importação, transparência efetiva, zona segura, recorte e aparência no aparelho. Sem lote validado, documentar o padrão temporário em AC-06. [Drive do projeto](https://drive.google.com/drive/folders/1oDwYI8N90SMDsxD2rt02VqRDazxQA0jq) · [Logotipos](https://drive.google.com/drive/folders/11MFvPH1j8JnP1OrKRvAqA6xApOfDXrDF) · [Android](https://drive.google.com/drive/folders/13D_dV1w-l98hGkH0fNZH2Feb-aCNZj3q) · [#63](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/63) · [TEC-003](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/1cff3aa8c739a1915582a625268d15b18a5e3f9a/docs/tech/TEC-003.md)

## Keystore e credenciais

A `.gitignore` cobre `.keystore`, `.jks`, `.p12`, `.pem`, `.env` e `export_credentials.cfg`. O exportador rejeita caminhos físicos dentro do repositório, usa `umask 077`, diretório privado e limpeza no EXIT. A senha fica em texto no arquivo temporário do editor. `--keep-work` e interrupções abruptas podem deixar o arquivo em disco. A ferramenta tem fallback de debug público. Conferir explicitamente chave, alias e senha própria antes do build, sem `--keep-work` ou tracing. Após interrupção, revisar temporários antes de retomar.

K-A do #58 propõe PKCS12 local, pasta 700, chave 600, duas cópias offline e senha em gerenciador. Evidência pública limitada ao alias e SHA-256 do certificado. Verificar saídas, logs, arquivos rastreados e diff antes de publicar. O histórico Git completo, a custódia real, cópias e existência de credenciais fora dos arquivos examinados ficaram sem verificação. [Ignore](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/1cff3aa8c739a1915582a625268d15b18a5e3f9a/.gitignore) · [Exportador](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/1cff3aa8c739a1915582a625268d15b18a5e3f9a/tools/android/build_android_apk.sh) · [Fluxo K1–K7](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/53)

## Checklist de geração e aceite

1. [ ] **C01–C03.** Parecer do DEV-009 sobre A01/A02 no HEAD vigente, autorização, merge e CI da main. Auditar e integrar #48/#55/#53 na ordem PD-16. Corrigir a referência desatualizada à PD-08.
2. [ ] **C04/AC-09.** Após autorização de implementação, revisar o diff da §7. Sincronizar pacote, rótulo, versão e marca pt-BR/en. Atualizar apenas expectativas afetadas. Rodar `tools/run_tests.sh`, PCK e `tools/android/tests/test_android_tools.sh` simulada. Anexar contagens, CI e parecer no SHA final.
3. [ ] **C05/C06/C08/AC-08.** No host autorizado, verificar Godot 4.7.2, templates, JDK 17, Gradle 8.11.1, wrapper, AGP 8.6.1, build-tools 36.1.0, android-36 e NDK 29.0.14206865. Conferir hashes, rede e cache Maven. Registrar versões variáveis. Se necessário, aceitar interativamente apenas a licença aplicável e guardar evidência. Doctor PRONTO, saída 0.
4. [ ] **C07/AC-05/AC-13.** Confirmar custódia e alias, resolver A05, comparar a impressão do certificado antes e depois da assinatura, usar entrada protegida e conferir ausência de segredos em saídas compartilháveis.
5. [ ] **C09/C10.** Registrar autorização operacional com SHA exato e confirmar aparelho ARM64/API ≥ 29, ADB e dados descartáveis para testes destrutivos.
6. [ ] **AC-01–08/AC-11–14.** Exportar preset 0 em árvore limpa com `build_android_apk.sh`, sem preservar temporários ou sobrescrever hashes. Rodar `verify_android_apk.sh`. Conferir por `aapt2` e `apksigner` pacote, rótulo, versão, code, minSdk 29, target 36, ARM64 exclusiva, zero permissões, paisagem fixa, GLES 3, assinatura v2+ e certificado. Registrar tamanho ≤ 250 MB, alinhamento de 16 KB, strip, ícone/splash ou fallback, 92 registros, cena inicial e ausência de diagnóstico/LAB.
7. [ ] **AC-07/AC-10.** Rodar `F1000_ANDROID_INTEGRATION=1 tools/android/tests/test_android_tools.sh`. Verificar manifesto SHA-256 integral no host. Guardar proveniência, resultado e logs saneados e aplicar o critério A06.
8. [ ] **AC-15/16, F00–F07.** Identificar aparelho, executar `device_smoke_test.sh`, testar launcher, splash, abertura, recortes, imersivo, rotação e retomada, menu, Voltar, módulos bloqueados, criação/IME e reabertura de carreira.
9. [ ] **F08–F15.** Testar cinco slots, principal e duas cópias, exclusão confirmada/cancelada, recuperação, navegação sem escrita, interrupção de save, preferências isoladas, traduções, arquivo corrompido e modo avião.
10. [ ] **F16–F21.** Medir tempos de abertura/carga/save, PSS e FPS pelo sistema. Registrar desvios 029F. Executar uso contínuo e migração quando viáveis e documentar limitações, incluindo cobertura API 29 quando o aparelho for mais novo.
11. [ ] **Aceite.** Consolidar C01–C10, AC-01–AC-16 e F00–F21, defeitos, CI, SHA compilado, SHA-256 do APK e certificado no relatório DEV-010. Publicar evidências sem segredos nem serial do aparelho.

## Pendências por responsável

- **Técnicas.** Reauditar #43 no HEAD vigente, reconciliar registros e critérios A03/A05/A06, aplicar §7 em etapa autorizada, verificar o host efetivo, validar o lote ou registrar fallback, executar verificações do APK e do aparelho.
- **Criador.** Autorizar integrações, implementação e SHA de build, confirmar máquina e disponibilidade do aparelho, escolher custódia/alias e atestar a chave, confirmar condições do uso local da senha. Caminho B já está previsto pela PD-07. Híbrido DC-03 exigiria decisão e revisão da especificação. Em DC-04, registrar as revisões variáveis é compatível com PD-15. V1 (DC-05), destino documental do #58 (DC-06), atualização normativa da grafia e reserva em loja podem ser tratados separadamente. Um link direto para PROD-002/VIS-001 permite completar a conferência do lote.

Entrega documental de auditoria. Nenhum código de produção, APK, credencial ou merge foi produzido.
