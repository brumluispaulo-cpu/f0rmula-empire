extends RefCounted
## Fonte de entropia roteirizada (DEV-007 T03): devolve os blocos na ordem;
## sem blocos, devolve array vazio (falha da fonte). Conta as chamadas.

var chunks: Array = []
var calls := 0


func _init(blocks: Array = []) -> void:
	chunks = blocks.duplicate()


func bytes(count: int) -> PackedByteArray:
	calls += 1
	if chunks.is_empty():
		return PackedByteArray()
	return chunks.pop_front()  # tamanho errado é devolvido como veio (o gerador recusa)


## Bloco de 16 bytes repetindo `value` (careerId previsível).
static func id_block(value: int) -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(16)
	b.fill(value)
	return b


## Bloco de 4 bytes little-endian com o inteiro de 32 bits `v`.
static func u32(v: int) -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(4)
	b.encode_u32(0, v)
	return b


## Fonte para N carreiras novas: id distinto e seed válida em cada uma.
static func for_careers(n: int) -> RefCounted:
	var blocks: Array = []
	for i in n:
		blocks.append(id_block(0x10 + i))
		blocks.append(u32(1000 + i))
	return new(blocks)
