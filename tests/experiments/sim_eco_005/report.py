from pathlib import Path
import sys
import pandas as pd
root = Path(__file__).resolve().parent
def measure(arm,n):
    seed=530000+n
    folder=root/'dados'/('F123' if arm=='Base' else arm)/str(seed)
    d=pd.read_csv(folder/'anual.csv.zst',low_memory=False)
    assert len(d)==4200 and not d.duplicated(['year','id']).any()
    e=pd.read_csv(folder/'eventos.csv.zst',usecols=['etapa','origem'])
    units=e.loc[e.etapa!='teste','origem']
    obs=root/'observacao'/arm/f'{seed}.bin'
    presence=None
    if obs.exists():
        sessions=obs.read_bytes()
        assert len(sessions)==100800 and sessions.count(4)==d.gps.sum()
        presence=sum(sessions)/403200
    result=dict(braco=arm,semente=seed,M1=presence,M2=units.eq('fabrica').mean(),
                M3_pico=d.groupby('year').failure.mean().max(),crises=d.crisis.sum(),
                insolvencias=d.failure.sum(),fabricadas=units.eq('fabrica').sum(),obtidas=len(units))
    for k in ['espera_posto','espera_inicios','fila_entradas','fila_inicios','fila_dias','fila_max','sem_posto','revenda_lucro','revenda_casos','revenda_testes','excedente_dias']:
        result[k]=(d[k].max() if k=='fila_max' else d[k].sum()) if k in d else None
    return result

if __name__=='__main__':
    arm,first,number=sys.argv[1:]
    rows=[measure(arm,i) for i in (int(first),int(first)+1)]
    print(f'### PROVISÓRIO · SIM-ECO-005 · {number}/24 mundos · {arm}\n')
    for r in rows:
        m1='em apuração na repetição' if r['M1'] is None else f"{r['M1']:.3%}"
        print(f"* {r['semente']} — M1 {m1}, M2 {r['M2']:.3%} ({r['fabricadas']}/{r['obtidas']}), M3 pico {r['M3_pico']:.3%}, {r['crises']} crises e {r['insolvencias']} insolvências em 4.200 equipes-ano.")
        if arm!='Base':
            print(f"  Fila com {r['fila_entradas']} entradas e {r['fila_inicios']} inícios. Espera acumulada de {r['fila_dias']} pedidos-dia, dos quais {r['espera_posto']} sem posto livre. Dias com todos os postos ocupados no planejamento diário por equipe, somados no mundo, {r['sem_posto']}.")
        if arm=='Completo':
            print(f"  COM-03 com {r['revenda_casos']} oportunidades lucrativas em {r['revenda_testes']} aquisições externas.")
            rep=pd.read_csv(root/"dados"/arm/str(r["semente"])/"reputacao.csv.zst").query("ano==100").fim
            print(f"  Reputação final dos 15 fabricantes entre {rep.min()} e {rep.max()}, média {rep.mean():.2f}.")
    print('\nD97 exige M1 ≥99% das sessões, M2 ≥50% das unidades fabricadas e M3 <10% de insolvências em cada ano. Repetições excluídas da amostra. Comparação entre braços pendente.')
