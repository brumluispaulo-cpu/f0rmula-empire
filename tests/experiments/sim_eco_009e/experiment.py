"""009E. Reutiliza os braços de 009C e 009D, mudando só a seleção de mundos."""
from pathlib import Path
import sys

parent=Path(__file__).resolve().parent.parent
prior=parent/'sim_eco_009d'
control=parent/'sim_eco_009c'
sys.path[:0]=[str(prior),str(control)]

def once_e(src,a,b):
    assert src.count(a)==1,a
    return src.replace(a,b)

def new_worlds(src):
    # O teste de igualdade de A0 com o arquivo histórico da mesma semente
    # não se aplica aos mundos inéditos. Manter todas as validações do motor.
    src=once_e(src,'"if arm==\'A0\':"','"if arm==\'historico\':"')
    line='    exec(compile(code,str(SOURCE'
    patch="""    code=once(code,"code=(BASE/'launch.py').read_text()",
              "code=change((BASE/'launch.py').read_text(),'1 <= index <= 8','101 <= index <= 108')")
"""
    return once_e(src,line,patch+line)

if __name__=='__main__':
    assert __debug__ and sys.argv[2] in ('A0','FIX','SEL') and 101<=int(sys.argv[3])<=108
    if sys.argv[2]=='SEL':
        path=prior/'experiment.py'
        source=once_e(path.read_text(), "launcher=(C/'experiment.py').read_text()",
                      "launcher=new_worlds((C/'experiment.py').read_text())")
    else:
        path=control/'experiment.py'
        source=new_worlds(path.read_text())
    exec(compile(source,str(path),'exec'))
