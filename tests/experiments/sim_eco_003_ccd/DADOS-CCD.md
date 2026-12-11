# SIM-ECO-003 — Dados brutos (FEM-CCD)

Os brutos S1–S4 têm cerca de 160 MB cada, em CSV gzip com 537.600 registros cada. Eles **não** estão no Git (`results/raw/` é ignorado). Para publicação, foram divididos em partes de 64 MiB (`split -b 64M -d -a 2`), nomeadas `FEM-CCD_<cenário>.csv.gz.partNN`. Os hashes estão em `MANIFESTO-SHA256-PARTES.txt` (partes) e `MANIFESTO-SHA256-BRUTOS.txt` (arquivos inteiros). O C0 não foi duplicado: ele é idêntico ao controle do PR #93 (`63cac89d…1b0f`).

**Pendência de publicação no Drive.** O conector do Google Drive desta sessão recusa uploads acima de cerca de 7 MB, então nenhuma parte de 64 MiB pôde ser enviada. Na pasta "SIM-ECO-003-CCD — dados brutos" (Drive) ficaram só `HIPOTESES-CCD.md` e os manifestos. As partes devem ser enviadas manualmente pelo criador ou regeneradas com `ccd_reproduzir.sh`. A geração é determinística e conferível pelos manifestos.

Remontagem: `cat FEM-CCD_S1.csv.gz.part0* > S1.csv.gz && sha256sum -c MANIFESTO-SHA256-BRUTOS.txt`.
