import pytest
import numpy as np
import financeiro32 as f, planejar32 as p, producao32 as u

@pytest.mark.parametrize('data,origem,reserva',[(3,'investidor',10),(4,'tv_incondicional',10),(5,'investidor',50),(3,'premio',50),(3,'participacao',50)])
def test_calendario(data,origem,reserva):
    item=f.Parcela('projeto',4,60,2,10)
    fluxo=[item,item,f.Parcela('r',data,40,0,origem=origem)]
    assert f.projetar(1,0,fluxo)[0]==reserva
    assert f.projetar(5,0,fluxo)[0]==50

@pytest.mark.parametrize('perfil',p.PERFIS)
def test_essencial(perfil):
    fluxo=[f.Parcela('dev',2,10,2)]
    def causa(caixa,teto,grupo):
        return f.autorizar(1,caixa,teto,10,grupo,perfil,1,fluxo,'dev' if grupo==2 else None)[0]
    assert causa(10,10,2)==''
    assert causa(9,10,2)=='caixa'
    assert causa(11,9,2)=='teto'
    assert causa(20,10,4)=='margem'
    assert causa(20+f.MESES[perfil],10,4)==''

def test_filas():
    assert p.desenvolvimento(True,False,100,100,100,(50,50))==6
    assert p.desenvolvimento(False,False,100,100,100,(50,50))==1
    assert p.prioridade_fisica(False,False,10,50,True,True,False)==3
    assert p.cobertura([('a','B',5,1),('a','B',7,4),('b','B',5,2)],
                       [(1,'B',4,None),(1,'B',4,None),(2,'B',6,None)])=={'a':1,'b':None}
    assert [p.faixa(x) for x in (81,80,60,40,20,0)]==list(range(6))
    assert not p.anunciado(5,11) and p.anunciado(5,12) and not p.anunciado(4,24)

def test_metas():
    assert [[p.meta(k,c) for c in 'BSG'] for k in p.PERFIS]==[[20,31,40],[39,62,79],[39,62,79],[59,93,119],[39,62,79],[78,124,158]]
    assert p.demanda(0,75,10)==(0,0)
    assert p.demanda(180,80,1)==(1,2)
    assert p.alocar(1,[[2]],[2,3])==[]
    assert p.alocar(4,[[2]],[2,3,3])==[3]

def test_recuperacao():
    assert [f.estagio(x) for x in (-1,0,89,90,119,120)]==['normal','alerta','alerta','crise','crise','insolvencia']
    assert f.alienar(80,20,[(2,2,lambda:70),(1,1,lambda:20),(3,3,lambda:100)])==([1,2],110,0)
    assert f.alienar(80,20,[])==([],20,60)
    r=f.Recuperacao(1)
    for dia in range(1,96):assert not r.monitorar(dia,dia==6,1,[],2,True)
    assert not r.monitorar(96,False,1,[],1,True)
    assert not r.monitorar(97,False,1,[],2,False)
    assert not r.monitorar(98,False,1,[f.Parcela('taxa',188,2,1)],2,True)
    assert r.monitorar(99,False,1,[],2,True)

def test_preco():
    assert u.custo((6,0,0,0,0),(0,)*5,80000,True)[1]+175000==223000
    assert u.custo((1,1,1,1,1),(1,)*5,80000)[:2]==(191000,80000)

def test_faixas():
    assert u.faixas((1,0,0,0,1))[0]==(-.5,10)
    assert u.faixas((0,0,1,0,0))[1]==(3,12)

def test_risco():
    assert u.km_util([(90,0)])==90
    assert u.km_util([(40,.01),(50,.01)])==pytest.approx((1-np.exp(-.9))/.01)
    assert 0<u.km_util([(30,.5)])<2

L={'x':dict(min=0,max=10,sentido='-')}
V=dict(x=10,confiabilidade=0,durabilidade=0,complexidade=0)
@pytest.mark.parametrize('adaptado,piso',[(True,25),(False,40)])
def test_unidade(adaptado,piso):
    mix=(6,0,0,0,0)
    e={'u':mix}
    c=[0]*5
    o=u.Ordem('u','v',mix,True,20.4,5)
    assert not o.iniciar(20.4,False,e,c)
    assert o.iniciar(20.4,True,e,c)
    assert c==list(mix) and not e
    assert o.fim==pytest.approx(22.9)
    rng=np.random.default_rng(3)
    def entrega(d):return o.concluir(d,V,L,adaptado,rng)
    assert entrega(22) is None
    with pytest.raises(ValueError):entrega(23)
    o.turnos=[(1,20.4,20.9,0),(2,20.9,22.9,100)]
    assert u.precisao(o.turnos)==pytest.approx(80)
    _,_,v=entrega(23)
    assert v['condicao']==100 and v['confiabilidade']==v['durabilidade']==piso
    assert v['x']==pytest.approx(10-piso/10) and v['complexidade']==0
    with pytest.raises(ValueError):entrega(24)
    assert c==list(mix)

