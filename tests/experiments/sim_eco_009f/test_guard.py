from types import SimpleNamespace
from guard import veto

def test_boundary():
    t=SimpleNamespace(c='S',wage=30,maintenance=10,loans=[[100,10,5]],fines=[60],guarantee=1100)
    old=SimpleNamespace(salary=15)
    assert not veto(t,20,old)   # 660 = 60% da garantia
    assert veto(t,21,old)
    assert not veto(t,21,None)
    t.fines=[400]
    assert not veto(t,15,old)
    assert not veto(t,14,old)
    for t.c in ('B','G'):
        assert not veto(t,100,old)

if __name__=='__main__':
    test_boundary()

def test_reserve():
    import buffer
    class Team:
        investor=400
        cash=201
        reserve=100
        audit={'bloqueios009f':0}
        def optional(self,price):
            return price<50
    buffer.apply(Team)
    t=Team()
    for t.c in ('B','G'):
        assert t.optional(2)
    t.c='S'
    assert t.optional(1)
    assert not t.optional(2)
    assert not t.optional(50)
    assert t.audit['bloqueios009f']==1

if __name__=='__main__':
    test_reserve()

def test_half():
    import half
    for c in ('B','G','S'):
        t=SimpleNamespace(c=c,investor=401)
        assert half.margin(t)==(51 if c=='S' else 0)

if __name__=='__main__':
    test_half()

def test_late():
    import late
    t=SimpleNamespace(c='S',investor=400,clock=180,fines=[])
    assert late.margin(t)==0
    t.clock=181
    assert late.margin(t)==100
    t.fines=[1]
    assert late.margin(t)==0

if __name__=='__main__':
    test_late()
