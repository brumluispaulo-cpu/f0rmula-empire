"""Diagnóstico somente de leitura. Não inicia nem aprova o portão."""
import csv
from hashlib import sha256
from pathlib import Path
from shutil import disk_usage


def conferir():
    inventario = Path('fase32/tabelas/controles.csv')
    controles = list(csv.DictReader(inventario.open()))
    alvos = {(a,str(s)) for a in ('T3','T4','EXP-AB','IND30') for s in (530001,530002)}
    if len(controles)!=8 or {(r['cenario'],r['seed']) for r in controles}!=alvos:
        raise ValueError('Inventário incompleto')
    livres = disk_usage('.').free
    print('Bytes disponíveis',livres)
    falhas = 0
    for r in controles:
        p = Path(r['arquivo'])
        if not p.is_file():
            estado = 'ausente'
        else:
            with p.open('rb') as f:
                h = sha256()
                for bloco in iter(lambda: f.read(1048576),b''):
                    h.update(bloco)
            estado = 'confere' if h.hexdigest()==r['sha256'] else 'diverge'
        print(estado,p)
        falhas += estado!='confere'
    print('Controles não validados',falhas)
    return falhas


if __name__=='__main__':
    raise SystemExit(2 if conferir() else 0)
