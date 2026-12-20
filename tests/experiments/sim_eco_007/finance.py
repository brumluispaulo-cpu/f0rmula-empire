"""88.1–88.8. Valores nominais em centavos, relógio absoluto de 365 dias."""
import simulate as s
import race,planning,sourcing,commerce
import model as m

def advance(t,day):
    now=(t.year-1)*365+day
    if now<=t.last88:
        return
    # Dia de vencimento sem juros. A primeira diária incide no dia seguinte.
    if not t.negative and (not t.bills or t.bills[0][0]>now):
        t.last88=now
        return
    for date in range(t.last88+1,now+1):
        t.last88=date
        if t.negative:
            accrued=(t.negative+500)//1000
            t.fees+=accrued
            t.audit['incorrido88']+=accrued
        while t.bills and t.bills[0][0]<=date:
            _,amount=t.bills.pop(0)
            t.negative+=amount
            if t.since is None:
                t.since=date
        pay(t)
        if t.since is not None:
            t.peak88=max(getattr(t,'peak88',0),t.negative+t.fees)
            days=date-t.since
            t.delay=max(getattr(t,'delay',-1),days)
            if days>=30: t.mark=0
            t.audit['dias_negativo']+=1
            t.audit['pico_negativo']=max(t.audit['pico_negativo'],t.negative+t.fees)
            if days>=90:
                t.crisis=True
                t.audit['crise88']=1
            if days>=120:
                t.audit['insolvencia88']=1
                t.settle(date-(t.year-1)*365)
    t.last88=now

def pay(t):
    if not t.negative or not t.cash:
        return
    protected=sum(o['valor'] for o in t.due if o['tipo']=='salario')
    available=max(0,t.cash-protected)
    interest=min(t.fees,available)
    principal=min(t.negative,available-interest)
    assert t.spend(interest,False,'juros88')
    assert t.spend(principal,False,'logistica')
    t.fees-=interest
    t.negative-=principal
    if not t.negative:
        assert not t.fees
        t.since=None
        t.delay=max((t.last88-o['vencimento'] for o in t.due),default=-1)

def threshold(t,cost):
    debt=t.negative+t.fees
    limit=3*cost
    if debt>=limit:
        t.audit['atingiu88']=1
    t.locked88=debt>limit or (t.locked88 and debt>=limit)
    return t.locked88

