extends RefCounted
## DEV-004 T12 — consumo pela porta: um consumidor recebe o leitor real por
## injeção (tipado como CatalogReaderPort), consulta entrada, investidores e
## instalações, e propaga o erro esperado de uma porta sem dados.

const Result := preload("res://core/contracts/result.gd")
const Port := preload("res://core/contracts/ports/catalog_reader_port.gd")
const Reader := preload("res://persistence/catalogs/catalog_file_reader.gd")
const Consumer := preload("res://tests/fixtures/catalogs/catalog_consumer_probe.gd")
const FakeReader := preload("res://tests/fixtures/fake_catalog_reader.gd")


func test_consumer_reads_through_injected_port(t) -> void:
	var port: Port = Reader.open_default().value
	var consumer := Consumer.new(port)
	var entry := consumer.entry_category()
	t.ok(entry, "categoria de entrada")
	t.eq([entry.value["id"], entry.value["gridSize"], entry.value["entryCategory"]], ["category:f3000", 16, true], "entrada F3000 com 16 equipes")
	t.ok_value(consumer.initial_offer_investor_ids(),
			["investor:arvenor", "investor:velmora", "investor:torvian", "investor:naverix", "investor:orvantis"], "cinco ofertas iniciais")
	t.ok_value(consumer.mandatory_facility_ids(),
			["facility:headquarters", "facility:factory", "facility:garage", "facility:warehouse"], "quatro instalações obrigatórias")
	var again := consumer.entry_category()
	again.value["gridSize"] = 99
	t.eq(consumer.entry_category().value["gridSize"], 16, "consumidor sem estado mutável compartilhado")


func test_errors_propagate(t) -> void:
	t.fails(Consumer.new(Port.new()).entry_category(), Result.NOT_IMPLEMENTED, "porta sem implementação: NOT_IMPLEMENTED propagado")
	var empty := FakeReader.new()
	t.fails(Consumer.new(empty).initial_offer_investor_ids(), Result.NOT_FOUND, "catálogo ausente: NOT_FOUND propagado")
	var partial := FakeReader.new()
	partial.seed_catalog("catalog:career_defaults", {"schemaVersion": 1, "payload": {"catalogId": "catalog:career_defaults",
			"items": [{"id": "career_defaults:standard", "entryCategoryId": "category:f3000"}]}})
	t.fails(Consumer.new(partial).entry_category(), Result.NOT_FOUND, "segunda consulta falha: erro propagado")


func test_consumer_does_not_know_the_adapter(t) -> void:
	var src := FileAccess.get_file_as_string("res://tests/fixtures/catalogs/catalog_consumer_probe.gd")
	t.is_false(src.contains("persistence"), "consumidor não referencia o adaptador")
	t.is_false(src.contains("FileAccess"), "consumidor não faz IO")
	t.is_true(src.contains("res://core/contracts/ports/catalog_reader_port.gd"), "consumidor depende só da porta")
