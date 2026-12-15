"""D191–192. Registro incremental com ordem local e checkpoint de fim de temporada."""
from pathlib import Path
import json,pickle,hashlib,io
import zstandard as z
import materiais30
import numpy as np

class Diario:
    def __init__(self,destino,seed):
        self.seq=0
        self.seed=seed
        self.f=Path(destino).open('xb')
        self.z=z.ZstdCompressor(level=6).stream_writer(self.f,closefd=False)
    def gravar(self,t,evento,*valores):
        self.seq+=1
        linha=[self.seed,self.seq,t.year,getattr(t,'clock',0),t.id,t.c,evento,*valores]
        self.z.write((json.dumps(linha,allow_nan=False,separators=(',',':'),default=numero)+'\n').encode())
    def fechar(self):
        self.z.close()
        self.f.close()

def numero(v):
    if isinstance(v,np.generic):return v.item()
    raise TypeError(type(v))

def ler(arquivo):
    with z.open(arquivo,'rt') as f:
        for n,line in enumerate(f,1):
            item=json.loads(line)
            if item[1]!=n:raise ValueError('Sequência inválida')
            yield item

def emitir(t,tipo,*valores):
    diario=getattr(getattr(t,'observer',None),'diario',None)
    if diario:diario.gravar(t,tipo,*valores)

def checkpoint(path,teams,market,ano):
    obs=[t.observer for t in teams]
    try:
        for t in teams:t.observer=None
        raw=pickle.dumps((ano,teams,market,materiais30.owners),protocol=5)
    finally:
        for t,o in zip(teams,obs):t.observer=o
    b=z.ZstdCompressor(level=9).compress(raw)
    with Path(path).open('xb') as f:f.write(b)
    return hashlib.sha256(b).hexdigest()

def carregar_local(path,sha):
    """Somente checkpoint local confiável, com digest externo verificado."""
    b=Path(path).read_bytes()
    if hashlib.sha256(b).hexdigest()!=sha:raise ValueError('Integridade')
    return pickle.loads(z.ZstdDecompressor().decompress(b))
