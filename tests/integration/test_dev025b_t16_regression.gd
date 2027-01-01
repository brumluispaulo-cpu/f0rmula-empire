extends RefCounted
## DEV-025B T16 — contra os resumos tirados do código da DEV-025A (665036c): até a
## véspera da primeira revisão nada muda, nem em um ano com a revisão e a reposição
## desligadas (A14). Alvo da M10.

const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")
const Q := preload("res://tests/fixtures/modules/quiet_year.gd")
const R := preload("res://tests/fixtures/modules/rivals_lab.gd")
const V := preload("res://tests/fixtures/modules/review_lab.gd")

const JANUARY := {"state": "e485bc805a0e548c", "academy": "d9b0d8c9e2b6b687", "calendar": "95211081ce8c97e7", "commercial": "a97b7565f2c354f1",
		"economy": "de79aee2e317af4f", "facilities": "82333ed62fbd9351", "market": "41efd7ccfcc4a780", "people": "81c2ffe225aeb3c4", "rivals": "0a22b4570b8f5c4d"}
const DECEMBER := {"state": "9ca876e716365604", "academy": "6079155ce5ae498e", "calendar": "ca0ccb909cb6e0b7", "commercial": "904effd1bd8ff1f0",
		"economy": "756dac6c43e25f0c", "facilities": "82333ed62fbd9351", "market": "41efd7ccfcc4a780", "people": "81c2ffe225aeb3c4", "rivals": "ebb901cefbd54702"}


func test_until_the_first_review(t) -> void:
	var s := R.career()
	Q.open(s)
	C.go_to(s, D.at(1, 31, 23))
	t.eq(Q.digest(P.as_dev025a(s.capture_snapshot().value)), JANUARY, "31/1, com a revisão ligada")


func test_quiet_year(t) -> void:
	var s: RefCounted = M.restore(R.created(), V.quiet()).value
	Q.open(s)
	C.go_to(s, D.at(12, 31))
	t.eq(Q.digest(P.as_dev025a(s.capture_snapshot().value)), DECEMBER, "31/12, com a revisão desligada")
