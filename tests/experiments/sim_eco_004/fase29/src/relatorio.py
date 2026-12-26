"""Relatório exclusivamente a partir das tabelas da continuação 29."""
from pathlib import Path
import sys
import pandas as pd
import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.ticker import PercentFormatter
preview='--preview' in sys.argv
base=Path('/tmp/vis29') if preview else Path('fase29/entrega')
tables=Path('/tmp/v29') if preview else base/'tabelas'
figs=base/'graficos'
figs.mkdir(exist_ok=True,parents=True)
def read(k):return pd.read_csv(tables/(k+'.csv'))
def fmt(x,n=0):
    return 'n/d' if pd.isna(x) else f'{x:,.{n}f}'.translate(str.maketrans(',.','.,'))
def pct(x):return fmt(x*100,2)+'%' if pd.notna(x) else 'n/d'
def dec(x):return fmt(x,2)
def mi(x):return dec(x/1e6)
def pp(x):return dec(x*100)+' p.p.'
names={'B':'Bronze','S':'Silver','G':'Gold'}
arms=['T3','T4','EXP-A','EXP-B','EXP-AB']
colors=dict(zip(arms,['#34496b','#92568e','#ba4e24','#117864','#2860c0']))
g=read('geral').set_index('arm')
c=read('categorias').set_index(['arm','category'])
for field in ("materiais","estoque"):
    c[field+"_par"]=[dec(v)+" / "+fmt(mx) for v,mx in zip(c[field+"_diario"],c["max_"+field])]
w=read('mundos')
t=read('temporadas')
types=read('fabricadas')
m=read('ausencias')
flags=read('semaforo')
titles=read('titulos')
arms=[a for a in arms if a in g.index]
cur=[a for a in arms if a!='T4']
plt.rcParams.update({'font.family':'DejaVu Sans','font.size':10,'axes.spines.right':False,'axes.spines.top':False,'axes.spines.left':False,'axes.edgecolor':'#b2bfd0','axes.titleweight':'bold','text.color':'#203650','ytick.color':'#425875','xtick.color':'#425875','axes.labelcolor':'#425875'})
def finish(fig,stem,text):
    fig.text(.015,.02,text,fontsize=9,color='#425875')
    fig.savefig(figs/(stem+'.png'),dpi=160,facecolor='white')
    plt.close(fig)
def groupbars(stem,title,keys,variants,note):
    fig,axs=plt.subplots(1,len(keys),figsize=(13,4.8))
    fig.subplots_adjust(top=.74,bottom=.18,left=.06,right=.98,wspace=.30)
    fig.suptitle(title,x=.015,y=.97,ha='left',fontsize=17,fontweight='bold')
    for ax,(key,label,percent) in zip(axs,keys):
        width=.82/len(variants)
        for j,a in enumerate(variants):
            vals=[c.loc[(a,k),key] for k in names]
            ax.bar(np.arange(3)+width*(j-(len(variants)-1)/2),vals,width*.94,color=colors[a],label=a)
        ax.set_xticks(range(3),names.values())
        ax.set_title(label,fontsize=11,loc='left',pad=12)
        ax.set_axisbelow(True)
        ax.grid(axis='y',color='#dce3eb',linewidth=.7)
        if percent:ax.yaxis.set_major_formatter(PercentFormatter(1))
        ax.set_ylim(bottom=0)
    fig.legend(*axs[0].get_legend_handles_labels(),ncol=len(variants),frameon=False,loc='upper left',bbox_to_anchor=(.01,.91))
    finish(fig,stem,note)
