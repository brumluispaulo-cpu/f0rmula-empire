extends RefCounted
## Fonte de entropia local do sistema operacional (DEV-007 §3).
##
## AUTORIZAÇÃO RESTRITA: é o único ponto do runtime que lê entropia, e só a
## composição a usa, para gerar `careerId` e seed de uma carreira NOVA
## (CareerIdentityGenerator). Nunca é usada pelo núcleo, pela simulação nem
## por telas, e é independente do RNG determinístico da carreira (pm48271-v1).
## Não usa relógio, `randi`/`randf` globais nem seed fixa.
##
## Contrato de porta (também cumprido pelas fontes de teste):
##   bytes(count: int) -> PackedByteArray  (exatamente `count` bytes, ou um
##   array de outro tamanho quando a fonte falha — o gerador trata como erro)


func bytes(count: int) -> PackedByteArray:
	if count <= 0:
		return PackedByteArray()
	return Crypto.new().generate_random_bytes(count)
