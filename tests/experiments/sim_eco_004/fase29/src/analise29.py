"""Diagnóstico de montagem para os braços sem mercado de componentes."""
from pathlib import Path
from hashlib import sha256
import pandas as pd
import numpy as np
import sys
root=Path('fase29')
preview='--preview' in sys.argv
out=Path('/tmp/diag29') if preview else root/'entrega/tabelas'
out.mkdir(exist_ok=True,parents=True)
def save(n,x):x.to_csv(out/(n+'.csv'),index=False,float_format='%.10g')
def digest(f):return sha256(f.read_bytes()).hexdigest()
def validate(d):
    for row in (d/'SHA256SUMS').read_text().splitlines():
        h,k=row.split()
        assert digest(d/k)==h
def ratio(x,y):return x/y if y else np.nan
full=[];blocks=[];samples=[];proof=[]
arms=['EXP-A']
for arm in arms:
    for seed in (530001,530002):
        st=arm+'/programado'
        orig=root/'dados'/arm/str(seed)
        obs=root/'observado'/arm/str(seed)
        validate(orig);validate(obs)
        for f in orig.iterdir():
            if f.name=='SHA256SUMS':continue
            assert f.read_bytes()==(obs/f.name).read_bytes()
            proof.append([arm,seed,f.name,digest(f),digest(obs/f.name)])
        x=pd.read_csv(obs/'equipe.csv')
        y=pd.read_csv(orig/'anual.csv.zst',low_memory=False).fillna(0)
        y=y.rename(columns={'year':'ano','id':'equipe','category':'categoria'})
        x=x.merge(y['seed ano categoria equipe profile gps starts sessoes projects fabrica_unidades crisis failure materials cash debt'.split()],on=['seed','ano','categoria','equipe'],validate='one_to_one')
        assert len(x)==4200
        assert x.conclusoes.eq(x.projects).all() and x.fabricadas.eq(x.fabrica_unidades).all()
        assert (x.validos_GP1<=x.total_tipos).all() and (x.validos_fim<=x.total_tipos).all()
        assert x.dupla_GP1.eq(x.carros_GP1==2).all()
        assert x.quatro.eq(x.quatro_prazo+x.quatro_teto+x.quatro_almoxarifado+x.sem_justificativa).all()
        x['arm']=arm
        x['identidade']=x.seed*100+x.equipe
        for j in ['caixa_GP1','livre_GP1','dev_GP1','fab_GP1','cash','debt']:
            x[j+'_real']=x[j]/(100*1.03**(x.ano-1))
        x['M1']=x.sessoes/96
        x['util_fab']=x.ocup_fab/x.cap_fab
        x['util_dev']=x.ocup_dev/x.cap_dev
        x['prazo_dev']=x.dias_dev/x.conclusoes
        x['prazo_fab']=x.dias_fab/x.fabricadas
        x['media_materiais']=x.mat_dia/365
        x['zero_gp']=x.gps.eq(0)
        x['sem_assoalho']=x.projeto_assoalho_GP1.eq(0)
        agg=x.groupby(['ano','categoria']).sum(numeric_only=True)
        ref=pd.read_csv(orig/'industria.csv').set_index(['year','category']).sort_index()
        assert (agg.inicios.values==ref.inicios.values).all()
        assert (agg.ocup_dev.values==ref.filter(regex='^uso_[0-6]$').sum(axis=1).values).all()
        fab=pd.read_csv(orig/'fabrica.csv.zst').groupby(['ano','divisao']).sum()
        assert (agg.ocup_fab.values==fab.ocupada.values).all()
        assert (agg.cap_fab.values==fab.capacidade.values).all()
        keep='arm seed categoria ano equipe profile abertura_validos validos_GP1 validos_fim total_tipos projeto_assoalho_GP1 projeto_assoalho_fim carros_GP1 dupla_GP1 inicios inicios_assoalho conclusoes prazo_dev fabricadas prazo_fab materiais_GP1 media_materiais caixa_GP1_real livre_GP1_real dev_GP1_real fab_GP1_real util_fab util_dev decisoes atendidas sem_projeto sem_posto prazo almoxarifado caixa teto sem_bloqueio quatro quatro_prazo quatro_almoxarifado quatro_teto com_prazo_e_teto sem_justificativa tipos_sem_inicio_no_ano sessoes gps starts crisis failure'.split()
        save(f'equipes_{arm}_{seed}',x[keep].sort_values(['ano','equipe']))
        full.append(x)
        blocks.append(pd.read_csv(obs/'bloqueios.csv').assign(arm=arm,seed=seed))
        samples.append(pd.read_csv(obs/'amostras.csv').assign(arm=arm))
x=pd.concat(full,ignore_index=True).fillna(0)
save('observacao_verificada',pd.DataFrame(proof,columns=['arm','seed','arquivo','original','observado']))
save('bloqueios_tipo',pd.concat(blocks).fillna(0))
save('casos_recusa',pd.concat(samples))
def summary(keys):
    rows=[]
    for key,a in x.groupby(keys):
        r=dict(zip(keys,key))
        for col in 'dupla_GP1 carros_GP1 inicios conclusoes inicios_assoalho fabricadas decisoes atendidas sem_projeto sem_posto prazo almoxarifado caixa teto sem_bloqueio quatro quatro_prazo quatro_almoxarifado quatro_teto com_prazo_e_teto sem_justificativa tipos_sem_inicio_no_ano zero_gp sem_assoalho'.split():r[col]=a[col].sum()
        for col in 'gps M1 abertura_validos validos_GP1 validos_fim materiais_GP1 media_materiais caixa_GP1_real livre_GP1_real dev_GP1_real fab_GP1_real'.split():r[col]=a[col].mean()
        r['prazo_dev']=ratio(a.dias_dev.sum(),a.conclusoes.sum())
        r['prazo_fab']=ratio(a.dias_fab.sum(),a.fabricadas.sum())
        r['util_fab']=ratio(a.ocup_fab.sum(),a.cap_fab.sum())
        r['util_dev']=ratio(a.ocup_dev.sum(),a.cap_dev.sum())
        r['n']=len(a)
        r['identidades']=a.identidade.nunique()
        r['sem_dev_GP1']=(a.dev_GP1_real<=0).sum()
        r['sem_fab_GP1']=(a.fab_GP1_real<=0).sum()
        for k in ['quatro','com_prazo_e_teto','sem_justificativa','tipos_sem_inicio_no_ano']:
            r['ids_'+k]=a[a[k]>0].identidade.nunique()
            r['anos_'+k]=(a[k]>0).sum()
        rows.append(r)
    return pd.DataFrame(rows)
save('industria_ano',summary(['arm','categoria','ano']))
save('industria_semente',summary(['arm','seed','categoria']))
save('industria_divisao',summary(['arm','categoria']))
save('industria_geral',summary(['arm']))
save('montagem_inicial',summary(['arm','seed','categoria','ano']).query('ano==1'))
a=x.groupby(['arm','categoria','projeto_assoalho_GP1']).agg(equipes_ano=('gps','size'),media_gp=('gps','mean'),zero_gp=('zero_gp','sum'),M1=('M1','mean'),dupla_GP1=('dupla_GP1','sum'),projetos=('conclusoes','sum')).reset_index()
save('assoalho_GP1',a)
print('Observações validadas',len(x))
