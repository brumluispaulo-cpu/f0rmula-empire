extends RefCounted
## Classificação de todo motivo de recusa (DEV-027A §4.7). Cada código aparece uma
## vez. Recusa nova: acrescente aqui a linha e, se não for técnica, o texto em
## localization/modules/<id>/ e a provocação em test_dev027a_t10_reasons.gd.

## O jogador provoca com uma tela correta, inclusive com lista desatualizada ou toque
## duplo -> comandos e cotações que devolvem o código.
const PLAYER := {
	"unknown_offer": ["commercial:accept_offer", "commercial:decline_offer"],
	"offer_expired": ["commercial:accept_offer"],
	"below_minimum_principal": ["economy:take_loan", "economy:loan_quote"],
	"principal_too_large": ["economy:take_loan", "economy:loan_quote"],
	"loan_limit_reached": ["economy:take_loan", "economy:loan_quote"],
	"debt_limit_exceeded": ["economy:take_loan", "economy:loan_quote"],
	"loan_already_repaid": ["economy:repay_loan"],
	"overdue_installments": ["economy:repay_loan"],
	"insufficient_free_cash": ["economy:repay_loan", "economy:can_charge", "facilities:order_build", "facilities:order_upgrade", "facilities:quote",
			"market:quote", "people:terminate", "people:terminate_quote"],
	"cap_margin_exceeded": ["economy:can_charge", "market:quote"],
	"financial_crisis": ["economy:can_charge", "facilities:order_build", "facilities:order_upgrade", "facilities:quote"],
	"facility_owned": ["facilities:order_build", "facilities:quote"],
	"max_level": ["facilities:order_upgrade", "facilities:quote"],
	"work_in_progress": ["facilities:order_build", "facilities:order_upgrade", "facilities:quote"],
	"activity_in_progress": ["facilities:sell_level", "facilities:quote"],
	"below_category_minimum": ["facilities:sell_level", "facilities:quote"],
	"capacity_occupied": ["facilities:sell_level"],
	"unknown_instance": ["facilities:order_upgrade", "facilities:sell_level", "facilities:quote"],
	"unknown_work": ["facilities:cancel_work"],
	"contract_not_found": ["people:terminate", "people:terminate_quote"],
	"person_unavailable": ["market:offer", "market:quote"],
	"offer_already_pending": ["market:offer"],
	"amount_not_positive": ["market:offer", "market:quote"],
	"salary_out_of_range": ["market:offer", "market:quote"],
	"capacity_exceeded": ["market:offer", "market:quote"],
	"roster_full": ["market:offer", "market:quote"],
	"underage": ["market:offer", "market:quote"],
	"team_loss_limit": ["market:offer", "market:quote"],
	"not_youth": ["academy:fund", "academy:watch", "academy:quote"],
	"already_funded": ["academy:fund", "academy:quote"],
	"no_vacancy": ["academy:fund", "academy:quote"],
	"cash_unavailable": ["academy:fund", "academy:quote"],
	"too_many_priorities": ["academy:fund", "academy:set_priorities"],
	"not_funded": ["academy:set_priorities", "academy:end_funding"],
	"filter_too_many": ["academy:set_filter"],
	"filter_attribute_repeated": ["academy:set_filter"],
	"already_watched": ["academy:watch"],
	"not_watched": ["academy:unwatch"],
	"career_ended": ["calendar:step", "TurnService.advance", "commercial:accept_offer"],
}

## Motivo guardado na proposta respondida (`market:offers`).
const RESPONSE := {
	"below_asking": "offer_resolution.gd",
	"outbid": "offer_resolution.gd",
	"calculation_failed": "offer_resolution.gd",
	"stayed_with_team": "offer_resolution.gd",
}

