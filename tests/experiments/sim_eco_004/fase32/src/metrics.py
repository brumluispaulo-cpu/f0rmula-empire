from registro32 import emitir
import weekly
import commerce as trade
"""MED-02/03. Redução em fluxo, sem acesso ao gerador de números aleatórios."""
from collections import defaultdict,Counter
import projects, floor104
import csv
import zstandard as z
import io

def start(path):
    global tables,streams,quality,plant,reserve
    quality=defaultdict(Counter)
    plant=defaultdict(Counter)
    reserve=defaultdict(Counter)
    tables={}
    streams=[]
    for name,header in [
        ('unidades','ano equipe serial divisao tipo origem projeto versao etapa cond conf dur cx custo prazo reparos instalacoes km desempenho'),
        ('projetos','ano equipe divisao tipo versao revisao antes depois conf0 conf1 dur0 dur1 cx0 cx1'),
        ('med02','ano divisao origem tipo etapa peso cond conf dur cx desempenho custo prazo reparos reinstalacoes km atributos'),
        ('fabrica','ano divisao nivel dias capacidade ocupada pico'),
        ('estoque','ano divisao tipo dias unidades meta_dias')]:
        stream=io.TextIOWrapper(z.open(path/(name+'.csv.zst'),'wb'),encoding='utf8',newline='')
        streams.append(stream)
        tables[name]=csv.writer(stream,lineterminator='\n')
        if name=="med02" and floor104.enabled:header=header.replace("etapa peso","etapa piso_aplicado excecao excecao_d54 peso")
        tables[name].writerow(header.split())

def finish():
    for s in streams:s.close()

def scores(t,c,d):
    lim=projects.limits(t.c,(t.year-1)//5,c)
    return {k:(d[k]-a['min'] if a['sentido']=='+' else a['max']-d[k])/(a['max']-a['min']) for k,a in lim.items()}

def project(t,c,a,b,review):
    if not review:t.version[c]+=1
    def avg(v):
        p=scores(t,c,v)
        return round(sum(p.values())/len(p),7)
    tables['projetos'].writerow([t.year,t.id,t.c,c,t.version[c],review,avg(a),avg(b)]+[round(v[k],5) for k in ('confiabilidade','durabilidade','complexidade') for v in (a,b)])

def birth(t,u):
    t.serial+=1
    u.identity=(t.id,t.serial)
    u.category=t.c
    u.created=t.year
    u.transfers=0
    assert u.identity not in t.live
    t.live.add(u.identity)
    t.audit['nascidas']+=1
    emitir(t,"nascimento",u.identity,u.c,u.d,u.source,u.ready)
    u.project=t.design.get(u.c) if u.source=='fabrica' else u.source
    u.version=t.version[u.c] if u.source=='fabrica' else 0
    u.team=t
    u.distance=u.price=u.lead=u.installs=0
    u.failed=False
    u.perf=scores(t,u.c,u.d)
    u.kind=u.source
    t.units_seen.append(u)
    if u.source=='abertura':
        sample(u,'unica')
        install(u)

def acquire(t,u,kind,price,lead):
    u.kind=kind
    import model
    utility=model.unit_utility(u.hp,u.d['confiabilidade'],u.d['durabilidade'])
    t.audit['util_'+kind]+=utility
    if utility>0:
        t.audit['efetivo_'+kind]+=price/utility
    else:
        # D54 e D10 permitem zero. O desembolso já integra o livro de caixa.
        assert utility==0 and kind=='fabrica' and u.hp==100 and u.d['confiabilidade']==0
        ex=u.flags['excecao']
        assert ex in ('d10','d54')
        t.audit['utilidade_zero_'+ex]+=1
        t.audit['custo_utilidade_zero_'+ex]+=price
    if kind in ('normal','expresso','emergencia'):
        for k,val in [('conf',u.d['confiabilidade']),('dur',u.d['durabilidade']),('cx',u.d['complexidade']),('des',100*sum(u.perf.values())/len(u.perf))]:
            t.audit['baixa_'+kind+'_'+k]+=int(30-1e-9<=val<=35)
            t.audit['soma2_'+kind+'_'+k]+=val**2
    assert kind=="fabrica" or u.c not in __import__('model').EXCLUDED
    if kind!="fabrica" and (t.year-1)*365+t.clock-t.last_sale.get(u.c,-1000)<=60:
        t.audit['recompras_60']+=1
    u.price=price
    u.lead=lead
    sample(u,'unica')

def install(u):
    u.installs+=1
    u.team.audit["instaladas"]+=1
    sample(u,'instalacao')

def fail(u):
    u.failed=True
    sample(u,'falha')

def sample(u,stage,weight=1):
    t=u.team
    if stage!="km" or u.distance:
        tables["unidades"].writerow([t.year,*u.identity,t.c,u.c,u.kind,u.project,u.version,stage,
            round(u.hp,3),round(u.d["confiabilidade"],4),round(u.d["durabilidade"],4),
            round(u.d["complexidade"],4),u.price,round(u.lead,4),u.repairs,u.installs,
            round(u.distance,3),";".join(str(round(v,5)) for v in u.perf.values())])
    key=t.year,t.c,u.kind,u.c,stage
    if floor104.enabled:
        fl=getattr(u,'flags',{})
        ex=fl.get('excecao') or ('nenhuma' if u.kind=='fabrica' else 'fora')
        key+=('|'.join(fl.get('piso_aplicado',())) or '-',ex,int(ex=='d54'))
    a=quality[key]
    a['peso']+=weight
    for k,v in zip(('cond','conf','dur','cx','desempenho','custo','prazo','reparos','reinstalacoes','km'),(u.hp,u.d['confiabilidade'],u.d['durabilidade'],u.d['complexidade'],sum(u.perf.values())/len(u.perf),u.price,u.lead,u.repairs,max(0,u.installs-1),u.distance)):
        a[k]+=weight*v
    for k,v in u.perf.items():a['@'+k]+=weight*v

def daily(t,level,busy,cap,stock):
    a=plant[t.year,t.c,level]
    a['dias']+=1
    a['capacidade']+=cap
    a['ocupada']+=busy
    a['pico']=max(busy,a['pico'])
    for c in t.versions:
        b=reserve[t.year,t.c,c]
        b['dias']+=1
        b['unidades']+=stock[c]
        b['meta_dias']+=stock[c]>=2

def end(t):
    weekly.close(t)
    assert t.audit["sessoes"]+sum(v for k,v in t.audit.items() if k.startswith("ausencia_m1_"))==96
    assert t.clock==365
    trade.end(t)
    for u in t.units_seen:
        if u.distance:
            sample(u,'km',u.distance)
            u.distance=0

def flush():
    for k,a in quality.items():
        def avg(key):return round(a[key]/a['peso'],6)
        tables['med02'].writerow([*k,round(a['peso'],5)]+[avg(x) for x in 'cond conf dur cx desempenho custo prazo reparos reinstalacoes km'.split()]+[';'.join(x[1:]+'='+str(avg(x)) for x in a if x.startswith('@'))])
    quality.clear()
    for name,d in [('fabrica',plant),('estoque',reserve)]:
        for k,a in d.items():tables[name].writerow([*k,*a.values()])
        d.clear()
