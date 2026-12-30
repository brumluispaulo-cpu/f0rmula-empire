extends RefCounted
## Idioma da interface (DEV-009 §3): guarda as tabelas instaladas pela
## composição e o idioma atual, e resolve chaves para as fachadas
## (app_text.gd, team_creation_text.gd). A UI não lê arquivos nem usa o
## locale do sistema: tabelas e idioma vêm sempre da composição
## (ui/composition/localization_setup.gd), e os testes reinstalam o padrão
## pt-BR antes de cada teste (tests/support/suite_runner.gd).
##
## Fallback: chave ausente no idioma atual usa pt-BR; ausente também em
## pt-BR devolve "" (nunca a chave interna) e é pega pelo teste de cobertura.

const FALLBACK := "pt_BR"

static var _tables: Dictionary = {}  # idioma -> {"APP", "CREATION", "MODULES", "REASONS"}
static var _language := FALLBACK


static func install(tables: Dictionary, language: String = FALLBACK) -> void:
	_tables = tables
	_language = language if tables.has(language) else FALLBACK


static func is_installed() -> bool:
	return _tables.has(FALLBACK)


## Troca o idioma; idioma sem tabela é recusado (mantém o atual).
static func set_language(language: String) -> bool:
	if not _tables.has(language):
		return false
	_language = language
	return true


static func language() -> String:
	return _language


static func languages() -> Array:
	return _tables.keys()


static func lookup(section: String, key: String) -> String:
	var own: Dictionary = _tables.get(_language, {}).get(section, {})
	if own.has(key):
		return own[key]
	var base: Dictionary = _tables.get(FALLBACK, {}).get(section, {})
	return base.get(key, "")


## Procura a chave em mais de uma seção: primeiro em todas no idioma atual, depois
## em todas em pt-BR. O prefixo não decide a seção; a montagem garante que uma chave
## só existe em uma delas.
static func lookup_any(sections: Array[String], key: String) -> String:
	for language in [_language, FALLBACK]:
		for section in sections:
			var texts: Dictionary = _tables.get(language, {}).get(section, {})
			if texts.has(key):
				return texts[key]
	return ""


static func has_key(section: String, key: String) -> bool:
	return (_tables.get(_language, {}).get(section, {}) as Dictionary).has(key) \
			or (_tables.get(FALLBACK, {}).get(section, {}) as Dictionary).has(key)


## Nome de catálogo no idioma atual: `<base>En` em inglês, quando existe e
## não é vazio; senão `<base>PtBr` (fallback documentado, sem inventar nomes).
static func catalog_name(item: Dictionary, base: String = "name") -> String:
	if _language == "en":
		var en: Variant = item.get(base + "En")
		if typeof(en) == TYPE_STRING and not (en as String).is_empty():
			return en
	return str(item.get(base + "PtBr", ""))


## Décimos com uma casa no formato do idioma: 105 é "10,5" (pt-BR) ou "10.5" (en).
static func tenths(value: int) -> String:
	return "%d%s%d" % [value / 10, lookup("APP", "fmt.decimal"), value % 10]


## Pontos inteiros na mesma forma: 30 é "30,0".
static func points(value: int) -> String:
	return tenths(value * 10)


## Centavos de USD no formato do idioma: "US$ 1.400.000,50" (pt-BR) ou
## "US$ 1,400,000.50" (en). Só apresentação: o valor não muda.
static func currency(cents: int) -> String:
	var negative := cents < 0
	var units := absi(cents / 100)
	var rest := absi(cents % 100)
	var sep := lookup("APP", "fmt.thousands")
	var digits := str(units)
	var grouped := ""
	while digits.length() > 3:
		grouped = sep + digits.right(3) + grouped
		digits = digits.left(digits.length() - 3)
	grouped = digits + grouped
	if rest != 0:
		grouped += lookup("APP", "fmt.decimal") + "%02d" % rest
	var text := lookup("APP", "fmt.currency") % grouped
	return lookup("APP", "fmt.minus") + text if negative else text
