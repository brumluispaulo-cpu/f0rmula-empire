extends "res://core/domain/career/career_state_shape.gd"
## Ponto de entrada do estado da carreira para o resto do projeto (REFAC-011).
## Puro: sem IO. A forma, as constantes e o estado inicial vêm da base; cada
## regra fica no arquivo do seu assunto:
##
## - career_state_shape.gd: forma normativa, fases, responsáveis, escalares;
## - career_draft.gd: escolhas do rascunho;
## - career_opening.gd: estado de abertura e prova da criação;
## - career_current.gd: estado corrente contra a prova, e instalações;
## - career_ledger.gd: livro-caixa;
## - entity_id_allocator.gd: IDs de entidades;
## - career_state_v1.gd: conversão do estado v1.
##
## Dentro de core/domain/career/, esses arquivos usam uns aos outros e a forma,
## nunca este: assim não há ciclo.

const Opening := preload("res://core/domain/career/career_opening.gd")
const Current := preload("res://core/domain/career/career_current.gd")
const Draft := preload("res://core/domain/career/career_draft.gd")
const Ledger := preload("res://core/domain/career/career_ledger.gd")
const Allocator := preload("res://core/domain/career/entity_id_allocator.gd")
const V1 := preload("res://core/domain/career/career_state_v1.gd")


static func validate(state: Variant, index: Dictionary) -> Result:
	return Opening.validate(state, index)


static func validate_creation(creation: Variant, index: Dictionary) -> Result:
	return Opening.validate_creation(creation, index)


static func validate_current(state: Variant, creation: Variant, index: Dictionary, evolvable: Array) -> Result:
	return Current.validate_current(state, creation, index, evolvable)


static func proves_current(state: Dictionary, previous: Dictionary, creation: Variant, index: Dictionary, evolvable: Array) -> bool:
	return Current.proves_current(state, previous, creation, index, evolvable)


static func changed_groups(s: Dictionary, creation: Dictionary) -> Array[String]:
	return Current.changed_groups(s, creation)


static func validate_draft_value(key: String, v: Variant, index: Dictionary) -> Result:
	return Draft.validate_value(key, v, index)


static func is_ledger_kind(v: Variant) -> bool:
	return Ledger.is_kind(v)


static func is_ledger_reference(v: Variant, s: Dictionary, index: Dictionary) -> bool:
	return Ledger.is_reference(v, s, index)


static func entity_number(id: Variant, id_namespace: String) -> int:
	return Allocator.entity_number(id, id_namespace)


static func upgrade_v1_state(state: Variant) -> Result:
	return V1.upgrade(state)
