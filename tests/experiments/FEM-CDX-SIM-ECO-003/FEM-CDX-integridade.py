import pandas as pd
import numpy as np
import sys
from pathlib import Path
from fem_cdx import CAP,BASE,ratio
root=Path(sys.argv[1])
s=int(sys.argv[2])
pilot=pd.read_csv(sys.argv[3])
fees=[
[[500,750,1000,1250,1500],[750,1125,1500,1875,2250],[1000,1500,2000,2500,3000]],
[[300,375,450,525,600],[400,487.5,575,662.5,750],[450,550,650,750,850]],
[[100,150,200,250,300],[125,193.75,262.5,331.25,400],[150,225,300,400,500]]]
for year,d in enumerate(pd.read_csv(root/f'FEM-CDX-S{s}.csv.gz',chunksize=5376),1):
    pd.testing.assert_frame_equal(d.iloc[:84].reset_index(drop=True),pilot[pilot.season==year].reset_index(drop=True),
                                  check_exact=True)
    t=d.tier.to_numpy()-1
    assert (d.cap==np.floor(CAP[t]*1.03**(year-1)+.5)).all()
    assert (d.opening_equity==ratio(CAP[t],20+5*d['size'])*(s>=3)*(year==1)).all()
    assert d.driver_age.between(18,150).all()
    assert d.driver_speed.between(0,100).all() and d.engineer.between(0,100).all()
    assert d.driver_contract.between(1,5).all() and d.staff_contract.between(1,5).all()
    assert (d.tech_gain>=0).all()
    for k,level,table in zip(['marketing','logistics','fuel'],['marketing_level','logistics_company','fuel_company'],fees):
        rates=np.array(table)[t if s>=2 else 2,d[level]-1]
        assert (d[k]==24*np.floor(d.cap*rates/240000+.5)).all()
    if year==1:
        profile=np.minimum(2,np.choose(d.policy,[0,1,3,2])+(d['size']==2))
        x=ratio(BASE[profile,t],np.choose(t,[80,70,60]) if s==4 else 60)
        assert (ratio(x,d.investor_reducer_pct)==d.investor).all()
        for tier in [1,2,3]:
            for size in [0,1,2]:
                a=d[(d.tier==tier)&(d['size']==size)]
                print(s,tier,size,a.investor_reducer_pct.mean(),a.investor.mean()/1e8)
assert year==100
print('OK S',s,'537600 registros, replay exato de 8400 linhas')
