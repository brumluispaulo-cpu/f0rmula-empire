# tests/

Testes executáveis sem interface gráfica (headless).

- `smoke/bootstrap_test.gd` — smoke test do DEV-001: confere versão do motor, configuração do projeto (Compatibility, paisagem, viewport 1280x720, cena principal) e se a cena raiz instancia com o texto de estado. Sai com 0 em sucesso e 1 em falha.

Executar: `tools/run_smoke.sh` (ou os comandos no README da raiz).
