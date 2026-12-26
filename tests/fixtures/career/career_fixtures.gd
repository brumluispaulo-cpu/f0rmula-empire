extends RefCounted
## FIXTURE DE TESTE (DEV-005) — atalhos para criar sessões de carreira com o
## catálogo real do DEV-004 e um RNG pm48271-v1, e leitores de catálogo
## "embrulhados" que permitem simular portas defeituosas. Só em tests/fixtures.

const Result := preload("res://core/contracts/result.gd")
const Command := preload("res://core/contracts/command.gd")
const Query := preload("res://core/contracts/query.gd")
const CatalogFileReader := preload("res://persistence/catalogs/catalog_file_reader.gd")
const Rng := preload("res://simulation/rng_pm48271.gd")
const CareerSession := preload("res://core/application/career/career_session.gd")
const CareerHandlers := preload("res://core/application/career/career_handlers.gd")
const WrappedReader := preload("res://tests/fixtures/career/wrapped_catalog_reader.gd")
const MemorySource := preload("res://tests/fixtures/catalogs/memory_catalog_source.gd")

const CAREER_ID := "career:fixture"
const SEED := 20261207


## Aberto uma vez por execução: o leitor não muda e `read_catalog`/`get_record`
## devolvem cópias. A abertura em si é testada em DEV-004 e DEV-012.
static var _reader: CatalogFileReader = null


static func reader() -> CatalogFileReader:
	if _reader == null:
		_reader = CatalogFileReader.open_default().value
	return _reader


## UX-INV-01: leitor com outra reputação inicial (catálogo em memória; o
## arquivo real não muda). null se a substituição não se aplicar.
static func reader_with_reputation(reputation: int):
	var src = MemorySource.from_real_files()
	if not src.replace_once("career_defaults.json", "\"initialReputation\": 10", "\"initialReputation\": %d" % reputation):
		return null
	return CatalogFileReader.open_with_source(src).value


## Sessão nova com reputação inicial `reputation` (UX-INV-01).
static func session_with_reputation(reputation: int, seed_value: int = SEED) -> RefCounted:
	return CareerSession.create(reader_with_reputation(reputation), rng(seed_value), CAREER_ID).value


static func rng(seed_value: int = SEED):
	return Rng.create(seed_value).value


## Sessão nova pela fachada (sem a composição), com dependências visíveis ao teste.
static func session(seed_value: int = SEED) -> RefCounted:
	return CareerSession.create(reader(), rng(seed_value), CAREER_ID).value


static func cmd(type: String, payload: Dictionary = {}, sequence: int = 0):
	return Command.create(type, payload, sequence).value


static func qry(type: String, params: Dictionary = {}):
	return Query.create(type, params).value


static func set_draft(s: RefCounted, patch: Dictionary, sequence: int = 0) -> Result:
	return s.execute(cmd(CareerHandlers.CMD_SET_DRAFT, patch, sequence))


static func state(s: RefCounted) -> Dictionary:
	return s.query(qry(CareerHandlers.QRY_GET_STATE)).value


static func options(s: RefCounted) -> Dictionary:
	return s.query(qry(CareerHandlers.QRY_GET_CREATION_OPTIONS)).value


static func wrapped() -> RefCounted:
	return WrappedReader.wrap(reader())


## Patch de rascunho completo e válido a partir das opções reais.
static func full_patch(opts: Dictionary) -> Dictionary:
	return {
		"name": "Equipe Fixture",
		"countryId": opts["countries"][3]["id"],
		"primaryColor": "#1A2B3C",
		"secondaryColor": "#FFFFFF",
		"symbolId": opts["symbols"][1]["id"],
		"liveryId": opts["liveries"][2]["id"],
		"investorId": opts["initialInvestors"][4]["id"],
		"researchCenterIds": [],  # DEV-006: seleção de centros (vazia = nenhum)
	}


## DEV-006: patch completo com investidor de índice `investor` e centros.
static func ready_patch(opts: Dictionary, investor: int = 0, research: Array = []) -> Dictionary:
	var p := full_patch(opts)
	p["investorId"] = opts["initialInvestors"][investor]["id"]
	p["researchCenterIds"] = research.duplicate()
	return p


static func quote(s: RefCounted) -> Dictionary:
	return s.query(qry(CareerHandlers.QRY_GET_CREATION_QUOTE)).value


static func confirm(s: RefCounted, sequence: int = 0) -> Result:
	return s.execute(cmd(CareerHandlers.CMD_CONFIRM_CREATION, {}, sequence))


## Sessão já com equipe criada (investidor `investor`, centros `research`).
## `reputation` < 0 usa a do catálogo real (10); Ambicioso/Elite exigem 30/50.
static func created_session(investor: int = 1, research: Array = ["facility:research_aero"], seed_value: int = SEED,
		reputation: int = -1) -> RefCounted:
	var s := session(seed_value) if reputation < 0 else session_with_reputation(reputation, seed_value)
	set_draft(s, ready_patch(options(s), investor, research))
	confirm(s)
	return s
