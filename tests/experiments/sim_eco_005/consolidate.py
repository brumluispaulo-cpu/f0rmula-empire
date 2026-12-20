"""Validar todas as chaves, reconciliar aquisições e produzir séries anuais e pareadas."""
from pathlib import Path
import os,sys,subprocess,csv,zstandard
import pandas as pd
import numpy as np
from report import measure, root

os.chdir(root.parent/'sim_eco_004')
sys.path.insert(0,str(Path.cwd()))
import analyze
from verify import validate
from financial import project
rerun=sys.argv[1:]==['--86']
assert rerun or len(sys.argv)==1
dest_root=root/'rodada86' if rerun else root
out=dest_root/'tabelas'
out.mkdir(exist_ok=True)
analyze.OUT=out
arms=['Completo86'] if rerun else ['Base','Industria','Completo']
annual=[]
worlds=[]
ratings=[]
health=[]
manifests=[]
for arm in arms:
    assert (root/'logs'/f'{arm}.gate').read_text().startswith('PASSOU')
    for n in range(1,9):
        seed=530000+n
        folder=root/'dados'/('F123' if arm=='Base' else arm)/str(seed)
        subprocess.run(['sha256sum','--quiet','-c','SHA256SUMS'],cwd=folder,check=True)
        manifests.extend(f"{line[:64]}  {folder.relative_to(root)}/{line[66:]}" for line in (folder/'SHA256SUMS').read_text().splitlines())
        d=pd.read_csv(folder/'anual.csv.zst',low_memory=False).fillna(0)
        validate(d)
        dest=out/'financeiro'/arm
        dest.mkdir(exist_ok=True,parents=True)
        with zstandard.open(dest/f'{seed}.csv.zst','wt',newline='') as f:
            writer=None
            for record in pd.read_csv(folder/'anual.csv.zst',dtype=str).to_dict('records'):
                item=project(record)
                if writer is None:
                    writer=csv.DictWriter(f,item.keys(),lineterminator='\n')
                    writer.writeheader()
                writer.writerow(item)
        assert d.seed.eq(seed).all() and d.arm.eq('A0').all()
        h=d['arm seed year category id age0 cohort points rank profile crisis early ever_crisis gps gold new_people high staff drivers'.split()].copy()
        h.arm=arm
        health.append(h)
        sessions=np.fromfile(root/'observacao'/arm/f'{seed}.bin',dtype='uint8').reshape(100,42,24)
        d=d.sort_values(['year','id'])
        assert np.array_equal((sessions==4).sum(axis=2).ravel(),d.gps)
        d['sessoes']=sessions.sum(axis=2).ravel()
        d['obtidas']=d.reindex(columns=[x+'_unidades' for x in ['fabrica','normal','expresso','usada','emergencia']],fill_value=0).sum(axis=1)
        w=measure(arm,n)
        assert d.obtidas.sum()==w['obtidas'] and d.fabrica_unidades.sum()==w['fabricadas']
        keys='crisis failure gps sessoes fabrica_unidades obtidas fila_entradas fila_inicios fila_dias espera_posto espera_inicios sem_posto fila_cancelada excedente_dias revenda_lucro revenda_casos revenda_testes vendas_crise'.split()
        keys.extend(k for k in d if k.startswith('falta_'))
        d['sem_largada']=d.gps.eq(0).astype(int)
        keys.extend(['sem_largada','starts'])
        a=d.groupby('year')[[k for k in keys if k in d]].sum().reset_index()
        assert (a.filter(regex='^falta_').sum(axis=1)+a.starts==42*48).all()
        a['M1']=a.sessoes/(42*96)
        a['M2']=a.fabrica_unidades/a.obtidas
        a['M3']=a.failure/42
        annual.append(a.assign(braco=arm,semente=seed))
        w.update(anos_M3_fora=int((a.M3>=.1).sum()),M3_media=d.failure.mean(),GP=d.gps.mean(),
                 passou_M1=w['M1']>=.99,passou_M2=w['M2']>=.5,passou_M3=w['M3_pico']<.10)
        if arm!='Base':
            w['espera_media']=w['espera_inicios']/w['fila_inicios'] if w['fila_inicios'] else None
        if arm in ('Completo','Completo86'):
            r=pd.read_csv(folder/'reputacao.csv.zst')
            assert len(r)==1500 and r.fim.between(0,100).all() and (r.fim-r.inicio).abs().max()<=5
            assert r.vendas.sum()==w['revenda_testes']==w['obtidas']-w['fabricadas']
            if rerun:
                prior=pd.read_csv(root/'dados/Completo'/str(seed)/'reputacao.csv.zst')
                cols=['divisao','fabricante','inicio']
                assert r.loc[r.ano==1,cols].equals(prior.loc[prior.ano==1,cols])
                for _,g in r.groupby(['divisao','fabricante']):
                    assert list(g.inicio)[1:]==list(g.fim)[:-1]
            ratings.append(r.assign(semente=seed))
        worlds.append(w)
def save(df,name):
    df.to_csv(out/(name+'.csv'),index=False,float_format='%.10g')
data=pd.concat(health,ignore_index=True)
analyze.health(data,analyze.championships(data))
w=pd.DataFrame(worlds)
save(w,'mundos')
save(pd.concat(annual),'anual')
save(pd.concat(ratings),'reputacao')
save(w.drop(columns='semente').groupby('braco').mean().reset_index(),'medias')
delta=[]
comparisons=[('Industria','Base'),('Completo','Base'),('Completo','Industria')]
if rerun:
    previous=pd.read_csv(root/'tabelas/mundos.csv')
    assert len(previous)==24 and not previous.duplicated(['braco','semente']).any()
    w=pd.concat([previous,w],ignore_index=True)
    comparisons=[('Completo86',b) for b in ['Base','Industria','Completo']]
for a,b in comparisons:
    def subset(arm):
        return w[w.braco==arm].set_index('semente')['M1 M2 M3_pico M3_media crises insolvencias GP'.split()]
    delta.append((subset(a)-subset(b)).reset_index().assign(braco=a,referencia=b))
save(pd.concat(delta),'pareado')
(dest_root/'dados.sha256').write_text('\n'.join(manifests)+'\n')
