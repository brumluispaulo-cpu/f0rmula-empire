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
const V3_DRAFT := "RjFLUwEAcAABAQAAAAAAAAEAAAAAAAAAAQAAAAAAAACUAwAAAAAAANMBAAAAAAAABnme48JUqNVMLej+uH7pggIXKgdOqLoOD1tr" \
		+ "ivPb/QksxgbnTaDqYanI67w8EPDewuYqhxdcAaxxTpFpxuJH+3icjVNNb9QwEA3dhsACRcsvQOLEgSq7BYH2VlatxLkSHNE0niSW" \
		+ "bE9qO6vm39cz+ShVL1gayWOPZ+a9eS5Osix7lyxULVr4jT5ocqtVNq4iWQeDIVBFnvZsIULEgt+8SlaBR/S/VH62OPta38fe43gS" \
		+ "wVAz5c35/e68PC9507UQMJfiGPvub4dOade8lAMIqY0XUxscbcnFdjnhBhUMi78ea2FDfliaGd19fVGWJQd47PrUPANcT+8+JHN4" \
		+ "H69c1HG4wbseXYVPCisPdSwY6ykHg0VJf3XX6w4/Xo9YX3NB6l2U8utHb1/RW8bqtQU/HMiQz5nVT9vL3c+Lw5mArcipp7fXsrho" \
		+ "GOwtmQnT6OyVhkSH4mujjyg13y8OXzfkwHAb2h0xROIJbf5x9+SPkDCHjfCS+PZVe0AXeZaBRyBoI4IVEdTaQSJGeK6h0kZHjWOc" \
		+ "qMCj8CqxllRvMBQni0QMMj45mABz8Cy2mexTmWkEiWOnpd7PSsweFTMLk2kjO/x3Wk71JhndGt1IuyMAng8l4lSPN5pBctOOoq7w" \
		+ "MmYbmaWrtbeongmEc3rXSO7n32iOYnWASWLUsbWijs5+/bH7vv1y3C5favXn8zd58ABWns3J"
const V3_TEAM := "RjFLUwEAcAABAQAAAAAAAAEAAAAAAAAAAQAAAAAAAAC8FAAAAAAAAJsDAAAAAAAAUAI3XGF4ZOr2ex4zDTrJ4zylt56LTtqbaJQH" \
		+ "gyzVDWxnvYGlekfg+Gnd76z9Q9MzQSQgrYlsiTR1hd9lflBX3Hic7ZhNb9MwGMfDsjZsg413BEgIiROHQdduAoULUJjEAQmYxMtp" \
		+ "8pKnqUViZ7Yz1gMXLnwtPgNfACFx4YjEkbfncdwu7RgDVAkkWimqX+Of/35s/5VgyvO8w/joqAsZewRKcyl83yt/AT4566WSxUEN" \
		+ "0/RowwwE1OcgPhFTAOpuXJsfZMIO3zaFgrLEsFQm7r016t+83LjcoETeZRpqhzBlgGXrkQJ8cVynIYBppDjgKKhxJoXpDkqIL2Y9" \
		+ "f9rlZ8uhIJGqN2Aps2Gn1Wg0qIGCvEB2mt+s63cMHwHb5o4w3PTWYLMAEYFfrwwcK9Yx3rSjDGYwQZrxuFZ3ZeES1QqWgR34zmbB" \
		+ "c7iwWopA7SNZCGPBZndyYSRp6rniGVO9tkylqpHcF5duNm+12vNWhkiKeLh21f5Ied3LNmTqZltmwpgzFCqm6pRvgR1zYZCh6kQK" \
		+ "lu4rF/XhghvO0rtiC7SRKgicztwVYMcjlWy4BWkmFZuxk5IdngK2OFNpse6Kw0zGoHC8Q3bcnGOItEEY7XtXuk9J97OkLFMJmLYU" \
		+ "2qgiwu76vtTcrt6MWx7iZlEEOYbN2nDIHK5U3RsKnblKzW0MoX45Ta/DBcP1D2g9T+zAPYQIUMB4GPK0nVpHsRIQ17ottXFtrj+h" \
		+ "NfDs6jPddaWfFh5QKQVOCnECqk4RZpWlBFBcDIAI4hkXwyqvO6Q5G88dUBSve6yEnWlG0TYM/ls7bCDPMOTUKORRko9FPMV9tJ4X" \
		+ "KqLNPUp5vNqI48qS2mFzFPT1q5dfv+FvHKD+GEFbu0AXL3weF+j0GEGXR0FvfPzwZVygtTGCruwCPX/u2x+Dzu6MwUHXp/vs7rze" \
		+ "I/oqvegwPFnJhl1g8WbBlMH7i8ZPAffWYLzybO/v+RvbL2xFeSrhJaD2OJXKqh+dSmXN7VHtf8rfGuE/UuXHBB4IvX3R37z1/wL6" \
		+ "8gj6QhU9YYolsB/56/lTU3+BfGWE/FiV/Dm6oK4s9P7w7957Y4e3poysFN6U/4hLq+7PiUubuLSJS5u4tIlLm7i0iUubuLT/1KUR" \
		+ "O16wRQo6oDmUJi0FMhK2wDkLukn7H+WqV06Mjs22owxOQ/VPUG/Hs/XHIX8is94vv9Z33HIj5Yl1YtpaLTICEh1KXMAaR30ttJCG" \
		+ "R3DTeEetaKLDVUb6OI/Wx6J/JRL77t2fG6vCsxQNDjfdzNqwPFu+1ry6tLi1NPj06D++tGI7fAd4jc7B"
