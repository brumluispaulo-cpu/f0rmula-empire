# tests/

Testes headless, sem addons. Executar tudo com `tools/run_tests.sh`.

| Pasta | Conteúdo |
| --- | --- |
| `smoke/bootstrap_test.gd` | Smoke DEV-001 (12 verificações; `exit 0` ou `1`) |
| `run_tests.gd` | Runner DEV-002: descobre `unit/test_*.gd` e `integration/test_*.gd` e executa os métodos `test_*(t)` |
| `support/test_context.gd` | Asserções (`eq`, `ok`, `fails`, `is_true`...) |
| `unit/` | T02 dependências, T05 IDs/envelope, T06 dinheiro/int64, T07 RNG, T08 relógio |
| `integration/` | T03/T04 comando, consulta, isolamento e portas; T09 replay; T11 regressão de escopo |
| `fixtures/` | **Somente teste**: estado técnico trivial, fakes de portas e execução de replay. Nunca referenciados pelo runtime |
