from pathlib import Path
import sys
import numpy as np
import pandas as pd

root=Path(__file__).resolve().parent
old=root.parent/'sim_eco_005'
labels=['crise financeira','insolvência','falta de peça ou carro','falta de piloto','regra de inscrição','outra']
cats=['B','S','G','Total']
def read(arm,seed):
    path=root/'dados'/arm/str(seed)
    src=old/'dados/Completo86'/str(seed) if arm=='86' else path
    d=pd.read_csv(src/'anual.csv.zst',low_memory=False).sort_values(['year','id'])
    assert len(d)==4200 and not d.duplicated(['year','id']).any()
    assert d.seed.eq(seed).all() and d.groupby('year').size().eq(42).all()
    p=np.fromfile(path/'presenca.bin',dtype=np.uint8).reshape(4200,24)
    assert p.max()<=4 and np.array_equal((p==4).sum(axis=1),d.gps)
    missing=pd.read_csv(path/'ausencias.csv.zst')
    assert len(missing)==403200-p.sum() and missing.causa.isin(labels).all()
    assert not missing.duplicated(['ano','equipe','gp','sessao']).any()
    ix=(missing.ano-1)*42+missing.equipe
    assert np.array_equal(d.category.to_numpy()[ix],missing.divisao)
    assert (missing.sessao.map(dict(TL1=0,TL2=1,Q=2,GP=3))>=p[ix,missing.gp-1]).all()
    rep=pd.read_csv(src/'reputacao.csv.zst')
    assert len(rep)==1500 and rep.fim.between(0,100).all() and (rep.fim-rep.inicio).abs().max()<=5.00000001
    final=rep.query('ano==100').fim
    assert len(final)==15
    units=d.reindex(columns=[x+'_unidades' for x in ['fabrica','normal','expresso','usada','emergencia']],fill_value=0).sum(axis=1)
    assert rep.vendas.sum()==units.sum()-d.fabrica_unidades.sum()
    rates=d.groupby('year').failure.mean()
    d['sessoes']=p.sum(axis=1)
    d['obtidas']=units
    w=dict(braco=arm,semente=seed,M1=p.sum()/403200,M2=d.fabrica_unidades.sum()/units.sum(),
           M3_pico=rates.max(),M3_media=rates.mean(),passou_M3=int(rates.max()<.10),
           anos_fora=(rates>=.10).sum(),crises=d.crisis.sum(),insolvencias=d.failure.sum(),
           ausencias=len(missing),zero=final.eq(0).sum(),cem=final.eq(100).sum(),reputacao=final.mean())
    if arm=='86':
        prior=pd.read_csv(old/'rodada86/tabelas/mundos.csv').set_index('semente').loc[seed]
        for k in ['M1','M2','M3_pico','crises','insolvencias']:
            assert abs(prior[k]-w[k])<1e-9
    return w,d,missing,rep

def cause_table(d,m):
    for cat in cats:
        s=m if cat=='Total' else m[m.divisao==cat]
        exposure=96*(len(d) if cat=='Total' else d.category.eq(cat).sum())
        for c in labels:
            n=s.causa.eq(c).sum()
            yield dict(divisao=cat,causa=c,ausencias=n,total_ausencias=len(s),
                       parcela=n/len(s) if len(s) else 0,sessoes_possiveis=exposure,
                       M1=1-len(s)/exposure)

def partial(arm,first):
    rows=[read(arm,530000+i) for i in [first,first+1]]
    count=(first-1)*2+(2 if arm=='86' else 4)
    print(f'### PROVISÓRIO · SIM-ECO-006 · {count}/16 mundos · Completo {arm}.1\n')
    print('| Semente | M1 | M2 | M3 pico | Crises | Insolvências | R=0 | R=100 |')
    print('|---|---:|---:|---:|---:|---:|---:|---:|')
    for w,*_ in rows:
        print('| {semente} | {M1:.3%} | {M2:.3%} | {M3_pico:.3%} | {crises} | {insolvencias} | {zero} | {cem} |'.format(**w))
    m=pd.concat([row[2] for row in rows])
    print(f'\n{len(m)} ausências de sessão de equipe no par. Distribuição provisória por causa imediata\n')
    for c in labels:
        print(f'- {c} — {m.causa.eq(c).mean():.2%}')
    if arm=='86':
        print('\nReconstrução idêntica ao #102 em arquivos históricos e presença. Não aumenta a amostra original.')
    else:
        ref=pd.read_csv(old/'rodada86/tabelas/mundos.csv').set_index('semente')
        x=pd.DataFrame([row[0] for row in rows]).set_index('semente')
        delta=x[['M1','M2','crises','insolvencias']]-ref.loc[x.index,['M1','M2','crises','insolvencias']]
        print(f'\n87.1 menos 86.1, mesmas sementes. Médias M1 {100*delta.M1.mean():+.3f} p.p. e M2 {100*delta.M2.mean():+.3f} p.p. Totais de crises {delta.crises.sum():+} e insolvências {delta.insolvencias.sum():+}.')
    print('\nO portão de duas sementes não entra nos 16 mundos. Crise financeira inclui caixa insuficiente sem insolvência registrada no ano. Teto de gastos entra em outra.')
if __name__=='__main__':
    partial(sys.argv[1],int(sys.argv[2]))
