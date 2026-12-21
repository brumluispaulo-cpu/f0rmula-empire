from pathlib import Path
import hashlib
root=Path(__file__).resolve().parent
for a in ('0','25','50'):
    assert (root/'logs'/('gate-'+a)).read_text().count('BYTE OK')==2
    for i in range(1,9):
        folder=root/'dados'/a/str(530000+i)
        for line in (folder/'SHA256SUMS').read_text().splitlines():
            sha,name=line.split()
            if name!='unidades.csv.zst':assert hashlib.sha256((folder/name).read_bytes()).hexdigest()==sha
        if i%2:
            assert 'PROVISÓRIO' in (root/f'logs/partial-{a}-{i}.md').read_text()
            assert '/pull/111#issuecomment-' in (root/f'logs/pr-{a}-{i}').read_text()
print('24 mundos, 12 parciais, 6 repetições. Hashes internos conferidos nos arquivos conservados.')
