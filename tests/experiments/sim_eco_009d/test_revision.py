from types import SimpleNamespace
from revision import affordable,revise

def check():
    t=SimpleNamespace(wage=20,maintenance=24,loans=[(200,12,6)],guarantee=1000,audit={'obras_vetadas009d':0})
    assert affordable(t)
    t.maintenance+=1
    assert not affordable(t)
    class Team:
        def decide(self,noise):
            return [1,2,3,4,5]
    exec(revise('def install(T):\n    standard=planning.plan').replace('standard=planning.plan','pass')+'\ninstall(Team)',dict(Team=Team))
    assert Team.decide(t,0)==[1,0,3,4,5]
    t.maintenance-=1
    assert Team.decide(t,0)==[1,2,3,4,5]
    assert t.audit['obras_vetadas009d']==1

if __name__=='__main__':
    check()

def check_selective():
    from revision import selective
    src="""def choices(self):
            options = []
            for k, n in self.f.items():
                options.append(k)
            return options"""
    scope={}
    exec(selective(src),scope)
    t=SimpleNamespace(wage=51,maintenance=0,loans=[],guarantee=1000,budget=[0,1],
                      f=dict(fabrica=1,almoxarifado=1,outro=1),audit={'obras_vetadas009d':0})
    assert scope['choices'](t)==['fabrica','almoxarifado']
    t.wage=50
    assert scope['choices'](t)==list(t.f)
    assert t.audit['obras_vetadas009d']==1

if __name__=='__main__':
    check_selective()
