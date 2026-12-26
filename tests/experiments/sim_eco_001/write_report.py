"""Render SIM-ECO-001's report from verified tables."""
from pathlib import Path
import pandas as pd

ROOT=Path(__file__).resolve().parent
TABLE=ROOT/"results/tables"
read=lambda name:pd.read_csv(TABLE/f"{name}.csv")
h=read("horizontes")
pa=read("sensibilidade_pareada")
flow=read("fluxos")
conc=read("concentracao")
recovery=read("recuperacao")
worlds=read("amostra")
cohort=read("campeas_pareadas")
annual=read("series_cenarios")
from_bronze=read("bronze_ate_gold")
tenure=read("permanencia")
portfolio=read("trajetorias_por_perfil")
extremes=read("extremos")
investor_bands=read("faixas_investidores")
activity=read("atividade_classificacao")
categories=["Bronze","Silver","Gold"]
principal=h[(h.scenario=="principal")&(h.segment=="categoria")]

def num(value,digits=1):
    if pd.isna(value):
        return "—"
    return format(value,f",.{digits}f").replace(",","@").replace(".",",").replace("@",".")

def usd(x):
    return f"US$ {num(x,2)} mi"

def pct(x):
    return f"{num(x)}%"

def count(x):
    return num(x,0)

def pick(year,tier):
    return principal[(principal.season==year)&(principal.value==tier)].iloc[0]

def allrow(scenario,year):
    return h[(h.scenario==scenario)&(h.season==year)&(h.segment=="geral")].iloc[0]

def effect(scenario,season,metric):
    return pa[(pa.scenario==scenario)&(pa.season==season)&(pa.metric==metric)].iloc[0]

def delta(scenario,season,metric):
    return effect(scenario,season,metric).difference

def table(headers,rows):
    lines=["| "+" | ".join(headers)+" |","|"+"|".join(" --- " for _ in headers)+"|"]
    lines+=["| "+" | ".join(str(x) for x in row)+" |" for row in rows]
    return "\n".join(lines)

def paragraph(text):
    parts.append(text.strip())

b1,b5,b30,b100=(pick(y,"Bronze") for y in (1,5,30,100))
s30,s100=(pick(y,"Silver") for y in (30,100))
g30,g50,g100=(pick(y,"Gold") for y in (30,50,100))
bc=cohort[(cohort.cohort=="repeat_champion")&(cohort.tier==3)].iloc[0]
b_from=from_bronze[(from_bronze.scenario=="principal")&(from_bronze.season==100)&(from_bronze["size"]==0)].iloc[0]
proxy=h[(h.scenario=="principal")&(h.season==100)&(h.segment=="player_proxy")&(h.value=="True")].iloc[0]
b_total=annual[(annual.scenario=="principal")&(annual.tier==1)].promoted.sum()
s_total=annual[(annual.scenario=="principal")&(annual.tier==2)].promoted.sum()
m=allrow("principal",100)
parts=[]
paragraph("# SIM-ECO-001 — Simulação econômica longitudinal")
paragraph("**Fórmula Empire · FEM-CDX · 11 de dezembro de 2026**")
paragraph(f"""Foram executados **{count(worlds.seeds.sum())} mundos-cenário** em **{len(worlds)} configurações**,
com **{count(worlds.team_seasons.sum())} equipes-temporada** e **{count(worlds.race_events.sum())} eventos de campeonato**.
A configuração principal acompanha as mesmas 42 equipes em 128 mundos durante 100 temporadas e inclui
o corte de 40% do valor-base dos investidores e o redutor adicional por caixa livre.""")
paragraph(f"""**Bronze tem o maior risco de perder participação esportiva.** Na temporada 30, a equipe mediana
fechou com {usd(b30.real_cash_p50)} de caixa real e perdeu {count(b30.blocked_gps_p50)} de 24 GPs.
No ano 100, {pct(b100.insolvent_pct)} iniciaram pelo menos um episódio de insolvência naquele ano.
Das {count(b_from.teams)} pequenas que começaram no Bronze, {count(b_from.ever_silver)} chegaram ao Silver
e {count(b_from.ever_gold)} passaram também pelo Gold em algum momento. A organização pode subir após um episódio
de crise. Para a coorte marcada como jogador, {pct(proxy.proxy_game_over_pct)} acionaram o marcador de
encerramento após 90 dias em Bronze até a temporada 100.""")
champ_growth="caiu" if bc.delta_cash_median<0 else "cresceu"
paragraph(f"""**O experimento não demonstrou acúmulo real indefinido entre campeãs.** O Gold teve mediana de caixa real
de {usd(g50.real_cash_p50)} no ano 50 e {usd(g100.real_cash_p50)} no 100. Entre as {count(bc.teams)} equipes
que disputavam Gold nos dois marcos e somaram dez títulos ou mais entre os anos 51 e 100,
o caixa real {champ_growth} {usd(abs(bc.delta_cash_median))} na mediana das diferenças pareadas.
Ao mesmo tempo, o P95 de caixa real do Gold ainda era {usd(g100.real_cash_p95)} no ano 100.
O horizonte de 100 temporadas mede persistência e concentração. Um limite matemático para o patrimônio
exigiria pressupostos adicionais sobre a economia e seus fluxos recorrentes.""")
paragraph("![Caixa, uso do teto, insolvência e participação por categoria](results/charts/longitudinal.png)")
paragraph("## 1. Resultados nos sete horizontes")
paragraph("Valores monetários em US$ milhões. Caixa real, patrimônio real e resultado real usam dólares da estreia. A utilização do teto inclui despesa regulada incorrida, inclusive quando vencida.")
rows=[]
for year in [1,5,10,20,30,50,100]:
    for tier in categories:
        r=pick(year,tier)
        rows.append([year,tier,num(r.cash_p50),num(r.real_cash_p50),num(r.real_wealth_p50),num(r.real_profit_p50),
                     pct(r.cap_pct_p50),pct(r.insolvent_pct),count(r.blocked_gps_p50),count(r.facilities_p50)])