groupbars('producao','Produção e presença nas pistas',[('fabrica_unidades','Unidades fabricadas',False),('uso_fabrica','Ocupação das fábricas',True),('GP','Presença nas corridas',True)],arms,'Sementes 530001 e 530002  •  100 temporadas por mundo  •  Participação por equipe e GP')
groupbars('carga','Peças disponíveis e transportadas',[('fracao_sem_dupla','Sem dois carros completos',True),('extras_viagem','Extras por viagem',False),('trocas_gp','Trocas no circuito por GP previsto',False)],cur,'A montagem foi observada antes do frete. A T4 não preservou as três medições no mesmo formato.')
fig,axes=plt.subplots(2,1,figsize=(12,7))
fig.subplots_adjust(top=.80,bottom=.14,left=.08,right=.97,hspace=.46)
fig.suptitle('Presença e endividamento em 100 temporadas',x=.015,y=.98,ha='left',fontsize=17,fontweight='bold')
for j,(ax,key,label) in enumerate(zip(axes,['sessoes','debt_real'],['Sessões com ao menos um carro','Dívida por equipe em milhões de US$ do ano 1'])):
    for a in arms:
        block=t[t.arm==a].groupby('year')[[key,'equipes']].sum()
        vals=block[key]/block.equipes/(1e6 if j else 96)
        ax.plot(vals.index,vals.values,color=colors[a],lw=1.65,label=a,ls={'EXP-AB':'--','EXP-B':':'}.get(a,'-'))
    ax.set_title(label,loc='left',fontsize=11)
    ax.set_xticks([1,10,25,50,75,100])
    ax.grid(color='#e3e8ef',lw=.7)
    ax.set_xlim(1,100)
    ax.set_ylim(bottom=0)
    if not j:ax.yaxis.set_major_formatter(PercentFormatter(1))
fig.legend(*axes[0].get_legend_handles_labels(),ncol=len(arms),loc='upper left',bbox_to_anchor=(.01,.94),frameon=False)
finish(fig,'evolucao','Temporada  •  As três categorias têm peso proporcional ao número de equipes. Linhas coincidentes podem se sobrepor.')
if preview:sys.exit()
md=['# Fórmula Empire · Relatório parcial do experimento industrial e logístico','SIM-ECO-004 · Continuação 29 · A0 V2 · 100 temporadas · 42 equipes por mundo']
def p(s):md.append(s)
def tab(h,rows):
    def line(a):return '| '+' | '.join(map(str,a))+' |'
    p('\n'.join([line(h),line(['---']*len(h))]+[line(r) for r in rows]))
def panel(headers,fields,variants=arms):
    tab(['Braço','Divisão',*headers],[[a,names[k]]+[fn(c.loc[(a,k),key]) for key,fn in fields] for k in names for a in variants])
