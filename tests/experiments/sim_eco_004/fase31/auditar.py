"""Auditoria somente leitura. Executar na raiz sim_eco_004 com os arquivos experimentais preservados."""
from pathlib import Path
import hashlib,subprocess,sys,os,math
from types import SimpleNamespace
import pandas as pd,numpy as np
out=Path('fase31/tabelas');out.mkdir(exist_ok=True,parents=True)
P=Path('fase30'); git=os.getenv('AUD_REPO','/workspace/publicacao')
S=[530001,530002]
delivery='833b70559fe5694485710f32d0a385c7ffffa7cf'
code='a3541c6cb7cdb1b68864042c165cbed17f6e86ae'
base='tests/experiments/sim_eco_004/fase30/'
def blob(ref,k):return subprocess.check_output(['git','-C',git,'cat-file','blob',ref+':'+k])
def sha(b):return hashlib.sha256(b).hexdigest()
def save(k,d):
    pd.DataFrame(d).to_csv(out/(k+'.csv'),index=False,float_format='%.16g')
def read(path):return pd.read_csv(path,low_memory=False).fillna(0)
def total(d,regex):return d.filter(regex=regex).sum(axis=1)
def group(d,keys):return d.groupby(keys.split(),as_index=False).sum(numeric_only=True)
def janela(y):return pd.cut(y,[0,1,5,10,20,50,100],labels=['01','02-05','06-10','11-20','21-50','51-100']).astype(str)
logs=[]
def check(p,h,source):
    assert sha(p.read_bytes())==h,p
    logs.append([str(p),p.stat().st_size,h,str(source)])
def manifest(f,root):
    for l in f.read_text().splitlines():
        h,k=l.split(maxsplit=1);check(root/k,h,f)
for name in ['GDD-CONSOLIDADO.md','GDD-MESTRE.md']:
    content=blob(delivery,'docs/'+name)
    logs.append(['docs/'+name,len(content),sha(content),delivery])
for k in ['fase29/suspensa.sha256','fase29/t4.sha256','fase30/versao.sha256']:manifest(Path(k),Path('.'))
manifest(P/'DOCUMENTOS.sha256',P)
pub=blob(delivery,base+'SHA256SUMS')
check(P/'entrega/SHA256SUMS',sha(pub),delivery)
for line in pub.decode().splitlines():
    h,k=line.split()
    p=P/k if (P/k).exists() else P/'entrega'/k
    ref=code if k.startswith(('src/','model/')) else delivery
    assert sha(blob(ref,base+k))==h
    check(p,h,ref)
for path in Path('/workspace/docs/coordenacao').rglob('*.md'):
    logs.append([str(path),path.stat().st_size,sha(path.read_bytes()),'cópia normativa local'])
for k in ['catalogo-atributos','catalogo-pistas']:assert (P/f'model/{k}.json').read_bytes()==Path(f'model/{k}.json').read_bytes()
for p,h in zip(sorted((P/'docs').glob('*.md')),['4750313db47e43e5bf1b8d9ee6c170d681bd6160','bff33e26932010f09b24d6c75b6e0ea09abbe54d','d9a89693920005cc94a674d09f34425797d179e4']):
    assert subprocess.check_output(['git','hash-object',str(p)]).decode().strip()==h
def folder(arm,s):return Path('fase28' if arm=='T4' else 'fase30' if arm=='IND30' else 'fase29')/'dados'/arm/str(s)
def data(k):return pd.concat([read(folder('IND30',s)/(k+'.csv.zst')).assign(seed=s) for s in S],ignore_index=True).fillna(0)
arms=['T3','T4','EXP-A','EXP-B','EXP-AB','IND30']
compar=[]
for arm in arms:
    for s in S:
        p=folder(arm,s)
        manifest(p/'SHA256SUMS',p)
        if arm=='IND30':
            for f in p.iterdir():check(P/'replay'/arm/str(s)/f.name,sha(f.read_bytes()),f)
        x=read(p/'anual.csv.zst')
        assert len(x)==4200 and x.seed.eq(s).all() and (x.opening+x.income-x.expenses==x.cash).all()
        for cat,z in x.groupby('category'):
            compar.append(dict(arm=arm,seed=s,category=cat,n=len(z),M1=z.sessoes.mean()/96,gps=z.gps.mean(),projetos=z.projects.sum(),fabricadas=z.fabrica_unidades.sum(),crises=z.crisis.sum(),insolvencias=z.failure.sum()))