paragraph(table(["Ano","Categoria","Caixa nominal","Caixa real","Patrimônio real","Lucro real","Teto","Insolvência","GPs perdidos","Níveis de instalações"],rows))
paragraph("### Distribuição no ano 100")
rows=[]
for tier in categories:
    r=pick(100,tier)
    rows.append([tier,*[num(r[f"{key}_{stat}"],2) for key in ["real_cash","real_wealth","real_profit"] for stat in ["p05","p50","p95"]],
                 num(r.debt_p95,2),pct(r.wealth_negative_pct)])
paragraph(table(["Categoria","Caixa P05","P50","P95","Patrimônio P05","P50","P95","Lucro P05","P50","P95","Dívida nominal P95","Patrimônio negativo"],rows))
rmax=extremes[(extremes.season==100)&(extremes.metric=="real_cash")&(extremes.side=="max")].iloc[0]
rmin=extremes[(extremes.season==100)&(extremes.metric=="real_profit")&(extremes.side=="min")].iloc[0]
paragraph(f"""No ano 100, o maior caixa real foi {usd(rmax.value)}, semente {int(rmax.seed)}, equipe {int(rmax.team)},
e o pior resultado real anual foi {usd(rmin.value)}, semente {int(rmin.seed)}, equipe {int(rmin.team)}.
Os CSVs incluem mínimo, P05/P25/P50/P75/P95, máximo e casos extremos reproduzíveis em cada horizonte.""")
paragraph("![Patrimônio real e concentração de caixa](results/charts/patrimonio_concentracao.png)")
paragraph("## 2. Receitas, despesas e patrimônio")
paragraph("""A tabela mostra **média por equipe no ano 30**, em US$ milhões reais. P50, P95 e valores nominais
por linha estão no CSV. Juros, rescisões e multas são despesas. Empréstimos e amortizações aparecem de forma
separada e o caixa não pode ficar negativo. A obrigação não paga continua no passivo.""")
f=flow[(flow.scenario=="principal")&(flow.season==30)].pivot(index=["direction","item"],columns="tier",values="mean_real")
descriptions={
"investor":"Aporte de investidor","sponsor_sign":"Patrocínio, assinatura/anuidade","sponsor_gp":"Patrocínio, GPs","sponsor_end":"Patrocínio, encerramento",
"tv":"Direitos de transmissão","race_prize":"Premiação individual","constructor":"Premiação de construtores","investor_bonus":"Bônus do investidor",
"material_sale":"Venda de materiais","part_sale":"Venda de peças","facility_sale":"Venda de instalações","staff_transfer_in":"Transferência de profissionais",
"academy_transfer_in":"Compensação da academia","logistics":"Logística","fuel":"Combustível","tyres":"Pneus de GP","legacy_gp":"Operação antiga",
"engineering_wages":"Engenharia, folha","race_staff_wages":"Operação esportiva, folha","fabrication_wages":"Fabricação, folha","development":"Desenvolvimento",
"fabrication":"Fabricação, serviços","materials":"Materiais","repair":"Reparações","used_parts":"Componentes usados","emergency":"Compra emergencial",
"external_parts":"Compra externa de componentes","testing":"Testes","track_test_tyres":"Pneus de teste","sport_hiring":"Contratação técnica",
"sport_training":"Treinamento de pit","marketing":"Marketing","driver_wages":"Pilotos titulares e reserva, folha","driver_bonus":"Bônus de pilotos",
"other_staff_wages":"Outros funcionários, folha","other_hiring":"Contratação fora do teto","driver_release":"Rescisão de pilotos",
"sport_release":"Rescisão técnica","other_release":"Outras rescisões","academy":"Academia","academy_transfer_out":"Transferência de jovem",
"construction":"Construção e melhorias","maintenance":"Manutenção mensal","investor_fine":"Multa do investidor","interest":"Juros",
"loan_in":"Crédito liberado","principal_paid":"Principal amortizado"}
rows=[]
for group,name in [("receita","Receita"),("dentro_teto","Dentro do teto"),("fora_teto","Fora do teto"),("financiamento","Financiamento")]:
    q=f.loc[group]
    rows.append([f"**{name}**",*[f"**{num(q[t].sum(),2)}**" for t in (1,2,3)]])
    for field,r in q.iterrows():
        rows.append([descriptions.get(field,field),*[num(r[t],3) for t in (1,2,3)]])
