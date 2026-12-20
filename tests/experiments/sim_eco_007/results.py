from pathlib import Path
import pandas as pd
import numpy as np
import sys
root=Path(__file__).resolve().parent
old=root.parent/'sim_eco_006'
causes=['caixa','limite de 3 GPs','insolvência','peça ou carro','piloto','outra']
parts=['fila de fabricação','estoque','cota','quebra sem reposição','componente sem projeto','custo']

def measure(arm,seed):
    path=root/'dados'/arm/str(seed)
    src=(old if arm=='87' else root)/'dados'/arm/str(seed)
    d=pd.read_csv(src/'anual.csv.zst',low_memory=False).fillna(0).sort_values(['year','id'])
    assert len(d)==4200 and not d.duplicated(['year','id']).any()
    p=np.fromfile(src/'presenca.bin',dtype=np.uint8).reshape(4200,24)
    assert np.array_equal((p==4).sum(axis=1),d.gps)
    d['sessoes']=p.sum(axis=1)
    d['obtidas']=d.reindex(columns=[x+'_unidades' for x in ['fabrica','normal','expresso','usada','emergencia']],fill_value=0).sum(axis=1)
    m=pd.read_csv(path/'faltas.csv.zst').fillna('')
    assert len(m)==403200-p.sum() and m.causa.isin(causes).all()
    assert not m.duplicated(['ano','equipe','gp','sessao']).any()
    ix=(m.ano-1)*42+m.equipe
    assert np.array_equal(d.category.to_numpy()[ix],m.divisao)
    assert (m.sessao.map(dict(TL1=0,TL2=1,Q=2,GP=3))>=p[ix,m.gp-1]).all()
    assert m[m.causa=='peça ou carro'].subcausa.isin(parts).all()
    m['tipo']=m.sessao.map(dict(TL1='treino',TL2='treino',Q='classificação',GP='corrida'))
    m['fase']=((m.gp-1)//8).map({0:'1-8',1:'9-16',2:'17-24'})
    j=pd.read_csv(path/'juros.csv.zst')
    assert len(j)==4200 and np.array_equal(j.equipe,d.id) and np.array_equal(j.ano,d.year)
    d['juros_emprestimos']=j.juros_emprestimos.to_numpy()
    reached=0
    if arm=='87':
        for k in ['atingiu88','bloqueios88','D_juros88','crise88','insolvencia88','negativo88','juros_pendentes88','faturas88']:
            d[k]=0
    else:
        l=pd.read_csv(path/'logistica.csv.zst')
        reached=l[l.pico_intervalo>=3*l.custo].equipe.nunique()
        assert len(l)==100800 and l.bloqueado.sum()==d.bloqueios88.sum()
        assert (l.distancia<=0).groupby([l.ano,l.equipe]).max().sum()==d.atingiu88.sum()
        assert not ((l.distancia<0)&(l.viajou==1)).any()
        assert (l.custo*l.viajou).sum()==d.faturado88.sum()
        assert (d.passivo_inicial88+d.faturado88+d.incorrido88==d.D_logistica+d.D_juros88+d.faturas88+d.negativo88+d.juros_pendentes88).all()
    rates=d.groupby('year').failure.mean()
    w=dict(braco=arm,semente=seed,M1=p.sum()/403200,M2=d.fabrica_unidades.sum()/d.obtidas.sum(),
        M3_pico=rates.max(),M3_media=rates.mean(),passou_M3=int(rates.max()<.10),
        anos_fora=(rates>=.10).sum(),crises=d.crisis.sum(),insolvencias=d.failure.sum(),
        ausencias=len(m),corridas=(m.tipo=='corrida').sum(),juros_emprestimos=d.juros_emprestimos.sum(),
        juros_logistica=d.D_juros88.sum(),juros_pagos=d.juros_emprestimos.sum()+d.D_juros88.sum(),
        equipes_limite=reached,equipes_no_despacho=d.groupby('id').atingiu88.max().sum(),equipes_ano_limite=d.atingiu88.sum(),
        equipes_bloqueadas=d[d.bloqueios88>0].id.nunique(),bloqueios=d.bloqueios88.sum())
    return w,d,m

if __name__=='__main__':
    arm,first=sys.argv[1:]
    first=int(first)
    count=2*(first-1)+(2 if arm=='87' else 4)
    print(f'### PROVISÓRIO · SIM-ECO-007 · {count}/16 mundos · Rodada {arm}\n')
    print('| Semente | M1 | M2 | M3 pico | Crises | Insolvências | Juros pagos (US$) | Equipes no limite |')
    print('|---|---:|---:|---:|---:|---:|---:|---:|')
    rows=[measure(arm,530000+i) for i in (first,first+1)]
    for w,d,m in rows:
        print('| {semente} | {M1:.3%} | {M2:.3%} | {M3_pico:.3%} | {crises} | {insolvencias} | {usd:,.2f} | {equipes_limite} |'.format(usd=w['juros_pagos']/100,**w))
    g=pd.concat([x[2] for x in rows])
    race=g[g.tipo=='corrida']
    print(f'\n{len(g)} sessões ausentes, incluindo {len(race)} corridas. Faltas em corridas por causa imediata\n')
    for c in causes: print(f'- {c} — {race.causa.eq(c).sum()} ({race.causa.eq(c).mean():.2%})')
    if arm=='87':
        print('\nControle conferido byte a byte contra o #105. O limite não existe neste braço.')
    else:
        a=pd.DataFrame([w for w,_,_ in rows])
        b=pd.read_csv(old/'tabelas/mundos.csv')
        b=b[(b.braco==87)&b.semente.isin(a.semente)]
        assert len(b)==2
        print(f'\n88 menos 87.1 nas mesmas sementes. M1 {100*(a.M1.mean()-b.M1.mean()):+.3f} p.p., M2 {100*(a.M2.mean()-b.M2.mean()):+.3f} p.p. Houve {a.bloqueios.sum()} viagens bloqueadas pelo limite.')
    print('\nJuros nominais acumulados em 100 anos, incluindo empréstimos. Repetições excluídas.')