save('cenarios',compar)
save('integridade',pd.DataFrame(logs,columns=['arquivo','bytes','sha256','referencia']).drop_duplicates().sort_values('arquivo'))
a=data('anual').sort_values(['seed','id','year']).reset_index(drop=True)
assert len(a)==8400 and a.projects.sum()==373116 and a.failure.sum()==212
assert (a.sessoes+total(a,'^ausencia_m1_')==96).all()
assert (a.fisicas_inicio+a.nascidas==a.fisicas_fim+total(a,'^estudos$|^vendidas_(sucata|terceiros|reciclagem)$')).all()
assert (a.spent<=a.cap).all() and not total(a,'^D_externa$|^ofertadas$|^novas_ofertadas$').any()
a['janela']=janela(a.year);a['ciclo']=(a.year-1)%5+1
a['n']=1;a['reparos']=total(a,'^reparo_');a['centros']=total(a,'^nivel_centro_')
a['sem_centro']=(a.filter(regex='^nivel_centro_').gt(0).sum(axis=1)-(a.category.eq('B')&a.nivel_centro_hibrido.gt(0)).astype(int)<np.where(a.category.eq('B'),6,7)).astype(int)
a['folha']=total(a,'^D_(engenheiro_projeto|engenheiro_corrida|tecnico|mecanico|comercial|administrativo|desenvolvimento|piloto)$')
a['desp_participacao']=a.D_pneus+a.D_logistica+a.D_combustivel
a['gatilho']=a.filter(regex='^gatilho_').idxmax(axis=1).str[8:].where(a.crisis==1,'')
a['faltas_gp']=24-a.gps
a['pilhas']=a.estoque_nova+total(a,'^estoque_(usada|danificada|sucata)$')
a['custos_ind']=a.D_fabricacao+a.D_materiais+a.D_reparos
a['abertura_ciclo']=((a.year>1)&(a.ciclo==1)).astype(int)
g=a.groupby(['seed','id'])
prev=g.category.shift()
a['mov']=np.select([prev.isna(),prev.eq(a.category),a.category.map(dict(B=0,S=1,G=2))>prev.map(dict(B=0,S=1,G=2))],['inicial','permanece','promocao'],'rebaixamento')
a['mudou_perfil']=(g.profile.shift().ne(a.profile)&a.year.gt(1)).astype(int)
for k in 'cash debt expenses income D_fabricacao D_engenheiro_projeto D_obras D_projetos D_materiais D_reparos R_gp D_multas R_liquidacao custos_ind folha desp_participacao'.split():
    a[k+'_usd']=a[k]/100/1.03**(a.year-1)
for k in 'gps cash_usd debt_usd projects centros sem_centro failure crisis quadro_0 profile category R_gp_usd rank points'.split():
    for j in (-1,1,2,3):
        a[k+('_ant' if j<0 else '_mais'+str(j))]=g[k].shift(-j)
a['delta_quadro']=a.quadro_0-a.quadro_0_ant
a['delta_centros']=a.centros-a.centros_ant
a['troca_perfil']=a.profile_ant.fillna('inicial')+' > '+a.profile
a['despesa_mais_receita']=a.income-a.loans-a.expenses
a['km_real']=a.km
fields='n gps sessoes starts projects ganho fabrica_unidades fabrica_prazo km breaks incidents crisis failure materials estoque_nova pilhas sem_instalar reparos vendidas_sucata vendidas_terceiros vendidas_reciclagem instaladas retiradas adaptacoes antes_adaptar apos_adaptar adaptadas_fabricadas obsoletas recuperados dias_recuperacao viagens transportadas quadro_0 quadro_2 centros sem_centro pico nivel_fabrica staff conhecimento mudou_perfil points'.split()
fields+=list(a.filter(regex='_usd$|^ausencia_m1_(projeto|prazo|reserva|desgaste|caixa)$').columns)
def summarize(keys):
    h=group(a[keys.split()+fields],keys)
    h['gp_media']=h.gps/h.n;h['M1']=h.sessoes/(96*h.n);h['M3']=h.failure/h.n
    h['ganho_projeto']=h.ganho/h.projects.replace(0,np.nan)
    h['usd_peca']=h.custos_ind_usd/h.fabrica_unidades.replace(0,np.nan)
    h['usd_gp']=h.custos_ind_usd/h.gps.replace(0,np.nan)
    h['usd_km']=h.custos_ind_usd/h.km.replace(0,np.nan)
    h['extras_viagem']=h.transportadas/h.viagens.replace(0,np.nan)
    h['km_quebra']=h.km/h.breaks.replace(0,np.nan)
    h['pecas_ano']=h.fabrica_unidades/h.n
    h['caixa_medio']=h.cash_usd/h.n;h['divida_media']=h.debt_usd/h.n
    return h