def image(stem,caption):p(f'![{caption}](graficos/{stem}.png)')
def total(a,col):return g.loc[a,col]
def delta(a,b,k):return total(a,k)-total(b,k)
def link(name):return f'[{name}](tabelas/{name}.csv)'
p('## Situação na suspensão')
p('Os seis mundos principais terminaram. As execuções de verificação foram suspensas em 14 de dezembro de 2026. O último marco de progresso de uma execução parcial não é um arquivo anual completo. A análise usa exclusivamente saídas fechadas e verificadas.')
tab(['Braço','Semente','Mundo principal','Repetição','Auditoria adicional'],[[a,s,'100 temporadas','Suspensa após registro do ano 80' if a=='EXP-AB' and s==530001 else 'Idêntica','Idêntica' if a=='EXP-A' else 'Suspensa após registro do ano 80' if a=='EXP-AB' else 'Fora do escopo'] for a in ('EXP-A','EXP-B','EXP-AB') for s in (530001,530002)])
p('A validação independente do portão passou. A segunda aplicação da suíte aos seis mundos ficou pendente. A integridade financeira e física foi verificada em cada execução principal. A certificação de repetibilidade do EXP-AB está incompleta. As auditorias extras desse braço não forneceram arquivos anuais fechados. A T4 anterior permaneceu suspensa, com seus dados e arquivos em andamento preservados.')
p('## Resultado nas duas sementes comuns')
p('Os seis mundos novos somam 25.200 registros equipe-ano. As repetições servem apenas para verificação. A comparação principal usa 530001 e 530002 em todos os braços. A T4 permaneceu suspensa e entra como referência histórica. O controle experimental é a T3.')
tab(['Braço','Sessões M1','GPs/equipe-ano','Fabricadas','Compradas','Fábrica M2','Insolvência M3','Crises','Insolvências'],[[a,pct(r.M1),dec(r.gps_media),fmt(r.fabrica_unidades),fmt(r.compras),pct(r.M2),pct(r.M3),fmt(r.crisis),fmt(r.failure)] for a in arms for r in [g.loc[a]]])
p('**A fabricação de 100% das aquisições em A e AB é consequência da exclusividade.** O volume fabricado, as necessidades sem atendimento e a disponibilidade dos dois carros medem dimensões diferentes da capacidade industrial.')
image('producao','Unidades fabricadas, utilização das fábricas e participação em corridas')
p('### Contrastes pareados')
tab(['Comparação','M1','Presença em GPs','Fabricadas','Faltas de componentes','Extras/viagem','Frete por equipe-ano (US$)','Crises'],[[a+' menos '+b,pp(delta(a,b,'M1')),pp(delta(a,b,'GP')),fmt(delta(a,b,'fabrica_unidades')),fmt(delta(a,b,'faltantes')),dec(delta(a,b,'extras_viagem')),fmt(delta(a,b,'logistica_medio')),fmt(delta(a,b,'crisis'))] for a,b in [('EXP-A','T3'),('EXP-B','T3'),('EXP-AB','T3'),('EXP-AB','EXP-A'),('EXP-AB','EXP-B')]])
p('A e B isolam cada mudança sobre T3. AB menos A mede a capacidade logística adicional sem mercado. AB menos B mede a retirada do mercado com a nova logística. A interação é AB − A − B + T3. A tabela '+link('contrastes')+' permite conferir cada sinal por semente e divisão. Duas sementes não sustentam uma estimativa precisa de generalização. Ao mudar as decisões, as trajetórias e o consumo de sorteios podem divergir.')
p('## Diagnóstico')
p('DIAGNOSTICO')
from diagnostico29 import adicionar
adicionar(p,tab,read,fmt,dec,pct,link,figs,image,'https://github.com/brumluispaulo-cpu/F-rmula-1000-manager')
p('## Participação e montagem')
panel(['TL1','TL2','Classificação','Corrida','GPs disputados','GPs/equipe-ano','Sessões perdidas'],[('TL1',pct),('TL2',pct),('Q',pct),('GP',pct),('gps',fmt),('gps_media',dec),('sessoes_faltantes',fmt)])
p('Uma equipe participa quando ao menos um carro começa a sessão. Há 24 GPs e 96 sessões por equipe-ano. A contagem de largadas por carro está em '+link('categorias')+'.')
panel(['Equipes-ano sem dupla ao menos uma vez','Equipe-GPs sem dupla','Fração','Sem nenhum carro','Carros incompletos','Peças em falta'],[('equipe_ano_kit',fmt),('sem_dupla',fmt),('fracao_sem_dupla',pct),('sem_carro',fmt),('incompletos',fmt),('faltantes',fmt)],cur)
p('O inventário de montagem é observado depois das instalações e trocas na base e antes da viagem. Cada posição vazia, quebrada ou com condição zero conta uma vez por carro e GP. Uma falta persistente pode reaparecer. Isso mede necessidade imediata, sem estimar pedidos futuros. A tabela '+link('montagem')+' separa identidades e anos de equipe por semente. Uma equipe que muda de categoria pode aparecer nas duas.')
p('### Motivos das ausências')
rows=[]
for k in names:
    for a in arms:
        z=m[(m.arm==a)&(m.category==k)&(m.seed<=530002)&m.motivo.str.startswith('falta_')].groupby('motivo').n.sum().sort_values(ascending=False)
        rows.append([a,names[k],fmt(z.sum()),*[(i[6:].replace('_',' ')+' ('+fmt(v)+')') for i,v in z.head(3).items()],*['—']*max(0,3-len(z))])
