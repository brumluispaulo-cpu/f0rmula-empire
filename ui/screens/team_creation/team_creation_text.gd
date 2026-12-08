extends RefCounted
## Textos PT-BR da tela de criação da equipe (DEV-006). As chaves seguem o
## padrão `team_creation.*`, para que o DEV-009 troque a fonte por tabelas de
## tradução sem mudar a tela. Os motivos técnicos (`reason`) do domínio são
## traduzidos aqui; nada de texto bruto do jogador vai para diagnóstico.

const TEXT := {
	"team_creation.title": "Criar equipe",
	"team_creation.subtitle": "Fórmula 1000 — nova carreira na Fórmula 3000",
	"team_creation.step.identity": "Identidade",
	"team_creation.step.identity_short": "Ident.",
	"team_creation.step.investor": "Investidor",
	"team_creation.step.investor_short": "Invest.",
	"team_creation.step.infrastructure": "Infraestrutura",
	"team_creation.step.infrastructure_short": "Infra.",
	"team_creation.step.summary": "Resumo",
	"team_creation.step.summary_short": "Res.",
	"team_creation.back": "Voltar",
	"team_creation.next": "Avançar",
	"team_creation.clear": "Limpar rascunho",
	"team_creation.clear_title": "Limpar o rascunho?",
	"team_creation.clear_message": "Todas as escolhas feitas até agora serão apagadas. A carreira continua aberta para uma nova criação.",
	"team_creation.clear_confirm": "Limpar escolhas",
	"team_creation.cancel": "Manter escolhas",
	"team_creation.name": "Nome da equipe",
	"team_creation.identity_section": "Nome",
	"team_creation.name_help": "De 1 a 160 caracteres. Acentos e outros alfabetos são aceitos.",
	"team_creation.name_placeholder": "Ex.: Equipe Aurora",
	"team_creation.country": "País da sede",
	"team_creation.country_help": "A sede é fixa durante a carreira e não dá vantagens nem desvantagens.",
	"team_creation.primary_color": "Cor principal",
	"team_creation.secondary_color": "Cor secundária",
	"team_creation.color_help": "Formato #RRGGBB, com letras maiúsculas (ex.: #1A2B3C).",
	"team_creation.symbol": "Símbolo",
	"team_creation.livery": "Pintura",
	"team_creation.preview": "Prévia da identidade (representação 2D simplificada)",
	"team_creation.investor_intro": "Escolha o investidor inicial. O capital é recebido integralmente quando a equipe for criada.",
	"team_creation.capital": "Capital inicial",
	"team_creation.target": "Meta: %dº lugar no campeonato de construtores",
	"team_creation.profile": "Perfil: %s",
	"team_creation.choose": "Escolher",
	"team_creation.chosen": "Escolhido",
	"team_creation.mandatory": "Obrigatórias (nível 1, incluídas)",
	"team_creation.mandatory_badge": "Incluída",
	"team_creation.optional": "Centros de pesquisa (nível 1, opcionais)",
	"team_creation.add": "Adicionar",
	"team_creation.remove": "Remover",
	"team_creation.unavailable": "Indisponíveis na criação",
	"team_creation.unavailable_badge": "Fora da seleção inicial",
	"team_creation.cost": "Custo: %s",
	"team_creation.total_mandatory": "Obrigatórias",
	"team_creation.total_optional": "Centros escolhidos",
	"team_creation.total": "Custo total",
	"team_creation.projected_cash": "Caixa após a criação",
	"team_creation.no_investor": "Escolha um investidor para ver o caixa",
	"team_creation.summary_intro": "Confira as escolhas. A criação é definitiva: depois dela, a identidade e a sede não mudam.",
	"team_creation.pending": "Falta escolher: %s",
	"team_creation.confirm": "Criar equipe",
	"team_creation.confirm_title": "Criar a equipe?",
	"team_creation.confirm_message": "A equipe será constituída com o investidor e as instalações escolhidos. O capital é recebido e as compras são pagas agora.",
	"team_creation.confirm_go": "Criar agora",
	"team_creation.created": "Equipe criada",
	"team_creation.created_notice": "Gestão, calendário e corridas ainda não estão disponíveis nesta versão.",
	"team_creation.hq": "Sede: %s",
	"team_creation.investor": "Investidor: %s",
	"team_creation.facilities": "Instalações",
	"team_creation.cash": "Caixa disponível",
	"team_creation.error": "Não foi possível concluir",
	"team_creation.retry": "Tentar novamente",
	"team_creation.main_menu": "Menu principal",
	"team_creation.save_draft": "Salvar rascunho",
	"field.name": "nome",
	"field.countryId": "país",
	"field.primaryColor": "cor principal",
	"field.secondaryColor": "cor secundária",
	"field.symbolId": "símbolo",
	"field.liveryId": "pintura",
	"field.investorId": "investidor",
	"reason.empty_name": "Digite um nome.",
	"reason.name_too_long": "O nome pode ter no máximo 160 caracteres.",
	"reason.name_untrimmed": "Remova os espaços do início e do fim.",
	"reason.name_control_character": "O nome tem um caractere de controle não permitido.",
	"reason.name_format_character": "O nome tem um caractere invisível ou de direção de texto não permitido.",
	"reason.name_no_visible_content": "O nome precisa ter pelo menos um caractere visível.",
	"reason.name_misplaced_modifier": "O nome tem um acento, seletor ou símbolo combinante sem a letra ou o emoji que ele modifica.",
	"reason.name_invalid_code_point": "O nome tem um caractere inválido ou corrompido.",
	"reason.transition_failed": "A equipe foi criada, mas o Início não pôde ser aberto agora. Nada foi repetido; toque em Tentar novamente.",
	"reason.refresh_failed": "A tela não conseguiu atualizar os dados. Nenhuma ação foi repetida; toque em Tentar novamente.",
	"reason.invalid_color": "Use o formato #RRGGBB com letras maiúsculas.",
	"reason.insufficient_funds": "O custo das instalações passa do capital do investidor.",
	"reason.cost_overflow": "O custo total não pôde ser calculado.",
	"reason.colors_identical": "Aviso: as duas cores são iguais.",
	"reason.colors_low_contrast": "Aviso: as duas cores têm pouco contraste entre si.",
	"reason.career_already_created": "A equipe desta carreira já foi criada.",
	"reason.creation_incomplete": "Ainda faltam escolhas.",
	"reason.unknown": "Ocorreu um erro inesperado (%s).",
}


static func t(key: String) -> String:
	return TEXT.get(key, key)


## Texto de um motivo técnico do domínio (nunca o texto digitado).
static func reason(code: String) -> String:
	var key := "reason." + code
	return TEXT[key] if TEXT.has(key) else TEXT["reason.unknown"] % code


## Valor em centavos como "US$ 1.400.000" (ou "US$ 1.400.000,50").
static func currency(cents: int) -> String:
	var negative := cents < 0
	var units := absi(cents / 100)
	var rest := absi(cents % 100)
	var digits := str(units)
	var grouped := ""
	while digits.length() > 3:
		grouped = "." + digits.right(3) + grouped
		digits = digits.left(digits.length() - 3)
	grouped = digits + grouped
	var text := "US$ %s%s" % [grouped, ",%02d" % rest if rest != 0 else ""]
	return "−" + text if negative else text
