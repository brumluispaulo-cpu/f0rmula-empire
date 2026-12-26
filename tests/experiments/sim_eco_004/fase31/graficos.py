from pathlib import Path
import matplotlib as mpl
mpl.use('Agg')
import matplotlib.pyplot as plt
import pandas as pd
import numpy as np
root=Path('fase31');fig=root/'graficos';fig.mkdir(exist_ok=True)
def read(k):return pd.read_csv(root/'tabelas'/(k+'.csv'))
mpl.rcParams.update({'font.size':10,'text.color':'#16324a','axes.spines.top':False,'axes.spines.right':False,'axes.spines.left':False,'axes.edgecolor':'#c5d3de','ytick.color':'#28445b','xtick.color':'#28445b','axes.titleweight':'bold','axes.titlelocation':'left'})
colors=['#a94b17','#386492','#087568']
def chart(title,n,foot,name):
    f,ax=plt.subplots(n,1,figsize=(11,6.5))
    f.subplots_adjust(left=.105,right=.97,top=.84,bottom=.15,hspace=.47)
    f.text(.04,.93,title,size=16,weight='bold')
    f.text(.04,.045,foot,size=9)
    for u in np.atleast_1d(ax):
        u.grid(axis='y',lw=.6,color='#d9e4ea');u.set_axisbelow(True)
    return f,ax
def save(f,name):
    f.savefig(fig/(name+'.png'),dpi=155);plt.close(f)
f,ax=chart('Reserva prevista antes do lote inicial',1,'Cada ponto é uma equipe no ano 1. Valores reconstruídos em milhões de US$. A linha marca reserva igual ao caixa.','')
d=read('abertura')
for c,color,label in zip('BSG',colors,['Bronze','Silver','Gold']):
    v=d[d.category==c]
    ax.scatter(v.caixa/1e8,v.reserva/1e8,c=color,alpha=.75,label=label,s=42)
ax.plot([0,155],[0,155],ls=':',color='#617582')
ax.set(xlabel='Caixa após as receitas de abertura',ylabel='Compromisso mais margem do perfil',xlim=(0,165),ylim=(0,155))
ax.text(4,131,'Acima da linha, não há caixa livre',weight='bold');ax.legend(frameon=False,loc='lower right')
save(f,'reserva')
f,axs=chart('Como o ciclo de cinco anos afeta as peças fabricadas',3,'Desempenho normalizado médio por peça • anos 1 a 100 • linhas verticais nas mudanças regulamentares','')
d=read('tecnologia')
for ax,c,color,label in zip(axs,'BSG',colors,['Bronze','Silver','Gold']):
    v=d[d.categoria==c]
    for year in range(6,101,5):ax.axvline(year,color='#e0e7ee',lw=.8)
    ax.plot(v.ano,v.desempenho,c=color,lw=1.8);ax.set_title(label);ax.set(xlim=(1,100),ylim=(20,65),xticks=[1,10,25,50,75,100])
save(f,'ciclos')
f,ax=chart('GPs antes e depois da insolvência',1,'209 ocorrências com ano seguinte observado. A classificação usa o fim do ano seguinte e não isola o efeito dos centros.','')
d=read('pos_insolvencia').dropna(subset='sem_centro_mais1')
for i,row in d.iterrows():
    b=ax.bar(np.arange(3)+(-.19 if i==0 else .19),[row.gps_ant,row.gps,row.gps_mais1],width=.36,color=colors[2 if not i else 0],label=('Centros completos' if not i else 'Falta de centro')+f' ({int(row.n)})')
    ax.bar_label(b,labels=[f'{v.get_height():.2f}'.replace('.',',') for v in b],padding=3)
ax.set(xticks=[0,1,2],xticklabels=['Ano anterior','Ano da insolvência','Ano seguinte'],ylim=(0,24),ylabel='GPs por equipe em 24');ax.legend(frameon=False,ncol=2)
save(f,'recuperacao')
