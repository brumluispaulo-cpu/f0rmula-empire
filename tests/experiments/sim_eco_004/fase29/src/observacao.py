"""Cópia temporária com pontos de observação restritos aos braços A e AB."""
import sys,os,subprocess,tempfile,shutil
from pathlib import Path
src=Path(__file__).resolve().parent
base=Path('fase29')
arm=sys.argv[1]
assert arm in ('EXP-A','EXP-AB') and (base/'PORTAO').read_text().strip()=='PASS'
with tempfile.TemporaryDirectory(dir=base) as d:
    path=Path(d)
    for f in src.glob('*.py'):shutil.copy(f,path/f.name)
    def edit(name,pairs):
        f=path/(name+'.py')
        s=f.read_text()
        for pre,post in pairs:
            assert s.count(pre)==1,pre
            s=s.replace(pre,post)
        f.write_text('import coleta\n'+s)
    call='coleta.decision(t,car,c,day,next_gp,slots,capacity,material_units,fab,duration,assembly,'
    edit('engineering',[
        ('    t.jobs[c] = (','    coleta.start(t,c,day,duration)\n    t.jobs[c] = ('),
        ('                finish(t, c, t.jobs.pop(c))','                coleta.finish(t,c,day)\n                finish(t, c, t.jobs.pop(c))'),
        ('                        car.block[c] = "estoque"','                        '+call+'"almoxarifado")\n                        car.block[c] = "estoque"'),
        ('                                car.block[c] = (','                                '+call+'"recusa")\n                                car.block[c] = ('),
        ('                        car.block[c] = "prazo_ano"','                        '+call+'"ano")\n                        car.block[c] = "prazo_ano"'),
        ('                    car.block[c] = "caixa"','                    '+call+'"pagamento")\n                    car.block[c] = "caixa"'),
        ('                    slots += 1','                    '+call+'"inicio")\n                    coleta.make(t,c,duration)\n                    slots += 1')])
    edit('planning',[('            ind.material(t,units,credit)','            coleta.make(t,c,duration)\n            ind.material(t,units,credit)')])
    edit('prevention',[('            ind.material(t,units,stock)','            coleta.make(t,c,lead)\n            ind.material(t,units,stock)')])
    edit('simulate',[('        src.opening(self)','        coleta.opening(self)\n        src.opening(self)')])
    edit('industrial',[('    for j,v in enumerate(caps(levels)):','    coleta.daily(t,stock,sum(x>day for x in t.factory),0,caps(levels),day)\n    for j,v in enumerate(caps(levels)):')])
    edit('planning',[('    ind.day(t,stock,day)','    coleta.rows[coleta.key(t)]["cap_fab"]+=cap\n    ind.day(t,stock,day)')])
    edit('race',[('        ind.gp(t)','        coleta.first(t,gp)\n        ind.gp(t)')])
    edit('run29',[
        ('    folder=BASE/mode/arm/str(seed)','    folder=BASE/"observado"/arm/str(seed)'),
        ("        for f in tmp.iterdir():assert f.read_bytes()==(src/f.name).read_bytes(),(f,arm,seed)","        for f in tmp.iterdir():assert f.read_bytes()==(src/f.name).read_bytes(),(f,arm,seed)\n        coleta.save(tmp)\n        (tmp/'SHA256SUMS').write_text(hashes(tmp))"),
        ("for mode in (['dados'] if arm=='T3' else ['dados','replay']):","for mode in ['replay']:")])
    subprocess.run([sys.executable,'-u',str(path/'run29.py'),arm],check=True)
