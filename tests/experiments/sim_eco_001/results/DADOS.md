# Dados brutos da SIM-ECO-001

Os 33 arquivos CSV compactados correspondem aos cenários em [plan.tsv](../plan.tsv). Contêm 1.705.200 registros de equipe-temporada da execução concluída. O [log original de validação](validacao.log) registra as contagens e os SHA-256.

Os 32 cenários alternativos estão em [raw](raw) como arquivos `.csv.gz`. O arquivo `principal.csv.gz` está dividido em quatro partes de até 32 MiB, em ordem de sufixo. A partir da raiz do repositório, reúna as partes e confira a integridade dos 33 arquivos:

```bash
cd tests/experiments/sim_eco_001/results/raw
cat principal.csv.gz.part-* > principal.csv.gz
sha256sum --check ../SHA256SUMS
```

A remontagem preserva os bytes compactados e dispensa executar a simulação. O comando `cat` grava o arquivo reconstituído no diretório de trabalho. As [tabelas comparativas](tables), a [metodologia e os comandos de reprodução](../METODOLOGIA.md) e o [relatório integral](../RELATORIO.md) estão disponíveis para consulta direta.
