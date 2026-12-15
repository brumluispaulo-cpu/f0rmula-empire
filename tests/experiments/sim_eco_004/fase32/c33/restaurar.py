"""Executar na raiz de sim_eco_004 com os três snapshots extraídos."""
from pathlib import Path
import csv, subprocess, hashlib, re
repo=Path.cwd().parents[2]
out=Path('fase32/c33')
docs=repo/'docs/coordenacao'
refs={'87a096625c82859424f4d008f94fbeda790e9c4a':'tests/experiments/sim_eco_004',
'c70b8578c4a16a1aea032b8e95a629f0a38ad1c3':'docs/coordenacao',
'a2f28f5c93f590a43fd393ce56646eb265617407':'tests/experiments/sim_eco_004_contract'}
def writer(f,*head):
    w=csv.writer((out/f).open('w'),lineterminator='\n')
    w.writerow(head)
    return w
w=writer('origem.csv','commit','arquivo','blob','sha256')
for ref,d in refs.items():
    n=0
    for row in subprocess.check_output(['git','-C',repo,'ls-tree','-r',ref,d],text=True).splitlines():
        info,path=row.split('\t')
        p=repo/path
        if not p.is_file():
            assert ref.startswith('87a') and '/fase32/' not in path and not path.endswith('.py'),path
            continue
        b=p.read_bytes()
        blob=hashlib.sha1(b'blob %d\0'%len(b)+b).hexdigest()
        assert blob==info.split()[2],path
        w.writerow([ref,path,blob,hashlib.sha256(b).hexdigest()])
        n+=1
    print(ref,n)
subprocess.run(['sha256sum','--quiet','-c','SHA256SUMS'],cwd='fase32',check=True)
old={r['id']:r for r in csv.DictReader(open('fase32/tabelas/decisoes.csv'))}
w=writer('matriz.csv','id','fonte','extrato','compatibilidade','escopo')
groups=[(131,'D126–131 + D160–167, D214–219'),(136,'D132–136 + D194–199, D206–210'),(143,'D137–143 + D189–190, D203–205'),(151,'D144–151 + D198, D218'),(159,'D152–159 + D206–213'),(167,'D214–219 substituem ordem D161 itens 4–7 e piso patrimonial, manter D162–167'),(176,'D168–176 + D193, D200–205'),(186,'D177–186 + D194–199, D220–226'),(193,'D187–193 + D200–205, manter D191–192'),(199,'D194–199 com normalização D220–226'),(205,'D200–205 com D137, D169, D193'),(213,'D206–213 com D132, D152–159'),(219,'D214–219 prevalecem em D161 itens 4–7, elegibilidade distinta'),(226,'D220–226 especificam D197, preservar D195')]
i=0
for row in (docs/'ECO-003-INDICE-DECISOES.md').read_text().splitlines():
    if not re.match(r'^\| D\d+',row):continue
    i+=1
    _,key,_,_,desc,source,*_=map(str.strip,row.split('|'))
    assert int(key[1:])==i
    assert (docs/source.strip(chr(96))).is_file(),source
    rule=old[key]['precedencia'] if i<126 else next(s for end,s in groups if i<=end)
    if i in (27,38,83,117): rule+='; D214–219 piso patrimonial separado da elegibilidade'
    if i in (54,77): rule+='; D193 e D200–205 na virada'
    if i in (119,120,121,123): rule+='; D194–199 e D220–226 para escolher'
    if i>=126 and i<=193: rule=old[key]['precedencia']+'; '+rule
    w.writerow([key,source.strip(chr(96)),desc,rule,'herdada, revisar substituições' if i<126 else 'sem validação no motor'])
assert i==226
w=writer('controles.csv','arquivo','sha256_esperado','estado')
for r in csv.DictReader(open('fase32/tabelas/controles.csv')):
    p=Path(r['arquivo'])
    status='ausente' if not p.exists() else 'confere' if hashlib.sha256(p.read_bytes()).hexdigest()==r['sha256'] else 'divergente'
    w.writerow([p,r['sha256'],status])
