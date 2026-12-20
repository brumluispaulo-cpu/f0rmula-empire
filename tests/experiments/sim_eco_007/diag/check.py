from pathlib import Path
import tempfile
with tempfile.TemporaryDirectory() as tmp:
    exec(open('consolidate.py').read().replace("out=root/'tabelas'","out=Path(tmp)"))
    orig=root/'tabelas'
    assert {p.name:p.read_bytes() for p in orig.glob('*.csv')}=={p.name:p.read_bytes() for p in Path(tmp).glob('*.csv')}
    print('Tabelas idênticas')