for name,keys in [('janelas','janela seed category profile'),('perfis','profile'),('perfil_divisao','category profile'),('janela_divisao','category janela'),('ciclo','category ciclo'),('transicoes','category mov abertura_ciclo'),('divisoes','category'),]:
    save(name,summarize(keys))
a['reincidencia']=g.failure.cumsum()
ev=a[a.failure==1].copy()
assert ev.groupby(['seed','id']).ngroups==81
keys='seed id year category profile mov crisis failure gatilho reincidencia gps sessoes starts rank points projects centros sem_centro quadro_0 nivel_fabrica fabrica_unidades materials obsoletas opening income loans expenses cash arrears debt assets cap spent folha desp_participacao despesa_mais_receita'.split()
keys+=a.filter(regex='^D_|^R_|^vencido_|^ausencia_m1_|_ant$|_mais[123]$').columns.tolist()
save('insolvencias',ev[keys])
save('ano_anterior',a[g.failure.shift(-1)==1][keys])
save('identidades',a.groupby(['seed','id']).agg(primeira=('year',lambda y:y[a.loc[y.index,'failure']==1].min()),ultima=('year',lambda y:y[a.loc[y.index,'failure']==1].max()),eventos=('failure','sum'),crises=('crisis','sum'),gps=('gps','mean')).reset_index())
save('movimentos',a[a.mov.isin(['promocao','rebaixamento'])|a.abertura_ciclo.eq(1)][keys[:20]+['abertura_ciclo','adaptacoes','antes_adaptar','apos_adaptar','obsoletas','recuperados','dias_recuperacao','D_projetos','D_fabricacao','D_materiais','gps_ant','gps_mais1','gps_mais2','gps_mais3','category_ant','rank_ant','points_ant']])
save('ausencias',a.groupby('category')[a.filter(regex='^ausencia_m1_').columns].sum().T.rename_axis('motivo').reset_index())
print('base ok')
# Funções puras e cadastro inicial, sem chamar world, begin, plan, step ou decisões.
sys.path.insert(0,str((P/'src').resolve()))
import model as m,industria30 as rev,people as pp,engineering as e,simulate as sim,materiais30 as mat
from race import DAYS
pre=pd.read_csv(P/'entrega/tabelas/pre_temporada.csv')
pre1=pre.query('tipo=="assoalho"').copy()
rows=[];library={}
for seed in S:
    uid=0
    for t in a.query('year==1 and seed==@seed').itertuples():
        c=t.category;i=m.index(c);mult=[1,3,8][i]
        f=m.facility_increments(t.profile,c,t.age0,pp.stream(seed,0,4,t.id))
        for k in m.FAC[:4]:f[k]+=1+2*i
        f=rev.centers(f,c,m.FAC[7:])
        assert m.opening_balance(c,t.age0,f,1)['cash']==t.opening-t.D_abertura
        counts=list(m.initial_staff_counts(c,f).values())
        counts[0]=rev.initial_engineers(f,m.FAC[7:])
        wage=0;tech=[];staff=SimpleNamespace(age=t.age0,i=i)
        for role,n in enumerate(counts):
            for j in range(n):
                uid+=1
                z=pp.Person(uid,role,pp.stream(seed,0,30,uid),staff)
                wage+=z.reference(1,role==7 and j==2)
                if role==2:tech.append(z.a['precisao'])
        maintenance=sim.cost(sum(v*sim.MAINT[k]*1000 for k,v in f.items()),1)
        versions=m.opening_attributes(c,pp.stream(seed,1,10,t.id))
        library[seed,t.id]=versions
        piece=0
        for k,v in versions.items():
            _,_,fab,_,_,units,life,_=e.DATA[k]
            units+=i*(2 if k in ('motor','chassi') else 1)
            piece+=990*sim.cost(fab*1000*mult+units*15000,1)/m.theoretical_life(life,v['durabilidade'],c)
        base=[25,75,200][i]*1e6
        freight=m.logistics_cost(c,'E1',int(base*100),1)
        fuel=sim.cost(base*[.02,.02625,.03][i]/24,1)
        tyres=sum(sim.cost(v*mult,1)*n for v,n in zip((2950,2800,2385,2800,2950),(2,2,3,4,4)))
        marketing=sim.cost(base*[.05,.075,.10][i]/24,1)
        committed=24*(freight+fuel+tyres+marketing+round(piece))+12*(wage+maintenance)
        months,percent,*_=pp.POLICY[m.PROFILES.index(t.profile)]
        cushion=months*(wage+maintenance)
        balance=t.opening-t.D_abertura+t.R_investidor+t.R_assinatura+t.R_tv
        price=sim.cost(100000*[1,3.3,9.2][i],1)
        rows.append(dict(seed=seed,id=t.id,category=c,profile=t.profile,engenheiros=counts[0],vagas=rev.hiring_limit(f,m.FAC[7:]),precisao=np.mean(tech),meses=months,pct_eng=percent,caixa=balance,salarios=wage*12,manutencao=maintenance*12,frete=24*freight,combustivel=24*fuel,pneus=24*tyres,marketing=24*marketing,reposicao=24*round(piece),compromisso=committed,colchao=cushion,reserva=committed+cushion,pct_caixa=100*(committed+cushion)/balance,livre=max(0,balance-committed-cushion),assoalho=price,caixa_fim=t.cash,gps=t.gps,projetos=t.projects,lote=t.D_materiais))
