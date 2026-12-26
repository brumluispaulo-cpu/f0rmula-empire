"""D137–143 e D177–193. Unidade física e histórico independentes da seleção da IA."""
from dataclasses import dataclass,field
from hashlib import sha256
from math import ceil,expm1,exp,fsum
from random import Random
import industria30 as rev
import model
PRECOS=(8000,12000,18000,28000,45000)
FAIXAS=rev.INTERVALS[:2]+(
    ((1,7),(3,12),(1,5),(-2,6)),
    ((4,12),(8,20),(3,9),(0,10)),
    ((7,18),(15,30),(5,14),(3,15)))

def conferir(mix):
    if len(mix)!=5 or any(type(n)!=int or n<0 for n in mix) or not sum(mix):raise ValueError(mix)

def custo(mix,estoque,fab=0,primeira=False):
    conferir(mix)
    if len(estoque)!=5 or min(estoque)<0:raise ValueError(estoque)
    taxa=0 if primeira else fab
    total=taxa+sum(n*p for n,p in zip(mix,PRECOS))
    compra=tuple(max(n-e,0) for n,e in zip(mix,estoque))
    return total,taxa+sum(n*p for n,p in zip(compra,PRECOS)),compra

def faixas(mix):
    conferir(mix)
    return [tuple(fsum(n*z[j][i] for n,z in zip(mix,FAIXAS))/sum(mix) for i in (0,1)) for j in range(4)]

def km_util(segmentos):
    """Trechos sucessivos (km, risco por km), até o menor limite físico ou de uso."""
    sobrevive=1
    total=0
    for dist,h in segmentos:
        if min(dist,h)<0:raise ValueError()
        total+=sobrevive*(-expm1(-dist*h)/h if h else dist)
        sobrevive*=exp(-dist*h)
    return total

def precisao(turnos):
    tempos=[]
    for uid,inicio,fim,p in turnos:
        if fim<=inicio or not 0<=p<=100:raise ValueError(uid)
        tempos.append((fim-inicio,p))
    if not tempos:raise ValueError('Sem tempo técnico efetivo')
    return fsum(d*p for d,p in tempos)/fsum(d for d,p in tempos)

def atributos(base,limites,mix,adaptado,turnos,rng):
    m=rev.target(precisao(turnos))
    bounds=faixas(mix)
    valores=base.copy()
    piso=25 if adaptado else 40
    for k,j in zip(['confiabilidade','durabilidade','complexidade',*limites],[0,1,3]+[2]*len(limites)):
        u=rng.beta(2*m,2*(1-m))
        lo,hi=bounds[j]
        delta=lo+(hi-lo)*(1-u if j==3 else u)
        if j==2:
            z=limites[k]
            a,b=z['min'],z['max']
            x=100*((base[k]-a) if z['sentido']=='+' else (b-base[k]))/(b-a)
            y=model.clip(x+delta,piso,100)/100
            valores[k]=a+y*(b-a) if z['sentido']=='+' else b-y*(b-a)
        else:valores[k]=model.clip(base[k]+delta,0 if j==3 else piso,100)
    valores['condicao']=100
    return valores

@dataclass
class Ordem:
    uid:str
    versao:str
    mix:tuple
    primeira:bool
    pronto_dev:float
    prazo_fab:float
    inicio:float|None=None
    fim:float|None=None
    entregue:bool=False
    turnos:list=field(default_factory=list)
    def iniciar(self,dia,livre,empenhos,consumo):
        if self.inicio is not None:raise ValueError('Ordem em produção')
        if dia<self.pronto_dev or not livre:return False
        conferir(self.mix)
        if empenhos.get(self.uid)!=self.mix:raise ValueError('Empenho insuficiente')
        if len(consumo)!=5 or self.prazo_fab<=0:raise ValueError()
        empenhos.pop(self.uid)
        for k,n in enumerate(self.mix):consumo[k]+=n
        self.inicio=dia
        self.fim=dia+self.prazo_fab*(.5 if self.primeira else 1)
        return True
    def concluir(self,dia,base,limites,adaptado,rng):
        if self.entregue:raise ValueError('Unidade já entregue')
        if self.fim is None or dia<ceil(self.fim):return None
        ocupacao={}
        for uid,a,b,p in sorted(self.turnos,key=lambda t:t[1]):
            if a<ocupacao.get(uid,self.inicio) or b>self.fim:raise ValueError(uid)
            ocupacao[uid]=b
        v=atributos(base,limites,self.mix,adaptado,self.turnos,rng)
        self.entregue=True
        return self.uid,self.versao,v

def transicao(seed,equipe,tipo,ciclo,antigas,novas,limites_antes,limites_depois):
    """Apenas versões elegíveis salvas. Mesmo sorteio independentemente da ordem de leitura."""
    if max(len(novas),len(antigas))>5:raise ValueError('Biblioteca excedida')
    ids=sorted(antigas)
    if novas:return 'novo salvo',ids,None,dict(novas)
    if not ids:return 'lacuna',[],None,{}
    chave=f'{seed}/{equipe}/{tipo}/{ciclo}/D193'
    k=Random(sha256(chave.encode()).digest()).choice(ids)
    v=model.adapted_version(antigas[k],limites_antes,limites_depois)
    return 'adaptado',ids,k,{chave:v}

def decisao(salvos,historico,uid,versao,acao,alvo=None):
    if uid in historico or uid in salvos:raise ValueError('ID repetido')
    if acao=='salvar':
        if len(salvos)>=5 or alvo is not None:raise ValueError('Sem vaga ou alvo indevido')
    elif acao=='sobrescrever':
        if alvo not in salvos:raise ValueError('Versão ausente')
        del salvos[alvo]
    elif acao!='descartar' or alvo is not None:raise ValueError(acao)
    historico[uid]=(versao.copy(),acao,alvo)
    if acao!='descartar':salvos[uid]=versao.copy()

def media_limitada(base,faixa,precisao_tecnica,piso,inverter=False):
    """D180. E[clip(base+L+(H-L)*X,piso,100)] por beta incompleta."""
    from scipy.special import betainc
    m=rev.target(precisao_tecnica,inverter)
    a,b=2*m,2*(1-m)
    l,h=faixa
    if h<l:raise ValueError(faixa)
    if h==l:return model.clip(base+l,piso,100)
    def excesso(limite):
        t=model.clip((limite-base-l)/(h-l),0.,1.)
        return (base+l-limite)*(1-betainc(a,b,t))+(h-l)*m*(1-betainc(a+1,b,t))
    return piso+excesso(piso)-excesso(100)