paragraph(table(["Rubrica","Bronze","Silver","Gold"],rows))
paragraph("""O subtotal de financiamento soma os módulos das entradas e das amortizações apenas para mostrar volume
movimentado. Para calcular variação de saldo, some o crédito e subtraia o principal pago.
Os totais por categoria não devem ser somados como se representassem uma única equipe.""")
paragraph("## 3. Insolvência, recuperação e crédito")
rows=[]
for tier in (1,2,3):
    r=recovery[(recovery.scenario=="principal")&(recovery.tier==tier)].iloc[0]
    rows.append([categories[tier-1],count(r.episodes_started),count(r.episodes_expired),count(r.episodes_recovered),
                 count(r.duration_mean),count(r.team_year_max_p50),count(r.team_year_max_p95),count(r.duration_max),count(r.debt_draws)])
paragraph(table(["Categoria do evento","Inícios","Vencidos ≥90 dias","Recuperações","Dias médios","P50 do maior no ano","P95 do maior no ano","Máximo em dias","Créditos"],rows))
paragraph("""O início e a recuperação podem ocorrer em categorias diferentes. Durações consideram episódios
encerrados até o horizonte. A cauda sofre censura, pois episódios ainda em aberto não têm duração final.
Os percentis são do maior episódio recuperado na equipe-temporada, não percentis de uma lista individual
de todos os episódios. Inscrever-se no grid e terminar o ano com caixa zero podem coexistir com lucro
contábil positivo, por atraso acumulado, recebimentos concentrados no encerramento, prioridade de pagamento e reposição adiada.""")
for year in (4,7,34,64):
    c=annual[(annual.scenario=="crise")&(annual.season==year)&(annual.tier==1)].iloc[0]
    q=annual[(annual.scenario=="principal")&(annual.season==year)&(annual.tier==1)].iloc[0]
    paragraph(f"""Na temporada {year}, a crise elevou ou reduziu a insolvência Bronze de {pct(q.insolvent_pct)}
    para {pct(c.insolvent_pct)} e a mediana de GPs perdidos de {count(q.blocked_gps_median)} para {count(c.blocked_gps_median)}.
    Esses números são descritivos. Os efeitos estimados em amostras pareadas estão no CSV de sensibilidade.""")
