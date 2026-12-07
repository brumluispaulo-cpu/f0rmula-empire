# Mutações das ferramentas TEC-001

Cada mutação foi aplicada isoladamente sobre a versão final, a suíte tools/android/tests/test_android_tools.sh rodou com F1000_ANDROID_INTEGRATION=1 e o arquivo foi restaurado (cópias de segurança fora do repositório; diff final vazio). M1–M12: suíte com 28 casos/127 verificações; M13–M14: depois da inclusão de device_smoke_test.sh (31/149).

| Mutação | Arquivo | Suíte | Resumo | Verificações que falharam (até 3) |
| --- | --- | --- | --- | --- |
| M1 | `verify_android_apk.sh` | rc=1 | 28 casos, 127 verificações, 125 aprovadas, 2 falhas | minSdk 24;minSdk 24 recusado |
| M2 | `build_android_apk.sh` | rc=1 | 28 casos, 127 verificações, 126 aprovadas, 1 falhas | sem BUILD SUCCESSFUL |
| M3 | `android_common.sh` | rc=1 | 28 casos, 127 verificações, 100 aprovadas, 27 falhas | saída 0;PRONTO;saída 0 |
| M4 | `verify_android_apk.sh` | rc=1 | 28 casos, 127 verificações, 126 aprovadas, 1 falhas | permissão INTERNET recusada |
| M5 | `android_setup.sh` | rc=1 | 28 casos, 127 verificações, 125 aprovadas, 2 falhas | tpz: SHA-512 divergente;tpz: arquivo removido |
| M6 | `build_android_apk.sh` | rc=1 | 28 casos, 127 verificações, 125 aprovadas, 2 falhas | --out no repositório: saída 3;nada criado no repositório |
| M7 | `verify_android_apk.sh` | rc=1 | 28 casos, 127 verificações, 126 aprovadas, 1 falhas | catálogo diferente |
| M8 | `build_android_apk.sh` | rc=1 | 28 casos, 127 verificações, 121 aprovadas, 6 falhas | saída 3;mensagem;Godot não exportou |
| M9 | `build_android_apk.sh` | rc=1 | 28 casos, 127 verificações, 125 aprovadas, 2 falhas | saída 7;SHA-256 da distribuição |
| M10 | `android_doctor.sh` | rc=1 | 28 casos, 127 verificações, 125 aprovadas, 2 falhas | saída 1;wrapper relatado |
| M11 | `verify_android_apk.sh` | rc=0 | 28 casos, 127 verificações, 127 aprovadas, 0 falhas |  |
| M12 | `android_setup.sh` | rc=1 | 28 casos, 127 verificações, 125 aprovadas, 2 falhas | sdkmanager não chamado;shellcheck sem avisos |
| M13 | `device_smoke_test.sh` | rc=1 | 31 casos, 149 verificações, 148 aprovadas, 1 falhas | processo ausente |
| M14 | `device_smoke_test.sh` | rc=1 | 31 casos, 149 verificações, 147 aprovadas, 2 falhas | API 28: saída 1;API relatada |
