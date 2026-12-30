# tools/

Ferramentas de desenvolvimento (fora do APK; nunca referenciadas pelo runtime).

- `run_tests.sh` — importação headless + smoke DEV-001 + testes + validação dos catálogos reais + verificação do PCK (DEV-004). É o script executado pelo CI. Variável `GODOT` aponta para o binário 4.7.2-stable.
  - Cada etapa Godot passa por `run_stage.sh` (DEV-005 / R-DEV004-07): timeout configurável, exigência de código 0 e de marcador de sucesso, detecção de `SCRIPT ERROR` inesperado e logs completos.
  - Desde a correção C03, também reprovam: falha do `tee`, log ausente ou vazio, diretório de log indisponível e modo ou timeout inválidos.
  - O teste T12 do DEV-005 prova essas proteções com o Godot falso `tests/fixtures/runner/fake_godot.sh`.
- `benchmark/` — benchmark R01 do DEV-005: `session_benchmark.gd` (cenários) e `run_session_benchmark.gd` (entrada).
  - Uso: `godot --headless --path . --script res://tools/benchmark/run_session_benchmark.gd -- 100`.
- `diagnostics/` — medição de salvar e carregar com saves sintéticos do tamanho do mundo de 42 equipes (DEV-026A). Grava em pasta própria, nunca em `user://careers`.
  - `run_save_benchmark.gd`: mediana de 5 no terminal. Uso: `godot --headless --path . --script res://tools/diagnostics/run_save_benchmark.gd -- [light|heavy] [repetições]`.
  - `prepare_d04.sh DIR_NOVO`: prepara numa cópia o aplicativo de diagnóstico da D-04 (`d04_screen.tscn`, com nome e pacote próprios) e confere só o PCK. **Não gera APK**; compilar e instalar exigem autorização do criador.
- `run_smoke.sh` — importação + smoke DEV-001 (mantido).
- `dependency_checker.gd` — verificador de camadas, APIs proibidas, construção/carregamento dinâmico no runtime (DEV-005 / R05), referências inexistentes e ciclos (usado pelos testes T02 e DEV-005-T10).
- `capture_ui_preview.sh` — capturas reais da vitrine DEV-003 (OpenGL/Compatibility; usa `xvfb-run` sem tela).
- `capture_team_creation.sh` — capturas reais da tela de criação da equipe (DEV-006), a partir da prévia em `tests/fixtures/team_creation_preview/`.
- `capture_app.sh` — capturas reais do menu, da navegação e do painel Início (DEV-007), a partir da prévia em `tests/fixtures/app_preview/`.
- `capture_saves.sh` — capturas reais das telas de salvamento (DEV-008), com saves de prévia em `user://_test_saves/`, apagados ao fim.
- `capture_settings.sh` — capturas reais das Configurações e de telas em inglês (DEV-009), com preferências e saves de prévia em `user://_test_saves/`, apagados ao fim.
- `validate_catalogs.gd` — validação headless dos catálogos reais com o leitor de produção; imprime versão, contagens, IDs e resultado por catálogo (exit 0/1).
- `verify_catalog_pck.sh` + `pck_catalog_check.gd` — trabalha numa cópia temporária e não altera o repositório.
  - Exporta só o PCK (`--export-pack`, sem APK) com cada um dos dois presets Android e lê os catálogos a partir dele num projeto vazio.
  - Confere o conjunto exato de arquivos (só a v2), versão, 197 registros, tipo `int` e valor do teto de `category:f3000`, as cinco ofertas e a ausência de testes, fixtures, tools e docs.
  - Roda sete controles negativos, cada um numa cópia, e exige a falha pelo motivo esperado: teto alterado, filtro da v1 removido (nos dois presets), arquivo ausente, arquivo extra, versão e total.
  - Mostra os logs completos em qualquer falha. Sucesso exige saída 0, a linha final de sucesso e nenhum `SCRIPT ERROR`; cada chamada ao Godot tem limite de tempo (`PCK_STEP_TIMEOUT`, padrão 300 s).
- `art/validate_art.py` — validação local e somente leitura dos recursos gráficos em `assets/` (TEC-003): nomes, caminhos, PNG, SVG, `MANIFEST.csv` e orçamento opcional. Python 3 com biblioteca padrão, manual e fora do CI. Uso, regras e limites em `art/README.md`.
