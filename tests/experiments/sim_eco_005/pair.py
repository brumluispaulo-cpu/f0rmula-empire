"""Executar um par em processos separados, com sementes independentes."""
import os, sys
from pathlib import Path

root = Path(__file__).resolve().parent
os.chdir(root.parent / 'sim_eco_004')
arm, stage, first = sys.argv[1:]
assert arm in ('Base','Industria','Completo','Completo86') and stage in ('dados','replay')
assert first in ('1','3','5','7') and (stage=='dados' or first=='1')
base = arm == 'Base'
sys.path[:0] = [str(Path.cwd()/'fase17/src' if base else root/'src'), str(Path.cwd())]
import run17, race
run17.BASE = root

# Cada yield representa uma sessão anterior à corrida. O retorno com
# resultado indica largada. Guardar fora dos sete CSVs do contrato.
original = race.drive
def observe(t, car, p, track, weather, gp, seat):
    gen = original(t, car, p, track, weather, gp, seat)
    key = t.year, t.id, gp
    for n in range(1,5):
        try:
            next(gen)
        except StopIteration as end:
            if end.value:
                sessions[key] = 4
            return end.value
        sessions[key] = max(sessions.get(key,0), n)
        yield

def run(n):
    global sessions
    sessions = {}
    race.drive = observe
    name = 'F123' if base else arm
    run17.run((stage, name, n))
    if sessions:
        out = root/'observacao'/arm
        out.mkdir(exist_ok=True, parents=True)
        path = out/f'{530000+n}.bin'
        data = bytes(sessions.get((year,team,gp),0) for year in range(1,101)
                     for team in range(42) for gp in range(24))
        assert sum(data)==sum(sessions.values())
        if path.exists():
            assert path.read_bytes()==data
        else:
            path.write_bytes(data)

if __name__=='__main__':
    assert __debug__
    with run17.ProcessPoolExecutor(2) as pool:
        list(pool.map(run, [int(first), int(first)+1]))
