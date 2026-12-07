extends RefCounted
## FIXTURE DE TESTE — textos e valores de DEMONSTRAÇÃO da vitrine DEV-003.
## Não são textos de jogo, traduções oficiais (DEV-009) nem dados de carreira.
## O inglês é intencionalmente mais longo (~30–50%) para testar expansão.

const TEXT := {
	"pt": {
		"title": "Fórmula 1000 — DEV-003 / Vitrine técnica — sem gameplay",
		"notice": "Conteúdo de demonstração. Nenhum menu, dado de carreira ou função de jogo.",
		"nav": [["slot_a", "Área de demonstração A", "Demo A"], ["slot_b", "Área de demonstração B", "Demo B"],
				["slot_c", "Área de demonstração C", "Demo C"], ["slot_d", "Área de demonstração D", "Demo D"]],
		"sec_buttons": "Botões e estados",
		"primary": "Ação principal", "secondary": "Ação secundária", "critical": "Ação crítica",
		"disabled": "Ação indisponível", "disabled_reason": "Indisponível nesta demonstração: exige dado que não existe aqui.",
		"hover": "Simulação: hover", "pressed": "Simulação: pressionado", "focused": "Foco visível",
		"sec_badges": "Indicadores de estado",
		"badges": ["Neutro", "Positivo", "Atenção", "Crítico", "Indisponível"],
		"sec_cards": "Cards e progresso",
		"card1": ["Valor de teste", "Texto auxiliar de demonstração com quebra de linha automática.", "1.234,56"],
		"card2": ["Sem dados", "O chamador não forneceu valor.", ""],
		"card3": ["Entrada inválida", "Limite zero é recusado (sem divisão por zero).", ""],
		"progress": "Progresso de teste", "no_data": "Sem dados fornecidos", "invalid": "Valor inválido para exibição",
		"sec_form": "Campos de formulário",
		"field1": ["Nome de teste", "Ajuda: texto livre de demonstração.", "Digite aqui"],
		"field2": ["Campo com erro", "", "", "Erro técnico de demonstração: valor fora do formato esperado."],
		"field3": ["Campo desabilitado", "Somente leitura nesta demonstração.", ""],
		"sec_table": "Tabela (rolagem contida)",
		"cols": ["Código", "Descrição de teste", "Valor A", "Valor B", "Observação"],
		"empty_table": "Nenhuma linha", "empty_table_msg": "O chamador forneceu uma lista vazia.",
		"sec_chart": "Gráficos simples",
		"chart_line": "Série de teste (linha)", "chart_bars": "Série de teste (barras, com negativos)",
		"unit": "un.", "legend": "Uma série fornecida pela vitrine; sem indicador derivado.",
		"chart_empty": "Série vazia", "chart_invalid": "Série com valor inválido (NaN)",
		"sec_states": "Estados de conteúdo",
		"states": [["Vazio", "Não há itens para mostrar."], ["Indisponível", "Recurso ainda não implementado."],
				["Erro", "Falha de demonstração ao obter dados."], ["Informação", "Mensagem informativa de exemplo."]],
		"retry": "Tentar novamente (demo)",
		"dialog": ["Confirmar ação de demonstração?", "Esta confirmação não executa nenhuma operação real. Cancelar é a opção segura e recebe o foco inicial.", "Confirmar", "Cancelar"],
		"open_dialog": "Abrir diálogo",
		"profile": "Texto", "profiles": ["P", "N", "G"],
		"lang": "Idioma: EN", "insets": "Margens seguras",
		"footer_secondary": "Voltar (demo)", "footer_primary": "Continuar (demo)",
	},
	"en": {
		"title": "Formula 1000 — DEV-003 / Technical component showcase — no gameplay",
		"notice": "Demonstration content only. There are no menus, no career data and no game features in this preview.",
		"nav": [["slot_a", "Demonstration area A (placeholder)", "Demo A"], ["slot_b", "Demonstration area B (placeholder)", "Demo B"],
				["slot_c", "Demonstration area C (placeholder)", "Demo C"], ["slot_d", "Demonstration area D (placeholder)", "Demo D"]],
		"sec_buttons": "Buttons and interaction states",
		"primary": "Primary demonstration action", "secondary": "Secondary demonstration action", "critical": "Critical demonstration action",
		"disabled": "Unavailable demonstration action", "disabled_reason": "Unavailable in this demonstration because it requires data that does not exist here.",
		"hover": "Simulated: hover", "pressed": "Simulated: pressed", "focused": "Visible keyboard focus",
		"sec_badges": "Status indicators",
		"badges": ["Neutral", "Positive", "Attention required", "Critical", "Unavailable"],
		"sec_cards": "Cards and progress indicators",
		"card1": ["Test value", "Auxiliary demonstration text that wraps automatically when the card becomes narrow.", "1,234.56"],
		"card2": ["No data available", "The caller did not provide any value for this indicator.", ""],
		"card3": ["Invalid input", "A zero limit is rejected explicitly, so there is no division by zero.", ""],
		"progress": "Test progress indicator", "no_data": "No data was provided", "invalid": "This value cannot be displayed",
		"sec_form": "Form fields",
		"field1": ["Demonstration name", "Help: free text used only for this demonstration.", "Type here"],
		"field2": ["Field with validation error", "", "", "Technical demonstration error: the value does not match the expected format."],
		"field3": ["Disabled field", "Read-only in this demonstration.", ""],
		"sec_table": "Table (contained scrolling)",
		"cols": ["Code", "Test description", "Value A", "Value B", "Observation"],
		"empty_table": "No rows", "empty_table_msg": "The caller provided an empty list.",
		"sec_chart": "Simple charts",
		"chart_line": "Test series (line)", "chart_bars": "Test series (bars, including negatives)",
		"unit": "units", "legend": "A single series provided by the showcase; no derived indicator.",
		"chart_empty": "Empty series", "chart_invalid": "Series with an invalid value (NaN)",
		"sec_states": "Content states",
		"states": [["Empty", "There are no items to show."], ["Unavailable", "This feature has not been implemented yet."],
				["Error", "Demonstration failure while retrieving data."], ["Information", "Example informational message."]],
		"retry": "Try again (demo)",
		"dialog": ["Confirm this demonstration action?", "This confirmation does not perform any real operation. Cancel is the safe option and receives the initial focus.", "Confirm", "Cancel"],
		"open_dialog": "Open confirmation dialog",
		"profile": "Text size", "profiles": ["S", "N", "L"],
		"lang": "Language: PT", "insets": "Safe margins",
		"footer_secondary": "Back (demo)", "footer_primary": "Continue (demo)",
	},
}


## 12 linhas de tabela de demonstração (texto já formatado; sem dados reais).
static func table_rows(lang: String) -> Array:
	var rows: Array = []
	for i in 12:
		rows.append({
			"code": "T-%02d" % (i + 1),
			"desc": ("Item de teste com descrição propositalmente extensa para rolagem horizontal %d" if lang == "pt"
					else "Test item with an intentionally long description to force horizontal scrolling %d") % (i + 1),
			"a": str((i * 37) % 101),
			"b": "%d.%02d" % [(i * 13) % 50, (i * 7) % 100],
			"obs": "—" if i % 3 else ("Observação" if lang == "pt" else "Observation"),
		})
	return rows


const LINE_VALUES := [3, 5, 4, 8, 7, 10, 9, 12]
const BAR_VALUES := [4, -2, 6, 0, -5, 3]
