# DEV-011 — Identidade do aplicativo Motorsport Empire

**Identificação provisória (A6).** DEV-011-MARCA identifica esta proposta durante a revisão. A base modular 0.2.0 (#84, auditoria #86) também usa DEV-011. Cabe ao criador decidir entre ID próprio e qualificador obrigatório em branches, relatórios e referências. Até lá, preservar os dois arquivos e não renumerar entregas.

Proposta de 20/12/2026 · ChatGPT · base main `5a07237f464793c0535b731c84f1fe5bc8a8e52d` · Godot 4.7.2 · Android 13+ em paisagem.

O [GDD consolidado](../GDD-CONSOLIDADO.md) e o registro de decisões (#104) definem **Motorsport Empire**. O criador decide o marco da aplicação. Esta especificação não autoriza programação, compilação, distribuição ou merge.

## 1. Decisão de calendário

A F3 da DEV-010 foi integrada pelo [#110](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/110) em `5a07237`. Resta a F4 (APK), condicionada a C05–C10 e autorização específica do criador com SHA.

| Opção | Resultado e dependências | Custo e risco |
|---|---|---|
| A · Antes do APK 0.1.0 (recomendada) | Integrar a marca antes da F4, após decisão do criador. Conciliar #104 com D02, PD-01/02, §3, REQ-13 e verificações de rótulo da [DEV-010](DEV-010.md). Tratar A3 separadamente. | O primeiro APK usa a marca final. Repetir regressão e auditoria. A autorização C09 deve citar o SHA da `main` já com a DEV-011 integrada. Como nenhum APK foi gerado, manter `version/code=1` (PD-09). |
| B · Após o APK 0.1.0 | Registrar exceção transitória expressa para PEND-DEV010-01. O APK interno 0.1.0 sai com `Fórmula 1000 DEV` no launcher e `Fórmula 1000` como nome de trabalho nos textos. Aplicar a marca no candidato seguinte. | Exige segunda validação de APK, atualização sobre a instalação anterior e evidências das duas identidades. |

Não distribuir um candidato com marca transitória como identidade final. Não manter duas alterações concorrentes nos mesmos presets e catálogos. Até a escolha, o calendário está pendente.

## 2. Alterações previstas após autorização

1. **A3 pendente do criador.** Preservar `application/config/name="Fórmula 1000"` em `project.godot` até decisão expressa sobre a troca para `Motorsport Empire` (DESIGN-001 e DEV-010, I04/I26). A escolha de calendário não resolve A3. Na implementação autorizada da marca, mudar apenas o nome em `config/description`. Em `ui/boot/boot.gd` (STATUS_TEXT) e `ui/boot/boot.tscn` (Center/StatusLabel), usar “Motorsport Empire — DEV-001 / Fundação em desenvolvimento”. Preservar a entrada real `ui/composition/app_root.tscn`.
2. Em `export_presets.cfg`, definir `package/name="Motorsport Empire"` nos presets 0 e 1. Hoje ambos trazem “Fórmula 1000 DEV”. Verificar rótulo efetivo no manifesto, launcher e informações do app. Não renomear presets, pacote, chaves de assinatura, arquivos de saída, símbolos F1000 ou versões nesta entrega. A F3 integrou `com.motorsportempire.manager` nos dois presets e em `F1000_PACKAGE` (D1-b). Preservar esse pacote.
3. Aplicar a tabela em `localization/pt_br.gd` e `localization/en.gd`. Preservar chaves e idiomas. O complemento da carreira segue a §3 de DEV-010 até a atualização específica de categorias, fora deste escopo.

| Chave | pt-BR | en |
|---|---|---|
| app.name | Motorsport Empire | Motorsport Empire |
| credits.project | Motorsport Empire | Motorsport Empire |
| app.brand_note | Motorsport Empire | Motorsport Empire |
| team_creation.subtitle | Motorsport Empire — nova carreira na Fórmula 3000 | Motorsport Empire — new career in Formula 3000 |

4. Na base consultada não há ícone ou splash explícitos nos dois arquivos de configuração. Inspecionar também o candidato DEV-010, ícone adaptativo e abertura a frio. Se houver arte com marca anterior, substituir apenas por arte aprovada e com origem registrada. Na ausência dela, usar padrão temporário e registrar a limitação conforme PD-05/AC-06. Sem criar arte ou tela adicional.
5. **Persistência.** No Android, `user://` usa `Context.getFilesDir()` e depende apenas do pacote. Alterar `config/name` não desloca preferências ou saves. Com o mesmo pacote e assinatura, verificar no aparelho a leitura de preferências, idioma, slots e carreira após atualização. No desktop (editor e testes locais), sem `use_custom_user_dir`, o caminho `app_userdata/<config/name>` muda se A3 aprovar a troca. Comparar diretórios nesse caso. Se houver perda de acesso, bloquear o aceite e especificar compatibilidade sem apagar dados. A migração do pacote bootstrap é um caso separado. Ver [evidências Godot 4.7.2 no parecer A4](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/108#issuecomment-7896249227).

## 3. Inventário na main `5a07237`

| Arquivo e linhas | Dependência | Ajuste de aceite |
|---|---|---|
| `tests/smoke/bootstrap_test.gd` 37–38 | Igualdade direta de application/config/name com Fórmula 1000 | Preservar a asserção atual até A3. Só se aprovada a troca, ajustar literal e mensagem |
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
- Entregar diff, SHA, resultado de cada suíte, evidências pt-BR/en, estado de arte provisória, relatório de persistência e parecer independente. Falha, perda de dados, mistura de marcas ou ausência de evidência obrigatória impede aceite. Nenhum teste de aplicativo foi executado nesta proposta.