tab(['Braço','Divisão','Carro-GPs perdidos','1º motivo','2º motivo','3º motivo'],rows)
p('A causa por carro é a primeira posição faltante registrada, seguida, quando aplicável, de restrições de piloto, pagamento ou abandono entre sessões. “Sem oferta” também aparece quando o mercado está desligado. Essa classificação não identifica por si só o impedimento à fabricação. Em '+link('ausencias')+', falta_ conta carro-GPs e ausencia_m1_ conta sessões da equipe pelo veículo que avançou mais. Empates podem combinar causas.')
p('## Projetos e fabricação')
panel(['Inícios','Conclusões','Fabricadas','Compradas','M2','Fábrica ocupada','Centros ocupados'],[('inicios',fmt),('projects',fmt),('fabrica_unidades',fmt),('compras',fmt),('M2',pct),('uso_fabrica',pct),('centros',pct)])
p('A ocupação é a razão entre dias de postos usados e disponíveis. Nos centros contam os trabalhos ainda em prazo no dia observado. Cada nível fornece os postos definidos na T3. A média agregada pondera pela capacidade. A tabela '+link('centros')+' detalha as sete especialidades. O valor n/d identifica ausência de medição comparável ou denominador zero.')
p('### Unidades fabricadas por tipo')
for k in names:
    p('#### '+names[k])
    a=types[(types.seed<=530002)&(types.categoria==k)].pivot_table(index='tipo',columns='arm',values='fabricadas',aggfunc='sum',fill_value=0)
    b=c.loc[('EXP-A',k)]
    tab(['Tipo',*arms,'Faltas A','Faltas AB'],[[i.replace('_',' ')]+[fmt(r.get(j,0)) for j in arms]+[fmt(c.loc[(j,k)].get('falta_'+i,0)) for j in ['EXP-A','EXP-AB']] for i,r in a.iterrows()])
p('As tabelas '+link('fabricadas')+' e '+link('categorias_mundos')+' discriminam quantidades por semente. A coluna falta_ de cada componente conta posições sem atendimento na base. A Bronze não usa turbo ou ERS.')
p('### Matéria-prima e estoque')
panel(['Compras','Consumo em projetos','Consumo na fábrica','Vendas','Materiais méd./máx.','Peças méd./máx.'],[('compras_material',fmt),('consumo_dev',fmt),('consumo_fabrica',fmt),('vendidas_materiais',fmt),('materiais_par',str),('estoque_par',str)],cur)
p('Compras incluem o lote anual e as unidades avulsas incorporadas a projetos e fabricação. O saldo físico foi conciliado por mundo. Estoque mede peças sobressalentes utilizáveis na amostragem diária da T3. As médias são por equipe-dia e os máximos correspondem a uma equipe em um dia.')
p('## Logística')
image('carga','Incompletude da dupla, volume de carga e trocas')
panel(['Viagens','Extras','Por viagem','Por GP previsto','Trocas na base','Trocas no circuito','Por GP previsto','Frete/ano (US$)'],[('viagens',fmt),('transportadas',fmt),('extras_viagem',dec),('extras_gp',dec),('trocas_TL1',fmt),('trocas_pista',fmt),('trocas_gp',dec),('logistica_medio',fmt)],cur)
p('As trocas na base precedem TL1. As trocas no circuito incluem transições para TL2, classificação e corrida, incluindo compra emergencial instalada quando permitida. GPs previstos incluem ausências. Viagens contam frete pago. Em B, cada manifesto distribui os extras alternadamente entre os dois carros, preservando a ordem de prioridade e o acesso compartilhado no circuito. A carga exclui componentes instalados.')
loads=read('transportadoras')
tab(['Transportadora','Limite por carro B/AB','Equipe B/AB','Pico B carro 1 / 2','Pico AB carro 1 / 2'],[[f'E{i}',9+5*i,18+10*i]+[' / '.join(fmt(h['max_'+str(seat)].max()) for seat in (1,2)) if h.viagens.sum() else 'sem viagem' for j in ['EXP-B','EXP-AB'] for h in [loads[(loads.empresa==f'E{i}')&(loads.arm==j)]]] for i in range(1,6)])
p('Os limites de 10, 15, 20, 25 e 30 extras por equipe permanecem em T3 e A. Para B e AB, a escolha da empresa considera até 68 extras e mantém as mesmas verificações financeiras. Fretes, engenheiros e mecânicos conservam as tabelas da T3. Ver '+link('transportadoras')+'.')
ff=read('fretes')
def freight(a):
    h=ff[ff.arm==a]
    return [h[h.transportadora=='E1'].viagens.sum()/h.viagens.sum(),h.base_E1.sum()/8400,h.adicional.sum()/8400]
