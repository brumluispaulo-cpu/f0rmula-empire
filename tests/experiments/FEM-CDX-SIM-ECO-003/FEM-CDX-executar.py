from fem_cdx import *
import sys,time,gzip
scenario=int(sys.argv[1])
n=int(sys.argv[2])
assert n in (2,128)
w=World(list(range(530001,530001+n)),scenario)
t=time.time()
with gzip.GzipFile(sys.argv[3],'wb',compresslevel=4,mtime=0) as out:
    for y,d in enumerate(w.simulate(100),1):
        assert len(d)==42*n
        d.to_csv(out,index=False,header=y==1)
        if y==1 or y%10==0:
            print(scenario,n,y,round(time.time()-t,2),flush=True)
