extends RefCounted
## FIXTURE DE TESTE (DEV-026A) — gravação no formato físico 1, que o jogo só lê: o
## mesmo codificador da DEV-008 a DEV-021+022, para os testes que dependem dele.

const Result := preload("res://core/contracts/result.gd")
const Format := preload("res://persistence/saves/save_file_format.gd")
const PlainCodec := preload("res://persistence/saves/plain_codec.gd")


static func encode(slot: int, generation: int, commit: int, envelope: Dictionary) -> Result:
	var plain := PlainCodec.encode(envelope)
	return plain if not plain.is_ok else Format.pack(Format.PLAIN_FORMAT, slot, generation, commit, plain.value)
