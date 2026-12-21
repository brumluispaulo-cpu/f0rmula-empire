"""Validação e agregação sem imputar vagas ao histórico."""
from pathlib import Path
from fractions import Fraction
import hashlib
import sys
import pandas as pd
import numpy as np

base=Path(sys.argv[1])/'tests/experiments/sim_eco_008/tabelas'
out=Path('tabelas')
out.mkdir(exist_ok=True)
def reference(name):
    df=pd.read_csv(base/(name+'.csv'))
    return df.loc[df.braco.astype(str)=='50'].copy()

def pct(amount,n):
    return round(Fraction(int(amount)*int(n),100))

def digest(p):
    return hashlib.sha256(p.read_bytes()).hexdigest()

summary=[]
profiles=[]
causes=[]
checks=[]
fin=reference('financeiro')
for r in reference('mundos').itertuples():
    folder=base.parent/'dados/50'/str(r.semente)
    annual=folder/'anual.csv.zst'
    assert digest(annual)+'  '+annual.name in (folder/'SHA256SUMS').read_text()
    d=pd.read_csv(annual,low_memory=False).fillna(0).sort_values(['year','id'])
    team=np.fromfile(folder/'presenca.bin',dtype=np.uint8).reshape(4200,24)
    assert np.array_equal((team==4).sum(axis=1),d.gps)
    assert abs(team.mean()/4-r.M1)<1e-10
    d['M1']=team.mean(axis=1)/4
    profiles.append(d.groupby('profile').agg(M1=('M1','mean'),insolvencia=('failure','mean'),
        equipes_ano=('year','size')).reset_index().assign(braco='H',semente=r.semente))
    units=d.reindex(columns=[x+'_unidades' for x in ['fabrica','normal','expresso','usada','emergencia']],fill_value=0).sum(axis=1)
    assert abs(d.fabrica_unidades.sum()/units.sum()-r.M2)<1e-10
    f=fin[fin.semente==r.semente]
    summary.append(dict(braco='H',semente=r.semente,M1=r.M1,M2=r.M2,M3_pico=r.M3_pico,
                        fabricadas=d.fabrica_unidades.sum(),obtidas=units.sum(),
                        campeoes=d.loc[d['rank']==1,'id'].nunique(),
                        dp_pontos=d.groupby(['year','category']).points.std().mean(),
                        anos_fora=r.anos_fora,insolvencias=r.insolvencias,multa=f.gerada.sum()/f.income.sum()))
for arm in ('A0','A','C','D','E'):
    for folder in sorted((Path('dados')/arm).glob('53*')):
        seed=int(folder.name)
        d=pd.read_csv(folder/'anual.csv.zst',low_memory=False).fillna(0).sort_values(['year','id'])
        assert len(d)==4200 and not d.duplicated(['year','id']).any()
        assert (d.opening+d.income-d.expenses==d.cash).all()
        assert (d.spent<=d.cap).all()
        fines=[]
        carry={}
        for t in d.itertuples():
            gap=int(t.rank-t.meta89)
            fine=pct(t.investor,[0,5,10,20,30,40,50][max(0,min(gap,6))])
            assert t.D_multas==fine//6+carry.get(t.id,0)
            assert t.multas_futuras89==fine-fine//6
            assert t.R_bonus_investidor==pct(t.investor,max(0,min(25,-5*gap)))
            carry[t.id]=fine-fine//6
            fines.append(fine)
        seats=pd.read_csv(folder/'vagas.csv',keep_default_na=False)
        assert len(seats)==201600 and not seats.duplicated(['ano','equipe','gp','vaga']).any()
        assert (seats.sessoes.between(0,4)).all()
        assert (seats.motivo.ne('')==seats.sessoes.lt(4)).all()
        array=seats.sort_values(['ano','equipe','gp','vaga']).sessoes.to_numpy().reshape(4200,24,2)
        team=np.fromfile(folder/'presenca.bin',dtype=np.uint8).reshape(4200,24)
        assert np.array_equal(array.max(axis=2),team)
        assert np.array_equal((team==4).sum(axis=1),d.gps)
        units=d.reindex(columns=[x+'_unidades' for x in ['fabrica','normal','expresso','usada','emergencia']],fill_value=0).sum(axis=1)
        m3=d.groupby('year').failure.mean()
        summary.append(dict(braco=arm,semente=seed,M1=team.mean()/4,M1_vaga=array.mean()/4,
                            M2=d.fabrica_unidades.sum()/units.sum(),M3_pico=m3.max(),
                            anos_fora=int((m3>=.10).sum()),insolvencias=d.failure.sum(),
                            multa=sum(fines)/d.income.sum(),fabricadas=d.fabrica_unidades.sum(),obtidas=units.sum(),
                            campeoes=d.loc[d['rank']==1,'id'].nunique(),
                            dp_pontos=d.groupby(['year','category']).points.std().mean()))
        d['M1']=team.mean(axis=1)/4
        d['M1_vaga']=array.mean(axis=(1,2))/4
        profiles.append(d.groupby('profile').agg(M1=('M1','mean'),M1_vaga=('M1_vaga','mean'),
            insolvencia=('failure','mean'),equipes_ano=('year','size')).reset_index().assign(braco=arm,semente=seed))
        seats['faltas']=4-seats.sessoes
        causes.append(seats[seats.faltas>0].groupby(['estagio','motivo']).faltas.sum().reset_index().assign(braco=arm,semente=seed))
        for p in sorted(folder.iterdir()):
            checks.append(f'{digest(p)}  {p}')
for name,df in [('mundos',pd.DataFrame(summary)),('perfis',pd.concat(profiles)),('faltas',pd.concat(causes))]:
    df.to_csv(out/(name+'.csv'),index=False,float_format='%.12g')
(out/'SHA256SUMS').write_text('\n'.join(checks)+'\n')
print(pd.DataFrame(summary).groupby('braco').agg(n=('semente','size'),M1=('M1','mean'),vaga=('M1_vaga','mean'),M2=('M2','mean'),pico=('M3_pico','max'),fora=('anos_fora','sum')))
