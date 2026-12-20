"""Parcial por par, usando apenas as referências já publicadas."""
import sys
import pandas as pd
from report import measure, root

n=int(sys.argv[1])
assert n in (2,4,6,8)
refs=pd.read_csv(root/'tabelas/mundos.csv')
print(f"### PROVISÓRIO · SIM-ECO-005 · Rodada 86.1 · Completo · {n}/8 mundos\n")
print("Projetos próprios na abertura, reputação 84.2 inalterada. Mesmas sementes dos controles.\n")
print("| Semente | Equipes com largada no ano 1 | M1 | M2 | M3 pico | Crises | Insolvências |")
print("|---|---:|---:|---:|---:|---:|---:|")
rows=[]
for i in (n-1,n):
    w=measure('Completo86',i)
    rows.append(w)
    seed=w['semente']
    d=pd.read_csv(root/f'dados/Completo86/{seed}/anual.csv.zst',usecols=['year','gps'])
    starts=d.loc[d.year==1,'gps'].gt(0).sum()
    print(f"| {seed} | {starts}/42 | {w['M1']:.3%} | {w['M2']:.3%} | {w['M3_pico']:.3%} | {w['crises']} | {w['insolvencias']} |")
x=pd.DataFrame(rows).set_index('semente')
for arm in ['Base','Industria','Completo']:
    ref=refs[refs.braco==arm].set_index('semente').loc[x.index]
    delta=x[['M1','M2']]-ref[['M1','M2']]
    name={'Industria':'Indústria','Completo':'Completo anterior'}.get(arm,arm)
    print(f"\nDiferença média do par frente a {name} em pontos percentuais — M1 {100*delta.M1.mean():+.2f}, M2 {100*delta.M2.mean():+.2f}.")
print(f"\nFila com {x.fila_entradas.sum()} entradas, {x.fila_dias.sum()} pedidos-dia de espera, incluindo {x.espera_posto.sum()} sem posto. COM-03 com {x.revenda_casos.sum()} oportunidades lucrativas em {x.revenda_testes.sum()} compras.")
print("\nPortão de repetição pendente." if n==2 else "\nPortão aprovado nas sementes 530001 e 530002. Repetições fora da amostra.")
