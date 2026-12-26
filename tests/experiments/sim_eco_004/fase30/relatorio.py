"""Relatório de leitura do portão, sem executar mundos."""
from pathlib import Path
import pandas as pd
import numpy as np
import matplotlib as mpl
mpl.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.ticker import PercentFormatter
base=Path('fase30/entrega')
figs=base/'graficos'
figs.mkdir(parents=True,exist_ok=True)
tbl=base/'tabelas'
def read(k):return pd.read_csv(tbl/(k+'.csv'))
def save(k,h):h.to_csv(tbl/(k+'.csv'),index=False,float_format='%.12g')
def fm(x,n=0):return 'n/d' if pd.isna(x) else f'{x:,.{n}f}'.translate(str.maketrans(',.','.,'))
def dec(x):return fm(x,2)
def pct(x):return dec(100*x)+'%' if pd.notna(x) else 'n/d'
def mi(x):return dec(x/1e6)
def pp(x):return dec(x*100)+' p.p.'
arms=['T3','EXP-AB','IND30']
names={'B':'Bronze','S':'Silver','G':'Gold'}
colors=['#384C67','#BC591B','#007969']
g=read('geral').set_index('arm')
c=read('categorias').set_index(['arm','category'])
t=read('temporadas')
for j,k in enumerate(['TL1','TL2','Q','GP']):c[k]=c['sessao_'+str(j)]/(24*c.n)
m=read('mundos');z=read('D85')
mat=read('composicao').set_index('categoria')
cl=read('classes')
b=read('motivos').set_index('categoria')
pr=read('projetos');tech=read('tecnologia')
a=read('metas')
assert len(m)==6 and m.D26A.all()
mpl.rcParams.update({'font.family':'DejaVu Sans','font.size':10,'text.color':'#17334c','axes.spines.top':False,'axes.spines.right':False,'axes.spines.left':False,'axes.edgecolor':'#cad6df','ytick.color':'#364e64','xtick.color':'#364e64'})
def chart(file,heading,series,unit):
    fig,axs=plt.subplots(3,1,figsize=(12,8.6),sharex=True)
    fig.suptitle(heading,x=.02,y=.98,ha='left',fontsize=17,fontweight='bold')
    fig.subplots_adjust(top=.84,hspace=.36,left=.09,right=.98,bottom=.11)
    for ax,(k,lab) in zip(axs,names.items()):
        for idx,(arm,d) in enumerate(series):
            h=d[d.category==k].sort_values('year')
            ax.plot(h.year,h.value,lw=1.65,color=colors[idx],label=arm,ls='--' if idx==2 else '-')
        ax.set_xlim(1,100);ax.set_xticks([1,10,25,50,75,100])
        ax.set_ylim(0,1.03 if unit=='%' else 100)
        if unit=='%':ax.yaxis.set_major_formatter(PercentFormatter(1))
        ax.set_title(lab,loc='left',fontweight='bold',fontsize=11)
        ax.grid(color='#dbe3eb',lw=.7)
    fig.legend(*axs[0].get_legend_handles_labels(),loc='upper left',bbox_to_anchor=(.01,.935),ncol=3,frameon=False)
    fig.text(.02,.02,'Temporada   •   Sementes 530001 e 530002   •   A0 V2   •   42 equipes por mundo',fontsize=9)
    fig.savefig(figs/(file+'.png'),dpi=155);plt.close(fig)
chart('participacao','Presença nas sessões por categoria',[(j,t[t.arm==j].assign(value=t.M1)) for j in arms],'%')
chart('atributos','IND30 · Atributos médios das unidades fabricadas',[(label,tech.rename(columns={'ano':'year','categoria':'category',k:'value'})) for label,k in [('Confiabilidade','confiabilidade'),('Durabilidade','durabilidade'),('Desempenho','desempenho')]],'pontos')
md=[]
def p(s):md.append(s)
def table(h,rows):
    def line(v):
        assert len(v)==len(h)
        return '| '+' | '.join(map(str,v))+' |'
    p('\n'.join([line(h),line(['---']*len(h))]+[line(r) for r in rows]))