paragraph("## 4. Competitividade, promoção e permanência")
rows=[]
for tier in (1,2,3):
    tops=conc[(conc.tier==tier)&conc.unique_champions.notna()]
    ending=conc[(conc.tier==tier)&(conc.season==100)&conc.gini_cash.notna()]
    t=tenure[(tenure.scenario=="principal")&(tenure.starting_tier==tier)].iloc[0]
    rows.append([categories[tier-1],count(tops.unique_champions.median()),pct(100*tops.top_title_share.median()),
        num(ending.gini_cash.median(),2),pct(100*ending.top20_cash_share.median()),
        count(t.longest_run_p50),count(t.stayed_100),count(pick(100,categories[tier-1]).winning_teams_pct)+"%"])
paragraph(table(["Categoria","Campeãs distintas P50 / 100 anos","Fatia de títulos da líder P50","Gini do caixa no ano 100","Caixa detido pelos 20% mais ricos","Maior permanência P50 (anos)","100 anos consecutivos","Com vitória no ano 100"],rows))
paragraph(f"""As duas fronteiras registraram **{count(b_total)} promoções Bronze→Silver** e **{count(s_total)} promoções Silver→Gold**
em 12.800 oportunidades por fronteira. Isso equivale a {pct(100*b_total/12800)} e {pct(100*s_total/12800)}
das oportunidades. O Bronze ainda registrou {count(b100.promoted)} subidas no ano 100. As frequências anuais,
os bloqueios por reserva ou instalação e as passagens nas duas fronteiras estão nas tabelas de promoção.""")
active_bronze=activity[(activity.scenario=="principal")&(activity.tier==1)]
empty100=int(active_bronze.loc[active_bronze.season==100,"leaders_zero_points"].iloc[0])
promoted_without_points=int(active_bronze.promotion_zero_points.sum())
empty_all=int(active_bronze.leaders_zero_points.sum())
paragraph(f"""O quadro de títulos contabiliza apenas líderes com pontos. Em Bronze, {empty100} de 128 grids
terminaram o ano 100 com a liderança decidida sem pontuação, e foram {empty_all} casos no século inteiro. O modelo principal mantém a classificação
administrativa também nesses casos. Houve {count(promoted_without_points)} promoções Bronze de equipes sem
pontos esportivos naquele ano. O cenário de sensibilidade que condiciona prêmio, meta e acesso a pontuar
alterou a taxa anual de insolvência geral em {num(delta("classificacao_com_pontos",100,"insolvent_pct"),2)}
pontos percentuais e os GPs perdidos em {num(delta("classificacao_com_pontos",100,"blocked_gps"),2)}
por equipe. A regra de classificação para um grid sem pontuação exige validação antes de usar esse trecho
da projeção como prognóstico esportivo.""")
p=portfolio[(portfolio.season==100)&(portfolio.starting_tier==1)]
rows=[]
for size,s_label in enumerate(["Pequena","Intermediária","Grande"]):
    for policy,p_label in enumerate(["Conservadora","Equilibrada","Agressiva","Ineficiente"]):
        rr=p[(p["size"]==size)&(p.policy==policy)]
        if len(rr):
            r=rr.iloc[0]
            rows.append([s_label,p_label,count(r.teams),pct(r.ever_expired_pct),pct(r.ever_silver_pct),
                         pct(r.ever_gold_pct),num(r.mean_missed_per_team_year),num(r.last_cash_median,2)])