tab(['Braço','Viagens em E1','Parcela E1 (US$)','Adicional (US$)'],[[a,pct(x),fmt(y),fmt(z)] for a in cur for x,y,z in [freight(a)]])
p(f'A diferença B menos T3 em frete por equipe-ano foi de US$ {fmt(delta("EXP-B","T3","logistica_medio"))}. Desse valor, US$ {fmt(freight("EXP-B")[2]-freight("T3")[2])} correspondem à mudança no adicional por empresas acima de E1. A parcela E1 aplica o preço básico da categoria a todas as viagens realizadas. A soma foi conciliada em centavos com a despesa registrada por ano, semente e divisão.')
p('## Finanças e competição')
image('evolucao','Presença e dívida em 100 temporadas')
panel(['Entradas','Saídas','Caixa','Dívida','Logística','Crises','Insolvências','M3'],[('income_medio',mi),('expenses_medio',mi),('cash_medio',mi),('debt_medio',mi),('logistica_medio',mi),('crisis',fmt),('failure',fmt),('M3',pct)])
p('Valores médios em milhões de US$ do ano 1 por equipe-ano, deflacionados por 1,03 elevado ao ano menos um. Entradas incluem empréstimos e saídas incluem serviço da dívida. Caixa e dívida são saldos finais. Na T4, a logística é medida pelo consumo para remover o efeito do pagamento antecipado. Crises e insolvências contam anos-equipe. O mesmo participante pode reincidir.')
scores=read('classificacao')
rr=[]
for k in names:
    for a in arms:
        cat=c.loc[a,k]
        subset=titles[(titles.arm==a)&(titles.seed<=530002)&(titles.category==k)&(titles['from']==1)&(titles.to==100)]
        rank=scores[(scores.arm==a)&(scores.seed<=530002)&(scores.category==k)]
        rr.append([a,names[k],fmt(cat.promocoes),fmt(cat.rebaixamentos),dec(subset.distinct.mean()),fmt(subset.HHI.mean(),3),pct(subset.share.mean()),fmt((rank.empatadas_lider>1).sum()),fmt((rank.pontos_totais==0).sum())])
tab(['Braço','Divisão','Subidas','Descidas','Campeãs','HHI','Perfil líder','Empates no topo','Anos sem pontos'],rr)
p('Subidas e descidas contam mudanças efetivas por categoria de origem entre os anos 1 e 100. Campeãs distintas, concentração HHI e participação do perfil mais vencedor são médias dos dois mundos em 100 anos. HHI soma os quadrados das fatias de títulos por equipe. Empates e anos sem pontos contam temporadas-mundo. A T3 ordena empates pelo identificador da equipe. Um título sem pontos não comprova superioridade esportiva.')
p('## Semáforo de aceite')
labels=['D26-A · integridade','M1 · sessões ≥ 99%','M2 · unidades ≥ 50%','M3 · insolvência < 10% ao ano','D26-B · insolvência inicial < 2%','Pequenas da Bronze em crise até T5 ≤ 30%','Crises anuais desde T5 ≤ 10%','Bronze ≥ 22 GPs','Bronze → Gold entre 25% e 70%','HHI Gold ≤ 0,25','Ao menos seis campeãs Gold','Perfil líder ≤ 40%','Contratações T5','Contratações T30','Contratações T100','Idade Bronze','Idade Silver','Idade Gold']
series=arms+['T4_40']
rs=[]
for i,(k,h) in enumerate(flags.groupby('indicador',sort=False)):
    def light(a):
        r=h[h.arm==a].iloc[0]
        if k=='D26A' and a=='EXP-AB':return '1/2 · 1 pendente'
        if k.startswith('D85'):return ('🟢 ' if r.fracao_ou_mediana_D85>=22 else '🔴 ')+dec(r.fracao_ou_mediana_D85)
        return ('🟢 ' if r.aprovados==r.mundos else '🟡 ' if r.aprovados else '🔴 ')+str(int(r.aprovados))+'/'+str(int(r.mundos))
    rs.append([k.replace('_',' ') if k.startswith('D85') else labels[i]]+[light(j) for j in series])
