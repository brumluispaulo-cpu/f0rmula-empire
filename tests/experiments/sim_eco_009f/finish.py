from diagnosis import *

def main():
    OUT.mkdir(exist_ok=True)
    checks=[]
    parts=[pd.read_pickle(ROOT/'dados/referencias.pkl')]
    totals=[]
    for label,path in [('F',ROOT),('P36',ROOT/'36'),('RES',ROOT/'25'),('R125',ROOT/'125'),('LATE',ROOT/'181')]:
      for seed in seeds:
        folder=path/'dados/SEL'/str(seed)
        row=report.measure(folder)
        row['braco']=label
        totals.append(row)
        parts.append(collect(folder,label,seed))
        for f in sorted(folder.iterdir()):
            checks.append(hashlib.sha256(f.read_bytes()).hexdigest()+'  '+str(f.relative_to(ROOT)))
    all_data=pd.concat(parts)
    audit=all_data.groupby(['braco','seed']).agg(insolvencias=('failure','sum'),
                  M1_vaga=('M1_vaga','mean'),M1_equipe=('M1_equipe','mean')).sort_index()
    worlds=pd.concat([pd.read_csv(E/'tabelas/mundos.csv'),pd.DataFrame(totals)])
    assert len(worlds)==64
    expected=worlds.set_index(['braco','semente']).sort_index()[audit.columns]
    assert np.allclose(audit.values,expected.values,atol=1e-10,rtol=0)
    assert all_data.query("category!='S'").vetos.sum()==0
    assert all_data.query("braco=='F'").groupby('seed').vetos.sum().min()>0
    assert all_data.query("braco=='RES'").groupby('seed').vetos.sum().min()>0
    assert all_data.query("braco=='R125'").groupby('seed').vetos.sum().min()>0
    assert all_data.query("braco=='LATE'").groupby('seed').vetos.sum().min()>0
    summarize(all_data)
    report.base.ARMS=base+['F','P36','RES','R125','LATE']
    write(report.base.aggregate(worlds).reset_index(),'resumo')
    write(worlds,'globais')
    m=pd.read_csv(OUT/'mundos.csv').set_index(['braco','seed','category'])
    diff=pd.concat([m.loc[k]-m.loc['SEL'] for k in ['F','P36','RES','R125','LATE']],keys=['F','P36','RES','R125','LATE'],names=['braco'])
    write(diff.reset_index(),'pares_contra_SEL')
    (OUT/'SHA256SUMS').write_text('\n'.join(checks)+'\n')
    print(diff.groupby(['braco','category']).insolvencias.agg(['min','max','sum']))
if __name__=='__main__':
    main()
