from pathlib import Path
import pandas as pd
import numpy as np
import hashlib,sys
from reportlab.pdfgen.canvas import Canvas
from reportlab.lib.utils import simpleSplit
from reportlab.lib.colors import HexColor
from reportlab.pdfbase.pdfmetrics import stringWidth
root=Path("fase13")
out=root/"fem_cdx32"
src=root/"integral"
def read(n):return pd.read_csv(src/(n+".csv"))
m=read('metas').set_index('seed').drop(columns='arm')
s=read('saude').set_index('seed').drop(columns='arm')
w=pd.read_csv(src/'mundos.csv.zst')
assert len(m)==128 and len(w)==38400
for n in ['metas','saude','idade','titulos']:
    a=read(n)
    b=pd.read_csv(root/'parcial96'/(n+'.csv'))
    pd.testing.assert_frame_equal(a[a.seed<=530096].reset_index(drop=True),b)
    a[a.seed>530096].to_csv(out/(n+'.csv'),index=False)
names=['Insolvência inicial','Pequenas da Bronze','Crise anual','GPs da Bronze','Acesso à Gold','HHI','Campeãs distintas','Perfil dominante','Mercado T5','Mercado T30','Mercado T100','Idade / Bronze','Idade / Silver','Idade / Gold']
tab=pd.DataFrame({'meta':names,'piloto':m.iloc[:2].sum(),'anteriores':m.iloc[:96].sum(),'novos':m.iloc[96:].sum(),'total':m.sum(),'percentual':100*m.mean()})
tab.to_csv(out/'comparativo.csv')
print(tab)
print(s.iloc[96:][['years_over','gps','drivers5','worst_crisis']].describe())
print(s[['years_over','gps','drivers5','worst_crisis']].describe())
print('dominancia',w.dominancia.sum())
def fmt(v):
    if pd.isna(v):return 's/d'
    return f'{v:.3f}'.replace('.',',')
def rgb(s):return HexColor('#'+s)
W,H=440,660
c=Canvas(str(root/'RELATORIO-INTEGRAL-CRIADOR.pdf'),pagesize=(W,H))
c.setTitle('Fórmula Empire | SIM-ECO-004 | Integral C3')
def txt(x,y,v,size=12,color='17324A',bold=False):
    c.setFillColor(rgb(color));c.setFont('Helvetica-Bold' if bold else 'Helvetica',size);c.drawString(x,y,str(v))
def page(tag,title):
    global y
    if c.getPageNumber()>1 or c._code:c.showPage()
    txt(22,H-29,'FÓRMULA EMPIRE    /    SIM-ECO-004     +     '+tag,11,'007664',True)
    txt(22,H-63,title,19,'17324A',True)
    txt(22,15,'FEM-CDX     /     A0   V2   C3      •      324dcb5',11,'48637B')
    txt(W-45,15,str(c.getPageNumber()),11,'48637B')
    y=H-90
def para(v,bold=False):
    global y
    for line in simpleSplit(v,'Helvetica-Bold' if bold else 'Helvetica',12,392):
        txt(22,y,line,12,'17324A',bold);y-=16
    y-=9
    assert y>23,(c.getPageNumber(),y)
def table(head,rows,widths,step=21):
    global y
    for j,row in enumerate([head]+rows):
        c.setFillColor(rgb('17324A' if not j else ('E8F3F3' if j%2 else 'F4F7FA')))
        c.rect(20,y-5,400,step,fill=1,stroke=0)
        x=25
        for v,l in zip(row,widths):
            assert stringWidth(str(v),'Helvetica-Bold' if not j else 'Helvetica',11)<l,(v,l)
            txt(x,y,v,11,'FFFFFF' if not j else '17324A',not j);x+=l
        y-=step
    y-=8
    assert y>24
