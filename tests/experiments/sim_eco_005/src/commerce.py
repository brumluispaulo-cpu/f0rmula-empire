"""Mercado por categoria. RNG separado e reputação atualizada na virada do ano."""
from collections import Counter
import model as m
from people import stream
from projects import limits

NAMES=('Arven','Brevia','Cortel','Dalmir','Evolta')
ALLOWED=('turbo','ers','escape','cambio','suspensao_dianteira','suspensao_traseira','freios','radiador')
EXCLUDED=frozenset(m.CAT['componentes'])-set(ALLOWED)

def reset(seed):
    global ratings,history,sales,quality,year
    rng=stream(seed,1,505,0)
    ratings={cat:list(map(int,rng.permutation([20,35,50,65,80]))) for cat in 'BSG'}
    history=[]
    sales,quality=Counter(),Counter()
    year=1

def close():
    global year
    for cat,values in ratings.items():
        for j,r in enumerate(values):
            n=sales[cat,j]
            change=round((quality[cat,j]/n-.5)*10) if n else 0
            values[j]=m.clip(r+change)
            history.append((year,cat,NAMES[j],r,n,values[j]))
    sales.clear()
    quality.clear()
    year+=1

def start(t):
    if t.year>year:
        close()
    assert year==t.year
    t.market_rng=stream(t.seed,t.year,505,t.id+1)
    t.new={}
    for k in ('revenda_lucro','revenda_casos','revenda_testes','vendas_crise'):
        t.audit[k]=0

def price(t,c,j):
    from prevention import costs
    fab,units,_=costs(t,c)
    return round(1.75*t.cost(fab+15000*units)*(.90+.002*ratings[t.c][j]))

def design(t,c,j):
    r=ratings[t.c][j]
    specialty=ALLOWED.index(c)%5==j
    chance=.2+.0034*min(50,r)+.0036*max(0,r-50)+.1*specialty
    top=t.market_rng.random()<chance
    q=(30+5*t.i+7.5*(top+t.market_rng.random()))/100
    d={}
    for a,f in limits(t.c,(t.year-1)//5,c).items():
        d[a]=f['min']+(f['max']-f['min'])*(q if f['sentido']=='+' else 1-q)
    d.update(confiabilidade=q*100,durabilidade=q*100,complexidade=50,condicao=100)
    return dict(attrs=d,maker=j,upper=int(top),price=price(t,c,j))

def catalog(t):
    t.new={}
    for c in t.versions:
        if c in EXCLUDED:
            continue
        options=[]
        for j,r in enumerate(ratings[t.c]):
            o=design(t,c,j)
            margin=25-.1*r
            estimate=m.clip(o['attrs']['confiabilidade']+t.market_rng.uniform(-margin,margin),1,100)
            o.update(reliability=estimate,durability=estimate,freight=m.used_freight(t.year))
            options.append(o)
        t.new[c]=min(options,key=lambda o:(o['price']+o['freight'])/m.unit_utility(100,o['reliability'],o['durability']))
    offers=[]
    for n in range(10):
        c=list(t.new)[int(t.market_rng.integers(len(t.new)))]
        o=design(t,c,int(t.market_rng.integers(5)))
        hp=int(t.market_rng.integers(50,76))
        o.update(component=c,month=t.offer_month,number=n,kind='usada',days=2,
                 condition=hp,reliability=o['attrs']['confiabilidade'],durability=o['attrs']['durabilidade'],
                 price=round(o['price']*(.60+.01*(hp-50))),freight=m.used_freight(t.year))
        offers.append(o)
    return offers

def resale(t,u):
    from prevention import costs
    fab,units,_=costs(t,u.c)
    return round(t.cost(fab+15000*units)*(.1+.005*min(u.low,u.hp)))

def record(t,u,paid):
    o=getattr(u,'offer',None) or t.new[u.c]
    key=t.c,o['maker']
    sales[key]+=1
    quality[key]+=o['upper']
    profit=resale(t,u)-paid
    t.audit['revenda_testes']+=1
    t.audit['revenda_casos']+=profit>0
    t.audit['revenda_lucro']+=max(profit,0)

def sell(t,day):
    balance=sum(o['valor'] for o in t.due)
    keep=Counter()
    for u in sorted(t.spares,key=lambda x:-x.hp):
        if t.cash>=balance:
            break
        if u.ready>day or u in getattr(t,'cargo',[]) or u.hp<=0:
            continue
        keep[u.c]+=1
        if keep[u.c]<=2:
            continue
        t.receive(resale(t,u),'R_liquidacao')
        t.spares.remove(u)
        t.audit['vendas_crise']+=1