const V4_DRAFT := "RjFLUwEAcAABAQAAAAAAAAEAAAAAAAAAAQAAAAAAAAAUBAAAAAAAAAECAAAAAAAAZuDd0A2KJ4/yXKcuX/R3umU4LW8ZQLnfZwl3dKXofG7ckcr9msw6hhKI" \
		+ "xL6EmrPNUSxGcGcvVR16GkdD0y6x6nicjVNRb9QwDC7cjsIYG+MXIPHEA9PdDQTq23baJJ54mASPyEvcNlISd2l6Wv89sdMrm/aySpZqx/Hn77NTviyK4l2y" \
		+ "XrXo4DeG3pBfHBT5K5N1MFoCXS7TP1sfIWLJd14nUxAQw0+9PJ6dqjb3cQiYIxEsNVPdJd/fnK3PVvzTtdDjUsAxDt3fDr02vnklAehTGy+mNjjbkY/tHFkk" \
		+ "0zDO/mHGwobCODeT3ao+X61WnBCwG1LzTFBP9z4k83gfr3w0cbzBuwG9wkfAOkAdS+bKqnhwKOWv7gbT4cfrzPUNA9Lgo8Af/vcqRUfMNRgHYdySpbBkVT+t" \
		+ "LzaX59tjIavI68en1/IxaD+6W7ITp+xU2kCSQ/OxNTsUzJPZ4eOGPFhuw/gd9pF4Qu8fuNUOraMApyJLkjuodos+8ih7noCQjQhOdqA2HpIuInMNylgTDeY8" \
		+ "WYKAIqvkOtKDxb5czBtikemVvGoTX07e79pe6wMZaQTJY6elISyKB5PICzOPm5zDoAzYZ1fmH26a6jqlSPt5cGlSoGKOnEwrcRnS1ivo40UsjqbYL7mYAkyU" \
		+ "x0ZufDY6c3nL6LfWNKJXBuTilAanB7wxrDKr5ikahQnpNDdYm+BQP1lQrhl8I7WfPuN9FpMEmx6Dia2T7ezc1x+b7+svu/X8pBd/Pn+TC/8AGmbq1g=="