def panel(h,fields):
    table(['Divisão','Cenário']+h,[[name,j]+[fn(c.loc[(j,k),field]) for field,fn in fields] for k,name in names.items() for j in arms])
def tr(name):return f'[{name}](tabelas/{name}.csv)'
def delta(col):return g.loc['IND30',col]-g.loc['EXP-AB',col]
def light(n):return ['🔴 0/2','🟡 1/2','🟢 2/2'][int(n)]
p('# Fórmula Empire · Reformulação industrial')
p('SIM-ECO-004 · Continuação 30 · Portão nas sementes 530001 e 530002 · A0 V2 · 100 temporadas por mundo')
p('## Resultado do portão')
p('**D26-A passou nas duas sementes.** O novo cenário IND30 aplica D113–D125 ao EXP-AB. O controle T3 conserva o mercado de componentes e a logística original. EXP-AB e IND30 têm mercado de componentes fechado e limites de 14, 19, 24, 29 e 34 extras por carro. Os 8.400 anos-equipe do novo cenário são contados uma vez. A repetição serve apenas à conferência.')
table(['Cenário','M1','GPs por ano','Inícios','Conclusões','Fabricadas','Compradas','Crises','Insolvências'],[[j,pct(r.M1),dec(r.gp_media),fmt1,fmt2,fm(r.fabrica_unidades),fm(r.compras),fm(r.crisis),fm(r.failure)] for j in arms for r in [g.loc[j]] for fmt1,fmt2 in [(fm(r.inicios),fm(r.projects))]])
p(f'Frente ao EXP-AB, a participação em sessões variou {pp(delta("M1"))}, a produção mudou em {fm(delta("fabrica_unidades"))} unidades e as insolvências em {fm(delta("failure"))} anos-equipe. A participação da fabricação nas aquisições chega a 100% por construção nos dois cenários sem mercado. A produção absoluta e a disponibilidade de carros permitem avaliar a entrega industrial.')
p('## Pré-temporada e primeira temporada')
short=read('portao_curto')
kits=read('pre_temporada')
table(['Semente','Divisão','Pacote','Duplas no GP1','Conclusões de assoalho¹','M1','GPs/ano','Centros','Engenheiros','Fábrica'],[[r.seed,names[r.categoria],r.arm,(fm(r.duplas)+'/'+fm(r.n) if pd.notna(r.duplas) else 'n/d'),fm(r.conclusoes_assoalho),pct(r.M1),dec(r.gps),pct(r.centros),pct(r.engenheiros),pct(r.fabrica)] for r in short.sort_values(['seed','categoria','arm']).itertuples()])
p('¹ Inclui novas versões no decorrer da primeira temporada. Desligar a hierarquia reproduziu byte a byte o núcleo D113–D123 no teste de um ano. Nele, nenhum projeto de assoalho foi iniciado e nenhuma equipe disputou um GP. A execução parcial anterior foi interrompida e não entra nas comparações de cem anos.')
p('Com D124 e D125, a fila incluiu todos os 1.196 pares de equipe e tipo nas duas sementes antes do GP1. O assoalho concorreu com as demais lacunas do primeiro kit. Na Bronze, a primeira versão ficou disponível em média no dia '+dec(kits.query('categoria=="B" and tipo=="assoalho"').primeira_versao.mean())+'. As 32 equipes Bronze, 15 das 28 Silver e 8 das 24 Gold tinham a biblioteca completa e os dois carros prontos antes da primeira sessão. Todas as posições de peça ausentes coincidiam com projeto ainda indisponível.')
p('Das 29 equipes sem dupla, 26 registraram reserva mínima, uma registrou verba mínima e duas aguardavam a conclusão do assoalho. A contagem usa uma linha por equipe para o assoalho. O bloqueio é a última avaliação até o GP1. D37 foi preservada. O portão curto mede a capacidade de executar as regras, sem exigir que equipes sem recursos recebam peças. '+tr('pre_temporada')+' mostra o dia de início, a primeira versão e as peças instaladas por equipe e tipo. O dia zero indica versão de abertura. Células vazias de data indicam ausência do evento até o GP1.')
h=read('biblioteca')
p('### Cobertura nas cem temporadas')
table(['Divisão','Tipo','Projeto válido no GP1','Posições abastecidas no GP1','Dias sem projeto por equipe-ano','Inícios para primeira cobertura'],[[names[r.categoria],r.tipo.replace('_',' '),pct(r.gp1_validos/r.equipes),pct(r.gp1_unidades/(2*r.equipes)),dec(r.dias_sem/r.equipes),fm(r.p1)] for r in h.sort_values(['categoria','tipo']).itertuples()])
p('A biblioteca é medida a cada dia, e a data de corte anual é o primeiro GP. '+tr('prioridades')+' detalha cada semente, categoria, ano e componente. Dias sem versão incluem tempo de trabalho efetivo. Quando ainda não há projeto iniciado, a classificação usa o último impedimento observado. As sete colunas de prioridade contabilizam ordens iniciadas. Uma peça adaptada permanece válida até ser substituída.')
levels=['Cobertura','Adaptados','Risco','Confiabilidade','Durabilidade','Desempenho','Complexidade e custo']
table(['Divisão']+levels,[[name]+[fm(h.loc[h.categoria==k].get('p'+str(i),pd.Series(dtype=float)).sum()) for i in range(1,8)] for k,name in names.items()])
p('A ausência de limiares numéricos em D124 exigiu uma leitura operacional. A IA compara confiabilidade e durabilidade estimadas com a média da biblioteca da equipe. Desempenho antecede complexidade enquanto houver margem técnica. Projetos urgentes dispensam testes opcionais para poupar prazo e verba. A escolha da modalidade e os limites físicos e financeiros permanecem os da base. Os critérios completos constam em [Leituras técnicas](LEITURAS.md).')