r=pd.DataFrame(rows).merge(pre1[['seed','id','validos','carros','inicio','primeira_versao','bloqueio_projeto']],on=['seed','id'])
assert len(r)==84
print('lote',pd.crosstab(r.livre>r.category.map(dict(B=12000000,S=18000000,G=24000000)),r.lote>0))
save('abertura',r)
save('reserva_perfil',r.groupby(['category','profile']).agg(n=('id','size'),caixa=('caixa','mean'),compromisso=('compromisso','mean'),colchao=('colchao','mean'),reserva=('reserva','mean'),percentual_medio=('pct_caixa','mean'),meses=('meses','first'),pct_eng=('pct_eng','first'),livre=('livre','mean'),engenheiros=('engenheiros','mean'),vagas=('vagas','mean')).reset_index())
b=r[r.bloqueio_projeto=='reserva_minima'].merge(a.query('year==1'),on=['seed','id'],suffixes=('','_ano'))
assert len(b)==26 and not pre.merge(b[['seed','id']],on=['seed','id']).inicio.notna().any()
b['caixa_minimo']=np.maximum(0,b.caixa+b.D_abertura-b.expenses+b.D_pneus+b.D_logistica+b.D_projetos+b.D_fabricacao+b.D_reparos)
b['reserva_minima_inferida']=np.maximum(0,b.caixa_minimo-2400000)
b['cobria']=b.caixa_minimo>=b.assoalho
save('bloqueios_gp1',b[list(r.columns)+['expenses','D_abertura','D_pneus','D_logistica','D_projetos','D_fabricacao','D_reparos','caixa_minimo','reserva_minima_inferida','cobria']])
# Álgebra de D123 sobre uma referência inicial. Nenhum pedido ou sorteio de peça.
choices=[];k='motor';v=library[S[0],0][k];prec=r.loc[(r.seed==S[0])&(r.id==0),'precisao'].item()
perf=mat.raw(SimpleNamespace(c='B',year=1),k,v)
for stock in (0,6):
    mixes,prices,lo,w=mat.menu(6,stock)
    for accuracy in [0,prec,50,100]:
        for ix,mix in enumerate(mixes):
            adj=lo[:,ix]+rev.target(accuracy)*w[:,ix]
            conf,dur=np.clip([v['confiabilidade']+adj[0],v['durabilidade']+adj[1]],0,100)
            power=np.clip(np.array(perf)+adj[2],0,100).mean()
            life=min(120*495,m.theoretical_life(e.DATA[k][6],dur,'B'))
            useful=life*math.exp(-life*m.failure_hazard(conf,100,98,3))
            cost=80000+prices[ix]
            choices.append(dict(estoque=stock,precisao=accuracy,classe=next((c for c,n in zip(['baixa','media','alta','muito_alta','rara'],mix) if n==6),'mista'),mistura='-'.join(map(str,mix)),preco=cost,desembolso=cost-15000*stock,R=conf,D=dur,P=power,C=np.clip(v['complexidade']+lo[3,ix]+(1-rev.target(accuracy))*w[3,ix],0,100),km=life,km_util=useful,usd_km_util=cost/useful,indice=cost/useful/power))
