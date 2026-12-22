"""009D compõe variantes temporárias da FIX da 009C."""
from pathlib import Path
import sys,types
C=Path(__file__).resolve().parent.parent/'sim_eco_009c'
def replace(src,a,b):
    assert src.count(a)==1,a
    return src.replace(a,b)
variant=sys.argv[2]
assert variant in ('SEM','REV','SEL')
src=(C/'correction.py').read_text()
if variant=='SEM':
    src=replace(src,'    standard=planning.plan','    return\n    standard=planning.plan')
elif variant=='REV':
    from revision import revise
    src=revise(src)
mod=sys.modules['correction']=types.ModuleType('correction')
exec(compile(src,'correction.py','exec'),mod.__dict__)
launcher=(C/'experiment.py').read_text().replace('FIX',variant)
if variant=='SEL':
    launcher=replace(launcher,"return once(text,line,extra+", "from revision import selective\n            text=selective(text)\n            return once(text,line,extra+")
exec(compile(launcher,str(C/'experiment.py'),'exec'))
