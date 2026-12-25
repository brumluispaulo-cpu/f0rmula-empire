extends RefCounted
## Lista ordenada dos descritores de módulos de produção (DEV-011 §4.1).
##
## Cada módulo novo acrescenta aqui UMA linha, com o preload do próprio
## descritor em modules/<id>/. A ordem é a canônica do registro
## (entrega de eventos e carga de seções) e tem de respeitar `dependsOn`: o
## `calendar` consulta os vencimentos dos demais e por isso fica por último.
##
## Módulo que depende do catálogo recebe do descritor um recorte imutável, lido
## aqui: um módulo nunca abre o catálogo (DEV-014 §4.3, B4).

const Result := preload("res://core/contracts/result.gd")
const CatalogReaderPort := preload("res://core/contracts/ports/catalog_reader_port.gd")
const CatalogSchema := preload("res://core/domain/catalogs/catalog_schema.gd")
const CostCap := preload("res://core/domain/economy/cost_cap.gd")
const CommercialSlice := preload("res://core/domain/commercial/commercial_slice.gd")
const CommercialModule := preload("res://modules/commercial/commercial_module.gd")
const EconomyModule := preload("res://modules/economy/economy_module.gd")
const CalendarModule := preload("res://modules/calendar/calendar_module.gd")


## Sucesso: Array de descritores.
static func descriptors(reader: CatalogReaderPort) -> Result:
	var commercial := _commercial_slice(reader)
	if not commercial.is_ok:
		return commercial
	var cost_cap := _cost_cap_slice(reader)
	if not cost_cap.is_ok:
		return cost_cap
	return Result.success([CommercialModule.descriptor(commercial.value), EconomyModule.descriptor(cost_cap.value),
			CalendarModule.descriptor()])


static func _commercial_slice(reader: CatalogReaderPort) -> Result:
	var payloads: Array[Dictionary] = []
	for id: String in [CatalogSchema.SPONSOR_SLOTS, CatalogSchema.COMMERCIAL_REFERENCES, CatalogSchema.REPUTATION,
			CatalogSchema.SPONSORS]:
		var catalog := reader.read_catalog(id)
		if not catalog.is_ok:
			return catalog
		payloads.append(catalog.value["payload"])
	return CommercialSlice.build(payloads[0], payloads[1], payloads[2], payloads[3])


static func _cost_cap_slice(reader: CatalogReaderPort) -> Result:
	var categories := reader.read_catalog(CatalogSchema.CATEGORIES)
	if not categories.is_ok:
		return categories
	var scope := reader.read_catalog(CatalogSchema.COST_CAP_SCOPE)
	if not scope.is_ok:
		return scope
	return CostCap.slice_from(categories.value["payload"], scope.value["payload"])
