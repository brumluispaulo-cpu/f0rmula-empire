extends RefCounted
## FIXTURE DE TESTE (DEV-011 T15/T16) — arquivos de save gravados de fato pelo
## código da 0.1.x (`main` 4f55a78, antes da DEV-011), slot 1, geração 1, em
## base64. São bytes reais do formato F1KS, não capturas convertidas:
##   V1_DRAFT      rascunho no schema 1 (formato do DEV-005)
##   V2_DRAFT      rascunho no schema 2
##   V2_TEAM       equipe criada, sem centros opcionais
##   V2_TEAM_FULL  equipe criada com os sete centros de pesquisa

const Format := preload("res://persistence/saves/save_file_format.gd")

const V1_DRAFT := "RjFLUwEAcAABAQAAAAAAAAEAAAAAAAAAAQAAAAAAAABXAgAAAAAAAEwBAAAAAAAApvl6PNLE1b8z9XICCsj5EJ240ve6gN9p0D37" \
		+ "4aVhdLe1c1CEr8dVmvdXOqaouJPKoBjnDz6sjZ7JAxvTS8P2AHicfVJNT8MwDC2MrjDBEPwCbpyYNr61K+KAxAkkrsg0bhspcUri" \
		+ "TvQH8T+Js6kCIYhkybae855fUmxnWXYQI5QNWnhBH7Sj0Va2PkWMFnrjQBWjmOeCZGAsZGY3Rgke0T+o/HQolvP/zjVcTROUwbh6" \
		+ "Q5jLxYvZfDaXpG0gYJ5UIXfta4ukNNXj1IDwTZ+grSNuho6oVNAP9WTNhbXzfVQ5/VYuq4uoRwAe2y5uJZtPNnPHMQg/+J5Yc/+M" \
		+ "7x1SiT+IlYeKC7FoR8BgMT+MySPWoNzJE4Syo8btCaPriIU/25f1vLbg+ztnnM+maanSkRpaYmvo7ZszcUAKo1eYpkWcphUGdtHy" \
		+ "RMsINj1TpQmiwoSpoNRGs8YgnmVHSQJV2ltUv1YRxzzV6X3//gmyBphom+bG5kLS2svb85vF2Wox/IrR53iN/gLl/oMG"
const V2_DRAFT := "RjFLUwEAcAABAQAAAAAAAAEAAAAAAAAAAQAAAAAAAABxAgAAAAAAAF0BAAAAAAAAIATgVsoLGwxSU4mRrV2a8sX+gaxLa2/oNeyr" \
		+ "YwJHoVd9YZAUrPCk2cTAf8xmnaKuNX/m61U/OoFpJOQW2JDiTHicfVJNT8MwDC2MrjDB0PgF3DgxbXxr12kHJE4gcUWmcdtIjVMS" \
		+ "d6I/iP9JnI0KNIlIlmLrOe89O9l+kiQnIXxeoYFXdF5bGkhVThaiga62oLJBuKeCZGDMpOcwRA4O0T2q9KJPFrP/zh3cjiOUobbl" \
		+ "ljCVh+fT2XQml6YCj2lUhdw2bw2S0lQOYwF80Le31SdoY4mrviIqFXR9PtpwYWldF1SOf6WL4jroEYDDpg2uxPlo23cWgvCTV8Sa" \
		+ "uxf8aJFy/EOsHBScyRAOBAwG09NwecISlD1/Bp+3VNkjYbQtsfAnx2LPaQOuW9raumQcTeWWVF+SF31n3m0dGiSp9Rpjt4jTtEbP" \
		+ "Now8mUTpYSQur5ZILHvwMqUoiBFMXGChCYL22F1ArmvNGje4SRRHhXYG1Y5JmaWjMm5+94/8oMQg1GGgmiuTCkljbh6u7ueX63n/" \
		+ "XwZfww36G4Pnie0="
const V2_TEAM := "RjFLUwEAcAABAQAAAAAAAAEAAAAAAAAAAQAAAAAAAABdCgAAAAAAACADAAAAAAAAVO2Duu77i6ds5SmM9h+XoWI/UeZETJatU/dq" \
		+ "ZpLpF4kP+vW3PVZ7z8g2RxX+qpnKVElSA9UDCoLvkgdmAJwppnicxZbNbhMxEIBD02Rp+l/+BEioEgdOLU3TFrRcCmkr9YAEVEJw" \
		+ "iszuZNdi1956vaE5cOHCm/AcfQZeACFx4YjEESgzjptutrSRqkhYsmR7xjufZ8azdsZKpdI09tQLIWYvQaVcijKtUnOwJ6wbSeY7" \
		+ "ZRxXSFMzDQ7tuYzdYwpA7fqVe/2Ju3Je22AbM0ZVs0gG1mCFPlxfXlleoUESshQqUzjSwOKWpwAt+lWyDSxFvEsWj5RjKXTYXyFI" \
		+ "n3X781rPFARSdRFyJjd12w3EIQUFSYaHooPX7L4F7AIO9LbQXHf3YD8D4UG5mjPsK9bWpXFL6UzggNzG/UrVrrl1kgoWgzG8vZ/x" \
		+ "BBZ3+IHOFJC+JzOhDVjtZOZ6ko6eKB4z1W3KSKoKxeFu/fHqk0ZzxrjBk8IflO6YRiFJu/EbGdnT9iauzxk6yidxxDtgbM72JyQO" \
		+ "pGDRUHfRHi645izaFR1ItVSOY/3M7QJunMtN3Q5EsVRswhxKtnkEqHEzp9Gyy24sfVBob8rYTTimSBOETsul++Fr8vst8ixTAeim" \
		+ "FKlWmYfb02cy5SZ6EzY8xM08DxJMm73BlJnOiZ4OpM5kTrKVSyE6XpsLhvF3KJ5XT+BegAfoQH8Q8oY5WluxHiDGuilTbXUevaIY" \
		+ "lEz0WRra1Z+zz2mVEicCPwBVpQwznqUBUF70gQjiLReDXm5ZpEmTz21QlK9nRMKcNKZsGwS/0A0rQI4VIefJfczjEd6jVpIpjy53" \
		+ "kfJKXoljZMnb7moR9PDjhz9H2EYBWh4haOMU6NLir1GBjo8QdK0Iuvnj++9RgVZGCLp+CvTO7aMLg9ZObHBIq+PH7LZen5F9uV1U" \
		+ "DK/lpm4IzN/PmNL4/yL7EeDd6tvr1fbjO7958N4IelUJfwLqjKrUE/2rKvUkW0Xfn8vfKPDP5flxgAWhOxT985fyf0BfK6DP5tED" \
		+ "plgAw8gPZ66P/Qfy9QL5Qp78HT6PQpmlw+G/fiuNHH7emBBtrmL6mn3RHNdrCrMSgXnlnX4P5jFZhM8BrsPYPFqSeO3h6oP6Uqfe" \
		+ "fxuWP9ln0l+euGUz"