p('## Participação e peças ausentes')
panel(['TL1','TL2','Classificação','Corrida','GPs/ano','Sem dupla¹','Peças faltantes','Assoalho'],[('TL1',pct),('TL2',pct),('Q',pct),('GP',pct),('gp_media',dec),('dupla_incompleta',pct),('faltantes',fm),('falta_assoalho',fm)])
p('¹ Fração de equipe-GPs em que pelo menos um carro estava incompleto antes do frete. Uma posição sem peça pode voltar a ser contada em outro GP. Para presença, basta um carro iniciar. O denominador anual é de 24 GPs e 96 sessões por equipe.')
p('![Evolução da presença por categoria](graficos/participacao.png)')
p('### Assoalho e presença por divisão')
for k in names:
    before=c.loc['EXP-AB',k];now=c.loc['IND30',k]
    q=pr[(pr.categoria==k)&(pr.tipo=='assoalho')]
    p(f'**{names[k]}** · A média de GPs passou de {dec(before.gp_media)} para {dec(now.gp_media)}. O IND30 iniciou {fm(q.iniciados.sum())} projetos de assoalho e concluiu {fm(q.concluidos.sum())}. A falta de assoalhos passou de {fm(before.falta_assoalho)} para {fm(now.falta_assoalho)} posições em carro-GPs.')
