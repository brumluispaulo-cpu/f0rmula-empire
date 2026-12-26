"""Regras matemáticas das decisões D113–D122, sem política de escolha de material."""
from dataclasses import dataclass
from math import isfinite
from statistics import fmean

ENG=(0,1,3,5,8,12,15,17,19,20,25)
PROJECTS=(0,1,1,1,3,3,3,4,4,4,5)
SPEED=(0,0,5,10,10,15,20,20,25,30,30)
TEAM=(0,.60,.75,.85,.95,1.)
PRICES=(8000,15000,25000,40000,70000)
# Classes em ordem crescente. Colunas R, D, P e C em pontos.
INTERVALS=(
    ((-8,2),(-12,2),(-5,1),(-10,0)),
    ((-3,3),(-4,4),(-2,2),(-3,3)),
    ((-1,5),(-1,7),(-1,4),(-2,6)),
    ((1,7),(2,10),(0,5),(0,10)),
    ((2,9),(5,15),(1,7),(3,15)),
)
@dataclass(frozen=True)
class Rules:
    d113:bool=False
    d114:bool=False
    d115:bool=False
    d116:bool=False
    d117:bool=False
    d118:bool=False
    d119:bool=False
    d120:bool=False
    d121:bool=False
    d122:bool=False
    d123:bool=False
    hierarquia:bool=False

def development(base,kind,level,rules):
    if not 1<=level<=10:raise ValueError(level)
    days=base
    if rules.d114 and kind in ('chassi','motor'):days*=.85
    if rules.d115:days*=1-SPEED[level]/100
    return days

def centers(facilities,category,keys):
    result=facilities.copy()
    for k in keys:
        if category!='B' or k!='centro_hibrido':result[k]=max(1,result.get(k,0))
    return result

def free_places(level,assignments):
    groups=list(assignments)
    ids=[uid for group in groups for uid in group]
    if len(set(ids))!=len(ids):raise ValueError('Alocação simultânea')
    if len(groups)>=PROJECTS[level]:return 0
    return min(5,max(0,ENG[level]-len(ids)))

def competence(person,field):
    return (.7*person.a[field]+.3*person.a['inovacao'])/100

def contributions(skills,chief):
    if not 1<=len(skills)<=5 or not 0<=chief<len(skills):raise ValueError('Chefe ou quadro inválido')
    if not all(0<=v<=1 for v in skills):raise ValueError('Competência fora da escala')
    return fmean(skills)*TEAM[len(skills)],skills[chief]

def intervals(mix):
    if len(mix)!=5 or any(not isinstance(n,int) or n<0 for n in mix) or not sum(mix):
        raise ValueError('Composição física inválida')
    return tuple(tuple(sum(n*interval[j][i] for n,interval in zip(mix,INTERVALS))/sum(mix)
                       for i in range(2)) for j in range(4))

def target(precision,complexity=False):
    if not 0<=precision<=100:raise ValueError('Precisão fora da escala')
    m=.30+.004*precision
    return 1-m if complexity else m

def performance(value,delta,limits,apply_floor):
    lo,hi=limits['min'],limits['max']
    if not lo<hi or not isfinite(delta):raise ValueError('Faixa inválida')
    positive=limits['sentido']=='+'
    x=((value-lo) if positive else (hi-value))*100/(hi-lo)
    y=min(100,max(40 if apply_floor else 0,x+delta))
    result=lo+(hi-lo)*y/100 if positive else hi-(hi-lo)*y/100
    return min(hi,max(lo,result))

rules=Rules()

def initial_engineers(levels,keys):
    return max(2,round(.6*sum(ENG[levels[k]] for k in keys)))

def hiring_limit(levels,keys):
    return sum(ENG[levels[k]] for k in keys)

def cost_development(dev,division,modality,rules):
    base=dev*(1000,3300,9200)[division]*(.8,1,1.5)[modality]
    return base*.5 if rules.d113 else base