## Só a regra pura ou o comando cru alcança -> quem o produz.
const DEFENSIVE := {
	"slot_occupied": "regra pura: team_commercial.gd accept (assinar já retira as outras ofertas do espaço)",
	"sponsor_already_contracted": "regra pura: team_commercial.gd accept (assinar já retira as outras ofertas da marca)",
	"unknown_loan": "comando cru: economy:repay_loan (o quitado continua na lista)",
	"term_not_available": "comando cru: economy:take_loan (a tela só oferece os prazos do catálogo)",
	"season_turn_not_available": "comando cru: calendar:step (em 31/12, às 23h, TurnService responde `season_end`)",
	"contract_expired": "regra pura: termination.gd penalty (não há virada de temporada)",
	"person_not_found": "comando cru: market:offer (ninguém sai da lista de pessoas na temporada)",
	"invalid_duration": "comando ou cotação crus: market:offer, market:quote (a tela só oferece as durações válidas)",
	"invalid_role": "comando cru: market:offer (a tela pede o papel só de piloto)",
	"out_of_age": "regra pura: team_academy.gd funding_problem (os jovens nascem na faixa, e não há virada de temporada)",
	"watchlist_full": "regra pura: team_academy.gd watch (hoje há 12 jovens, e o limite é 24)",
	"priority_unknown": "comando cru: academy:fund (a tela oferece os atributos do catálogo)",
	"priority_repeated": "comando cru: academy:fund (a tela marca cada atributo uma vez)",
	"filter_attribute_unknown": "comando cru: academy:set_filter (a tela oferece os atributos do catálogo)",
	"filter_value_out_of_range": "comando cru: academy:set_filter (o seletor para no limite)",
}

## Sem texto: cai no genérico. [por quê, códigos].
const TECHNICAL := [
	["Forma do pedido: a tela monta sempre o mesmo formato.", ["invalid_payload", "unexpected_params", "params_not_empty", "payload_not_empty", "wrong_type",
			"unexpected_field", "missing_field", "unknown_mode", "request_not_dictionary", "filter_shape", "empty_patch", "unknown_draft_field", "invalid_hours",
			"until_out_of_range", "month_not_available", "season_not_available"]],
	["Código que só existe no catálogo ou inventado: a tela usa os que as consultas devolvem.", ["unknown_facility", "unknown_staff_function", "unknown_reference",
			"unknown_category", "unknown_rival_team"]],
	["Fase: as telas gerenciais só abrem com a equipe criada.", ["career_not_created"]],
	["Rivais ainda por nascer num save antigo: a tela usa a lista, que vem vazia.", ["rivals_not_born"]],
	["Criação da equipe: o texto é o da fachada da criação (team_creation_text.gd).", ["career_already_created"]],
	["Salvamento: o texto é o da fachada de salvamento (Text.reason).", ["session_blocked", "sporting_session_active", "sporting_session_paused"]],
	["Embrulho do turno: o motivo original vai em `cause`, e a tela mostra o genérico.", ["due_processing_refused"]],
	["Sessão e portas: erro de programação ou de ambiente.", ["already_registered", "dto_not_plain", "handler_malformed_result", "handler_returned_null", "handler_state_not_plain",
			"invalid_handler", "invalid_sequence", "invalid_type", "invalid_validator", "missing_dependency", "random_capture_invalid", "random_rollback_failed",
			"reentrant_call", "sequence_overflow", "session_internal_failure", "session_not_blocked", "state_not_dictionary", "state_not_plain",
			"unexpected_sequence", "unknown_command", "unknown_query", "validator_malformed_result", "random_port_invalid", "random_port_malformed_result",
			"random_port_value_out_of_range", "random_restore_mismatch", "invalid_rng_snapshot", "snapshot_invalid", "snapshot_of_other_app",
			"draw_scope_closed", "invalid_bound", "market_random_unavailable", "rivals_random_unavailable"]],
	["Catálogo ausente, inválido ou com regra que esta versão não conhece: a carreira nem abre.", ["catalog_port_malformed_result", "catalog_read_failed", "catalog_unavailable",
			"catalog_version_missing", "academy_rules_unsupported", "cost_cap_class_missing", "cost_cap_policy_unsupported", "credit_interest_not_positive",
			"credit_policy_unsupported", "department_without_vacancies", "facility_policy_unsupported", "market_rules_unsupported", "multiplier_not_exact",
			"people_rules_unsupported", "score_not_exact"]],
	["Registro de módulos: erro de programação, apanhado ao montar o jogo.", ["dependency_cycle", "duplicate_module_id", "event_without_publisher", "invalid_module_id",
			"order_not_topological", "unknown_base_group", "unknown_dependency"]],
	["Contrato entre o núcleo e os módulos: erro de programação de um módulo.", ["ask_closed", "calendar_now_invalid", "calendar_now_missing", "event_limit_exceeded",
			"id_allocation_not_allowed", "module_outcome_invalid", "undeclared_dependency", "unknown_requester", "cash_overflow", "cost_without_debit",
			"date_regressed", "duplicate_facility", "ended_at_invalid", "entity_id_not_allocated", "facility_level_out_of_range", "invalid_cost",
			"invalid_ledger_kind", "mandatory_facility", "reputation_out_of_range"]],
	["Calendário: vencimento ou limite calculado errado por um módulo ou pelo turno.", ["due_in_past", "limit_in_past", "next_due_failed", "next_due_invalid", "phase_blocked"]],
	["Pedido entre módulos por evento: o jogador não o escreve.", ["installments_empty", "invalid_key", "internal_kind", "ledger_kind_wrong_direction", "official_result_required",
			"unknown_ledger_kind", "installment_not_positive", "contract_not_started", "kind_not_payroll", "kind_not_recurring", "include_current_day_invalid",
			"duplicate_commitment", "kind_cannot_be_mandatory", "phase_does_not_match_kind", "market_already_generated", "people_already_generated", "rivals_already_generated",
			"transfer_fee_mismatch"]],
	["Regra ainda sem comando: eventos de reputação das provas; a transferência à própria equipe é barrada antes, com `person_unavailable`.", ["same_team", "reputation_event_dormant", "unknown_reputation_event"]],
]