const V2_TEAM_FULL := "RjFLUwEAcAABAQAAAAAAAAEAAAAAAAAAAQAAAAAAAABcFAAAAAAAAPgDAAAAAAAALRS5s7WM28aew1N+ddgsOfynIdXnXhUhtbgS" \
		+ "cF+2CSWBxyeo+FfI8npFj3Bmas5LUaI2qsiFAIyrh8ng+9ctEniczZjPbxNHFMfdGHuJ8wsohQISQuoB9QCNk5CEVVUFDEgcKrVF" \
		+ "qgQXa7L7vDvq7sxmdjbEh0pRL/1Lqt76NyD11Gv/AYTUSw+V4Ir49d5446zXNkZoLHelleen3+f73hvN7DhzlUplCd/UCyFmP4JK" \
		+ "uRRVaqXHwTdh3Ugy36liuUYjNdPg0JyT+HpMAaj7fu1qv+Kuvu/ZZFvLZqhmkQxygzX64+b11eurVEhClkJtEUsaWNz2FKBFv062" \
		+ "gaWI90mOR4NjKXTYbyFIn3X79UbPFARSdRFyuVB1O+uIQwMUJBmKIuGNfN4ZfAUc6LtCc919AHsZCA+qSwXDvmIdXTmRUzrzWCC3" \
		+ "cb9Wz9vcJvUKFoMxfHcv4wlcuccPdKaAxnsyE9qANY5rridJeqJ4zFS3JSOpahSHL5q31m6vt5aNGzwp/MHee+ahkKTdeFdGudpe" \
		+ "xfU5Q0f51B3xfTA2V/oV6g6kYNFEd9EcLrjmLLov9iHVUjlO7meeN+DEU4Wquw9RLBWbN6Jkh0eAIy4URrTzZjeWPii0t2jsJhxT" \
		+ "pAVCp9XKV+FD8vtF8ixTAeiWFKlWmYfT0+9kyk305vPwEDfzPEgwbR4MpsxSoevbgdRZKPTcKaQQyetwwTD+DsXz7DHcD+ABOtAf" \
		+ "hDxvpHUU6wFirFsy1b0xh/99Q90VE32WhnnrrS9vUyslTgR+AKpOLjCepVQDyos+EEH8xMWgl9s50oLJ5w4oytcxkTBKY8q2QfCP" \
		+ "WmElyLky5GlyH/N4hOuonWTKo8Vdpvy0OIhjZMnb7loZ9Mmvv7x5i48N0KpF0PUh0GtXXtkCPWERdKMMuvPi39e2QGsWQW8MgV6+" \
		+ "9NYWaN0i6OY0PepYBN0qgx5+vWltMZ20CLo9BLpSs+bReYugN4dW/aPvrYE2Pgr07EjQ5uo0Y79gk7Q5zeW0aJPU7ubUODbCIa0v" \
		+ "HMHnJ8ox+2NhFh3XPitU3RCYv5cxpfGETfYjwN2/b693+jw6lewc/Gw6eucmPKaqMeemXteoc1Ov507Z+e/lXy/xnyryYwGPLN2J" \
		+ "6H8/rc4AfaOEvlJED5hiAUwif7J8bm4G5DdK5GeK5I/xAy6UWToZ/tk/lRnAb5bgzxXhFeCywzXcZqDk/9T7Wx8kYFf6ExP/8M+/" \
		+ "ZrFmt0sCzo8UkMjHoCYqeP5yFiG4WVLw+UgFYXdX4V9MkLDz2x/TlTBuQy9puDxSg1ZMpDFPzQ3LrNNp3IZfUnJhpBLamFM+cR+b" \
		+ "+qIedxYoibg0UgTLDrCFfcCeNo3t+LQxITpcxfRv+YXW0Vcw/SoRmEu+4evAIiaLAqm4DmNzZ5XEG9trW81r+83+1WD19/z76h1V" \
		+ "EcEO"
const ALL := {"V1_DRAFT": V1_DRAFT, "V2_DRAFT": V2_DRAFT, "V2_TEAM": V2_TEAM, "V2_TEAM_FULL": V2_TEAM_FULL}


static func bytes(name: String) -> PackedByteArray:
	return Marshalls.base64_to_raw(ALL[name])


static func envelope(name: String) -> Dictionary:
	return (Format.decode(bytes(name), 1)["envelope"] as Dictionary).duplicate(true)