mixes=pd.DataFrame(choices)
mixes['ordem']=mixes.groupby(['estoque','precisao']).indice.rank(method='first')
mixes['excesso_pct']=100*(mixes.indice/mixes.groupby(['estoque','precisao']).indice.transform('min')-1)
save('escolha_motor',mixes)
print('abertura ok')
assert b.cobria.all() and (b.livre==0).all()
assert ((r.livre>r.category.map(dict(B=12000000,S=18000000,G=24000000)))==(r.lote>0)).all()
# Postos-dia, F123 e cobertura
f=data('fabrica');assert (f.capacidade==(2*f.nivel+2)*f.dias).all() and (f.ocupada<=f.capacidade).all()
f['janela']=janela(f.ano)
lvl=f.groupby(['divisao','nivel','janela']).agg(dias=('dias','sum'),postos=('capacidade','sum'),usados=('ocupada','sum'),pico=('pico','max')).reset_index()
lvl['util']=lvl.usados/lvl.postos
save('fabricas_nivel',lvl)
d=pd.concat([read(folder('IND30',s)/'industria.csv').assign(seed=s) for s in S],ignore_index=True).fillna(0)
d=d.rename(columns={'year':'ano','category':'categoria'})
keys=['seed','ano','categoria']
d=d.merge(f.rename(columns={'divisao':'categoria'}).groupby(keys)[['dias','ocupada','capacidade']].sum().reset_index(),on=keys)
d=d.merge(data('desenvolvimento').drop(columns='dias'),on=keys)
d['janela']=janela(d.ano);d['faltas']=total(d,'^falta_')
d['cap_dev']=total(d,'^cap_[0-6]$');d['uso_dev']=total(d,'^uso_[0-6]$')
d['livres']=d.capacidade-d.ocupada
d['livres_eng']=d.quadro_dias-d.engenheiros_dias
d['viagens']=total(d,'^viagens_E');d['extras']=total(d,'^carga_E')
d['vagas_log']=sum(d.get('viagens_E'+str(i),0)*(18+10*i) for i in range(1,6))
assert d.extras.sum()==a.transportadas.sum() and d.viagens.sum()==a.viagens.sum()
save('capacidade',d)
for name,by in [('capacidade_janela','categoria janela'),('capacidade_divisao','categoria')]:
    h=group(d.drop(columns=['seed','ano']+[k for k in d if k.startswith(('max_','pico_'))]),by)
    for k,u,w in [('util_fab','ocupada','capacidade'),('util_eng','engenheiros_dias','quadro_dias'),('util_centros','uso_dev','cap_dev'),('util_log','extras','vagas_log'),('estoque_medio','estoque','dias'),('materiais_medios','materiais','dias')]:
        h[k]=h[u]/h[w]
    save(name,h)
z=data('materiais');z['janela']=janela(z.ano);z['ciclo']=(z.ano-1)%5+1
assert z.pecas.sum()==a.fabrica_unidades.sum() and z.unidades.sum()==d.consumo_fabrica.sum()
assert z.desembolso.sum()==a.D_fabricacao.sum()
assert not z[z.excecao!='nenhuma'].piso.sum()
def quality(keys):
    h=group(z.drop(columns=[j for j in ['ano','seed','ciclo'] if j not in keys.split()]),keys)
    for k in 'vida confiabilidade durabilidade desempenho complexidade'.split():
        for suffix in ['','_antes']:h[k+suffix]/=h.pecas
    h['custo_unitario']=h.custo_total/h.pecas;h['usd_km_teorico']=h.custo_unitario/h.vida
    h['fracao_baixa']=h.baixa/h.unidades;h['taxa_piso']=h.piso/h.pecas
    return h
for name,by in [('misturas','categoria classe excecao'),('materiais_janela','categoria janela'),('tecnologia','categoria ano'),('tecnologia_ciclo','categoria ciclo'),('materiais_tipo','categoria tipo classe'),('materiais_semente','categoria seed janela')]:
    save(name,quality(by))
life=quality('categoria tipo')
for ix,row in life.iterrows():
    c,k=row.categoria,row.tipo
    sc=a[a.category==c];sd=d[d.categoria==c]
    wear=sc['vida_'+k].sum()
    life.loc[ix,'vidas_consumidas']=wear
    life.loc[ix,'km_equivalente']=sc.km.sum()/wear
    life.loc[ix,'gp_teoricos']=row.vida/495
    life.loc[ix,'km_por_fabricada']=sc.km.sum()/row.pecas
    life.loc[ix,'faltas']=sd['falta_'+k].sum()
    for field in ['reparo_','troca_','kit_','concluido_']:life.loc[ix,field[:-1]]=total(sc,'^'+field+k+'$').sum()
    for session,km in zip(['tl1','tl2','q','gp'],[70,70,50,305]):life.loc[ix,'perda_ref_'+session]=km*100/row.vida
