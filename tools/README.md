# tools/

Ferramentas de desenvolvimento (fora do APK; nunca referenciadas pelo runtime).

- `run_tests.sh` — importação headless + smoke DEV-001 + testes DEV-002. É o script executado pelo CI. Variável `GODOT` aponta para o binário 4.7.2-stable.
- `run_smoke.sh` — importação + smoke DEV-001 (mantido).
- `dependency_checker.gd` — verificador de camadas, APIs proibidas, referências inexistentes e ciclos (usado pelo teste T02).
- `capture_ui_preview.sh` — capturas reais da vitrine DEV-003 (OpenGL/Compatibility; usa `xvfb-run` sem tela).