@pytest.mark.parametrize('n',[0,1,5])
@pytest.mark.parametrize('m',[0,1,5])
def test_transicao(n,m):
    old={i:dict(V,confiabilidade=60,x=2) for i in range(n)}
    new={i:V for i in range(m)}
    def virar(d):return u.transicao(530001,1,'motor',1,d,new,L,L)
    a=virar(old)
    assert a==virar(dict(reversed(list(old.items()))))
    if m:assert a[3]==new and a[2] is None
    elif n:
        assert len(a[3])==1 and a[2] in old
        v=next(iter(a[3].values()))
        assert v['x']==6 and v['confiabilidade']==36
    else:assert not a[3]

def test_biblioteca():
    s,h={},{}
    for i in range(5):u.decisao(s,h,i,V,'salvar')
    with pytest.raises(ValueError):u.decisao(s,h,5,V,'salvar')
    u.decisao(s,h,5,V,'descartar')
    u.decisao(s,h,6,V,'sobrescrever',1)
    assert set(s)=={0,2,3,4,6} and len(h)==7

@pytest.mark.parametrize('piso',[25,40])
def test_integracao_piso(piso):
    # Precisão 50 implica uniforme. Com intervalo simétrico, metade cai no piso.
    assert u.media_limitada(piso,(-4,4),50,piso)==pytest.approx(piso+1)
    assert u.media_limitada(100,(-4,4),50,piso)==pytest.approx(99)
    assert u.media_limitada(60,(0,10),100,0,True)==pytest.approx(63)
    assert u.media_limitada(60,(0,10),100,0)==pytest.approx(67)

@pytest.mark.parametrize('cat,idx',list(zip('BSG',range(3))))
def test_primeira_por_categoria(cat,idx):
    import industria30 as i
    from engineering import DATA
    for k,(_,dev,fab,dd,fd,q,*rest) in DATA.items():
        n=q+idx*(2 if k in ('motor','chassi') else 1)
        mix=(0,n,0,0,0)
        taxa=i.cost_development(dev,idx,1,i.Rules(d113=True))
        normal=fab*1000*(1,3,8)[idx]
        assert taxa==dev*(1000,3300,9200)[idx]/2
        assert u.custo(mix,mix,normal,True)[1]==0
        assert u.custo(mix,mix,normal,False)[1]==normal
        dias=i.development(dd,k,1,i.Rules(d114=True,d115=True))
        fabdias=fd*(1,1.1,1.2)[idx]
        o=u.Ordem('a','v',mix,True,dias,fabdias)
        assert o.iniciar(dias,True,{'a':mix},[0]*5)
        assert o.fim==pytest.approx(dias+fabdias/2)

def test_integracao_sintetica():
    # D126 → D138 → D137 → D188 → D193. Valores em centavos.
    caixa=30000000
    mix=(6,0,0,0,0)
    total,compra,_=u.custo(mix,(0,)*5,80000,True)
    custo=100*(175000+compra)
    assert f.autorizar(0,caixa,caixa,custo,2,'conservadora',2000000,[f.Parcela('folha',10,5000000,1)])[0]==''
    caixa-=custo
    consumo=[0]*5
    reserva={'p':mix}
    ordem=u.Ordem('p','v',mix,True,20.4,5)
    assert ordem.iniciar(21,True,reserva,consumo)
    ordem.turnos=[(17,21,23.5,75)]
    unidade=ordem.concluir(24,V,L,False,np.random.default_rng(530001))
    salvos,historico={},{}
    u.decisao(salvos,historico,'v',V,'descartar')
    assert u.transicao(530001,1,'motor',1,{},salvos,L,L)[0]=='lacuna'
    assert unidade[1]=='v' and unidade[2]['condicao']==100
    assert caixa==7700000 and consumo==list(mix) and not reserva

def test_calendario_ind30():
    from types import SimpleNamespace
    import model
    from race import DAYS
    state=dict(days=DAYS,variant='V2',marketing=[4],level=0,delay=-1,
               marketing_paid_until=-1,fuel=3,e1=1,tyre_price=2)
    t=SimpleNamespace(year=2,paid_month=10,wage=10,maintenance=20,fines=[],
                      school=[],cost=lambda x:x,due=[dict(valor=50,vencimento=364)],
                      loans=[[100,1,23]],locks=lambda:state)
    contas=f.calendario(t,0)
    total,trilha=f.projetar(0,100,contas)
    assert total==50+30+101+model.gp_locks(state,0)
    assert f.projetar(0,100,f.calendario(t,0,['e1/0','tyre_price/0']))[0]==total-3
    assert trilha[0][2]==50
    assert t.loans==[[100,1,23]]

def test_planejamento():
    assert list(map(len,p.horizontes(range(24),10)))==[14,6,2]
    assert p.inicio_limite(30,1,20.4,5,2,1,True)==3
    assert p.compra_liquida(20,10,20,10,5,5,30)==(0,20,0)
    assert p.compra_liquida(20,10,0,0,0,0,4)==(4,0,6)