save('vida_e_faltas',life)
pr=data('prioridades').merge(data('projetos_tipo'),on=keys+['tipo'],how='left',suffixes=('','_dev')).fillna(0)
assert pr.concluidos.sum()==pr.iniciados.sum()==a.projects.sum()
# limite inferior conservador. Uma unidade só pode usar uma versão.
h=z.groupby(keys+['tipo']).pecas.sum().rename('fabricadas')
pr=pr.join(h,on=keys+['tipo']).fillna(0)
pr['excesso_intra_ano']=(pr.concluidos-pr.fabricadas-pr.equipes).clip(lower=0)
pr['repeticoes_min']=(pr.concluidos-pr.equipes).clip(lower=0)
save('projetos_tipo',group(pr.drop(columns=['seed','ano']),'categoria tipo'))
save('prioridades',group(pr.drop(columns=['seed','ano','tipo']),'categoria'))
# Versão concluída antes do último ano de um ciclo não pode ser identificada por série após redução.
a['sem_uso_min']=sum((a['concluido_'+k]-1).clip(lower=0) for k in e.PARTS)-a.fabrica_unidades
a['sem_uso_min']=a.sem_uso_min.clip(lower=0)
a['repetidos']=sum((a['concluido_'+k]-1).clip(lower=0) for k in e.PARTS)
assert total(a,'^concluido_').eq(a.projects).all()
save('repeticoes',a[['seed','id','year','category','profile','projects','ganho','repetidos','fabrica_unidades','sem_uso_min','adaptacoes','modo_normal','pico','quadro_0','centros']])
save('quadro',a.groupby(['category','janela']).agg(n=('id','size'),engenheiros=('quadro_0','mean'),tecnicos=('quadro_2','mean'),pico_medio=('pico','mean'),saldo_eng=('delta_quadro','sum'),contratacoes_gerais=('staff','sum'),salario_eng=('D_engenheiro_projeto_usd','mean'),obras=('D_obras_usd','mean'),centros=('centros','mean'),projetos=('projects','mean'),sem_centro=('sem_centro','sum')).reset_index())
print('análise ok')
# Um estoque que atravessa a fronteira regulatória é liquidado na abertura.
assert a[a.year>1].fisicas_inicio.eq(g.fisicas_fim.shift()[a.year>1]).all()
a=a.copy()
a['virada']=a.abertura_ciclo.eq(1)|a.mov.isin(['promocao','rebaixamento'])
a['baixas_abertura']=a.fisicas_inicio.where(a.virada,0)
a['vendas']=a.vendidas_sucata+a.vendidas_terceiros+a.vendidas_reciclagem
assert (a.vendas>=a.baixas_abertura).all()
a=a.copy()
a['soma_usd']=a.custos_ind_usd+a.D_projetos_usd
save('fronteiras',a[a.virada]['seed id year mov abertura_ciclo category category_ant baixas_abertura vendas sem_instalar adaptacoes antes_adaptar apos_adaptar recuperados dias_recuperacao gps_ant gps gps_mais1 failure crisis soma_usd'.split()])
save('fluxos',a.groupby('category')[['fisicas_inicio','nascidas','retiradas','instaladas','reparos','sem_instalar','baixas_abertura','vendas','vendidas_sucata','vendidas_reciclagem','vendidas_terceiros','fisicas_fim','viagens','transportadas','quadro_0','D_engenheiro_projeto_usd']].sum().reset_index())
save('faltas_carro',a.groupby('category')[a.filter(regex='^falta_').columns].sum().T.rename_axis('motivo').reset_index())
save('pessoal',a['seed id year category profile quadro_0 quadro_2 delta_quadro staff pico conhecimento potencial_0 D_engenheiro_projeto_usd D_obras_usd projects ganho sem_centro nivel_fabrica'.split()+list(a.filter(regex='^nivel_centro_').columns)])
save('pos_insolvencia',ev.groupby('sem_centro_mais1',dropna=False).agg(n=('id','size'),gps_ant=('gps_ant','mean'),gps=('gps','mean'),gps_mais1=('gps_mais1','mean'),gps_mais2=('gps_mais2','mean'),divida=('debt_usd_mais1','mean'),caixa=('cash_usd_mais1','mean'),insolvencia1=('failure_mais1','sum')).reset_index())
save('recorrencia',ev.assign(intervalo=ev.groupby(['seed','id']).year.diff())[['seed','id','year','category','reincidencia','intervalo','gatilho']])
# Médias padronizadas pela composição de divisões e de sementes.
u=summarize('profile category seed')
u['peso']=u.category.map({'B':16,'S':14,'G':12})/84
assert np.allclose(u.groupby('profile').peso.sum(),1)
u['saldo_estoque']=u.pilhas/u.n
u['perda_projeto']=u.ausencia_m1_projeto/u.n
u['perda_reserva']=u.ausencia_m1_reserva/u.n
for j in ['M1','M3','gp_media','usd_km','ganho_projeto','pecas_ano','extras_viagem','caixa_medio','divida_media','saldo_estoque','perda_projeto','perda_reserva']:
    u[j+'_pad']=u[j]*u.peso
