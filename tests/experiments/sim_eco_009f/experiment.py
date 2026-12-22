"""Executa a SEL congelada da 009E e injeta apenas a trava em people.py temporário."""
from pathlib import Path
import sys
previous=Path(__file__).resolve().parent.parent/'sim_eco_009e/experiment.py'
src=previous.read_text()
key='    code=once(code,"code=(BASE/'
assert src.count(key)==1 and sys.argv[2]=='SEL'
src=src.replace(key,'''    code=once(code,"f.write_text(record_wear(f.read_text()))","f.write_text(record_wear(f.read_text())); import guard; guard.install(work)")
'''+key)
exec(compile(src,str(previous),'exec'))