p('### Por que ainda faltam carros')
hm=h.groupby('categoria').sum(numeric_only=True)
table(['Divisão','Dias sem versão¹','Reserva mínima','Dívida','Sem centro','Sem quadro','Em desenvolvimento'],[[names[k],fm(r.dias_sem)]+[pct(r[key]/r.dias_sem) for key in ['dias_reserva_minima','dias_divida','dias_sem_centro','dias_sem_quadro','dias_andamento']] for k,r in hm.iterrows()])
p('¹ Cada componente ausente de uma equipe soma um dia. A tabela mostra as causas principais, sem esgotar as possibilidades. A reserva mínima liderou nas três divisões. O patrimônio inicial da D117 não impede perda posterior de centros. O mecanismo herdado de insolvência liquida instalações após 120 dias de atraso. Não há registro individual que permita vincular toda falta de centro a uma liquidação específica.')
absent=read('ausencias')
v=absent[absent.arm=='IND30'].groupby(['category','motivo']).n.sum().unstack(fill_value=0)
assert all(v.loc[k].sum()==c.loc[('IND30',k),'n']*96-c.loc[('IND30',k),'sessoes'] for k in names)
table(['Divisão','Sessões perdidas','Projeto','Desgaste','Reserva','Caixa','Prazo','Teto logístico','Demais e combinações'],[[names[k],fm(v.loc[k].sum())]+[fm(x) for x in vals]+[fm(v.loc[k].sum()-sum(vals))] for k in names for vals in [[v.loc[k].get('ausencia_m1_'+j,0) for j in ['projeto','desgaste','reserva','caixa','prazo','teto_logistica']]]])
p('O principal motivo isolado na Bronze foi falta de projeto. Na Silver e na Gold foi desgaste. A classificação usa a primeira peça ausente registrada por carro e agrupa causas simultâneas dos carros com maior presença. É uma descrição operacional. Outras falhas podem coexistir. A cobertura inicial da Bronze não persistiu por todo o horizonte.')
p('Nenhuma ordem chegou à última prioridade de redução de complexidade. A hipótese é que as demandas de reposição e a margem para desempenho ocuparam as oportunidades restantes. O ensaio não isolou as duas causas. A regra de escolha de projeto também não substitui os critérios financeiros da base.')

