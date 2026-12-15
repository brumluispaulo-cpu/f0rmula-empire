from pathlib import Path
from collections import Counter
import hashlib,subprocess,sys
import pandas as pd
sys.path.insert(0,'fase32/src')
from registro32 import ler
base=Path('fase32/brutos')
for seed in (530001,530002):
    p=base/'instrumentado/IND30'/str(seed)
    q=base/'curto/IND30'/str(seed)
    for path in [p,q]:
        subprocess.run(['sha256sum','--quiet','-c','SHA256SUMS'],cwd=path,check=True)
    files=[k for k in q.iterdir() if k.name!='SHA256SUMS']
    for k in files:assert k.read_bytes()==(p/k.name).read_bytes()
    for k,h in pd.read_csv('fase30/curto/IND30/'+str(seed)+'/originais.csv').values:
        assert hashlib.sha256((p/k).read_bytes()).hexdigest()==h
    anual=pd.read_csv(p/'anual.csv.zst').set_index('id')
    cash=anual.opening.to_dict()
    ids=set()
    total=Counter()
    for s,seq,ano,dia,equipe,c,tipo,*dados in ler(p/'diario.jsonl.zst'):
        total[tipo]+=1
        assert seed==s and ano==1
        if tipo in ('entrada','saida'):
            item,valor,antes=dados[:3]
            assert cash[equipe]==antes,(seq,equipe,antes,cash[equipe])
            cash[equipe]+=valor if tipo=='entrada' else -valor
        if tipo=='nascimento':
            uid=tuple(dados[0])
            assert uid[0]==equipe and uid not in ids
            ids.add(uid)
        if tipo=='carga':
            empresa,cap,carga=dados
            assert len(carga)<=cap and all(tuple(k) in ids for k in carga)
        if tipo=='sessao':
            gp,carro,j,antes,inicial,km,wear,hazard,temp,ag,broken,failure,depois=dados
            assert all(tuple(k) in ids for k,h in antes)
            assert len(antes)==len(depois)==len(inicial)
            assert all(0<=b<=a<=100 for (_,a),b in zip(antes,depois))
    assert cash==anual.cash.to_dict()
    assert total['nascimento']==anual.nascidas.sum()
    assert total['sessao']==anual.sessoes_carros.sum()
    print(seed,len(files),'arquivos idênticos',sum(total.values()),'eventos',dict(total),sum(f.stat().st_size for f in p.iterdir()),'bytes')
