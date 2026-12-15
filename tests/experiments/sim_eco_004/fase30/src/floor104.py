"""D104 em escala de qualidade crescente, independente de RNG e de controlador."""
import csv
from collections import defaultdict
from projects import limits
enabled=False
records=defaultdict(lambda:[0,0,0,0,0.,0.,0.])
totals=defaultdict(lambda:[0,0,0,0])
def apply_quality_floor(attrs,*,adapted:bool,initial_d10:bool):
    assert not (adapted and initial_d10)
    ex='d54' if adapted else 'd10' if initial_d10 else ''
    out=attrs.copy()
    raised=[]
    for k,x in attrs.items():
        assert 0<=x<=100
        if not ex and k!='complexidade' and x<40:
            out[k]=40.
            raised.append(k)
    return out,dict(piso_aplicado=tuple(raised),excecao=ex)

def apply(t,c,d,unit=False):
    lim=limits(t.c,(t.year-1)//5,c)
    raw={k:d[k] for k in ('confiabilidade','durabilidade','complexidade')}
    for k,f in lim.items():
        lo,hi=f['min'],f['max']
        assert lo<=d[k]<=hi
        x=100*((d[k]-lo) if f['sentido']=='+' else (hi-d[k]))/(hi-lo)
        raw[k]=40. if abs(x-40)<1e-10 else min(100.,x)
    source=t.design.get(c) if unit else None
    after,flags=apply_quality_floor(raw,adapted=source=='adaptado',initial_d10=source=='abertura')
    out=d.copy()
    for k in flags['piso_aplicado']:
        if k in lim:
            f=lim[k]
            out[k]=f['min']+(f['max']-f['min'])*(.4 if f['sentido']=='+' else .6)
        else:out[k]=after[k]
    if unit:out['condicao']=100.
    return out,(flags,raw,after)

def collect(t,c,stage,data):
    flags,a,b=data
    ex=flags['excecao'] or 'nenhuma'
    key=stage,t.c,(t.year-1)%5+1,ex
    below=at=False
    for k,val in b.items():
        delta=val-a[k]
        r=records[key+(k,)]
        r[0]+=1
        r[1]+=val==40
        r[2]+=delta>0
        r[3]+=val<40
        r[4]+=delta
        r[5]+=a[k]
        r[6]+=val
        if k!='complexidade':
            below |= val<40
            at |= val==40
    assert not below or ex in ('d54','d10')
    u=totals[key]
    u[0]+=1
    u[1]+=at
    u[2]+=bool(flags['piso_aplicado'])
    u[3]+=below

def flush(path):
    for name,d,cols in [('piso',records,'atributo n no_piso elevados abaixo soma_ganho soma_antes soma_depois'),('casos',totals,'n no_piso elevados abaixo')]:
        with (path/(name+'.csv')).open('w') as f:
            w=csv.writer(f,lineterminator='\n')
            w.writerow('etapa categoria ciclo excecao'.split()+cols.split())
            for k,v in sorted(d.items()):w.writerow([*k,*v])
        d.clear()
