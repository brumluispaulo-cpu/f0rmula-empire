"""Arquivo determinístico do piloto para o Drive. Sem metadados de máquina."""

import hashlib
import sys
import zipfile
from pathlib import Path
from verify import FILES, validate
import pandas as pd


def package(dest):
    with zipfile.ZipFile(dest, "w") as out:
        for name in FILES:
            source = Path("piloto") / name
            validate(pd.read_csv(source))
            out.writestr(
                zipfile.ZipInfo(name),
                source.read_bytes(),
                compress_type=zipfile.ZIP_DEFLATED,
                compresslevel=9,
            )
    with zipfile.ZipFile(dest) as check:
        assert check.namelist() == FILES
        for name in FILES:
            assert check.read(name) == (Path("piloto") / name).read_bytes()
    print(dest.name, dest.stat().st_size, hashlib.sha256(dest.read_bytes()).hexdigest())


if __name__ == "__main__":
    package(Path(sys.argv[1]))