tab(['Critério',*arms,'T4 parcial (40)'],rs)
p('Verde indica aprovação de todos os mundos, amarelo de parte deles e vermelho de nenhum. D85 apresenta a mediana entre mundos das medianas dos GPs por equipe-ano na Bronze. A cor compara o resultado com 22. A tabela '+link('D85')+' inclui médias e medianas das três categorias. A T4 de 40 mundos abrange 530001–530040 e inclui as duas sementes comuns. Os dois diretórios incompletos foram excluídos.')
p('D26-A usa integridade por mundo e repetição no portão. D26-B usa os critérios da T3. O recorte de pequenas equipes considera as seis da Bronze de idade inicial até dois anos. Os critérios de títulos da Gold usam anos 51–100. Contratações exigem um funcionário e 0,3 piloto por equipe em média no ano. O módulo da correlação entre idade inicial e pontos deve cair à metade até T5 frente a T1. Correlações indefinidas não passam.')
p('### Indicadores por semente')
tab(['Braço','Semente','M1','M2','M2 por gasto','M2 na primeira instalação','M3 anual máx.','Anos fora','Identidades insolventes'],[[a,int(r.seed),pct(r.M1),pct(r.M2),pct(r.M2_gasto),pct(r.M2_instalacao_geral),pct(r.pico_M3),fmt(r.anos_fora),pct(r.M3_ever)] for a in arms for r in w[(w.arm==a)&(w.seed<=530002)].itertuples()])
p('M1 usa 96 sessões por equipe-ano. M2 exclui reparos e abertura. A primeira instalação considera uma vez cada identificador de peça. M3 falha quando cinco ou mais das 42 equipes se tornam insolventes em qualquer ano. A fração de identidades afetadas conta cada equipe uma única vez por mundo. Os valores anuais constam em '+link('crises')+'.')
p('### T4 suspensa')
panel(['Sessões','GPs/equipe-ano','Fabricadas','M2','Projetos','Caixa (mi)','Crises','Insolvências'],[('M1',pct),('gps_media',dec),('fabrica_unidades',fmt),('M2',pct),('projects',fmt),('cash_medio',mi),('crisis',fmt),('failure',fmt)],['T4_40'])
p('Os totais desta seção têm vinte vezes a exposição da comparação pareada. A T4 combina D105 a D112, incluindo vencimento de projetos e antecipação de serviços. Nenhuma diferença com a T4 identifica isoladamente o efeito do mercado ou do transporte. A T4 não guardou carga por carro, primeiras instalações, montagem, materiais físicos, estoque diário ou ocupação diária dos centros no formato desta rodada. Campos vazios indicam indisponibilidade.')
p('## Validação técnica e arquivos')
code=Path('/tmp/codigo29').read_text().strip()
repo='https://github.com/brumluispaulo-cpu/F-rmula-1000-manager'
p(f'Controle [T3 publicada]({repo}/commit/78b952b932acaa14f158e7a85eade55ff7e76857) · [Código executado]({repo}/commit/{code}) · [Suíte independente]({repo}/commit/a2f28f5c93f590a43fd393ce56646eb265617407)')
p('As chaves A e B são independentes. A suprime ofertas semanais e mensais, compras novas, usadas, expressas e emergenciais. A T3 mantém seus próprios componentes iniciais, lacunas de projeto, matéria-prima, pneus, reparos, venda para terceiros, sucata e reciclagem. Nenhuma peça gratuita foi acrescentada. B altera apenas a capacidade de extras e o respectivo limite de escolha da transportadora.')
p('Os testes locais verificaram combinações de chaves, ausência de geração, fabricação como opção única, bloqueio de resgate, capacidades e escolha de transportadora. O contrato do PR 99 verificou o modelo-base com as chaves desligadas e os registros financeiros do controle. As regras experimentais de B são conferidas nos testes específicos e em cada manifesto de viagem.')
tests=read('testes')
tab(['Verificação','Quantidade','Unidade','Resultado'],tests.values.tolist())
p('A comparação byte a byte do controle cobre nove saídas e o manifesto de cada mundo. As seis execuções concluídas guardam hashes dos nove fluxos originais antes da compactação do conjunto local. Cada repetição concluída compara esses hashes e os bytes dos arquivos retidos, incluindo dados anuais e instrumentação. Os testes financeiros conferem abertura mais entradas menos saídas contra fechamento, continuidade entre anos e teto. O balanço de peças concilia estoque inicial, nascimentos, estoque final, estudos e vendas. As vendas de materiais têm contabilidade separada.')
p('A coleta industrial da regressão acrescenta contadores separados dos arquivos da T3. O processamento posterior das primeiras instalações lê a referência do controle e as saídas por unidade nos braços novos. Os dados brutos e os checkpoints permanecem locais. O script rodada.sh pressupõe esses controles locais, o inventário fase29/t4.sha256, os catálogos em model e a suíte do PR 99 ao lado de sim_eco_004. O arquivo '+link('inventario_T4')+' contém os pares de caminho e hash do inventário. A consolidação parcial usa analise29.py, resultados.py e relatorio.py.')
p('Saldos e fluxos nominais brutos estão em centavos, colunas com sufixo real em US$ do ano 1, taxas em frações e contagens em unidades. As siglas B, S e G correspondem a Bronze, Silver e Gold. As tabelas de temporadas e contrastes usam duas sementes. T4_40 identifica o acumulado histórico. '+link('categorias_mundos')+' e '+link('mundos')+' guardam todas as sementes. Os resultados são descritivos, sem recalibração.')
p('[Manifesto SHA-256](SHA256SUMS) · [Código](src) · [Gráficos](graficos)')
p(' · '.join(link(k.stem) for k in sorted(tables.glob('*.csv'))))
cov=read('cobertura_centros')
active=cov[(cov.arm=='EXP-A')&(cov.category=='B')&(cov.centro=='aero')&cov.ativo_no_fechamento]
aa=c.loc['EXP-A','B'];ab=c.loc['EXP-AB','B'];ctrl=c.loc['T3','B']
diagnostic=[
f'**Disponibilidade na largada.** Na Bronze, os GPs disputados passaram de {dec(ctrl.gps_media)} por equipe-ano na T3 para {dec(aa.gps_media)} em A e {dec(ab.gps_media)} em AB. Em A houve {fmt(aa.sem_carro)} eventos sem nenhum carro completo antes do frete em {fmt(aa.equipes*24)} previstos. O aumento do espaço para transportar extras só atua após essa verificação.',
f'**Assoalho.** Em A, a Bronze teve {fmt(aa.falta_assoalho)} faltas de assoalho para {fmt(aa.incompletos)} carros incompletos ({pct(aa.falta_assoalho/aa.incompletos)}). Em AB foram {fmt(ab.falta_assoalho)} para {fmt(ab.incompletos)}. Na T3 eram {fmt(ctrl.falta_assoalho)} para {fmt(ctrl.incompletos)}. Podem faltar várias peças no mesmo carro. A série conta posições em cada GP e não pedidos únicos.',
f'**Capacidade e projetos.** A fábrica da Bronze em A ocupou {pct(aa.uso_fabrica)} dos postos-dia. Entre {fmt(active.equipes_ano.sum())} anos-equipe com centro aerodinâmico disponível no fechamento, {fmt(active.sem_gp.sum())} terminaram sem disputar GP. Assim, ausência de centro ao fim do ano não explica sozinha a inatividade. A T3 começa sem projeto próprio de assoalho e seleciona desenvolvimentos pela relação entre ganho estimado e custo, com exceção do perfil ineficiente. A hipótese de que essa prioridade adia o primeiro assoalho é compatível com os resultados. O registro não atribui cada falta a uma decisão específica nem demonstra disponibilidade diária de pessoal, projeto, verba ou material.',
f'**Escala industrial.** A fabricou {fmt(total("EXP-A","fabrica_unidades"))} peças para substituir uma oferta total de {fmt(total("T3","obtidas"))} aquisições no controle. A mudança em fabricação foi de {fmt(delta("EXP-A","T3","fabrica_unidades"))} unidades e a de aquisições totais foi de {fmt(delta("EXP-A","T3","obtidas"))}. Menos corridas também reduzem desgaste e demanda, portanto a diferença de volume não equivale ao déficit técnico.',
f'**Frete e finanças.** B variou a participação em corridas em {pp(delta("EXP-B","T3","GP"))} sobre T3 e AB em {pp(delta("EXP-AB","EXP-A","GP"))} sobre A. Sem mercado, o número de insolvências passou de {fmt(total("T3","failure"))} em T3 para {fmt(total("EXP-A","failure"))} em A. Os custos de participação e a exposição às corridas mudaram junto com as receitas. A frequência de insolvência isolada não mede a capacidade de competir.'
]
md[md.index('DIAGNOSTICO')]='\n\n'.join(diagnostic)
(base/'RELATORIO.md').write_text('\n\n'.join(md)+'\n')
