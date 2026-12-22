"""Executa a SEL congelada da 009E e injeta apenas a política de prazo em simulate.py temporário."""
from pathlib import Path
import sys
previous=Path(__file__).resolve().parent.parent/'sim_eco_009e/experiment.py'
src=previous.read_text()
src=src.replace("code=change((BASE/'launch.py').read_text()", "code=change(change((BASE/'launch.py').read_text(),'out = HERE/', 'out = HERE/str(36)/')")
key='    code=once(code,"code=(BASE/'
assert src.count(key)==1 and sys.argv[2]=='SEL'
src=src.replace(key,'''    code=once(code,"f.write_text(record_wear(f.read_text()))","f.write_text(record_wear(f.read_text())); import term; term.install(work)")
'''+key)
exec(compile(src,str(previous),'exec'))
