import csv
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
from tempfile import TemporaryDirectory
from collections import Counter
from fase13_run import BASE, run, export, manifest

def consolidar(inicios):
    final = BASE / 'registros_financeiros.csv'
    tmp = final.with_suffix('.tmp')
    header = None
    with tmp.open('w', newline='') as out:
        writer = csv.writer(out, lineterminator='\n')
        for i in inicios:
            with TemporaryDirectory() as d:
                p = Path(d)
                for alias, n in zip(('530001','530002'), (i,i+1)):
                    src = BASE / str(n)
                    assert manifest(src) == (src/'SHA256SUMS').read_text()
                    (p/alias).symlink_to(src.resolve(), target_is_directory=True)
                export(p)
                with (p/final.name).open(newline='') as f:
                    reader = csv.reader(f)
                    h = next(reader)
                    if header is None:
                        header = h
                        writer.writerow(h)
                    assert header == h
                    rows = list(reader)
                    assert Counter(r[h.index('mundo')] for r in rows) == {str(i):4200,str(i+1):4200}
                    writer.writerows(rows)
    tmp.replace(final)

if __name__ == '__main__':
    assert __debug__
    pares = range(530097,530129,2)
    with ProcessPoolExecutor(max_workers=2) as pool:
        for i in pares:
            list(pool.map(run, [(BASE,i),(BASE,i+1)]))
            for n in (i,i+1):
                d = BASE/str(n)
                assert manifest(d)==(d/"SHA256SUMS").read_text()
                print("SHA OK",n,flush=True)
    consolidar(pares)