def install():
    T=s.Team
    begin,receive,spend,settle=T.begin,T.receive,T.spend,T.settle
    forecast,minimum,prevent=T.forecast,T.minimum,T.prevent
    step,month,transport=planning.step,sourcing.month,race.transport
    def opening(t,y):
        if y==1:
            t.last88=-1
            t.bills=[]
            t.negative=t.fees=0
            t.since=None
            t.locked88=False
            t.peak88=0
        initial=t.negative+t.fees+sum(v for _,v in t.bills)
        paid=t.negative+t.fees
        begin(t,y)
        t.audit['passivo_inicial88']=initial
        for k in ('incorrido88','D_juros88','D_logistica','faturado88','atingiu88','bloqueios88','crise88','insolvencia88','dias_negativo','pico_negativo'):
            t.audit[k]+=0
        if paid and t.since is not None and (y-1)*365-t.since>=90:
            t.crisis=True
    def income(t,amount,item='R_transferencias'):
        receive(t,amount,item)
        pay(t)
    def charge(t,amount,inside=True,item=None):
        if item!='logistica' or not inside:
            return spend(t,amount,inside,item)
        if threshold(t,amount):
            t.block88=True
            t.audit['bloqueios88']+=1
            return False
        if amount>t.cap-t.spent-t.protected:
            t.cap88=True
            return False
        t.spent+=amount
        t.audit['faturado88']+=amount
        t.bills.append(((t.year-1)*365+t.gp_day88+30,amount))
        return True
    def travel(t,gp,day,eligible):
        t.gp_day88=day
        t.cap88=False
        result=transport(t,gp,day,eligible)
        if not eligible:
            threshold(t,t.logistics)
        peak=max(t.peak88,t.negative+t.fees)
        t.peak88=t.negative+t.fees
        state=(t.year,t.id,t.c,gp+1,t.logistics,t.negative,t.fees,
               sum(v for _,v in t.bills),3*t.logistics-t.negative-t.fees,
               int(t.block88),int(result),int(t.cap88),peak)
        ledger.append(state)
        return result
    def projection(t,day,first_month,lower=False):
        start=(t.year-1+int(lower))*365
        pending=sum(v for date,v in t.bills if date<start+365)
        return forecast(t,day,first_month,lower)+pending+t.negative+t.fees
    def floor(t,day,gp,circuit=False):
        cutoff=(race.DAYS[gp+1] if gp<23 else 365) if circuit else race.DAYS[gp]
        return minimum(t,day,gp,circuit)+t.negative+t.fees+sum(
            v for date,v in t.bills if date<(t.year-1)*365+cutoff)
    def credit(t):
        # Dívida reduz capacidade mensal, sem consumir o limite de principal de 30%.
        extra=(t.negative+t.fees+11)//12
        t.maintenance+=extra
        try:
            prevent(t)
        finally:
            t.maintenance-=extra
    def daily(t,day,after=False):
        advance(t,day)
        step(t,day,after)
    def calendar(t,mo):
        advance(t,race.FIRST[mo])
        month(t,mo)
    def payment(t,day):
        advance(t,day)
        now=(t.year-1)*365+day
        t.last_settle=day
        # Atraso logístico é independente das demais faturas e não é empréstimo.
        age=now-t.since if t.since is not None else -1
        oldest=min((o['vencimento'] for o in t.due),default=now+1)
        if now-oldest>=90:
            if not t.crisis:
                for o in t.due:
                    t.audit['vencido_'+o['tipo']]+=o['valor']
                t.audit['gatilho_'+min(t.due,key=lambda o:o['vencimento'])['tipo']]+=1
            t.crisis=True
        t.due=m.payment_order(t.due)
        need=sum(o['valor'] for o in t.due)-t.cash
        if need>0:
            t.borrow(min(need,m.pct(t.guarantee,30)-sum(l[0] for l in t.loans)),24)
        if now-oldest>=90:
            commerce.sell(t,day)
        pay(t)
        for o in t.due:
            paid=min(o['valor'],t.cash)
            assert t.spend(paid,False)
            if 'student' in o:
                o['student'].paid+=paid
            o['valor']-=paid
            if not t.cash: break
        t.due=[o for o in t.due if o['valor']]
        t.delay=max((now-o['vencimento'] for o in t.due),default=-1)
        if t.since is not None:
            t.delay=max(t.delay,now-t.since)
        t.crisis |= t.delay>=90 or age>=90
        if t.delay>=30: t.mark=0
        if t.delay>=120 or age>=120:
            t.insolvent=True
            if t.id==0 and not t.career:
                t.career='fim' if t.c=='B' else 'pendente'
            basic={k:min(t.f[k],1+2*t.i) if k in m.FAC[:4] else 0 for k in t.f}
            t.receive(t.cost(.6*max(0,s.worth(t.f)-s.worth(basic))),'R_liquidacao')
            t.receive(t.cost(t.materials*10500),'R_liquidacao')
            t.materials=0
            t.f=basic
            t.work=None
            t.rep=max(0,t.rep-10)
            balance=sum(o['valor'] for o in t.due)
            t.borrow(balance+t.negative+t.fees-t.cash,36)
            assert not t.negative and not t.fees and t.spend(balance,False)
            t.due=[]
            t.delay=-1
    old_record=T.record
    def record(t,market):
        row=old_record(t,market)
        # Contrato de 004: status e arrears apenas das obrigações comuns.
        row['atraso_com_logistica']=t.delay
        row['status']=m.insolvency_phase(max(((t.year-1)*365+364-o['vencimento'] for o in t.due),default=-1))
        return row
    T.record=record
    close=T.close
    def finish(t,pos):
        close(t,pos)
        t.audit['faturas88']=sum(v for _,v in t.bills)
        t.audit['negativo88']=t.negative
        t.audit['juros_pendentes88']=t.fees
        assert (t.audit['passivo_inicial88']+t.audit['faturado88']+t.audit['incorrido88']
                ==t.audit['D_juros88']+t.audit['D_logistica']+t.audit['faturas88']+t.negative+t.fees)
        t.audit['saldo_liquido88']=t.cash-t.negative-t.fees
    T.begin,T.receive,T.spend,T.settle=opening,income,charge,payment
    T.forecast,T.minimum,T.prevent,T.close=projection,floor,credit,finish
    planning.step,sourcing.month,race.transport=daily,calendar,travel

ledger=[]
