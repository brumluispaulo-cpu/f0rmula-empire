# Mutações das ferramentas TEC-001 — rodada 2 (C01, C02, C03)

Cada mutação foi aplicada isoladamente sobre a versão corrigida, a suíte simulada `tools/android/tests/test_android_tools.sh` rodou e o arquivo foi restaurado a partir de cópias fora do repositório (comparação final com `cmp`: sem diferença). Colunas: mutação, o que desliga, resultado, número de verificações que falharam e a primeira delas.

| Mutação | O que desliga | Resultado | Falhas | Primeira verificação que falhou |
| --- | --- | --- | --- | --- |
| R2-M01 | cópia privada não conferida (TOCTOU) | detectada | 14 | saída 7 |
| R2-M02 | Godot volta a instalar o template | detectada | 2 | Godot sem --install-android-build-template |
| R2-M03 | wrapper sem distributionSha256Sum | detectada | 31 | saída 0 |
| R2-M04 | wrapper aponta para a rede | detectada | 31 | saída 0 |
| R2-M05 | saída existente aceita | detectada | 1 | shellcheck sem avisos |
| R2-M06 | caminho sem resolução física (symlink) | detectada | 5 | saída por symlink: 3 |
| R2-M07 | hash do staging não comparado | detectada | 2 | hash do staging relatado |
| R2-M08 | repositório não comparado | detectada | 5 | saída 6 |
| R2-M09 | SHA verificado ≠ publicado aceito | detectada | 5 | saída 7 |
| R2-M10 | falha publicaria arquivos do staging | detectada | 3 | nenhum APK publicado |
| R2-M11 | sem linha final do verificador | detectada | 4 | saída 5 |
| R2-M12 | logcat global apagado | detectada | 2 | global nunca apagado |
| R2-M13 | erro fatal de qualquer processo | detectada | 3 | saída 0 |
| R2-M15 | sem janela de estabilidade | detectada | 3 | estabilidade relatada |
| R2-M16 | PID antigo aceito como novo | detectada | 2 | PID antigo relatado |
| R2-M17 | logcat sem validação de formato | detectada | 2 | abertura não comprovada |
| R2-M18 | serial na evidência | detectada | 3 | evidência sem serial |
| R2-M20 | init.d no GRADLE_USER_HOME só avisa | detectada | 3 | init.d no GRADLE_USER_HOME: saída 3 |
| R2-M14b | linha do motor de qualquer processo (sem recorte por PID) | detectada | 3 | linha do motor de outro processo: saída 1 |
| R2-M19 | código do adb install ignorado | detectada | 3 | adb install com código ≠ 0 apesar de Success: saída 1 |
| R2-M21 | logs publicados sem redação | detectada | 20 | saída 0 |

**Observações.**
- R2-M14 (primeira forma) e R2-M19 (primeira execução) foram detectadas só por efeitos colaterais (shellcheck e casos vizinhos). Foram refeitas: R2-M14b com a mutação limpa (linha do motor sem recorte por PID), detectada pelo caso `oldengine`; R2-M19 depois do novo caso `installrc` (adb imprime `Success`, mas sai com código 1), detectada por ele.
- R2-M05 (saída existente aceita na validação inicial) foi barrada pela segunda guarda, imediatamente antes da publicação (`a saída passou a existir`), que também sai com código 2: o comportamento observável é o mesmo e a suíte só apontou o código morto (shellcheck). É uma redundância intencional (defesa em profundidade), registrada como mutação equivalente.
- R2-M21 (logs publicados sem redação das opções da JVM) é barrada pela conferência posterior (`log com opções da JVM não redigidas`, código 7), o que derruba os casos de sucesso.