page('D26','128 mundos em 100 temporadas')
para('537.600 registros de 42 equipes. A faixa 530097 a 530128 acrescenta 134.400 registros. Reprodução pelo FEM-CDX.')
para('A   |   VERDE     Verificadores sem violações detectadas.',True)
para('B   |   ATENÇÃO     Mundos que atingiram cada meta',True)
table(['Indicador','Antes /96','Novos /32','Total /128','%'],[[r.meta,r.anteriores,r.novos,r.total,f'{r.percentual:.1f}'.replace('.',',')] for r in tab.itertuples()],[134,71,70,73,49])
para('O critério A usa a evidência de determinismo do piloto C3. Os 32 mundos novos tiveram dupla exportação, sem nova simulação. As metas B orientam o diagnóstico.')
page('RESUMO','O que mudou desde o piloto')
para(f'A crise anual ultrapassou 10% das equipes em {128-m.annual.sum()} mundos. A partir do ano 5, a mediana foi de {s.years_over.median():g} anos acima do limite, com extremos de {s.years_over.min()} e {s.years_over.max()}. A contagem considera episódios anuais, mesmo quando a equipe se recupera.',True)
para(f'A mediana de participação da Bronze ficou em {s.gps.median():g} de 24 GPs. Em {m.gps.sum()} mundos a mediana atingiu 22. O acesso à Gold acompanha a coorte original da Bronze, inclusive após mudanças de divisão.')
para(f'A meta das contratações passou em {m.market5.sum()} mundos no ano 5. Em {(s.staff5<1).sum()} faltaram funcionários e em {(s.drivers5<.3).sum()} faltaram pilotos para atingir as médias exigidas. Os grupos podem se sobrepor.')
para('Comparação descritiva entre os dois mundos do piloto C3 e os 128, que incluem o piloto. Medianas entre mundos.')
keys=[('GPs Bronze','gps'),('Anos acima de 10%','years_over'),('Pilotos por equipe T5','drivers5'),('HHI da Gold','HHI'),('Campeãs distintas','distinct')]
table(['Indicador','Piloto','Novos 32','Todos'],[[a,fmt(s[b][:2].median()),fmt(s[b][96:].median()),fmt(s[b].median())] for a,b in keys],[165,72,85,70])
para('Não houve mudança de parâmetros. A amostra maior permite medir a frequência de problemas que um piloto de dois mundos dificilmente representa.')
page('A    /    ACEITE','Distribuição entre mundos')
para('Valores por mundo. P05 e P95 delimitam os 90% centrais. Proporções em escala de zero a um.')
ks=[('Inicial','early'),('Pequenas','small'),('Pico de crise','worst_crisis'),('Anos > 10%','years_over'),('GPs','gps'),('Acesso','promotion'),('HHI','HHI'),('Campeãs','distinct'),('Perfil','profile')]+[(l+str(t),k+str(t)) for t in (5,30,100) for l,k in [('Equipe T','staff'),('Piloto T','drivers')]]
table(['Métrica','Mín.','P05','Med.','P95','Máx.'],[[l]+list(map(fmt,s[k].quantile([0,.05,.5,.95,1]))) for l,k in ks],[100,60,60,60,60,60])
para('O HHI soma os quadrados das participações nos títulos da Gold nos anos 51 a 100. A meta por perfil limita a 40% a maior fatia nesse período. Equipe T indica funcionários contratados por equipe no ano indicado.')
pages=[
('B','Finanças por equipe','Receitas incluem empréstimos. O resultado operacional desconta o crédito e exclui o serviço da dívida. Valores em milhões de US$ do ano 1, com deflator anual de 3%.',[('Caixa','cash_real'),('Entradas','income_real'),('Saídas','expenses_real'),('Dívida','debt_real'),('Serviço','servico_real'),('Operacional','operacional_real'),('Após dívida','apos_divida_real')]),
('C','Crises e vencimentos','As parcelas em atraso são saldos observados, em milhões de US$ do ano 1. A associação com crises não estabelece causalidade. As cinco primeiras linhas são frações de equipes.',[('Crise no ano','crisis'),('Já teve crise','ever_crisis'),('Insolvência no ano','failure'),('Insolvente no fim','final_insolvencia'),('Em restrição no fim','final_restricao'),('Atrasos','arrears_real'),('Fornecedores','vencido_fornecedor_real'),('Manutenção','vencido_manutencao_real'),('Parcelas','vencido_parcela_real'),('Salários','vencido_salario_real'),('Multas','vencido_multa_real')]),
('D','Participação e ausências','Cada equipe pode ter 48 largadas em 24 GPs. As ausências contam vagas de carros. A categoria é a da temporada observada.',[('GPs','gps'),('Pontos','points'),('Ausências','ausencias'),('Quebra','falta_sessao_quebra'),('Desgaste','falta_sessao_desgaste'),('Caixa','falta_caixa'),('Logística sem caixa','falta_caixa_logistica'),('Promoção','subiu'),('Descida','desceu')]),
('E','Peças e mercado','As primeiras cinco linhas são frações de unidades. As outras medem unidades ou ocorrências por equipe e ano. Dominância significa mais de 80% de usadas.',[(a,b+'_fracao_unidades') for a,b in zip(['Fábrica','Normal','Expressa','Usada','Emergência'],['fabrica','normal','expresso','usada','emergencia'])]+[('Adaptadas','adaptadas_fabricadas'),('Ofertas','ofertadas'),('Compras','compradas'),('Expiradas','expiradas'),('Capacidade','motivo_capacidade'),('Prazo','motivo_prazo')]),
('F','Projetos e testes','Projetos e revisões contam ocorrências. Ganhos são médias por intervenção. A recuperação considera apenas casos com recuperação observada.',[('Projetos','projects'),('Ganho','media_ganho'),('Revisões','revisoes'),('Ganho por revisão','media_ganho_revisao'),('Conhecimento','conhecimento'),('Dias de recuperação','media_dias_recuperacao'),('Antes de adaptar','media_antes_adaptar'),('Após adaptar','media_apos_adaptar'),('Custo dos testes','D_testes_real')]),
('G','Pessoas e contratações','O mercado requer médias de ao menos um funcionário e 0,3 piloto contratado por equipe nos anos 5, 30 e 100. O indicador de rotatividade divide as admissões pelo quadro.',[('Funcionários','staff'),('Pilotos','drivers'),('Aposentadorias','aposentadorias'),('Quadro','quadro'),('Potencial médio','media_potencial_total'),('Rotatividade','rotatividade'),('Salários','salarios_real')]),
('H','Instalações e perfis','Os níveis são médias por equipe. A última linha mede a fração que trocou de perfil em relação ao ano anterior.',[('Sede','nivel_sede'),('Fábrica','nivel_fabrica'),('Garagem','nivel_garagem'),('Almoxarifado','nivel_almoxarifado'),('Túnel','nivel_tunel'),('Supercomputador','nivel_supercomputador'),('Treinamento','nivel_treinamento'),('Mudança de perfil','mudou_perfil')])]
for tag,title,note,fields in pages:
    page(tag,title)
    para(note)
    para('Média das observações por mundo, divisão e ano. Linhas monetárias em milhões de US$ do ano 1.')
    table(['Indicador','Bronze','Silver','Gold'],[[l]+[fmt(w.loc[w.category==k,b].mean()/(1e6 if b.endswith('_real') else 1)) for k in 'BSG'] for l,b in fields],[170,77,77,76])
    if tag=='E':para(f'Houve {w.dominancia.sum()} ocorrências de dominância em 38.400 combinações de mundo, ano e divisão. A distribuição por origem está em origens.csv.')
    if tag=='D':para('A meta de idade exige reduzir pela metade a correlação absoluta entre idade e pontos do ano 1 ao 5. Os valores anuais de Pearson estão em idade.csv.')
    if tag=='C':para('Crise anual e insolvência usam os marcos de 90 e 120 dias. Já teve crise inclui ocorrências anteriores, mesmo após recuperação.')
