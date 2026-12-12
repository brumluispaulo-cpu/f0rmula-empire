# SIM-ECO-004 · Fase 13

Fonte 3d6522f28226f1abe797ac8caff7cd1313656bef. Conferidos os cinco hashes em fontes.sha256.
D53–D56 implementadas. 107 testes locais aprovados. Piloto C3 em verificação.
Nenhuma autorização de execução além do piloto antes do portão.

Cada semente forma um lote para evitar repetir mundos válidos após interrupção.
Execute `python -B fase13_run.py piloto` com os módulos de requirements.txt. O programa reutiliza diretórios numéricos conferidos e grava a repetição independente em /tmp/c3-replay.