p('## Desenvolvimento e capacidade')
panel(['Iniciados','Concluídos','Fábrica','Centros','Engenheiros','Estoque médio','Projetos válidos¹'],[('inicios',fm),('projects',fm),('util_fab',pct),('util_dev',pct),('util_eng',pct),('estoque_medio',dec),('projetos_validos',dec)])
p('¹ Média diária de versões fabricáveis por equipe. Ocupação de instalações usa postos-dia, e a dos engenheiros divide dias de alocação pelos dias do quadro de projeto. O estoque soma sobressalentes utilizáveis por equipe-dia. As medidas ausentes nos controles aparecem como n/d.')
labels={'avaliacoes':'Avaliações','iniciados':'Projetos iniciados','bloqueadas':'Avaliações sem início','divida':'Obrigações pendentes','recuperacao':'Recuperação','sem_quadro':'Equipe técnica ausente','reserva_minima':'Reserva mínima','fim_ano':'Após o dia 320','orcamento_minimo':'Verba mínima','sem_opcao':'Sem opção disponível','ocupados':'Engenheiros ocupados','teto':'Teto disponível','orcamento':'Verba do projeto','reserva':'Reserva do perfil'}
table(['IND30 · Motivos',*names.values()],[[v]+[fm(b.loc[k].get(field,0)) for k in names] for field,v in labels.items()])
p('Uma avaliação pode gerar uma ordem e uma nova busca em seguida. Os bloqueios contam buscas sem início, inclusive verificações repetidas. As verificações gerais podem bloquear a busca inteira antes da escolha de um tipo. '+tr('projetos')+' distingue candidaturas, falta de centro, trabalho já em andamento, lotação e impedimento financeiro por componente. Um candidato pode reaparecer no mês seguinte.')
p('### Fabricação por tipo e categoria')
q=read('fabricadas').groupby(['componente','arm','div']).quantidade.sum()
table(['Componente']+[s+' '+k for k in names for s in arms],[[i.replace('_',' ')]+[fm(q.get((i,j,k),0)) if not(k=='B' and i in ('ers','turbo')) else '—' for k in names for j in arms] for i in sorted(q.index.get_level_values(0).unique())])
p('## Materiais e efeito do piso')
classes=['baixa','media','alta','muito_alta','rara']
table(['IND30','Unidades de material','Baixa','Média','Alta','Muito alta','Rara','Material US$/peça'],[[names[k],fm(r.unidades)]+[pct(r[j]/r.unidades) for j in classes]+[dec(r.valor_materiais/r.pecas)] for k,r in mat.iterrows()])
table(['Composição','Peças','Conf.','Durab.','Desemp.','Complex.','Vida km','Custo US$','Piso acionado'],[[k,fm(r.pecas),dec(r.confiabilidade),dec(r.durabilidade),dec(r.desempenho),dec(r.complexidade),fm(r.vida),fm(r.custo_medio),pct(r.fracao_piso)] for k in classes+['mista'] for r in [cl.set_index('classe').reindex([k]).iloc[0].fillna({'pecas':0})]])
p('Uma peça mista combina classes. As participações da primeira tabela usam unidades físicas de material. A segunda usa uma observação por peça, com vida teórica em km. Custo completo em US$ do ano 1 inclui a matéria-prima retirada do estoque. As médias de qualidade são descritivas e dependem também do projeto, do tipo e do momento da aquisição.')
table(['Divisão','Baixa com piso','Sem piso¹','Escolha diferente','Mais baixa²','Menos baixa²','Peças elevadas'],[[names[k],pct(r.fracao_baixa),pct(r.fracao_baixa_sem_piso),fm(r.mudou_pelo_piso),fm(r.baixa_mais),fm(r.baixa_menos),pct(r.fracao_piso)] for k,r in mat.iterrows()])
p('¹ Reavaliação local da escolha, mantendo orçamento, estoque, horizonte, projetos e precisão. Não simula a economia sem piso. ² Contagem de ordens que usaram mais ou menos unidades da classe baixa em decorrência do piso.')
share=mat.baixa.sum()/mat.unidades.sum()
other=mat.baixa_sem_piso.sum()/mat.unidades.sum()
p(f'**A classe baixa representou {pct(share)} das unidades de material.** O cálculo sem piso na mesma decisão resultou em {pct(other)}, diferença de {pp(share-other)} A composição vencedora mudou em {fm(mat.mudou_pelo_piso.sum())} de {fm(mat.pecas.sum())} fabricações. A incidência da classe barata e o efeito incremental do piso são medidas distintas. Não foi definido um limite normativo de vantagem excessiva.')
p('### Quanto a classe barata ganha com o piso')
pf=read('piso_classe')
table(['Classe elegível','Peças','Piso aplicado','Δ confiabilidade','Δ durabilidade','Δ desempenho','Δ vida km'],[[r.classe,fm(r.pecas),pct(r.fracao_piso)]+[fm(getattr(r,k)-getattr(r,k+'_antes'),4) for k in ['confiabilidade','durabilidade','desempenho','vida']] for r in pf[pf.excecao=='nenhuma'].itertuples()])
p('O ganho é a diferença média entre atributos da mesma peça após e antes do piso, incluindo unidades cuja qualidade já superava 40. As peças de abertura e as adaptadas estão fora desta tabela. A alta incidência nas peças de material baixo concentra benefícios de confiabilidade e desempenho. A vida útil média quase não muda. Mesmo sem a proteção na escolha local, a classe baixa continuaria majoritária. O resultado sustenta uma vantagem adicional, mas não determina se ela é excessiva. A seleção usa a média antes de aplicar o piso, uma aproximação que não integra toda a distribuição. Também não se observa como projetos, desgaste, estoque e orçamento evoluiriam sem D104.')

p('![Evolução tecnológica anual](graficos/atributos.png)')
for k,name in names.items():
    h=tech[tech.categoria==k].set_index('ano')
    def span(col):return ' → '.join(dec(h[col].get(y,np.nan)) for y in (1,100))
    p(f'**{name}**, do ano 1 ao 100 · Confiabilidade {span("confiabilidade")}, durabilidade {span("durabilidade")}, desempenho {span("desempenho")} e complexidade {span("complexidade")}.')
