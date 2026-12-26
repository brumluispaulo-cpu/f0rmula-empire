"""Segundo teste independente. Usar o prazo longo existente só na Silver."""
def install(work):
    p=work/'simulate.py'
    src=p.read_text()
    key='        for n in (12, 24, 36):'
    assert src.count(key)==1
    p.write_text(src.replace(key,'''        for n in ((36,) if self.c=="S" else (12, 24, 36)):'''))
