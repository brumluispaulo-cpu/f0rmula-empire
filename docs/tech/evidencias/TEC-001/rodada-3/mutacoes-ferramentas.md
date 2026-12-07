# Mutações direcionadas — rodada 3 (resíduos C01, C02 e C03)

Cada mutação reintroduz um defeito apontado na auditoria da rodada 2. A suíte simulada rodou com cada uma, e o arquivo foi restaurado (`cmp` sem diferença).

| Mutação | Defeito reintroduzido | Resultado | Falhas | Primeira verificação que falhou |
| --- | --- | --- | --- | --- |
| R3-M01 | diagnóstico executa o binário externo | detectada | 4 | diagnóstico: binário não executado |
| R3-M02 | log exibido antes da redação | detectada | 5 | console sem segredo do diagnóstico |
| R3-M03 | falha ignora erro de redação | detectada | 3 | falha: opções da JVM redigidas no console |
| R3-M04 | saída inválida permanece como sucesso | detectada | 4 | sem APK |
| R3-M05 | identidade não comprovada omitida | detectada | 2 | identidade não comprovada separada da abertura |

O uso do Godot conferido pelo verificador é coberto pelo caso de integração "verificador nunca executa um Godot adulterado" (SDK e Godot reais), que não roda na suíte simulada.
