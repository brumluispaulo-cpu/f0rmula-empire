extends RefCounted
## DEV-014 T01 — tabela fechada de tipos: sinal, classe do teto, fase, obrigatório,
## bloqueados e desconhecidos; recorte do catálogo.

const Result := preload("res://core/contracts/result.gd")
const Kinds := preload("res://core/domain/economy/ledger_kinds.gd")
const CostCap := preload("res://core/domain/economy/cost_cap.gd")
const CareerCreation := preload("res://core/domain/career/career_creation.gd")
const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const CatalogSchema := preload("res://core/domain/catalogs/catalog_schema.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")

## §4.2: [sinal, fase, dentro do teto, pode ser obrigatório]
const EXPECTED := {
	"investor_capital": [1, "income", false, false],
	"sponsor_income": [1, "income", false, false],
	"broadcast_income": [1, "income", false, false],
	"facility_purchase": [-1, "construction", false, false],
	"facility_maintenance": [-1, "maintenance", false, true],
	"salary_capped": [-1, "payroll", true, true],
	"salary_driver": [-1, "payroll", false, true],
	"salary_other": [-1, "payroll", false, true],
	"development": [-1, "monthly_decision", true, false],
	"marketing": [-1, "monthly_decision", false, false],
	"academy_fee": [-1, "payroll", false, true],  # DEV-023 §4.3
	"facility_sale": [1, "income", false, false],  # DEV-018 §4.4
	"facility_cancel_refund": [1, "income", false, false],
	"loan_disbursement": [1, "", false, false],  # DEV-017 §4.4; "" = só imediato
	"loan_installment": [-1, "installment", false, true],
	"loan_prepayment": [-1, "", false, false],
	"contract_termination": [-1, "", false, false],  # DEV-021 §4.5
	"transfer_fee": [-1, "", false, false],
	"transfer_income": [1, "", false, false],
	"academy_compensation_fee": [-1, "", false, false],  # DEV-025B §4.9
	"academy_compensation_income": [1, "", false, false],
	"restructured_installment": [-1, "installment", false, true],
}


## Fora da INTERNAL: os módulos os pedem, mas só como lançamento imediato (C2).
const IMMEDIATE: Array[String] = ["contract_termination", "transfer_fee", "transfer_income", "academy_compensation_fee", "academy_compensation_income"]


func test_table(t) -> void:
	var slice := E.slice()
	t.eq(Kinds.KINDS.keys().size(), EXPECTED.size(), "nenhum tipo a mais ou a menos")
	for kind: String in EXPECTED:
		var row: Dictionary = Kinds.KINDS[kind]
		t.eq([row["sign"], row["phase"], CostCap.is_inside(slice, kind), row["canBeMandatory"]], EXPECTED[kind], kind)
		t.is_true(SimInstant.PHASES.has(row["phase"]) or (row["phase"] == "" and (Kinds.INTERNAL.has(kind) or IMMEDIATE.has(kind))), "%s: fase existente" % kind)
		t.ok(Kinds.resolve(kind, row["sign"]), "%s no sentido certo" % kind)
		var opposite := Kinds.resolve(kind, -row["sign"])
		t.eq([opposite.code, opposite.context.get("reason")], [Result.INVALID_ARGUMENT, "ledger_kind_wrong_direction"], "%s ao contrário" % kind)
		for amount in [-1, 0, 1]:
			t.eq(Kinds.first_unexpected([{"kind": kind, "amountCents": amount}]), -1 if amount == row["sign"] else 0, "%s com %d" % [kind, amount])
	t.is_true(Kinds.KINDS.has(CareerCreation.LEDGER_CAPITAL) and Kinds.KINDS.has(CareerCreation.LEDGER_FACILITY), "tipos da abertura")


func test_blocked_and_unknown(t) -> void:
	for kind: String in ["race_prize", "investor_settlement"]:
		for sign_wanted in [Kinds.INCOME, Kinds.EXPENSE]:
			var r := Kinds.resolve(kind, sign_wanted)
			t.eq([r.code, r.context.get("reason")], [Result.NOT_IMPLEMENTED, "official_result_required"], kind)
		t.eq(Kinds.first_unexpected([{"kind": "marketing", "amountCents": -5}, {"kind": kind, "amountCents": 5}]), 1, "%s no razão" % kind)
	for kind: Variant in ["synthetic", "", "Marketing", null, 3, {}]:
		t.eq(Kinds.resolve(kind, Kinds.EXPENSE).context.get("reason"), "unknown_ledger_kind", str(kind))


func test_slice(t) -> void:
	var slice := E.slice()
	t.eq(slice["capByCategory"], {"category:f3000": 2500000000, "category:f2000": 7500000000, "category:f1000": 20000000000}, "três tetos")
	t.eq(slice["insideCap"].size(), 9, "nove classes")
	t.is_true(slice.is_read_only() and slice["capByCategory"].is_read_only() and slice["insideCap"].is_read_only(), "imutável")
	var reader: RefCounted = F.reader()
	var categories: Dictionary = reader.read_catalog(CatalogSchema.CATEGORIES).value["payload"]
	for key: String in CostCap.SUPPORTED_POLICY:
		var scope: Dictionary = reader.read_catalog(CatalogSchema.COST_CAP_SCOPE).value["payload"]
		scope["items"][0][key] = not scope["items"][0][key]
		t.fails(CostCap.slice_from(categories, scope), Result.NOT_IMPLEMENTED, "política diferente em %s" % key)
	var short: Dictionary = reader.read_catalog(CatalogSchema.COST_CAP_SCOPE).value["payload"]
	short["items"] = short["items"].filter(func(i: Dictionary) -> bool: return i["id"] != "cost_cap_class:marketing")
	t.fails(CostCap.slice_from(categories, short), Result.INVALID_STATE, "classe usada e ausente do catálogo")