paragraph(table(["Porte na estreia Bronze","Política","Equipes","Já passaram de 90 dias em atraso","Chegaram Silver","Chegaram Gold","GPs perdidos por ano","Caixa real final P50"],rows))
paragraph("""O porte inicial não garante resultado. Os pontos e prêmios dependem do ranking
com adversários. Taxa de largada, participação nas vitórias e concentração de títulos ajudam a distinguir a IA
que disputa a temporada da equipe que apenas permanece registrada. A administração sintética aplica as mesmas
regras financeiras à marcação de jogador e às adversárias. As diferenças surgem de política, aptidão, sorte e categoria.""")
paragraph("![Pneus e promoções](results/charts/pneus_promocao.png)")
paragraph("## 5. Efeito isolado das regras e sensibilidades")
paragraph("""Diferenças abaixo são **cenário menos principal** na temporada 30, pareadas pela semente.
Caixa real em US$ milhões. Insolvência e uso do teto em pontos percentuais. O intervalo de caixa é bootstrap
de 95% por mundo. Sensibilidades experimentais não alteram regra aprovada.""")
names=[
("anterior","Economia anterior completa"),("sem_corte","Restituir as bases anteriores do aporte"),
("sem_redutor","Retirar redutor por caixa"),("sem_ambos","Retirar corte e redutor"),
("patrocinio_anterior","Patrocínio anterior"),("sem_logistica","Retirar logística independente"),
("sem_combustivel","Retirar combustível independente"),("sem_marketing","Retirar marketing"),
("sem_pneus","Retirar pneu independente"),("pneus_sem_reuso","Comprar sem reaproveitar"),
("engenharia_anterior","Engenharia anterior"),("operacao_anterior","Resgatar custo operacional único"),
("logistica_min","Fixar logística 1"),("logistica_max","Fixar logística 5"),
("marketing_min","Fixar marketing 1"),("marketing_max","Fixar marketing 5"),("crise","Crises comerciais"),
("acidentes","Acidentes ×3"),("desgaste","Desgaste ×1,65"),("desgaste_075","Desgaste ×0,75"),
("instalacoes","Obras intensivas"),("sem_credito","Sem crédito"),("resultados_ruins","Pequenas com desempenho inferior"),
("receita_indexada","Indexar prêmios e TV"),("inflacao_5","Inflação de 5%"),("vigentes","Parte da amostra com contratos herdados"),
("multa_65_6","Multa de 65% com seis posições de desvio"),("renovacao_menor","65% da chance de renovar"),
("engenharia_menos_retorno","Menor retorno esportivo do desenvolvimento"),("sem_ofertas","Escassez de investidores"),
("reserva_critica_um_mes","Reserva reduzida para peças essenciais"),
("classificacao_com_pontos","Condicionar prêmios e acesso a pontos no ano")]
rows=[]
for key,label in names:
    r=effect(key,30,"real_cash")
    rows.append([label,int(r.matched_seeds),num(r.difference,2),f"{num(r.lo95,2)} a {num(r.hi95,2)}",
                 num(delta(key,30,"insolvent_pct"),2),num(delta(key,30,"cap_pct"),2),
                 num(delta(key,30,"blocked_gps"),2)])
paragraph(table(["Variação","Mundos","Caixa Δ","IC95% do caixa","Insolvência Δ","Teto Δ","GPs perdidos Δ"],rows))
paragraph("![Comparações pareadas ao principal](results/charts/sensibilidade.png)")
old=allrow("anterior",100)
paragraph(f"""Na referência anterior, o P95 geral de caixa real no ano 100 foi {usd(old.real_cash_p95)},
contra {usd(m.real_cash_p95)} no principal. Retirar somente o corte alterou a média pareada de caixa real
em {usd(delta("sem_corte",100,"real_cash"))}, e retirar somente o redutor alterou em
{usd(delta("sem_redutor",100,"real_cash"))}. Retirar ambos alterou em {usd(delta("sem_ambos",100,"real_cash"))}.
Os três efeitos já incorporam contratos, investimentos, sobrevivência e mudança de categoria.
Somar os dois efeitos isolados pressuporia ausência da interação que o quarto cenário mede.""")
bands=investor_bands[(investor_bands.scenario=="principal")&(investor_bands.retained_pct>0)]
totals=bands.groupby("retained_pct").observations.sum()
parts_band=[f"{int(key)}% do aporte: {count(value)}" for key,value in totals.sort_index(ascending=False).items()]
paragraph("Ofertas novas aceitas por parcela retida no principal. "+ "; ".join(parts_band).replace("; ",", ") +
          ". Renovações contratuais já vigentes não entram nesta contagem.")
for y in (1,30,100):
    values=[f"{tier} {pct(pick(y,tier).tyre_pct_p50)}" for tier in categories]
    paragraph(f"""Pneus de GP no ano {y}, medianas por categoria em percentual do teto. {", ".join(values)}.""")
