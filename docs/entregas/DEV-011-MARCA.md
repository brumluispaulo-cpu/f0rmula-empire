# DEV-011 — Identidade do aplicativo Motorsport Empire

**Identificação.** DEV-011 conforme solicitação do criador. Usar o qualificador MARCA para rastrear esta proposta. A base modular de 0.2.0 (#84, auditoria #86) mantém seu identificador, arquivo e escopo. Não renumerar entregas sem decisão do criador.

Proposta de 20/12/2026 · ChatGPT · base main `9d0b0d65bb16d704d29065dcd20f487276f27821` · Godot 4.7.2 · Android 13+ em paisagem.

O [GDD consolidado](../GDD-CONSOLIDADO.md) e o registro de decisões (#104) definem **Motorsport Empire**. O criador decide o marco da aplicação. Esta especificação não autoriza programação, compilação, distribuição ou merge.

## 1. Decisão de calendário

| Opção | Resultado e dependências | Custo e risco |
|---|---|---|
| A · Antes do APK 0.1.0 (recomendada) | Coordenar com a DEV-010 em andamento. Antes de fechar o candidato, registrar a precedência de #104 sobre D02, PD-01/02, §3, REQ-13 e verificações de rótulo de [DEV-010](DEV-010.md), inclusive a exceção que preservava config/name. Aplicar a mudança uma única vez sobre a revisão reconciliada. | Primeiro teste físico já usa a marca final. Requer rever o escopo da DEV-010 e repetir regressão e auditoria das alterações antes do build. |
| B · Após o APK 0.1.0 | Registrar exceção transitória expressa. O teste interno segue §3 da DEV-010 rev. 1.4 com Formula Empire Manager no launcher e nos textos e Fórmula 1000 no identificador Godot. Aplicar DEV-011 no candidato seguinte, sem fixar versão aqui. | Preserva o escopo do candidato atual. Exige segunda validação de APK, atualização sobre a instalação anterior e registro das duas identidades nas evidências. |

Não distribuir um candidato com marca transitória como identidade final. Não manter duas alterações concorrentes nos mesmos presets e catálogos. Até a escolha, o calendário está pendente.

## 2. Alterações previstas após autorização

1. Em `project.godot`, seção application, definir `config/name="Motorsport Empire"` e mudar apenas o nome em config/description. Em `ui/boot/boot.gd` (STATUS_TEXT) e `ui/boot/boot.tscn` (Center/StatusLabel), usar “Motorsport Empire — DEV-001 / Fundação em desenvolvimento”. O diagnóstico é distinto da cena principal `ui/composition/app_root.tscn`. Preservar a rota real de entrada.
2. Em `export_presets.cfg`, definir `package/name="Motorsport Empire"` nos presets 0 e 1. Hoje ambos trazem “Fórmula 1000 DEV”. Verificar rótulo efetivo no manifesto, launcher e informações do app. Não renomear presets, pacote, chaves de assinatura, arquivos de saída, símbolos F1000 ou versões nesta entrega. A migração de dev.formula1000.bootstrap para com.formulaempire.manager pertence à DEV-010.
3. Aplicar a tabela em `localization/pt_br.gd` e `localization/en.gd`, inclusive se a base já tiver recebido Formula Empire Manager. Preservar chaves e idiomas. O complemento da carreira segue a §3 de DEV-010 até a atualização específica de categorias, fora deste escopo.

| Chave | pt-BR | en |
|---|---|---|
| app.name | Motorsport Empire | Motorsport Empire |
| credits.project | Motorsport Empire | Motorsport Empire |
| app.brand_note | Motorsport Empire | Motorsport Empire |
| team_creation.subtitle | Motorsport Empire — nova carreira na Fórmula 3000 | Motorsport Empire — new career in Formula 3000 |

4. Na base consultada não há ícone ou splash explícitos nos dois arquivos de configuração. Inspecionar também o candidato DEV-010, ícone adaptativo e abertura a frio. Se houver arte com marca anterior, substituir apenas por arte aprovada e com origem registrada. Na ausência dela, usar padrão temporário e registrar a limitação conforme PD-05/AC-06. Sem criar arte ou tela adicional.
5. Verificar caminho efetivo de user:// antes e depois. A mudança de nome pode afetar diretórios derivados do projeto. Comparar preferências, idioma, slots e carreira em atualização com mesmo pacote e assinatura. Se os dados deixarem de ser lidos, bloquear aceite e especificar compatibilidade sem excluir dados. A troca de pacote do bootstrap é um cenário separado.

## 3. Testes encontrados na main

| Arquivo e linhas | Dependência | Ajuste de aceite |
|---|---|---|
| `tests/smoke/bootstrap_test.gd` 37–38 | Igualdade direta de application/config/name com Fórmula 1000 | Exigir novo literal e atualizar a mensagem |
| Mesmo arquivo 12 e 67 | EXPECTED_STATUS com o nome antigo | Manter igualdade integral do diagnóstico |
| `tests/integration/test_t11_scope_regression.gd` 7 e 22 | EXPECTED_STATUS e texto de Center/StatusLabel | Mesma igualdade, sem remover verificações |
| `tests/integration/test_dev007_t02_menu.gd` 115 | Dependência indireta da frase “nome de trabalho” nos créditos | Exigir Motorsport Empire e ausência do texto provisório. Preservar retorno e sessão. Se DEV-010 já tiver mudado a expectativa, trocar a marca intermediária |

As fixtures de pacote em tools/android/tests/test_android_tools.sh são de identidade técnica. Não fazer substituição global de “1000”. Inventário baseado nos arquivos consultados, sem garantia de cobertura do trabalho local da DEV-010. Antes de implementar, repetir busca versionada por Fórmula 1000, Formula 1000, Formula Empire Manager, Fórmula Empire, nome de trabalho, working title e config/name em testes, scripts, cenas, recursos e catálogos. Classificar cada ocorrência e preservar o histórico documental.

## 4. Aceite e evidências

- Executar smoke headless de bootstrap, suíte completa tests/run_tests.gd, testes das ferramentas Android e CI no SHA candidato. Adicionar verificação dos dois presets, quatro chaves nos dois idiomas, créditos, criação de equipe e troca de idioma em execução e após reabrir.
- Verificar menu e créditos em paisagem sem cortes, duplicação de marca ou texto provisório. Em build especificamente autorizado, validar manifesto, pacote, versão, API mínima 33, ícone, splash, launcher, partida a frio e persistência no dispositivo. Testar instalação limpa e atualização compatível quando houver predecessor.
- Entregar diff, SHA, resultado de cada suíte, evidências pt-BR/en, estado de arte provisória, relatório de persistência e parecer independente. Falha, perda de dados, mistura de marcas ou ausência de evidência obrigatória impede aceite. Nenhum teste de aplicativo foi executado nesta proposta.