save('perfis_padronizados',u.groupby('profile')[u.filter(regex='_pad$').columns].sum().reset_index())
save('mudancas_perfil',a.groupby(['profile_ant','profile']).size().rename('n').reset_index())
off=read(P/'entrega/tabelas/portao_curto.csv')
save('curto',off)
save('eventos_indisponiveis',pd.concat([pd.read_csv(folder('IND30',s)/'originais.csv').assign(seed=s,retido=lambda x:x.arquivo.map(lambda k:(folder('IND30',s)/k).exists())) for s in S]))
# Limites de cobertura. Ano-equipe sem produção e sem GP, sem assumir causa.
save('capacidade_equipes',a.groupby(['category','nivel_fabrica']).agg(n=('id','size'),anos_sem_producao=('fabrica_unidades',lambda x:sum(x==0)),anos_sem_gp=('gps',lambda x:sum(x==0)),sem_tecnicos_fim=('quadro_2',lambda x:sum(x==0)),producao=('fabrica_unidades','mean'),gps=('gps','mean')).reset_index())
# A frequência de passagem pelo piso é distinta da mudança de escolha.
save('piso',quality('categoria excecao'))
assert not (a.failure>a.crisis).any() and not (a.gps>24).any()
assert np.isclose((a.antes_adaptar/2-a.apos_adaptar).abs().max(),0)
print('OK',len(a),len(ev),len(b),int(a.baixas_abertura.sum()),int(a[a.abertura_ciclo==1].baixas_abertura.sum()))
save('intervalos',a[a.virada].groupby(['mov','abertura_ciclo']).agg(n=('year','size'),gps_ant=('gps_ant','mean'),gps=('gps','mean'),gps_mais1=('gps_mais1','mean'),crises=('crisis','sum'),insolvencias=('failure','sum'),saidas=('baixas_abertura','sum'),custo_medio=('soma_usd','mean')).reset_index())
save('ciclos_tecnicos',quality('categoria seed ano'))
save('material_efeitos',[dict(classe=k,preco=p,precisao=pr,**{key:l+(u-l)*rev.target(pr,key=='C') for key,(l,u) in zip('RDPC',limits)}) for k,p,limits in zip(['baixa','media','alta','muito_alta','rara'],rev.PRICES,rev.INTERVALS) for pr in range(0,101,25)])
save('resumo_geral',[dict(cenario=k,M1=np.average(q.M1,weights=q.n),gp=np.average(q.gps,weights=q.n),fabricadas=q.fabricadas.sum(),projetos=q.projetos.sum(),crises=q.crises.sum(),insolvencias=q.insolvencias.sum()) for k,q in pd.DataFrame(compar).groupby('arm')])
# Cada emprego do motor de referência tem uma composição inteira enumerada.
assert (mixes.query('estoque==0').groupby('precisao').size()==210).all()
assert (mixes.query('estoque==0 and ordem==1').classe=='baixa').all()
assert total(a,'^falta_').eq(48-a.starts).all()
assert (a.fabrica_unidades.sum()+a[a.year==1].nascidas.sum()-a[a.year==1].fabrica_unidades.sum()==a.nascidas.sum())
print('total',len(a),a.repetidos.sum(),a.sem_uso_min.sum())
a=a.copy()
a['grupo_mov']=a.mov.where(a.mov!='inicial','permanece')
a['desp_sem_credito']=a.expenses-a.income+a.loans
a['sem_receita_gp']=a.R_gp.eq(0).astype(int)
a['com_multa']=a.D_multas.gt(0).astype(int)
a['folha_sobre_receita']=a.folha/(a.income-a.loans).replace(0,np.nan)
a['classe_ano']=np.where(a.failure.eq(1),'insolvencia','demais')
save('pressao',a.groupby(['grupo_mov','classe_ano']).agg(n=('year','size'),sem_receita_gp=('sem_receita_gp','sum'),multas=('com_multa','sum'),mediana_multa=('D_multas_usd','median'),mediana_folha_receita=('folha_sobre_receita','median'),mediana_folha=('folha_usd','median'),mediana_caixa_ant=('cash_usd_ant','median'),mediana_divida_ant=('debt_usd_ant','median'),mediana_divida=('debt_usd','median'),mediana_caixa=('cash_usd','median'),mediana_receita_gp=('R_gp_usd','median'),media_gps_ant=('gps_ant','mean'),media_gps=('gps','mean'),crise_anterior=('crisis_ant','sum'),sem_centro=('sem_centro','sum')).reset_index())
save('transicao_gatilho',pd.crosstab(ev.mov,ev.gatilho).reset_index())
save('orcamento',a.groupby(['category','janela']).agg(n=('year','size'),investimento=('D_obras_usd','mean'),projeto=('D_projetos_usd','mean'),fabricacao=('D_fabricacao_usd','mean'),materiais=('D_materiais_usd','mean'),reparo=('D_reparos_usd','mean'),participacao=('desp_participacao_usd','mean'),premio_gp=('R_gp_usd','mean'),salarios=('folha_usd','mean'),gasto=('expenses_usd','mean'),receita_com_credito=('income_usd','mean'),bloqueios_reserva=('falta_reserva','sum')).reset_index())
# Análise da sensibilidade descritiva ao momento do ciclo.
tech=quality('categoria ano')
prepost=[]
for c,b0 in tech.groupby('categoria'):
    v=b0.set_index('ano').desempenho
    for y in range(6,100,5):
        vals=v.loc[y:y+4];hits=vals[vals>=v[y-1]]
        prepost.append(dict(category=c,ano=y,antes=v[y-1],depois=v[y],delta=v[y]-v[y-1],fim=v[y+4],anos_ate_retomada=hits.index.min()-y if len(hits) else None))
