from pathlib import Path
import sys
here=Path(__file__).resolve().parent
sys.path.insert(0,str(here.parent/'sim_eco_007'))
import results as r
import pandas as pd
def read(level,i):
    r.root=here.parent/'sim_eco_007' if level=='88' else here
    return r.measure(level,530000+i)
if __name__=='__main__':
    level,start=sys.argv[1:]
    start=int(start)
    n=['0','25','50'].index(level)*8+start+1
    print(f'### PROVISÓRIO · SIM-ECO-008 · {n}/24 mundos · Bronze +{level}%\n')
    print('| Semente | M1 | M2 | Pico M3 | Crises | Insolvências | Faltas em GP |\n|---|---:|---:|---:|---:|---:|---:|')
    rows=[]; ref=[]; misses=[]
    for i in [start,start+1]:
        w,d,m=read(level,i)
        rows.append(w)
        misses.append(m[m.sessao=='GP'])
        ref.append(read('88' if level=='0' else '0',i)[0])
        print('| {semente} | {M1:.3%} | {M2:.3%} | {M3_pico:.3%} | {crises} | {insolvencias} | {corridas} |'.format(**w))
    print('\nFaltas nas duas sementes · '+' · '.join(f'{c} {sum(pd.concat(misses).causa==c)}' for c in r.causes))
    if start==7:
        for i in range(1,7):
            rows.append(read(level,i)[0])
            ref.append(read('88' if level=='0' else '0',i)[0])
    a,b=pd.DataFrame(rows),pd.DataFrame(ref)
    label='Rodada 88 do #107' if level=='0' else 'correções +0%'
    print(f'\nDiferença contra {label}, {len(a)} sementes pareadas. M1 {(a.M1-b.M1).mean()*100:+.3f} p.p., M2 {(a.M2-b.M2).mean()*100:+.3f} p.p., mundos aprovados em M3 {a.passou_M3.sum()} vs {b.passou_M3.sum()}, crises {(a.crises-b.crises).sum():+}, insolvências {(a.insolvencias-b.insolvencias).sum():+}, corridas perdidas {(a.corridas-b.corridas).sum():+}. Repetições excluídas.')
