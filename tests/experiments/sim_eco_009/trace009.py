"""Observação independente na repetição, sem consumir aleatoriedade."""
import csv
import io
import zstandard


def install(pair,folder,streams):
    team=pair.simulate.Team

    def table(name,header):
        f=io.TextIOWrapper(zstandard.open(folder/(name+'.csv.zst'),'wb'),
                           encoding='utf-8',newline='')
        streams.append(f)
        writer=csv.writer(f)
        writer.writerow(header.split())
        return writer.writerow

    entry=table('entradas','ano equipe dia origem valor caixa_antes salarios_antes principal_antes juros_antes caixa_depois salarios_depois principal_depois juros_depois')
    receipt=team.receive

    def snapshot(t):
        return (t.cash,sum(x['valor'] for x in t.due if x['tipo']=='salario'),
                t.negative,t.fees)

    def income(t,amount,item='R_transferencias'):
        before=snapshot(t)
        receipt(t,amount,item)
        after=snapshot(t)
        abatimento=sum(before[2:])-sum(after[2:])
        assert before[0]+amount==after[0]+abatimento
        assert not abatimento or after[0]>=before[1]
        assert not after[3] or before[2]==after[2]
        entry([t.year,t.id,t.last88,item,amount,*before,*after])
    team.receive=income

    observed=table('previsao','ano equipe dia mes rebaixamento caixa salario manutencao negativo juros pneus frete previsao')
    forecast=team.forecast
    def projection(t,day,first_month,lower=False):
        value=forecast(t,day,first_month,lower)
        observed([t.year,t.id,day,first_month,int(lower),t.cash,t.wage,t.maintenance,
                  t.negative,t.fees,t.tyre_price,t.logistics,value])
        return value
    team.forecast=projection

    seats=table('inscricao','ano equipe gp vaga piloto idade pontos saldo_antes compra consumo saldo_final')
    before,after=pair.Audit.before,pair.Audit.after
    def register(self,t,drivers,gp):
        self.stock009=[list(car.tyres) for car in t.cars]
        self.roster009=[(p.uid,p.age,p.points) for p in drivers[:2]]
        assert len({p[0] for p in self.roster009})==len(self.roster009)
        before(self,t,drivers,gp)
    def finish(self,t,gp):
        for i,car in enumerate(t.cars):
            stock=self.stock009[i]
            delta=[a-b for a,b in zip(car.tyres,stock)]
            purchase=[2,2,3,4,4] if any(delta) else [0]*5
            used=[a-b for a,b in zip(purchase,delta)]
            assert used in ([0]*5,[2,2,2,0,0],[0,0,0,3,3])
            assert min(car.tyres)>=0
            driver=self.roster009[i] if i<len(self.roster009) else ('','','')
            seats([t.year,t.id,gp+1,i+1,*driver,stock,purchase,used,car.tyres])
        after(self,t,gp)
    pair.Audit.before,pair.Audit.after=register,finish
