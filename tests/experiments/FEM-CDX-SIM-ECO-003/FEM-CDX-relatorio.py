from pathlib import Path
import pandas as pd
import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt

out=Path('tabelas')
annual=pd.read_csv(out/'FEM-CDX-anos.csv')
sport=pd.read_csv(out/'FEM-CDX-titulos.csv')
arms=['C0','S1','S2','S3','S4']
colors=['#52677B','#BB5137','#A97B18','#08796B','#443D95']
pairs=['S1-C0','S2-S1','S3-S2','S4-S3','S4-C0']
groups=['Bronze','Silver','Gold']
a=annual.set_index(['arm','season','group','metric'])
t=sport.set_index(['arm','start','end','group','metric'])
def val(k,y,g,m):
    return a.loc[(k,y,g,m),'mean']
def title(k,m,g='Gold',start=51,end=100):
    return t.loc[(k,start,end,g,m),'mean']
def fmt(x,n=2):
    return f'{x:.{n}f}'.replace('.',',')
def table(head,rows):
    return '\n'.join(['| '+' | '.join(head)+' |','|'+'---|'*len(head)]+['| '+' | '.join([r[0]]+[fmt(x) for x in r[1:]])+' |' for r in rows])+'\n'
def section(k,y,g,m):
    r=a.loc[(k,y,g,m)]
    return f'{fmt(r["mean"])} [{fmt(r.ic95_inf)}, {fmt(r.ic95_sup)}]'
plt.rcParams.update({'axes.spines.top':False,'axes.spines.right':False,'axes.spines.left':False,
                     'axes.spines.bottom':False,'font.size':10,'text.color':'#1B3347','axes.titleweight':'bold'})
fig,axes=plt.subplots(2,2,figsize=(12,7),layout='constrained')
for ax,(g,m,label) in zip(axes.flat,[
 ('Bronze','gps_started','Bronze • GPs iniciados de 24'),
 ('Bronze','expired_pct','Bronze • atraso ≥ 90 dias no ano (%)'),
 ('Bronze inicial pequenas','reached_gold_pct','Pequenas do Bronze inicial • chegaram à Gold (%)'),
 ('Todas','engineering_real','Engenharia • US$ mi do ano 1 por equipe')]):
    for k,c in zip(arms,colors):
        d=annual[(annual.arm==k)&(annual.group==g)&(annual.metric==m)].sort_values('season')
        ax.plot(d.season,d['mean'],color=c,label=k,marker='o',ms=3,lw=2)
    ax.grid(axis='y',color='#E2E9ED')
    ax.set_title(label,loc='left',pad=9)
    ax.set_xlabel('Temporada')
    ax.set_ylim(bottom=0)
axes[0,0].legend(ncol=5,loc='lower right',frameon=False)
fig.savefig('FEM-CDX-trajetorias.png',dpi=150)
fig,axes=plt.subplots(1,3,figsize=(12,4),layout='constrained',sharey=True)
for ax,g in zip(axes,groups):
    for k,c in zip(arms,colors):
        d=sport[(sport.arm==k)&(sport.group==g)&(sport.metric=='hhi')&(sport.end-sport.start==24)].sort_values('start')
        ax.plot(['1–25','26–50','51–75','76–100'],d['mean'],color=c,marker='o',label=k)
    ax.grid(axis='y',color='#E2E9ED')
    ax.set_title(g,loc='left')
    ax.set_ylim(0,1)
axes[0].set_ylabel('HHI médio dos títulos')
axes[0].legend(frameon=False)
fig.savefig('FEM-CDX-titulos.png',dpi=150)
d=pd.read_csv(out/'FEM-CDX-D-janelas.csv')
rows=[]
for r in d[d.window.str.contains('-')].itertuples():
    start,end=map(int,r.window.split('-'))
    for k in ['S3','S4']:
        for m,ref in [('hhi',r.hhi_p50),('top_share_pct',100*r.max_share_p50),('distinct_champions',r.distinct_champions_p50)]:
            median=t.loc[(k,start,end,r.tier,m),'median']
            rows.append([k,r.window,r.tier,m,median,ref,median-ref])
pd.DataFrame(rows,columns=['arm','window','tier','metric','median','median_D','delta']).to_csv(out/'FEM-CDX-contra-D.csv',index=False)

