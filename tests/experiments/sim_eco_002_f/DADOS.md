# Dados brutos no Google Drive

Os dois cenários completos foram publicados em quatro partes binárias na pasta **04 - BACKUP E DOCUMENTAÇÃO**. Cada parte foi conferida com o tamanho e o MD5 lidos de volta do Drive. A divisão em partes atende ao limite de 100 MiB por entrada do conector. Os bytes dos gzip completos permanecem os mesmos.

| Cenário | Parte | Bytes | MD5 conferido |
|---|---|---:|---|
| Controle | [00](https://drive.google.com/file/d/1Uj2m6ZgywHDvCkGjZ3SIVSqgmKcX8ey5/view?usp=drivesdk) | 67108864 | `158dcf356ae7772dfb546733014f01db` |
| Controle | [01](https://drive.google.com/file/d/1YAtMW1kPtjKtL__U-9NUNMj9RMVKlj6z/view?usp=drivesdk) | 64349977 | `d7473e460c869d0363c255f519f382ca` |
| F | [00](https://drive.google.com/file/d/1L6mqVTfNAgEbF6-nHVXXFxZFB1gFCDH7/view?usp=drivesdk) | 67108864 | `7b3c27ee96a49e1f8c5a4e9a5ea7aa1f` |
| F | [01](https://drive.google.com/file/d/1nhnFlO2xSXUG51kYvGgnMog4NCTLZC09/view?usp=drivesdk) | 66624929 | `ba3ffa269aeaea2e65d51062e7d6b261` |

Coloque as quatro partes baixadas em `drive-parts/` dentro desta pasta e remonte:

```bash
sha256sum --check drive-parts.sha256
mkdir -p raw
for arm in controle_indexado estrategia_f; do
    cat drive-parts/SIM-ECO-002-F-"$arm".csv.gz.part-{00,01} > "raw/$arm.csv.gz"
done
sha256sum --check raw.sha256
```

Cada gzip contém 537.600 registros. Os recortes dos sete anos estão em [results/horizontes_brutos](results/horizontes_brutos).
