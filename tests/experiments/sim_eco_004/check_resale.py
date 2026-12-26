"""Prova por limites monotônicos, em centavos, com venda 029C.29."""

from engineering import DATA
from simulate import cost
import model as m


def check():
    count = 0
    margins = []
    for year in range(1, 101):
        for i, cat in enumerate("BSG"):
            for c, data in DATA.items():
                if c in m.EXCLUDED or (cat == "B" and c == "turbo"):
                    continue
                fab = data[2] * 1000 * (1, 3, 8)[i]
                mat = (data[5] + i * (2 if c == "chassi" else 1)) * 15000
                buy = m.used_price(cost(1.5 * fab + mat, year), 50) + m.used_freight(
                    year
                )
                # Até uma restauração gratuita a 100% é coberta pelo limite.
                sell = m.resale_value(cost(fab + mat, year), 100)
                if sell > buy:
                    raise ArithmeticError((cat, c, year, buy, sell))
                margins.append((buy - sell, cat, c, year))
                count += 1
    print(count, "combinações. Menor margem de segurança em centavos", min(margins))


if __name__ == "__main__":
    check()