p('As medições usam atributos no nascimento das unidades fabricadas, após os ajustes e as exceções de abertura D10 e adaptação D54. As séries por janela, componente, exceção e posição do ciclo permitem separar composição tecnológica e mudança de regulamento. Um valor ausente não significa qualidade zero.')
zero=read('utilidade_zero')
p(f'**Peças com utilidade zero.** Houve {fm(zero.pecas.sum())} unidades com confiabilidade zero, das quais {fm(zero[zero.excecao=="d54"].pecas.sum())} eram adaptadas. Uma verificação auxiliar interrompeu as duas primeiras trajetórias conjuntas após o ano 40 ao exigir utilidade positiva. O registro corrigido exclui somente a divisão indefinida de preço por utilidade. O custo permanece na despesa de fabricação, sem elevação dos atributos. A primeira temporada foi repetida sem diferença de bytes. '+tr('utilidade_zero')+' discrimina valores em centavos nominais.')
p('## Custos, caixa e solvência')
panel(['Projetos','Fabricação','Compras externas','Reparos','Caixa','Dívida','Crises','Insolvências'],[('D_projetos_medio',mi),('D_fabricacao_medio',mi),('D_externa_medio',mi),('D_reparos_medio',mi),('cash_medio',mi),('debt_medio',mi),('crisis',fm),('failure',fm)])
p('Valores em milhões de US$ do ano 1 por equipe-ano, deflacionados por 1,03 elevado aos anos transcorridos. Caixa e dívida são saldos de fechamento. Fabricação inclui compras avulsas incorporadas às ordens. O lote anual é pago à parte. Projetos incluem revisões. Crises e insolvências contam anos-equipe e admitem reincidência.')
table(['Divisão','Cenário','Fabricação US$/unidade','Obtenção e reparos US$/ano¹','Material em projetos','Material em peças'],[[name,j,fm(r.custo_por_unidade),fm(r.D_fabricacao_medio+r.D_externa_medio+r.D_reparos_medio),fm(r.consumo_dev),fm(r.consumo_fabrica)] for k,name in names.items() for j in arms for r in [c.loc[j,k]]])
p('¹ Desembolso anual médio de fabricação, aquisição externa e reparo, incluindo estoque e primeiro kit. É uma medida ampla de reposição. A rubrica não isola substituições motivadas por quebra. A coluna de fabricação por unidade exclui o material pago anteriormente. As duas colunas finais contam unidades físicas.')
p('## Critérios de aceite')
checks=wchecks=m[['arm','seed','D26A']].assign(M1=m.M1>=.99,M2=m.M2>=.50,M3=m.M3_pico<.10).merge(a,on=['arm','seed'])
save('aceite',checks)
labels=['D26-A · integridade','M1 · sessões ≥ 99%','M2 · fabricação ≥ 50%','M3 · insolvência anual < 10%','D26-B · insolvência inicial < 2%','Pequenas Bronze em crise até T5 ≤ 30%','Crises anuais desde T5 ≤ 10%','Bronze ≥ 22 GPs','Bronze → Gold de 25% a 70%','HHI Gold ≤ 0,25','Ao menos seis campeãs Gold','Perfil líder ≤ 40%','Contratações T5','Contratações T30','Contratações T100','Idade Bronze','Idade Silver','Idade Gold']
rows=[]
for k,title in zip(checks.columns[2:],labels,strict=True):
    rows.append([title]+[light(checks.loc[checks.arm==j,k].sum()) for j in arms])
for window,h in z[z.categoria=='B'].groupby('janela'):
    vals=[h[h.arm==j].mediana.median() for j in arms]
    rows.append(['D85 '+window]+[('🟢 ' if v>=22 else '🔴 ')+dec(v) for v in vals])
