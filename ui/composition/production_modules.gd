extends RefCounted
## Lista ordenada dos descritores de módulos de produção (DEV-011 §4.1).
##
## Vazia no DEV-011. Cada módulo novo acrescenta aqui UMA linha, com o preload
## do próprio descritor em modules/<id>/. A ordem é a canônica do registro
## (entrega de eventos e carga de seções) e tem de respeitar `dependsOn`.


static func descriptors() -> Array:
	return []
