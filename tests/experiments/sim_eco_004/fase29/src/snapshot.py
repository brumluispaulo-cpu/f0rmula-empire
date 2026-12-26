"""Projeção canônica do estado e referências, sem alterar a simulação."""
import json,numpy as np,zstandard as z
def measure(teams,market):
    omit={id(getattr(t,k)) for t in teams for k in ('observer','catalog','units_seen','real_grid','error_grid','types')}
    ids={}
    def norm(x):
        if id(x) in omit:return '@regeneravel'
        if isinstance(x,(str,int,float,bool,type(None))):return x
        if isinstance(x,np.generic):return x.item()
        if isinstance(x,np.ndarray):return x.tolist()
        if isinstance(x,np.random.Generator):return norm(x.bit_generator.state)
        if isinstance(x,(set,frozenset)):return [norm(i) for i in sorted(x,key=lambda a:repr(getattr(a,'identity',a)))]
        if isinstance(x,(list,tuple)):return [norm(i) for i in x]
        if isinstance(x,dict):return {repr(k):norm(x[k]) for k in sorted(x,key=repr)}
        if id(x) in ids:return {'ref':ids[id(x)]}
        ids[id(x)]=len(ids)
        state=vars(x) if hasattr(x,'__dict__') else {k:getattr(x,k) for k in x.__slots__}
        return [type(x).__name__,ids[id(x)],norm(state)]
    raw=json.dumps(norm((teams,market)),ensure_ascii=False,separators=(',',':')).encode()
    return len(raw),len(z.ZstdCompressor(level=3).compress(raw))