table(['Critério',*arms],rows)
p('Verde indica dois mundos aprovados, amarelo um e vermelho nenhum. D85 mostra a mediana das duas medianas de GPs por equipe-ano Bronze, com referência de 22. O critério esportivo da Gold usa os títulos dos anos 51–100. Contratações exigem um funcionário e 0,3 piloto por equipe no ano. A correlação absoluta entre idade inicial e pontos precisa cair à metade entre T1 e T5. Correlações indefinidas não recebem aprovação.')
table(['Braço','Semente','M1','M2','Primeira instalação','M2 por gasto','M3 anual máx.','Anos fora','Com insolvência¹'],[[r.arm,r.seed,pct(r.M1),pct(r.M2),pct(r.M2_primeira),pct(r.M2_gasto),pct(r.M3_pico),fm(r.M3_fora),pct(r.M3_ever)] for r in m.itertuples()])
p('¹ Parcela das 42 identidades que sofreram ao menos uma insolvência. M3 requer no máximo quatro insolvências em cada ano. O crescimento e o desempenho de duas trajetórias não permitem estimar o efeito de cada decisão isoladamente nem generalizar para outros mundos.')
p('**Leitura financeira.** As duas sementes limitaram o pico anual a quatro insolvências em 42 equipes, dentro de M3. No horizonte inteiro, 42 identidades na primeira semente e 39 na segunda enfrentaram pelo menos uma insolvência. As 212 ocorrências incluem reincidências. A meta anual de crises desde o ano 5 falhou em dois anos da semente 530001. Não houve ajuste dos parâmetros.')
p('**Limites da comparação.** As trajetórias usam as mesmas sementes, mas as decisões alteram estoques, equipes promovidas, carreiras e sorteios posteriores. A comparação com T3 também incorpora a retirada do mercado e a logística ampliada. O contraste com EXP-AB mede o conjunto industrial. Apenas a primeira temporada dispõe do contraste isolado com a hierarquia desligada. A falta de registros de composição nos controles impede comparar a escolha de misturas nas três séries.')
p('## Validação e rastreabilidade')
repo='https://github.com/brumluispaulo-cpu/F-rmula-1000-manager'
p(f'[Código experimental]({repo}/commit/a3541c6cb7cdb1b68864042c165cbed17f6e86ae) · [Documentos do PR 98]({repo}/tree/0baf943c90300addae268b890e565a930decb58f/docs/coordenacao) · [Hierarquia]({repo}/blob/ca228c1b37915eac09057041190ca463903134b8/docs/coordenacao/ECO-003-PRIORIDADE-INDUSTRIAL-IA.md) · [Controle T3]({repo}/commit/78b952b932acaa14f158e7a85eade55ff7e76857) · [Referência EXP-AB]({repo}/commit/c19c7a25411204cbc9c558b6d76bb621bdd1a27a)')
p('Os 22 testes locais passaram e cobrem custos, prazos, composição, precisão, faixas, caixa inicial e alocação. A suíte independente do PR 99 passou nos 957 testes executados com o modelo-base e os registros financeiros do IND30. Os controles específicos dos novos critérios estão nos testes locais. O portão verificou conservação de caixa, estoque e matéria-prima, zero aquisição externa, ausência de consumo em desenvolvimento, teto e ocupação das fábricas.')
p('A primeira tentativa parou por arredondamento na conversão de um desempenho normalizado. Um limite inferior de 16,659440098579996 podia voltar como 16,659440098579992. A conversão final agora respeita os limites originais. O teste percorreu os atributos das três categorias e dos vinte ciclos. Os dados publicados provêm da execução corrigida.')
p('A regressão da continuação 30 comparou EXP-AB em diretório próprio com os dois mundos principais preservados. As verificações suspensas da continuação 29 continuam suspensas. O controle T3 usa a regressão anterior e os hashes das saídas originais. O IND30 repetiu os arquivos retidos byte a byte e comparou os hashes dos nove fluxos exportados, antes da redução. A T4 não foi retomada. Não houve ajuste econômico nem promoção de regra ao jogo.')
p('[Leituras técnicas e fórmulas](LEITURAS.md) · [Testes locais](testes.txt) · [Contrato independente](contrato.txt) · [Manifesto SHA-256](SHA256SUMS)')
p('Os CSVs usam frações de 0 a 1 para taxas. B, S e G representam Bronze, Silver e Gold. Totais nominais de caixa ou despesa estão em centavos. As colunas real e medio usam dólares do primeiro ano. Em materiais, custo_total e valor_materiais usam dólares do primeiro ano, desembolso usa centavos nominais e os atributos são médias por peça.')
p(' · '.join(tr(f.stem) for f in sorted(tbl.glob('*.csv'))))
(base/'RELATORIO.md').write_text('\n\n'.join(md)+'\n')