save('retomada',prepost)
first=pd.concat([read(folder('IND30',s)/'primeira.csv').assign(seed=s) for s in S])
assert first.origem.eq('fabrica').all()
save('primeira_instalacao',first)
inventory=a.groupby('seed')[['nascidas','instaladas','reparos','fabrica_unidades','sem_instalar','vagas_amostras','vagas_fracao']].sum()
inventory['iniciais']=inventory.nascidas-inventory.fabrica_unidades
inventory['primeiras']=first.groupby('seed').n.sum()
inventory['outras_reinstalacoes']=inventory.instaladas-inventory.iniciais-inventory.primeiras-inventory.reparos
inventory['maximo_almox']=a.groupby('seed').vagas_max.max()
assert inventory.outras_reinstalacoes.eq(0).all() and (inventory.primeiras+inventory.sem_instalar==inventory.fabrica_unidades).all()
save('instalacoes',inventory.reset_index())
# Reconciliações de material, cobertura e fluxo.
for seed in S:
    q=a[a.seed==seed];v=d[d.seed==seed]
    assert v.compras_avulsas.sum()+v.compras_lote.sum()==v.consumo_fabrica.sum()+q[q.year==100].materials.sum()+total(q,'^vendidas_materiais$').sum()
    assert q.gps.eq(q.sessao_3).all()
    assert not q.duplicated(['year','id']).any()
    assert (q.cash==q.opening+q.income-q.expenses).all()
    assert (q.groupby('id').cash.shift().fillna(q.opening)==q.opening).all()
    assert v.validos_dias.sum()+pr[pr.seed==seed].dias_sem.sum()==598*365*100
assert int(len(a.groupby(['janela','seed','category','profile'])))==214
assert a.sem_uso_min.sum()==11196 and a.repetidos.sum()==300504
assert z[z.categoria!='G'].mudou_pelo_piso.sum()==0 and z.mudou_pelo_piso.sum()==26761
assert b.reserva_minima_inferida.sum()==96693948483
print('PASSOU • integridade, caixa, teto, projetos, materiais, física, instalações, presença e 26 limites de reserva')
