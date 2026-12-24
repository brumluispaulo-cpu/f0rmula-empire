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
const EconomyModule := preload("res://modules/economy/economy_module.gd")
const CalendarModule := preload("res://modules/calendar/calendar_module.gd")


## Sucesso: Array de descritores.
static func descriptors(reader: CatalogReaderPort) -> Result:
	var slice := _cost_cap_slice(reader)
	if not slice.is_ok:
		return slice
	return Result.success([EconomyModule.descriptor(slice.value), CalendarModule.descriptor()])


static func _cost_cap_slice(reader: CatalogReaderPort) -> Result:
	var categories := reader.read_catalog(CatalogSchema.CATEGORIES)
	if not categories.is_ok:
		return categories
	var scope := reader.read_catalog(CatalogSchema.COST_CAP_SCOPE)
	if not scope.is_ok:
		return scope
	return CostCap.slice_from(categories.value["payload"], scope.value["payload"])