const V4_TEAM := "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"
const V4_OVERDUE := "RjFLUwEAcAABAQAAAAAAAAEAAAAAAAAAAQAAAAAAAADdLwAAAAAAAJwGAAAAAAAA5+9SSX0l+u+Jv7tVev/47JpgvaeFicf4UYfrPpGoD0mDnzhvrpv6v5nF" \
		+ "Z+yWzTyscUPQ6DOINwhDZgdvLLIXZHic7VpJjxw1FK6Znu7OMsmEkEUBRCJxTuhlJpM0lySTREok1qAIJKSWU+WuNqmyK7ZrMn3gwoU/wY3fwD3iJ3BGICQu" \
		+ "iBNSbizhPdfa1eukGw1iqqSSyvvn7z2/98p2fdWyrBPwKrtPffKQSsUEr6xZ0VOHNyADTxCnXoVvfJUmmtaxzRF4bSIplfec6sk00emxPR1KGuVo4gk37reK" \
		+ "7VtXmlca+BH0iaLVdfjSlPhdW1Lo2KnhEJQoQLESo8DKvuC6n+ZU4HXIoHI0Th+LhqKukIMUS5Ts9NqNRgMrSBqEgB3n58TtTsPL6Z6+wzXTgwf0SUi5TSvn" \
		+ "cgM7kvS0tRajrOOIyBlzqrU4r9PEUk58aga+8yRkAb10NyIB69si5NoAO5alOrbAqQeS+UQOdoQnZBXpfqt5s3WrvXPS0GAL7gyX3jUPMq8G/iPhxbONEh2H" \
		+ "ESDKwWKP7VIz5kaawGJXcOLNpAvbMM40I949vkuVFrJej3lmcQY0PJVLdnap5wtJjppJiR7zKNS4kKvRjbM7vnCohPHWzbgBAxXZoVyrivV2/1Pk/TVklkiX" \
		+ "6h3BlZahDc3VB0IxI71E6oib2DYNQG0eDKvMiVzRu0OqczxXchtUKMnH6fUYJyD/OsrzTAbuI2pTINAZBnneTK0nSQQQZL0jlI7rvPMJysAy0ieqH+UmWoeK" \
		+ "41HHpbKGoxpmUdUo6kUKCEE8ZnyY5W4M6bjR5x6VqK8TJGFm6qO2DQPf1wpL6RkGuVoE+QrSR2zmwTrqBqG0cXEXUb6ar8RAssh2p1UE+uyrL/9+Ac8ygFaW" \
		+ "CLQ9AvTypT+XBXRtiUA3i0Bv/P7rX8sCWl0i0K0RoG++/mJZQGtFoLhIHknwZbAkNYCwhT+CMzPqI8vnu98waynLp16EhoYC/MBjqhl358fk3F/75qXpOpaJ" \
		+ "hFFVW0tgxu5twmLNtULfcTaX7PQpcZ6ERGpw9zi+R8EUpeNFrjAxkTf2vjAFkREHnyknGPGoaJwRj0puF2meir9dwH8qjx8+wH4OZkL//qfKAUDfLEDfyEN3" \
		+ "iSQunYX82clzqweAfKuA/HQe+VMIGvsiVLPB//yLtXTwJobFyBMCi/9IUJtfn0sMamu5gcugtgxqlxTUWs83PsTcXFCLGlYGtVYZ1JZB7eJBbRmllVHaoY/S" \
		+ "EDs42NCjyvixKEjzKAYS9dV4NIgs0JMme5h5l+NAxGbqYQKmIRMLamUxG6aiUMb3qbQhSpi7Z/zAxS16YBtUDZvUj2R0owqoAJw+uDpTpXPVmAJP6HuRpUlK" \
		+ "MavjE8aPZplQZT1LdVSj3cIOnVCasC/iVqU+AZcK4Twk3kPihTT2km+8h6AsM5Zp0BxTagQZBaw3dTqpfVusEY6xX7oXgFDVy/R7sdjv+UQrpnK8vQjHzeY4" \
		+ "jhN3VnIcc3wtx/H5Isc9CUN1nzLuTtXm9jimE388nmnvh9UpTMel/y+mry/OdGus3TjkTJ8aYbrZyFF9rkg1TFPOZLp5bf/W4zAy3VyY6dbWOKaTH7mS6YTp" \
		+ "Vo7ps0WmFXNoIBw11UxfL1V6HqLbixK92Sg1eh6iN3NEXygSTbnLOO3aYpfKqYa6dIlzkb21FLLHmpAEYkl2QvbVaSYk5KwnpD/VhLTG/ryUJqRI9PbCRI+1" \
		+ "1aX5KBKd/008UyS6Tz2f6uk8b5fBxzw8X1+Q5+bYf/FDaDiiLU2uJbG1MgenSAweqt5K7o/c1NZ6nPe+2fabB8BqAcDEieGGJx6UCn8w9y4kNsYNVPHIY66R" \
		+ "oKph2/rxTGlODJV3Wg1s9JgOzCF2T3h9c8BmtoQ9UBeuh6iWeJasNJXV+CJor5cemBhNIh6Rg67Q/SgS2BVeyDVkrRSPRJ6vZNQ4IX0Z4eUPwSZs6cbXV6Xw" \
		+ "PKP2WgTq41DylVoEX4fK1MHIBVBMI6o5k6j8dviBEpUc9M9Usv0TFVDuwB/5esbZA5acLS9HeGjguNDMhqlaKXn72onHVkxTP1q4pkhwahJmWflMgx0aWoue" \
		+ "cM2ptVkv1SNGgtHxuFlVieyRm/QC2ehFs4k3xkyvOLbdxwsAw51ia/J5CNoyej+s2OPX3/7xWdYjxiyZjnYldRnqHPS/mus/VVjMYE5kE0YNwajGZxVBznjP" \
		+ "waZKQefIKBaRf33RrplP5qSyi5WutjJ2CgcEGPuLVHYiXkyjhwSL3mPSxxOx+FbOem48yV2jGaP38fO2hXiukEz3fXPxJvA3r7W2m5d3m+nd/MrFH+9jkfUP" \
		+ "YNIftQ=="
const ALL := {"V1_DRAFT": V1_DRAFT, "V2_DRAFT": V2_DRAFT, "V2_TEAM": V2_TEAM, "V2_TEAM_FULL": V2_TEAM_FULL}

## Gravados pelo código da DEV-014 (`main` 6f9b0a2): schema 3, catálogo 2.0.0,
## `economy` na versão 1. Pelo da DEV-015 (bb76855): schema 4, catálogo 2.1.0.
## Fora de ALL, que é a 0.1.x.
##   V3_DRAFT, V4_DRAFT  rascunho completo
##   V3_TEAM             equipe criada, depois de um turno de 72 h (4/1 às 0h)
##   V4_TEAM             o mesmo, com um patrocínio assinado
##   V4_OVERDUE          em 9/1, com `staff` (economy_lab.gd): folha vencida em 3/1 e outra em 1/6
const LATER := {"V3_DRAFT": V3_DRAFT, "V3_TEAM": V3_TEAM, "V4_DRAFT": V4_DRAFT, "V4_TEAM": V4_TEAM, "V4_OVERDUE": V4_OVERDUE}


static func bytes(name: String) -> PackedByteArray:
	return Marshalls.base64_to_raw(ALL[name] if ALL.has(name) else LATER[name])


static func envelope(name: String) -> Dictionary:
	return (Format.decode(bytes(name), 1)["envelope"] as Dictionary).duplicate(true)