report=['''# FEM-CDX • SIM-ECO-003
Experimento de Monte Carlo independente. Sem efeito normativo. Valores financeiros em milhões de dólares do primeiro ano. Percentuais descrevem a média entre mundos. Valores entre colchetes indicam IC95% da média das diferenças entre mundos pareados.

## Liquidez, progressão e competição

O atraso indica incidência de 90 dias ou mais. O acesso mede a parcela das pequenas inicialmente no Bronze que já chegaram à Gold. HHI e fatia do perfil ineficiente referem-se aos títulos da Gold nas temporadas 51–100. Demais indicadores referem-se à temporada 100.
''']
def overview(k):
    return [k,val(k,100,'Bronze','insolvent_pct'),val(k,100,'Bronze','expired_pct'),
        val(k,100,'Bronze','gps_started'),val(k,100,'Bronze inicial pequenas','reached_gold_pct'),
        val(k,100,'Todas','profit_real'),title(k,'hhi'),title(k,'inefficient_title_pct')]
report.append(table(['Cenário','Insolvência Bronze %','Atraso Bronze %','GPs Bronze','Acesso %','Lucro geral','HHI','Títulos ineficiente %'],[overview(k) for k in arms+['F','G1','G2','G3']]))
report.append('![Trajetórias](FEM-CDX-trajetorias.png)')
report.append('''## Diferenças pareadas no ano 100

Taxas em pontos percentuais. Cada linha subtrai o segundo cenário do primeiro. A primeira diferença agrega todas as mudanças estruturais. Não permite isolar um profissional, política ou algoritmo específico.

| Diferença | GPs Bronze | Atraso Bronze | Acesso | Lucro geral |
|---|---|---|---|---|''')
for k in pairs+['S3-D','S4-D','S3-F','S4-F','S3-G3','S4-G3']:
    report.append('| '+k+' | '+' | '.join(section(k,100,g,m) for g,m in [('Bronze','gps_started'),('Bronze','expired_pct'),('Bronze inicial pequenas','reached_gold_pct'),('Todas','profit_real')])+' |')
report.append('''\n## Abertura e redutor

Aprovação significa a fração do aporte mantida. Desconto é a diferença entre o aporte antes e depois do redutor. A dotação entra integralmente no cálculo de caixa livre. A reserva de folha e de dois GPs é subtraída antes da comparação com os limites de 25%, 50%, 100%, 150% e 200% do teto. A tabela usa o ano 1.
''')
report.append(table(['Cenário e categoria','Abertura','Aprovação %','Desconto','Aporte','Multa'],[[k+' '+g]+[val(k,1,g,m) for m in ['opening_real','investor_approval_pct','discount_real','investor_real','investor_fine_real']] for k in arms[2:] for g in groups]))
report.append('''## Engenharia, pessoas e decisões

Ano 100 de S4. Ganho técnico bruto agrega projetos e testes antes da depreciação. O indicador de velocidade mede um atributo específico. A folha inclui todos os salários. Idade e velocidade referem-se aos titulares em fim de temporada.
''')
report.append(table(['Perfil','Engenharia','Ganho','Tech','Idade','Velocidade','Folha','Teto %','Pontos'],[[g]+[val('S4',100,g,m) for m in ['engineering_real','tech_gain','tech','driver_age','driver_speed','payroll_real','cap_pct','points']] for g in ['Conservadora','Equilibrada','Agressiva','Ineficiente']]))
report.append('![Concentração dos títulos](FEM-CDX-titulos.png)')
report.append('''## Leitura dos arquivos

As [tabelas](tabelas/) separam horizontes anuais, janelas esportivas e comparações. D fornece microdados nos anos 1, 5, 10, 20, 30, 50 e 100. A comparação esportiva com D usa diferenças de medianas publicadas sem inferir dispersão ou pareamento ausente. Os contrastes com F e G1–G3 usam microdados integrais. Consulte a [metodologia](FEM-CDX-METODOLOGIA.md), a [auditoria](FEM-CDX-AUDITORIA.md) e os [dados](FEM-CDX-DADOS.md).
''')
Path('FEM-CDX-RELATORIO.md').write_text('\n'.join(report))
p=Path('FEM-CDX-RELATORIO.md')
p.write_text(p.read_text().replace('## Liquidez',Path('FEM-CDX-LEITURA.md').read_text()+'\n## Liquidez'))
for arm,frame in annual.groupby('arm'):
    frame.to_csv(out/f'FEM-CDX-ano-{arm}.csv',index=False,float_format='%.9g')
