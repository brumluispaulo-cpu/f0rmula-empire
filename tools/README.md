# tools/

Ferramentas de desenvolvimento (fora do APK; nunca referenciadas pelo runtime).

- `run_tests.sh` — importação headless + smoke DEV-001 + testes + validação dos catálogos reais + verificação do PCK (DEV-004). É o script executado pelo CI. Variável `GODOT` aponta para o binário 4.7.2-stable.
- `run_smoke.sh` — importação + smoke DEV-001 (mantido).
- `dependency_checker.gd` — verificador de camadas, APIs proibidas, referências inexistentes e ciclos (usado pelo teste T02).
- `capture_ui_preview.sh` — capturas reais da vitrine DEV-003 (OpenGL/Compatibility; usa `xvfb-run` sem tela).
- `validate_catalogs.gd` — validação headless dos catálogos reais com o leitor de produção; imprime versão, contagens, IDs e resultado por catálogo (exit 0/1).
- `verify_catalog_pck.sh` + `pck_catalog_check.gd` — exporta só o PCK (preset Android interno) numa cópia temporária e lê os catálogos a partir dele num projeto vazio; não gera APK nem altera o repositório.
