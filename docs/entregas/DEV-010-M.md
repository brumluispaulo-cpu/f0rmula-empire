# DEV-010-M — Identidade do aplicativo Motorsport Empire

> [NOME-001](../NOME-001.md) · **Correspondência histórica.** O texto registra a nomenclatura da época. Hoje, o jogo é **Motorsport Empire** e a modalidade é **Fórmula Empire**. F3000 → Empire Bronze, F2000 → Empire Silver e F1000 → Empire Gold. Os nomes citados em evidências e decisões anteriores permanecem como registrados.

**Decisões do criador (registro contínuo de 20/12/2026).** A6 define DEV-010-M como complemento da DEV-010. DEV-011 fica reservado à base modular 0.2.0 (#84, auditoria #86). A3 aprova o novo nome interno. O criador também aprovou a opção A em 20/12. Não há decisão de marca pendente.

Especificação de 20/12/2026 · ChatGPT · base main `5a07237f464793c0535b731c84f1fe5bc8a8e52d` · Godot 4.7.2 · Android 13+ em paisagem.

O [GDD consolidado](../GDD-CONSOLIDADO.md) e o registro de decisões (#104) definem **Motorsport Empire**. A marca entra antes da F4. Esta especificação não autoriza programação, compilação, distribuição ou merge.

## 1. Decisão de calendário

A F3 da DEV-010 foi integrada pelo [#110](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/110) em `5a07237`. Resta a F4 (APK), condicionada a C05–C10 e autorização específica do criador com SHA.

**Opção A aprovada pelo criador em 20/12/2026.** A DEV-010-M deve ser integrada antes da F4. O primeiro APK 0.1.0 já deve exibir Motorsport Empire. A opção B foi descartada. A F3 preservou o rótulo `Fórmula 1000 DEV` e os textos de trabalho “Fórmula 1000” (PEND-DEV010-01). Eles descrevem o estado atual da base e não são o aceite do APK.

1. Para a marca, aplicar #104 e as decisões de 20/12 deste complemento em substituição aos trechos divergentes de D02, PD-01/02, §3, REQ-13 e verificações de rótulo da [DEV-010](DEV-010.md). Preservar os demais requisitos.
2. Após a implementação autorizada, repetir regressão e auditoria antes da integração. Como ainda não foi gerado APK, manter `version/code=1` (PD-09) nos dois presets.
3. Para a F4, a autorização C09 do criador deverá citar o SHA da `main` com a DEV-010-M integrada. O SHA deste PR documental não autoriza a compilação. Confirmar C05–C10 sobre o candidato correspondente.

## 2. Alterações previstas após autorização

1. Em `project.godot`, definir `application/config/name="Motorsport Empire"` (chave `config/name` na seção `[application]`). A decisão A3 substitui, para esta entrega, a preservação desse nome em DESIGN-001 e DEV-010 (I04/I26). Mudar apenas o nome em `config/description`. Em `ui/boot/boot.gd` (STATUS_TEXT) e `ui/boot/boot.tscn` (Center/StatusLabel), usar “Motorsport Empire — DEV-001 / Fundação em desenvolvimento”. Preservar a entrada real `ui/composition/app_root.tscn`.
2. Em `export_presets.cfg`, definir `package/name="Motorsport Empire"` nos presets 0 e 1. Hoje ambos trazem “Fórmula 1000 DEV”. Verificar rótulo efetivo no manifesto, launcher e informações do app. Não renomear presets, pacote, chaves de assinatura, arquivos de saída, símbolos F1000 ou versões nesta entrega. A F3 integrou `com.motorsportempire.manager` nos dois presets e em `F1000_PACKAGE` (D1-b). Preservar esse pacote.
3. Aplicar a tabela em `localization/pt_br.gd` e `localization/en.gd`. Preservar chaves e idiomas. O complemento da carreira segue a §3 de DEV-010 até a atualização específica de categorias, fora deste escopo.

| Chave | pt-BR | en |
|---|---|---|
| app.name | Motorsport Empire | Motorsport Empire |
| credits.project | Motorsport Empire | Motorsport Empire |
| app.brand_note | Motorsport Empire | Motorsport Empire |
| team_creation.subtitle | Motorsport Empire — nova carreira na Fórmula 3000 | Motorsport Empire — new career in Formula 3000 |

4. Na base consultada não há ícone ou splash explícitos nos dois arquivos de configuração. Inspecionar também o candidato DEV-010, ícone adaptativo e abertura a frio. Se houver arte com marca anterior, substituir apenas por arte aprovada e com origem registrada. Na ausência dela, usar padrão temporário e registrar a limitação conforme PD-05/AC-06. Sem criar arte ou tela adicional.
5. **Persistência.** No Android, `user://` usa `Context.getFilesDir()` e depende apenas do pacote. Com o pacote preservado, `user://` não muda. Alterar `config/name` não desloca preferências ou saves. Com o mesmo pacote e assinatura, verificar no aparelho a leitura de preferências, idioma, slots e carreira após atualização. No desktop (editor e testes locais), sem `use_custom_user_dir`, o diretório muda de `app_userdata/Fórmula 1000` para `app_userdata/Motorsport Empire`. O criador aceitou essa mudança em 20/12. Conferir os dois caminhos nos testes locais. Se houver perda de acesso, bloquear o aceite e especificar compatibilidade sem apagar dados. A migração do pacote bootstrap é um caso separado. Ver [evidências Godot 4.7.2 no parecer A4](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/108#issuecomment-7896249227).

## 3. Inventário na main `5a07237`

| Arquivo e linhas | Dependência | Ajuste de aceite |
|---|---|---|
| `tests/smoke/bootstrap_test.gd` 37–38 | Igualdade direta de application/config/name com Fórmula 1000 | Ajustar a asserção de igualdade e a mensagem para `Motorsport Empire` (A3) |
| Mesmo arquivo 12 e 67 | EXPECTED_STATUS com o nome antigo | Manter igualdade integral do diagnóstico |
| `tests/integration/test_t11_scope_regression.gd` 7 e 22 | EXPECTED_STATUS e texto de Center/StatusLabel | Mesma igualdade, sem remover verificações |
| `tests/integration/test_dev007_t02_menu.gd` 115 | Dependência indireta da frase “nome de trabalho” nos créditos | Exigir Motorsport Empire e ausência do texto provisório. Preservar retorno e sessão. |
| `tests/fixtures/ui_preview/ui_preview.gd` 2 e 32 e `ui_preview_data.gd` 8 e 45 | Comentário e títulos pt-BR/en da vitrine DEV-003 | Preservar como fixture histórica de teste, fora do produto |
| `project.godot` 2 e `ui/theme/*.gd` | Comentários de origem técnica | Preservar como histórico, sem efeito no rótulo |
| `ui/screens/credits/credits_screen.gd` 3 | Comentário sobre nome de trabalho | Atualizar a descrição junto com os créditos, mantendo o texto visível no catálogo |
| `tools/android/verify_android_apk.sh` 2 | Comentário de identificação da ferramenta | Atualizar a marca no comentário, preservando a lógica e os identificadores técnicos |

As fixtures de pacote em `tools/android/tests/test_android_tools.sh` são de identidade técnica. Preservá-las. Não fazer substituição global de “1000”. Antes de implementar, repetir a busca versionada por Fórmula 1000, Formula 1000, Formula Empire Manager, Fórmula Empire, nome de trabalho, working title e config/name em testes, scripts, cenas, recursos e catálogos. Classificar cada ocorrência e preservar o histórico documental.

## 4. Aceite e evidências

- Executar smoke headless de bootstrap, suíte completa tests/run_tests.gd, testes das ferramentas Android e CI no SHA candidato. Adicionar verificação dos dois presets, quatro chaves nos dois idiomas, créditos, criação de equipe e troca de idioma em execução e após reabrir.
- Verificar menu e créditos em paisagem sem cortes, duplicação de marca ou texto provisório. Em build especificamente autorizado, validar manifesto, pacote, versão, API mínima 33, ícone, splash, launcher, partida a frio e persistência no dispositivo. Testar instalação limpa e atualização compatível quando houver predecessor.
- Entregar diff, SHA, resultado de cada suíte, evidências pt-BR/en, estado de arte provisória, relatório de persistência e parecer independente. Falha, perda de dados, mistura de marcas ou ausência de evidência obrigatória impede aceite. Nenhum teste de aplicativo foi executado nesta revisão documental.
