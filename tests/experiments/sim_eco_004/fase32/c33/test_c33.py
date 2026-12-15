import pytest
from dataclasses import replace
import numpy as np
import politica as p
from financeiro32 import Parcela

V=dict(x=10,confiabilidade=0,durabilidade=0,complexidade=0)
L={'x':dict(min=0,max=10,sentido='-')}
M=(1,1,0,0,0)
F=dict(hoje=0,grupo=2,perfil='equilibrada',folha_manut=0,parcelas=[])
A=p.Opcao('a',('motor','B',1),100,0,10,(60,60,60,60))


@pytest.mark.parametrize('perfil',p.PESOS)
def test_escolha(perfil):
    assert sum(p.PESOS[perfil])==100
    b=replace(A,uid='b',custo=200)
    c=replace(A,uid='c',custo=1,impedimentos=('teto',))
    d=replace(A,uid='d',km=0)
    e=replace(A,uid='e',custo=0,atende_gp=False)
    escolha,log=p.escolher(perfil,[b,c,A,d,e],True)
    assert escolha=='a' and log['b']['notas']==(50,60,60,60,40)
    assert log['c']['erros']==['teto'] and log['d']['erros']==['km zero']
    assert p.escolher(perfil,[A,e])[1]['a']['notas'][0]==0
    assert p.escolher(perfil,[c,d])[0] is None
    assert p.escolher(perfil,[b,A],jogador='b')[0]=='b'
    assert p.escolher(perfil,[replace(A,uid='b'),A])[0]=='a'


@pytest.mark.parametrize('adaptado,piso',[(False,40),(True,25)])
def test_previsao(adaptado,piso):
    o=p.avaliar('v',A.contexto,V,L,M,adaptado,50,M,500,True,0,
                lambda notas:[(10,0)],dict(F,caixa=0,teto=0))
    assert o.atributos[:3]==pytest.approx((piso,)*3)
    assert (o.custo,o.caixa,o.km)==(2000000,0,10)


def test_planejamento():
    assert p.objetivo('G',None)=='essencial'
    assert p.objetivo('S',(75,70,70,46))=='complexidade'
    assert p.objetivo('B',(75,70,70,46))=='opcional'
    b=replace(A,uid='b',atributos=(75,70,90,46))
    assert p.opcional('agressiva',[A],b,3,1,2,3)
    assert not p.opcional('agressiva',[A],b,3,1,4,3)
    agenda=p.dimensionar('inovadora',4,[(-2,91,'a',3),(89,100,'b',2)],{'a':3})
    assert agenda['media']==5 and agenda['contratar']==2
    contratados,custo,log=p.contratar(agenda,[(1,'b',1,1,1,10),(2,'a',1,1,1,1),
        (3,'b',1,1,1,15)],dict(F,caixa=20,teto=25))
    assert contratados==[1] and custo==10 and log[3]=='caixa'
    for uso,valor,ok in [(.8,80,False),(.81,80,True),(.9,10,False)]:
        assert p.ampliar([uso]*90,True,True,100,[(valor,5,5)]*3)==ok


def test_livros():
    b=p.Biblioteca(1)
    with pytest.raises(ValueError): b.abrir(5,11)
    b.abrir(5,12)
    for ciclo in (1,2):
        for i in range(5): b.registrar(ciclo,(ciclo,i),V,'salvar')
        with pytest.raises(ValueError): b.registrar(ciclo,(ciclo,5),V,'salvar')
    assert b.virar(1,2,'motor',L,L)[0]=='novo salvo'
    assert len(b.livros[2])==5 and len(b.historico)==10


@pytest.mark.parametrize('cat,n', [('B',1),('S',3),('G',5)])
def test_liquidacao(cat,n):
    ativos=[p.instalacao('a','centro',[100,100]),p.instalacao('b','tunel',[100]),
            p.instalacao('c','garagem',[100]),p.instalacao('d','fabrica',[])]
    caixa,falta,t=p.liquidar(100,0,ativos,set(),lambda a,n,v:a['id'],['b','a'])
    assert (caixa,falta)==(120,0) and [r[1] for r in t]==['b','a']
    assert p.requisitos(cat,{'a':n-1},['a'])==['a']
    assert p.liquidar(300,0,ativos,{'b'},lambda *a:0)[:2]==(60,240)


def ensaio(seed):
    b=p.Biblioteca(1)
    b.registrar(1,'v',V,'salvar')
    w=p.Oficina(5000000,5000000,M)
    o=p.prod.Ordem('u','v',M,False,0,2)
    assert w.reservar(o,100,0,True,F)
    assert w.iniciar('u',0,1,b,1)
    b.registrar(1,'nova',V,'sobrescrever','v')
    with pytest.raises(KeyError): b.iniciar(1,p.prod.Ordem('x','v',M,False,0,2),0,True,{},[])
    o.turnos=[(1,0,2,50)]
    rng=np.random.default_rng(seed)
    assert w.entregar('u',2,b,L,False,rng)[1]=='v'
    primeira=p.prod.Ordem('p','d',M,True,3,2)
    assert not w.reservar(primeira,100,1000,True,dict(F,parcelas=[Parcela('folha',4,4000000,1)]))
    assert w.reservar(primeira,100,1000,True,F)
    assert w.iniciar('p',3,1,b,1)
    primeira.turnos=[(1,3,4,80)]
    assert w.entregar('p',4,b,L,False,rng,V)
    b.registrar(1,'d',V,'descartar')
    assert w.caixa==w.teto==5000000-10000-2000000-1000
    assert w.consumo==[2,2,0,0,0] and not any(w.estoque) and not w.empenhos
    assert len(w.pecas)==2
    b.abrir(5,12)
    assert b.virar(seed,1,'motor',L,L)[2]=='nova'
    return w.trilha


@pytest.mark.parametrize('seed',[530001,530002])
def test_integracao_conservacao_determinismo(seed):
    assert ensaio(seed)==ensaio(seed)


def test_risco_variavel():
    carro=[(1000,50,70,50,100),(1000,50,90,50,100)]
    agenda=[(0,10,100,3,[0,0]),(1,20,100,3,[0,0]),(2,30,111,3,[0,75]),(3,50,100,3,[0,0])]
    t=list(p.trechos('B',carro,agenda,1,2))
    assert len(t)==2 and t[1][1]>t[0][1] and 0<p.prod.km_util(t)<50
    assert not list(p.trechos('G',carro,agenda,4,5))


def test_retomada(tmp_path):
    import registro32 as r
    from types import SimpleNamespace
    import materiais30
    if not hasattr(materiais30,'owners'):
        pytest.fail('Registro de propriedade ausente')
    t=SimpleNamespace(observer=None,id=1,c='B',year=1,oficina=p.Oficina(10,10,M))
    path=tmp_path/'ano-1.pkl.zst'
    h=r.checkpoint(path,[t],{},1)
    assert r.carregar_local(path,h)[1][0].oficina.estoque==list(M)
    with pytest.raises(ValueError): r.carregar_local(path,'0'*64)
    with pytest.raises(FileExistsError): r.checkpoint(path,[t],{},1)
