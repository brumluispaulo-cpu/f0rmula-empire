"""Visão financeira de caixa para os verificadores externos da fase 2."""

import csv
import sys
from pathlib import Path

from verify import FILES


def project(row):
    # Não reconstruir despesas pelo saldo final: os dois vêm de campos independentes.
    start = int(row["opening"])
    capital = start if row["year"] == "1" else 0
    borrowing = int(row["loans"])
    return {
        "mundo": row["seed"],
        "braco": row["arm"],
        "ano": row["year"],
        "equipe": row["id"],
        "jogador": int(row["id"] == "0"),
        "perfil": row["profile"],
        "caixa_inicial": start - capital,
        "receitas_operacionais": int(row["income"]) - borrowing,
        "aportes_capital": capital + borrowing,
        "despesas": int(row["expenses"]),
        "caixa_final": int(row["cash"]),
        "capital_abertura": capital,
        "credito_recebido": borrowing,
    }


def export(folder):
    count = 0
    with (folder / "registros_financeiros.csv").open(
        "w", newline="", encoding="utf8"
    ) as out:
        for name in FILES:
            with (folder / name).open(encoding="utf8", newline="") as source:
                for row in csv.DictReader(source):
                    data = project(row)
                    if not count:
                        writer = csv.DictWriter(
                            out, fieldnames=list(data), lineterminator="\n"
                        )
                        writer.writeheader()
                    writer.writerow(data)
                    count += 1
    if count != 33600:
        raise ValueError(f"Piloto incompleto: {count}")
    print(folder.name, count, "registros financeiros")


if __name__ == "__main__":
    export(Path(sys.argv[1]))
