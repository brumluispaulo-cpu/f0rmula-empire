# tests/

Testes headless, sem addons. Executar tudo com `tools/run_tests.sh`.

| Pasta | Conteúdo |
| --- | --- |
| `smoke/bootstrap_test.gd` | Smoke DEV-001 (12 verificações; `exit 0` ou `1`) |
| `run_tests.gd` | Runner DEV-002: descobre `unit/test_*.gd` e `integration/test_*.gd` e executa os métodos `test_*(t)` |
| `support/test_context.gd` | Asserções (`eq`, `ok`, `fails`, `is_true`...) |
| `support/suite_runner.gd`, `support/error_capture.gd` | Execução por suíte e captura de erros de execução por teste (C04): erro de execução ou `push_error` reprova o teste |
| `unit/` | T02 dependências, T05 IDs/envelope, T06 dinheiro/int64, T07 RNG, T08 relógio; C03 validação estrita; C04 autoteste do runner |
| `integration/` | T03/T04 comando, consulta, isolamento e portas; T09 replay; T11 regressão de escopo; C01/C02 guardas da sessão; C05 integridade de contratos |
| `fixtures/` | **Somente teste**: estado técnico trivial, fakes de portas (inclusive `faulty_random_source.gd`, C02), execução de replay e `runner_probe_suite.gd` (erros intencionais do autoteste C04). Nunca referenciados pelo runtime |
