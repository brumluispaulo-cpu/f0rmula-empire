extends RefCounted
## Textos PT-BR do menu principal, dos créditos e do shell gerencial (DEV-007).
## Chaves estáveis (`menu.*`, `credits.*`, `shell.*`, `home.*`, `reason.*`),
## para que o DEV-009 troque a fonte por tabelas PT-BR/EN sem mudar as telas.
## Nenhum texto do jogador passa por aqui.

const CreationText := preload("res://ui/screens/team_creation/team_creation_text.gd")

const TEXT := {
	"app.name": "Fórmula 1000",
	"app.not_saved": "Esta versão não salva: o progresso fica só na memória e é perdido ao fechar o aplicativo.",
	"app.retry": "Tentar novamente",
	"app.error": "Não foi possível concluir",
	"app.cancel": "Cancelar",

	"menu.subtitle": "Menu principal",
	"menu.continue": "Continuar carreira",
	"menu.continue_none": "Nenhuma carreira em andamento nesta sessão.",
	"menu.continue_draft": "Retoma a criação da equipe em andamento.",
	"menu.continue_created": "Retoma a equipe %s.",
	"menu.continue_unreadable": "A carreira em memória não pôde ser lida agora.",
	"menu.new": "Nova carreira",
	"menu.load": "Carregar partida",
	"menu.load_blocked": "Indisponível: os salvamentos chegam em uma próxima versão.",
	"menu.settings": "Configurações",
	"menu.settings_blocked": "Indisponível: as configurações chegam em uma próxima versão.",
	"menu.tutorial": "Tutorial",
	"menu.tutorial_blocked": "Indisponível: previsto para uma versão posterior.",
	"menu.credits": "Créditos",
	"menu.discard_title": "Começar uma nova carreira?",
	"menu.discard_message": "A carreira em memória será descartada para sempre (rascunho ou equipe criada). Esta versão não salva: não há como recuperá-la.",
	"menu.discard_confirm": "Descartar e começar",
	"menu.quit_title": "Sair do jogo?",
	"menu.quit_message": "A carreira em memória será perdida ao fechar: esta versão não salva.",
	"menu.quit_confirm": "Sair e perder a carreira",

	"credits.title": "Créditos",
	"credits.project": "Fórmula 1000 — nome de trabalho do projeto.",
	"credits.content": "Catálogos de dados, textos e elementos visuais desta versão foram criados para o projeto; não há fontes, imagens ou sons de terceiros além dos embutidos no motor.",
	"credits.engine": "Feito com Godot Engine %s.",
	"credits.engine_license": "Licença do Godot Engine",
	"credits.third_party": "Componentes de terceiros incluídos no motor (%d)",
	"credits.back": "Voltar ao menu",

	"shell.main_menu": "Menu principal",
	"shell.save": "Salvar",
	"shell.save_unavailable": "Salvar (indisponível)",
	"shell.save_blocked": "Indisponível: os salvamentos chegam em uma próxima versão.",
	"shell.blocked": "Indisponível nesta versão. Previsto: %s.",
	"shell.future_title": "Áreas em desenvolvimento",
	"shell.future_line": "%s — indisponível. Previsto: %s.",
	"dest.start": "Início",
	"dest.start_short": "Início",
	"dest.company": "Empresa",
	"dest.company_short": "Empr.",
	"dest.company_areas": "finanças, instalações e contratos",
	"dest.people": "Pessoas",
	"dest.people_short": "Pess.",
	"dest.people_areas": "funcionários, pilotos e jovens pilotos",
	"dest.engineering": "Engenharia",
	"dest.engineering_short": "Eng.",
	"dest.engineering_areas": "desenvolvimento, testes, fabricação e almoxarifado",
	"dest.garage": "Garagem",
	"dest.garage_short": "Gar.",
	"dest.garage_areas": "montagem, acertos e manutenção",
	"dest.market": "Mercado",
	"dest.market_short": "Merc.",
	"dest.market_areas": "materiais, componentes e contratações",
	"dest.competition": "Competição",
	"dest.competition_short": "Comp.",
	"dest.competition_areas": "sessões e campeonato",
	"dest.analysis": "Análises",
	"dest.analysis_short": "Anál.",
	"dest.analysis_areas": "relatórios e histórico",

	"home.subtitle": "Início — painel da equipe",
	"home.foundation": "Fundação em desenvolvimento: gestão, calendário, finanças recorrentes e corridas chegam nas próximas versões. Nenhum tempo passa nesta versão.",
	"home.identity": "Identidade",
	"home.headquarters": "Sede: %s",
	"home.symbol": "Símbolo: %s",
	"home.livery": "Pintura: %s",
	"home.colors": "Cores: %s e %s",
	"home.category": "Categoria e data",
	"home.date": "Temporada %d · dia %02d/%02d",
	"home.reputation": "Reputação: %d",
	"home.investor": "Investidor inicial",
	"home.profile": "Perfil: %s",
	"home.capital": "Capital do contrato: %s",
	"home.target": "Meta contratual: %dº lugar no campeonato de construtores",
	"home.finance": "Finanças iniciais (USD)",
	"home.capital_received": "Capital recebido: %s",
	"home.infrastructure": "Custo inicial da infraestrutura: %s",
	"home.cash": "Caixa: %s",
	"home.ledger": "Livro-caixa inicial",
	"home.facilities": "Instalações (%d)",
	"home.level": "nível %d de %d",
	"home.championship": "Campeonato",
	"home.next_event": "Próximo evento",
	"home.notifications": "Notificações e pendências",
	"home.unavailable": "Ainda indisponível.",

	"reason.refresh_failed": "A tela não conseguiu ler os dados da carreira. Nada foi alterado; toque em Tentar novamente.",
	"reason.compose_failed": "Não foi possível preparar a nova carreira. A carreira anterior foi mantida.",
	"reason.identity_failed": "Não foi possível gerar a identidade da nova carreira. A carreira anterior foi mantida.",
	"reason.state_unreadable": "A carreira em memória não pôde ser lida. Nada foi alterado.",
}


static func t(key: String) -> String:
	return TEXT.get(key, key)


static func currency(cents: int) -> String:
	return CreationText.currency(cents)