## Motivos de APP que nenhuma regra devolve: são das próprias telas.
const FROM_SCREENS := ["compose_failed", "identity_failed", "refresh_failed", "state_unreadable"]

## Os cinco lugares lidos, e a única `*_section.gd` com regra de comando.
const FOLDERS := ["res://modules/", "res://core/application/", "res://core/domain/commercial/", "res://core/domain/economy/", "res://core/domain/facilities/",
		"res://core/domain/people/", "res://core/domain/market/", "res://core/domain/academy/", "res://core/domain/drivers/"]
const ACADEMY_SECTION := "res://core/domain/academy/academy_section.gd"

## Funções que só conferem save: os códigos delas são de save inválido.
const SAVE_CHECKS := {
	"res://core/domain/academy/academy_fees.gd": ["restored_problem"],
	"res://core/domain/academy/academy_section.gd": ["check", "_dates_problem", "_fundings_problem", "_watching_problem"],
	"res://core/domain/economy/delinquency.gd": ["check"],
	"res://core/domain/economy/loans.gd": ["check", "check_limits", "_shape_problem", "_books_problem"],
	"res://core/domain/economy/obligations.gd": ["check_section", "_problem", "_check_marks"],
	"res://core/domain/people/termination_debt.gd": ["restored_problem"],
	"res://core/domain/people/transfer_ledger.gd": ["player_problem"],
	"res://modules/academy/academy_module.gd": ["_validate_section", "_validate_restored"],
	"res://modules/calendar/calendar_module.gd": ["_validate_section", "_validate_restored"],
	"res://modules/commercial/commercial_module.gd": ["_validate_section"],
	"res://modules/economy/economy_module.gd": ["_validate_section", "_validate_restored"],
	"res://modules/facilities/facilities_module.gd": ["_validate_section", "_validate_restored"],
	"res://modules/market/market_module.gd": ["_validate_section", "_validate_restored"],
	"res://modules/people/people_module.gd": ["_validate_section"],
	"res://modules/rivals/rivals_module.gd": ["_validate_section", "_validate_restored"],
}
## Funções que devolvem texto que não é motivo: estágio do atraso, tipo do salário e
## grupo de vagas.
const OTHER_TEXT := {
	"res://core/domain/economy/delinquency.gd": ["stage"],
	"res://core/domain/people/people_slice.gd": ["kind_of"],
	"res://core/domain/people/staff_vacancies.gd": ["group_of"],
}


static func skipped() -> Dictionary:
	var out := SAVE_CHECKS.duplicate(true)
	for path: String in OTHER_TEXT:
		out[path] = out.get(path, []) + OTHER_TEXT[path]
	return out


static func is_read(path: String) -> bool:
	return FOLDERS.any(func(f: String) -> bool: return path.begins_with(f)) and (not path.ends_with("_section.gd") or path == ACADEMY_SECTION)


static func technical() -> Array:
	return TECHNICAL.reduce(func(all: Array, row: Array) -> Array: return all + row[1], [])


## Os que têm texto próprio.
static func with_text() -> Array:
	return PLAYER.keys() + RESPONSE.keys() + DEFENSIVE.keys()