page('I    /    QUALIDADE','Evidências e limites')
para('107 testes locais e 957 testes do contrato #99. Conservação de caixa, limites, unicidade, jogador, totais por origem, testes e peças adaptadas conferidos. O manifesto de cada lote cobre os arquivos anuais e os eventos.')
para('O piloto registrou igualdade de bytes em duas simulações. Nesta continuação, a verificação de bytes do contrato compara duas exportações da mesma base anual. O FEM-CDX não repetiu sementes. Não houve reprodução independente pelo ChatGPT.')
para('C3 menos C2 no piloto. Intervalos de 95% pareados sobre dois mundos, sem extrapolação para a série.')
d=pd.read_csv(root/'piloto/pareado.csv',index_col=0)
table(['Medida','Delta','Inf.','Sup.'],[[l]+[fmt(d.loc[k,j]) for j in ['delta_media','min95','max95']] for l,k in keys if k in d.index],[160,78,78,80])
t=np.loadtxt([p.read_text() for p in sorted((root/'telemetria/original').glob('*.txt')) if int(p.stem)>530096])
para(f'32 mundos novos. CPU acumulada de {t[:,1].sum()/3600:.2f} horas. Pico por processo de {t[:,2].max()/1024:.1f} MiB. Python 3.13.5 e NumPy 2.3.5. Tempos de processos concorrentes se sobrepõem.')
para('Cada falha de meta é um diagnóstico. Os dados não isolam o efeito causal de uma regra específica. O cenário C4 ficou fora da rodada.')
page('REGRAS','Decisões e glossário')
for line in ['D01 a D26. Abertura, capital, idades, instalações, custos, calendário, regras esportivas e critérios de aceite.','D27 a D39. Crises, perfis, mercado, cadeia produtiva, logística e controles de participação.','D40 a D43. Trocas obrigatórias, prevenção de ausências, compras e mínimo para correr. D44 a D49 sem efeito nesta rodada.','D50 a D52. Ajustes de compras, fabricação e frete da revisão anterior ao C3.','D53 a D56. A versão atual pode ser fabricada. O projeto se adapta na troca de regulamento. O túnel testa o carro inteiro. Revisões preservam a identidade do projeto. Estas convenções experimentais seguem o §19 e não alteram o GDD.','A0 é o cenário base. V2 identifica a variante e C3 a revisão experimental. Mundo é a trajetória de uma semente. T é a temporada. B, S e G representam Bronze, Silver e Gold.','As tabelas completas por mundo, ano, perfil e origem acompanham o relatório em fase13/integral. Os registros brutos estão em centavos. As colunas financeiras com sufixo _real usam US$ do ano 1.']:para(line)
for cat,label in zip('BSG',['Bronze','Silver','Gold']):
    for l,b in [('Caixa nominal','cash'),('Caixa real','cash_real'),('Entradas reais','income_real'),('Saídas reais','expenses_real'),('Dívida real','debt_real'),('Crises','crisis'),('GPs','gps'),('Usadas','usada_fracao_unidades'),('Projetos','projects'),('Pilotos','drivers')]:
        page('APÊNDICE    /    '+label.upper(),l+'   /   '+label)
        para('Distribuição entre os 128 mundos. '+('Milhões de US$ por equipe.' if b in ['cash','cash_real','income_real','expenses_real','debt_real'] else 'Médias por equipe ou frações na divisão.'))
        a=w[w.category==cat].groupby('year')[b]
        scale=1e6 if b in ['cash','cash_real','income_real','expenses_real','debt_real'] else 1
        z=pd.concat([a.mean(),a.median(),a.quantile(.05),a.quantile(.95)],axis=1)/scale
        yrs=[1,2,3,4,5,10,20,30,50,100]
        table(['Ano','Média','Mediana','P05','P95'],[[i]+list(map(fmt,z.loc[i])) for i in yrs],[48,86,86,86,92])
        table(['Ano','Mínimo','Máximo'],[[i,fmt(a.min()[i]/scale),fmt(a.max()[i]/scale)] for i in yrs],[60,160,170],18)
c.save()
