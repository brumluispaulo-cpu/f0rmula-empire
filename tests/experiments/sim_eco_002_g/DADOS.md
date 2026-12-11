# SIM-ECO-002-G — Dados brutos

Foram publicadas oito partes binárias de G1, G2 e G3 na pasta **04 - BACKUP E DOCUMENTAÇÃO**, em blocos de 64 MiB segundo o procedimento do PR #93. Os tamanhos, MD5 e SHA-256 lidos do Drive coincidem com os arquivos locais.

| Arquivo | Bytes | SHA-256 |
|---|---:|---|
| [SIM-ECO-002-G-G1.csv.gz.part-00](https://drive.google.com/file/d/1PWvazfOqICbdwKyTp_sKaH8NkXDDoWPi/view?usp=drivesdk) | 67108864 | `d82b06290f58bd907493c7a7183eb1f3f2dc2eb64b52410f0f90022f29ce48d7` |
| [SIM-ECO-002-G-G1.csv.gz.part-01](https://drive.google.com/file/d/1ctOazAKNI9LDT1aR0XFQ9nwTQGRfZnoO/view?usp=drivesdk) | 64761829 | `49f65c962f5620c7340c7db501b11b80e2bf8077e2e6c256185924e1a9da8e20` |
| [SIM-ECO-002-G-G2.csv.gz.part-00](https://drive.google.com/file/d/1lsEi0ORcZC9QzOz_8T_n0-QX3nOFJ-nf/view?usp=drivesdk) | 67108864 | `fb74f5f7e8d2cb172ee2930a5babc1278ccf9da19ea7853b38a3085fcf6434ad` |
| [SIM-ECO-002-G-G2.csv.gz.part-01](https://drive.google.com/file/d/1bD43Z39y71beSiJeKkZy0WaWcvYp-zF6/view?usp=drivesdk) | 67108864 | `00f24039208c5c1b2f54093abe283019914400c9af8bce5955f0a1094fc24cb4` |
| [SIM-ECO-002-G-G2.csv.gz.part-02](https://drive.google.com/file/d/1KwHRgajxqfKx0vBsGHSpIMlvvOCzPh62/view?usp=drivesdk) | 64955 | `412c5dff6bf8fefebc2c5335bca27a6a1c100ea3081a4512ea2b330318a87ea7` |
| [SIM-ECO-002-G-G3.csv.gz.part-00](https://drive.google.com/file/d/1oFrFmQIBw6KMKEsOm8b-ajow1evytQMQ/view?usp=drivesdk) | 67108864 | `175785454fc5c2079ff485ff29b793a6eff8053eab0c39eb415435cbb03df5e1` |
| [SIM-ECO-002-G-G3.csv.gz.part-01](https://drive.google.com/file/d/1TvU4LG6nAUNu3DtORv9-9Lq3ZwX0Mqvu/view?usp=drivesdk) | 67108864 | `a5a0f7ec6c3245ad0a73410145d181796414cbb8d73c298e667af890a1f95112` |
| [SIM-ECO-002-G-G3.csv.gz.part-02](https://drive.google.com/file/d/1tLiEBpA-1IX9kZDZHGmF8G_2hUfw1SCb/view?usp=drivesdk) | 84009 | `744136bce1f48e48619bd7e616d5147360774f6bb99048da78548096643f6d37` |

O controle permanece na publicação do PR #93. Baixe a [parte 00](https://drive.google.com/file/d/1Uj2m6ZgywHDvCkGjZ3SIVSqgmKcX8ey5/view) (67.108.864 bytes) e a [parte 01](https://drive.google.com/file/d/1YAtMW1kPtjKtL__U-9NUNMj9RMVKlj6z/view) (64.349.977 bytes). O gzip recomposto tem 131.458.841 bytes.

Salve as oito partes de G em `drive-parts/` e as duas partes de F em `controle-parts/`. Use os nomes da publicação, removendo a extensão `.bin` caso o download a acrescente.

```bash
sha256sum -c drive-parts.sha256
sha256sum -c controle-parts.sha256
mkdir -p raw
for arm in G1 G2 G3; do
    cat drive-parts/SIM-ECO-002-G-"$arm".csv.gz.part-* > "raw/$arm.csv.gz"
done
cat controle-parts/SIM-ECO-002-F-controle_indexado.csv.gz.part-{00,01} > raw/controle_indexado.csv.gz
sha256sum -c raw.sha256
```

Cada gzip contém 537.600 registros equipe-temporada. Escopo total verificado de 2.150.400 registros.
