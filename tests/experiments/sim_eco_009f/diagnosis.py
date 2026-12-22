"""009F. Decomposição de insolvências e exposição por categoria."""
from pathlib import Path
import pandas as pd
import numpy as np
import sys,hashlib,zstandard

ROOT=Path(__file__).resolve().parent
OUT=ROOT/'tabelas'
E=ROOT.parent/'sim_eco_009e'
sys.path.insert(0,str(ROOT.parent/'sim_eco_009d'))
import report
seeds=range(530101,530109)
base=['A0','FIX','SEL']
def write(d,key):
    d.to_csv(OUT/(key+'.csv'),index=False,float_format='%.12g')

def curve(folder):
    # A primeira previsão observada em cada ano, antes dos resultados esportivos.
    start={}
    with zstandard.open(folder/'curva.tsv.zst','rt') as f:
        for line in f:
            yr,i,day,month,net,tires,low,band,_=line.split('\t',8)
            r=start.setdefault((int(yr),int(i)),[int(day),int(net),int(low),366])
            if int(low)<0:
                r[3]=min(r[3],int(day))
    return pd.DataFrame([(y,i,*r) for (y,i),r in start.items()],columns=['year','id','dia','net','low','primeiro_deficit'])

def collect(folder,arm,seed):
    a=pd.read_csv(folder/'anual.csv.zst',low_memory=False).fillna(0).sort_values(['id','year']).copy()
    assert set(a.seed)=={seed} and len(a)==4200 and not a.duplicated(['year','id']).any()
    a['origem']=a.groupby('id').category.shift().fillna('inicial')
    a['herdada']=a.groupby('id').multas_futuras89.shift().fillna(0)
    a['multa_anterior']=a.herdada>0
    a['redutor']=a.reducer<100
    a['folha']=a.filter(regex='^D_(engenheiro|tecnico|mecanico|comercial|administrativo|desenvolvimento|piloto)').sum(axis=1)
    a['curto']=a.get('preventivo_12',0)
    a['longo']=a.get('preventivo_36',0)
    if arm=='P36':
        assert a.query("category=='S'").curto.sum()==0
    a['parcelas']=a.D_principal+a.D_juros
    a['fixos']=a.folha+a.D_academia+a.D_manutencao+a.parcelas
    a['rec']=a.R_investidor+a.R_assinatura+a.R_tv
    assert a.rec.min()>0
    for key in ['opening','folha','D_manutencao','parcelas','fixos','D_multas','loans','D_contratacoes','D_juros','debt','curto','longo','herdada']:
        a[key+'_pct']=100*a[key]/a.rec
    a['pressao']=a.fixos+a.D_multas>a.rec+a.opening
    a['braco']=arm
    a['vetos']=a.get('vetos009f',0)+a.get('bloqueios009f',0)
    triggers=a.filter(regex='^gatilho_')
    assert triggers.sum(axis=1).max()<=1
    a['gatilho']=triggers.idxmax(axis=1).str[8:].where(triggers.sum(axis=1)>0,'sem_registro')
    if arm!='A0':
        a=a.merge(curve(folder),on=['year','id'],validate='1:1',how='left')
        assert a.low.notna().all()
        assert a.dia.eq(0).all()
        a['deficit90']=pd.cut(a.primeiro_deficit,[-1,0,90,180,365,366],labels=['abertura','1-90','91-180','181-365','nenhum']).astype(str)
    v=pd.read_csv(folder/'vagas.csv',usecols=['ano','equipe','gp','sessoes'])
    g=v.groupby(['ano','equipe','gp']).sessoes.agg(['sum','max']).groupby(level=[0,1]).sum()
    a=a.join(g,on=['year','id'],validate='1:1')
    a['M1_vaga']=a['sum']/192
    a['M1_equipe']=a['max']/96
    assert a.M1_vaga.notna().all()
    return a[['braco','seed','year','id','category','origem','failure','insolvencia88','gatilho',
              'pressao','multa_anterior','redutor','vetos','M1_vaga','M1_equipe',*([ 'dia','deficit90'] if arm!='A0' else []),
              *[k for k in a if k.endswith('_pct')]]]

def summarize(d):
    keys=['braco','category']
    cols=[k for k in d if k.endswith('_pct')]
    def metrics(keys):
        return d.groupby(keys).agg(equipes_ano=('id','size'),insolvencias=('failure','sum'),
            vetos=('vetos','sum'),M1_vaga=('M1_vaga','mean'),M1_equipe=('M1_equipe','mean'),
            **{k:(k,'mean') for k in cols}).reset_index()
    write(metrics(keys),'categorias')
    write(metrics(['seed',*keys]),'mundos')
    s=d[d.category=='S']
    for k in ['origem','pressao','deficit90','failure']:
        g=s.groupby(['braco',k])
        write(g.agg(n=('id','size'),casos=('failure','sum'),taxa=('failure','mean'),
                    **{x:(x,'mean') for x in cols}).reset_index(),'silver_'+k)
    write(s.groupby(['braco','multa_anterior','redutor']).failure.agg(['size','sum','mean']).reset_index(),'heranca')
    write(s[s.failure==1].groupby(['braco','origem']).agg(casos=('id','size'),**{x:(x,'mean') for x in cols}).reset_index(),'falhas_origem')
    write(s[s.failure==1].groupby(['braco','deficit90']).size().reset_index(name='casos'),'janela')
    write(s.groupby('braco').insolvencia88.sum().reset_index(),'logistica')
    write(s[s.failure==1].groupby(['braco','gatilho']).size().unstack(fill_value=0).reset_index(),'gatilhos')
    write(d.groupby(['braco','seed','year']).failure.sum().reset_index().query('failure>=5'),'fora_M3')
    print(metrics(keys).iloc[:,:7].to_string(index=False))
    print(s.groupby('braco').dia.agg(['min','max']))
    print(s.groupby('braco').insolvencia88.sum())

if __name__=='__main__':
    OUT.mkdir(exist_ok=True)
    rows=[]
    for arm in base:
        for seed in seeds:
            rows.append(collect(E/'dados'/arm/str(seed),arm,seed))
    pd.concat(rows).to_pickle(ROOT/'dados/referencias.pkl')
    summarize(pd.concat(rows))
