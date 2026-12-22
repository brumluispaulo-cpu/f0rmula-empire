"""SEL com margem somente em despesas opcionais da Silver."""
from pathlib import Path
import sys
previous=Path(__file__).resolve().parent.parent/'sim_eco_009e/experiment.py'
src=previous.read_text()
src=src.replace("code=change((BASE/'launch.py').read_text()", "code=change(change((BASE/'launch.py').read_text(),'out = HERE/', 'out = HERE/str(25)/')")
key='    return once_e(src,line,patch+line)'
assert src.count(key)==1 and sys.argv[2]=='SEL'
src=src.replace(key,'''    src=once_e(src,'configure(T,work,streams)','configure(T,work,streams); import buffer; buffer.apply(T)')
'''+key)
exec(compile(src,str(previous),'exec'))
