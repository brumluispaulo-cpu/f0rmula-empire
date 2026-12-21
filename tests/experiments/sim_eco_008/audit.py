"""Auditoria independente por equipe-ano e par de sementes."""
from partial import read,here,r
import pandas as pd
import numpy as np
from fractions import Fraction
from functools import lru_cache
import sys
out=here/'tabelas'
out.mkdir(exist_ok=True)
@lru_cache(None)
def price(value,year):
    return round(value*Fraction(103,100)**(year-1))
def pct(value,n):
    return round(Fraction(int(value)*n,100))

def audit(d,arm):
    seen={}
    rows=[]
    for t in d.itertuples():
        y=t.year
        j='BSG'.index(t.category)
        old=seen.get(t.id)
        alternate=0
        new=not old or old[0]!=t.category or old[1]!=t.investor
        if arm!='88':
            assert bool(t.novo89)==(not old or old[0]!=t.category or old[5]==0)
            if t.novo89:
                free=t.livre89-(min(t.livre89,t.capital89) if t.primeiro89 else 0)
                rate=next((v for k,v in zip([25,50,100,150,200],[100,90,75,50,25]) if free*100<=k*t.normal89),10)
                assert rate==t.reducer
                alt=next((v for k,v in zip([25,50,100,150,200],[100,90,75,50,25]) if (free-t.neg89)*100<=k*t.normal89),10)
                alternate=int(rate!=alt)
                rng=np.random.default_rng(np.random.SeedSequence(t.seed,spawn_key=(y,5,t.id)))
                grade=int(rng.integers(3+int(t.rep89>=30)+int(t.rep89>=50)))
                assert t.prazo89==int(rng.integers(1,6))-1
                new=True
            else:
                assert not new and old[5]-1==t.prazo89
            assert t.rescisao89+t.rival89+t.academia89==t.D_contratacoes
        if new:
            valid=[k for k in range(5) if price((8,21,48)[j]*(2+k)*500000*int(t.reducer),y)==t.investor]
            assert len(valid)==1,(t.seed,y,t.id,t.investor)
            if arm!='88':assert valid==[grade]
            target=((12,11,9),(9,8,7),(6,5,5),(3,3,2),(1,1,1))[valid[0]][j]
        else:target=old[2]
        if arm!='88':assert t.meta89==target
        assert t.R_investidor==t.investor
        gap=t.rank-target
        bonus=pct(t.investor,max(0,min(25,-gap*5)))
        fine=pct(t.investor,[0,5,10,20,30,40,50,60,65][max(0,min(8,gap))])
        excess=fine-pct(t.investor,50) if gap>6 else 0
        carry=old[3] if old else 0
        assert t.D_multas==fine//6+carry and t.R_bonus_investidor==bonus
        assert t.R_tv==price(((3500000*(100+(0 if arm=='88' else int(arm)))//100,8100000,16000000)[j])*100,y)
        assert (old[4] if old else 0)+t.loans-t.D_principal==t.debt
        if arm!='88':assert fine-fine//6==t.multas_futuras89
        seen[t.id]=(t.category,t.investor,target,fine-fine//6,t.debt,getattr(t,'prazo89',0))
        rows.append((target,fine,excess,carry,alternate,int(bool(old and old[4] and t.loans))))
    return pd.DataFrame(rows,index=d.index,columns='meta gerada excedente50 herdada sensivel rolou'.split())
def save(name,x):
    x.to_csv(out/(name+'.csv'),index=False,float_format='%.17g')
def run(levels):
    worlds=[];competition=[];money=[];miss=[];credits=[];details=[]
    for arm in levels:
        for i in range(1,9):
            w,d,m=read(arm,i)
            worlds.append(w)
            seed=w['semente']
            d=d.reset_index(drop=True)
            extra='rescisao89 rival89 academia89 preventivo_89 pre_viagem_89 vencidos_89 liquidacao_89 sobreposto89 deficit89 residual89'.split()
            for c in extra:
                if c not in d:d[c]=0
            if arm!='88':
                data=here/'dados'/arm/str(seed)
                l=pd.read_csv(data/'dividas.csv.zst')
                assert l.loc[l.evento=='credito','principal'].sum()==d.loans.sum()
                assert l.loc[l.evento=='baixa','principal'].sum()==d.D_logistica.sum()
                assert l.juros.sum()==d.D_juros88.sum()
                assert l.loc[l.evento=='emissao','principal'].sum()==d.faturado88.sum()
                assert d[extra[3:7]].sum(axis=1).eq(d.loans).all()
                assert pd.read_csv(data/'destinos.csv.zst',usecols=['carro']).carro.isin([1,2]).all()
            d=d.join(audit(d,arm))
            d['propria']=d.R_tv+d.R_assinatura+d.R_gp+d.R_final
            d['divida_real']=d.debt/(1.03**(d.year-1))
            d['novo_credito']=d.loans.gt(0).astype(int)
            d['financiada']=d.debt.gt(0).astype(int)
            d['n']=1
            d['contratos']=d.D_multas
            d['teto']=d['atrasos']=d['rescisao_em_multas']=d['outras']=0
            d['acima50']=d.excedente50.gt(0).astype(int)
            d['atraso_log']=d.negativo88+d.juros_pendentes88
            d['sobe']=d.category.map(dict(B=0,S=1,G=2))
            move=d.groupby('id').sobe.shift(-1)-d.sobe
            d['promocoes']=move.eq(1)
            d['rebaixamentos']=move.eq(-1)
            assert d.promocoes.sum()==d.rebaixamentos.sum()
            fields='n income R_investidor R_bonus_investidor R_tv propria contratos teto atrasos rescisao_em_multas outras gerada herdada excedente50 acima50 sensivel D_contratacoes loans D_principal D_juros debt divida_real atraso_log rolou novo_credito financiada'.split()+extra
            agg=d.groupby(['category','year'])[fields].sum().reset_index()
            if arm=='88':agg[extra+['sensivel']]=np.nan
            money.append(agg.assign(braco=arm,semente=seed))
            detail=d['year id category rank meta investor reducer R_investidor R_bonus_investidor gerada herdada D_multas excedente50 sensivel'.split()]
            details.append(detail.assign(braco=arm,semente=seed))
            for tid,g in d.groupby('id'):
                seq=g.novo_credito
                streak=seq.groupby((seq==0).cumsum()).sum().max()
                credits.append([arm,seed,tid,seq.sum(),streak,g.rolou.sum(),g.financiada.sum(),g.loans.sum(),g.income.sum(),g.debt.mean(),g.divida_real.mean()])
            for div,g in d.groupby('category'):
                champ=g[g['rank']==1].sort_values('year').id
                rates=g.groupby('year').failure.mean()
                pts=g.groupby('year').points
                competition.append([arm,seed,div,pts.std(ddof=0).mean(),(pts.std(ddof=0)/pts.mean()).mean(),champ.nunique(),
                    int(champ.ne(champ.shift()).sum()-1),g.promocoes.sum(),g.rebaixamentos.sum(),
                    g.sessoes.sum()/(len(g)*96),g.fabrica_unidades.sum()/g.obtidas.sum(),rates.max(),g.crisis.sum(),g.failure.sum(),len(g)*24-g.gps.sum()])
            miss.append(m.groupby(['divisao','tipo','causa','detalhe']).size().reset_index(name='n').assign(braco=arm,semente=seed))
            print('OK',arm,seed,flush=True)
    a=pd.DataFrame(worlds)
    save('mundos',a)
    save('competicao',pd.DataFrame(competition,columns='braco semente divisao dp_pontos cv campeoes trocas promocoes rebaixamentos M1 M2 pico_local crises insolvencias faltas'.split()))
    save('credito',pd.DataFrame(credits,columns='braco semente equipe anos_credito sequencia anos_rolagem anos_divida emprestimos entradas divida_media divida_real_media'.split()))
    save('faltas',pd.concat(miss))
    money=pd.concat(money)
    save('financeiro',money)
    save('multas',money.groupby(['braco','category','year'])['contratos teto atrasos rescisao_em_multas outras gerada herdada excedente50 rescisao89 rival89 academia89'.split()].sum(min_count=1).reset_index())
    pd.concat(details).to_csv(out/'investidor.csv.zst',index=False)
    assert len(a)==8*len(levels)
    delta=[]
    for arm in levels[1:]:
        ref='88' if arm=='0' else '0'
        g=a.set_index('semente')
        delta.append((g[g.braco==arm].drop(columns='braco')-g[g.braco==ref].drop(columns='braco')).reset_index().assign(braco=arm,referencia=ref))
    if delta:save('pares',pd.concat(delta))
if __name__=='__main__':run(sys.argv[1:] or ['88','0','25','50'])
