# tests/

Testes headless, sem addons. Executar tudo com `tools/run_tests.sh`.

| Pasta | Conteúdo |
| --- | --- |
| `smoke/bootstrap_test.gd` | Smoke DEV-001 (12 verificações; `exit 0` ou `1`) |
| `run_tests.gd` | Runner DEV-002: descobre `unit/test_*.gd` e `integration/test_*.gd` e executa os métodos `test_*(t)` |
| `support/test_context.gd` | Asserções (`eq`, `ok`, `fails`, `is_true`...) |
| `support/suite_runner.gd`, `support/error_capture.gd` | Execução por suíte (cada teste aguardado com `await`, DEV-003) e captura de erros de execução por teste (C04) |
| `support/ui_harness.gd` | Testes de UI: SubViewport com tamanho lógico, perfil, espera de frames, medição de retângulos, clique/teclas reais |
| `unit/` | DEV-002: T02 dependências, T05 IDs/envelope, T06 dinheiro/int64, T07 RNG, T08 relógio; C03; C04. DEV-003: `test_dev003_t02_theme.gd` |
| `integration/` | DEV-002: T03/T04, T09, T11, C01/C02, C05. DEV-003: `test_dev003_t03`…`t10` (botões, cards/estados, formulário/modal, tabela/gráfico, responsividade, texto/idioma, escopo) |
| `unit/test_dev004_*`, `integration/test_dev004_*` | DEV-004: T02 leitura real, T03 estrutura/versão, T04 JSON estrito/R02, T05 dinheiro/int64, T06 referências, T07 golden, T08 imutabilidade, T09 IO/segurança, T10 arquitetura/exportação, T12 consumo pela porta (T01 e T11: suíte completa, mutações e CI) |
| `fixtures/catalogs/` | **Somente teste**: fonte de catálogos em memória (cópias dos arquivos reais, adulteradas só em memória), utilitários de caso e consumidor mínimo da porta |
| `fixtures/ui_preview/` | **Somente teste**: vitrine técnica DEV-003 e dados de demonstração pt-BR/en |
| `fixtures/` | **Somente teste**: estado técnico trivial, fakes de portas (inclusive `faulty_random_source.gd`, C02), execução de replay e `runner_probe_suite.gd` (erros intencionais do autoteste C04). Nunca referenciados pelo runtime |