tyre_data=pd.read_csv(ROOT/"results/raw/principal.csv.gz",
    usecols=["season","tier","tyres","track_test_tyres","cap","blocked_gps"])
tyre_data=tyre_data[tyre_data.season.isin([1,5,10,20,30,50,100])].copy()
tyre_data["gp_pct"]=100*tyre_data.tyres/tyre_data.cap
tyre_data["all_pct"]=100*(tyre_data.tyres+tyre_data.track_test_tyres)/tyre_data.cap
rows_tyre=[]
for (year,tier),group in tyre_data.groupby(["season","tier"]):
    complete=group[group.blocked_gps==0]
    rows_tyre.append(dict(season=year,tier=tier,teams=len(group),full_schedule=len(complete),
        gp_p50=group.gp_pct.median(),full_gp_p05=complete.gp_pct.quantile(.05),
        full_gp_p50=complete.gp_pct.median(),full_gp_p95=complete.gp_pct.quantile(.95),
        full_with_tests_p50=complete.all_pct.median()))
pneus=pd.DataFrame(rows_tyre)
pneus.to_csv(TABLE/"pneus_participacao.csv",index=False,float_format="%.6f")
full_30=pneus[pneus.season==30]
paragraph(table(["Ano 30, ao menos um carro nos 24 GPs","Equipes","P05","P50","P95","P50 com testes"],
    [[categories[int(rr.tier)-1],count(rr.full_schedule),pct(rr.full_gp_p05),pct(rr.full_gp_p50),
      pct(rr.full_gp_p95),pct(rr.full_with_tests_p50)] for _,rr in full_30.iterrows()]))
