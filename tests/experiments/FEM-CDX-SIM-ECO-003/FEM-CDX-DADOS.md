# FEM-CDX • Dados brutos

[Pasta consolidada](https://drive.google.com/drive/folders/1gSJodREv12PBaN9GZBdVeNsHBB8Iv7Aa). Cada CSV gzip contém 537.600 linhas de dados. Cada parte foi verificada pelo SHA-256 devolvido pelo Drive. Os blocos completos têm 64 MiB. A última parte de cada braço contém o restante.

| Arquivo | Bytes | SHA-256 |
|---|---:|---|
| [FEM-CDX-S1.csv.gz.part-00](https://drive.google.com/file/d/15xFyk0HRJQmgS8yFwN_6j3nR2ufTJpQ2/view) | 67108864 | `30941085f409b20cc95f419e3df8b0ec4e33265a7c3e82ceb9b10a256be8aafd` |
| [FEM-CDX-S1.csv.gz.part-01](https://drive.google.com/file/d/1H_qQ-hAZ0KLJZvBcoGEl4o7cQpO3IFD3/view) | 67108864 | `57d76f12b3b70b549e45577d9e95140531f980f6da8ce964a0e7dfbfc42e8813` |
| [FEM-CDX-S1.csv.gz.part-02](https://drive.google.com/file/d/1dEgj4r0EZcFQUF5HDYiPy-IJSjmnybra/view) | 9720736 | `d5e070dd714618ccb75b9fc53ae16e23e949081369f12010a98942a13535bef3` |
| [FEM-CDX-S2.csv.gz.part-00](https://drive.google.com/file/d/14Tfpw_Jh3xH9qN2KIZE7Tn0dWnrDkQsQ/view) | 67108864 | `47a7ca468be208a3dda3d952813a6d35ec8d68d30649305b0b24733a7e0f6905` |
| [FEM-CDX-S2.csv.gz.part-01](https://drive.google.com/file/d/1nIovXXlGLmRtI38ydhNbmc9l-ua6j_e1/view) | 67108864 | `2a6c390d6b64dbfbc908757bfbec0725c6ebfa903242f1216ee65fae953af145` |
| [FEM-CDX-S2.csv.gz.part-02](https://drive.google.com/file/d/1kwcxTij-hAm_EQwAIxV3C4dQ7Z_vrlFI/view) | 14002878 | `1c7cd7f617f97355c27661d303f0a94010e8878f1fd5ffc30bc10c45f8533e22` |
| [FEM-CDX-S3.csv.gz.part-00](https://drive.google.com/file/d/1K_DPI0wVI42m0SzDdyC7R4uBZIDYlYUb/view) | 67108864 | `9981320ce8c2ef94cf94af0280dc9012017ac459071e54a4aa752a7524a86dbc` |
| [FEM-CDX-S3.csv.gz.part-01](https://drive.google.com/file/d/1A0Pru9DLS-DJPFzWBBuFF0bETBRLzqlw/view) | 67108864 | `08351dc6e8a9c7e679660de443b5bf765234e9b850db4c21b24ab46c5cee4f3b` |
| [FEM-CDX-S3.csv.gz.part-02](https://drive.google.com/file/d/1Ouz4oz-NI431-Xe7rQlT323vgAL1eOK-/view) | 14071586 | `f8d0ecfb8aa3496fd41b9768d3d2c34554cd20af3d7757ab7c514c1156a0cbb4` |
| [FEM-CDX-S4.csv.gz.part-00](https://drive.google.com/file/d/14_WCfGThNJ2HuvA8PppDE9k2SAYuhLV1/view) | 67108864 | `20d724c964c9e29c2816f4451503bba4f2ee56afd0b52c0e8a1b1e360d17265e` |
| [FEM-CDX-S4.csv.gz.part-01](https://drive.google.com/file/d/1hkHUSEYHHV5OOsfQCTaoTKa2Pkc8SXPo/view) | 67108864 | `8fb42d85a51c67a0fc79489b6c9ec5840f1acda6b90eb917c0e3d8c52b51b1f8` |
| [FEM-CDX-S4.csv.gz.part-02](https://drive.google.com/file/d/1Qq5vmRu-0HEHJXA_f02sZPDTiy7Zr2_j/view) | 13491699 | `1de3655452901022494f53680b706638f59b1490f580e782c94ed3ca084a09ec` |

Controle C0 referenciado no PR #93, sem republicação. [Parte 00](https://drive.google.com/file/d/1Uj2m6ZgywHDvCkGjZ3SIVSqgmKcX8ey5/view) e [parte 01](https://drive.google.com/file/d/1YAtMW1kPtjKtL__U-9NUNMj9RMVKlj6z/view). Baixe todos os arquivos para parts, preservando os nomes, e execute no diretório de trabalho W.

```bash
mkdir -p raw
cat parts/SIM-ECO-002-F-controle_indexado.csv.gz.part-0{0,1} >c.gz
for s in 1 2 3 4; do
    cat parts/FEM-CDX-S$s.csv.gz.part-0{0,1,2} >raw/FEM-CDX-S$s.csv.gz
done
sha256sum -c FEM-CDX-brutos.sha256
```

Copie o [manifesto de brutos](FEM-CDX-brutos.sha256) para W antes da conferência. O SHA-256 de C0 também é verificado por FEM-CDX-validar.py. Fontes históricas [D](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/94), [F](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/93) e [G](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/95).
