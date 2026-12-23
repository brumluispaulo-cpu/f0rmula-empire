extends RefCounted
## Porta de leitura de catálogo (contrato). Implementação de produção: DEV-004.
##
## read_catalog(catalog_id) -> Result
##   - catalog_id: ID estável (StableId) do catálogo.
##   - Sucesso: value = envelope {"schemaVersion": int, "payload": Dictionary},
##     já validado como dado simples. O chamador é dono da cópia recebida;
##     alterá-la não afeta a fonte nem leituras posteriores.
##   - Erros: INVALID_ARGUMENT (ID inválido), NOT_FOUND (catálogo inexistente),
##     INVALID_STATE (conteúdo corrompido/inválido), NOT_IMPLEMENTED (versão de
##     esquema não suportada ou porta sem implementação).
##
## catalog_version() -> String  (DEV-005 §3)
##   - Versão de conteúdo do conjunto publicado (ex.: "2.0.0").
##   - Default explícito da base: "" — NÃO é versão válida; o consumidor
##     (carreira) recusa abrir com versão vazia ou não suportada.
## Esta classe base não acessa arquivos: responde NOT_IMPLEMENTED.

const Result := preload("res://core/contracts/result.gd")


func read_catalog(catalog_id: String) -> Result:
	return Result.failure(Result.NOT_IMPLEMENTED, {"port": "catalog_reader", "catalog_id": catalog_id})


func catalog_version() -> String:
	return ""