paragraph("A amostra de participação completa controla a quantidade de eventos disputados, com viés de seleção por caixa e regularidade. Em Bronze, reporte a amostra antes de interpretar a diferença para os 8%.")
with_carry=effect("pneus_sem_reuso",30,"tyre_pct")
paragraph(f"""Desativar o reaproveitamento muda o gasto médio em {num(with_carry.difference,2)} pontos percentuais
do teto no ano 30, com IC95% de {num(with_carry.lo95,2)} a {num(with_carry.hi95,2)}. Essa comparação inclui a
resposta do caixa e as compras que deixam de ocorrer quando a equipe fica sem margem. O teste dirigido mede
a diferença física de compras no mesmo estoque e calendário. O alvo de 8% não foi imposto.""")
paragraph("## 6. Recomendações quantitativas para a próxima calibração")
r=effect("reserva_critica_um_mes",30,"blocked_gps")
r100=effect("receita_indexada",100,"real_cash")
wear=effect("desgaste_075",30,"blocked_gps")
paragraph(f"""1. **Medir sobrevivência por largadas e vencimentos no Bronze.** Acompanhar como metas experimentais
P50 ≥20 GPs/ano, no máximo 10% da coorte inicial excedendo 90 dias de atraso até o ano 5, e pelo menos 90%
da obrigação essencial registrada sem atraso. Revisar capital de giro antes de mudar o aporte aprovado.
A reserva de um mês para reposições críticas mudou GPs perdidos em {num(r.difference,2)} por equipe
(IC95% {num(r.lo95,2)} a {num(r.hi95,2)}) no ano 30. Usar esse teste para dimensionar piso de estoque,
contratos de serviço e despesas realmente inevitáveis.""")
paragraph(f"""2. **Calibrar engenharia com incidentes observáveis por sessão.** Reduzir desgaste a 75% na
sensibilidade mudou GPs perdidos em {num(wear.difference,2)} por equipe no ano 30
(IC95% {num(wear.lo95,2)} a {num(wear.hi95,2)}). Para comparar com corridas reais do motor,
medir frequência de abandono, componentes substituídos por assento e custo efetivo do substituto antes de
alterar vida útil ou preço. Registrar também recusa de peças com caixa livre e teto disponível.""")
paragraph(f"""3. **Avaliar indexação das receitas públicas com bandas.** Indexar integralmente TV e prêmios
mudou o caixa real médio em {usd(r100.difference)} no ano 100 (IC95% {usd(r100.lo95)} a {usd(r100.hi95)}).
Testar 0%, 50% e 100% da inflação sobre as mesmas sementes, com limite de concentração medido pelo P95/P50
nas categorias com P50 positivo. Relatar separadamente as categorias com mediana em zero.
O objetivo é recuperar participação em Bronze sem ampliar desnecessariamente o acúmulo em Gold.""")
paragraph(f"""4. **Acompanhar acesso entre categorias por coorte, além da taxa agregada.** Há {count(b_total)}
subidas a partir do Bronze no século simulado, com apenas {count(b100.promoted)} no ano 100.
Manter os mínimos 1/3/5, o Top 3 e a reserva aprovada no próximo ensaio. Classificar todas as recusas de
subida em pontos, instalações, caixa próprio, falta de vaga ou opção gerencial, e medir
a primeira promoção e a trajetória Bronze→Silver→Gold nos marcos 10/20/30 anos.""")
paragraph("""5. **Adotar faixas de monitoramento dos pneus observados.** Antes de reavaliar a referência de 8%, medir
jogos efetivamente consumidos por piloto e clima, testes à parte, e a diferença entre gasto com e sem
reuso. Usar um alarme em desvios de dois pontos percentuais em uma coorte de pelo menos 100 equipes
com 24 partidas, para que falta de participação não se confunda com pneus baratos.""")
paragraph("## 7. Testes, limitações e entrega")
paragraph("""Passaram os **14 testes dirigidos**, os **11 testes e 501 asserções do LAB-003**,
os **8 testes e 17.386 asserções do LAB-004** e a regressão da fundação com **424 testes e 8.551 asserções**,
smoke e verificação dos dois PCKs. A validação independente dos CSVs reconcilia caixa, dívida, despesas
por competência e por pagamento, patrimônio, teto, inventário de pneus, prêmios sem vencedores duplicados,
vagas e instalações obrigatórias. Os logs detalham a duração e a cobertura. Durante a conferência, foi
corrigida uma venda indevida de sede obrigatória no ensaio inicial. Todos os números desta entrega
foram recalculados após a correção, com teste dirigido para proteger as instalações mínimas.""")
paragraph("""O simulador é um substituto estatístico. Escassez de mercado, distribuição das falhas, rendimento técnico,
folhas por função e insolvência agregada têm hipóteses próprias. O controle independente valida o plano de contas
do experimento. As pendências para um aceite da economia completa estão descritas na matriz de cobertura,
em especial unidade individual de estoque, contratos de pessoal, janelas horárias de reparo, equivalência com
o motor esportivo oficial e insolvência de carreira em categorias superiores.""")
paragraph("""- [Metodologia, hipóteses, limitações e comandos](METODOLOGIA.md)
- [Plano, amostras e sementes](plan.tsv) · [Amostra executada](results/tables/amostra.csv)
- [Horizontes e percentis](results/tables/horizontes.csv) · [Fluxos completos](results/tables/fluxos.csv) · [Pneus por participação](results/tables/pneus_participacao.csv) · [Extremos reproduzíveis](results/tables/extremos.csv)
- [Sensibilidade pareada](results/tables/sensibilidade_pareada.csv) · [Faixas de aporte](results/tables/faixas_investidores.csv) · [Séries por cenário](results/tables/series_cenarios.csv)
- [Concentração](results/tables/concentracao.csv) · [Campeãs pareadas](results/tables/campeas_pareadas.csv) · [Permanência](results/tables/permanencia.csv)
- [Promoções](results/tables/promocoes.csv) · [Classificação sem pontos](results/tables/atividade_classificacao.csv) · [Bronze a Gold](results/tables/bronze_ate_gold.csv) · [Porte e política](results/tables/trajetorias_por_perfil.csv)
- [Insolvência, recuperação e crédito](results/tables/recuperacao.csv)
- [Verificação dos dados e SHA-256](results/validacao.log) · [Testes dirigidos](results/testes.log) · [LAB-003](results/lab003.log) · [LAB-004](results/lab004.log) · [Regressão da base](results/regressao.log)""")
(ROOT/"RELATORIO.md").write_text("\n\n".join(parts)+"\n",encoding="utf-8")
