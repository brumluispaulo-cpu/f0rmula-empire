"""Composição experimental dos mecanismos de 009B em processo novo."""
from pathlib import Path
from bisect import bisect_left
import sys

ROOT=Path(__file__).resolve().parent
SOURCE=ROOT.parent/'sim_eco_009b'
ARMS=('A0','A2','A3','A4','FIX')

def setup_c(T,work,streams):
    import race,policy,zstandard
    original,optional,decide=T.forecast,T.optional,T.decide
    if arm=='A0': return
    if arm=='FIX':
        from correction import configure
        configure(T,work,streams)
        return

    def d43(t,day,month):
        flows,_=policy.curve(t,day,month)
        upcoming=[d for d in race.DAYS if d>=day]
        for i,date in enumerate(upcoming):
            if date<=day+90:
                flows[date]['pneus']=t.tyre_price*(1+int(i==0))
        return flows,(len(upcoming)+bool(upcoming))*t.tyre_price

    if arm!='A4':
        log=zstandard.ZstdCompressor(level=1).stream_writer((work/'curva.tsv.zst').open('wb'))
        streams.append(log)

    def forecast(t,day,month,lower=False):
        if lower:
            return original(t,day,month,True)
        debt=t.negative+t.fees
        if arm=='A4':
            ratio=debt/t.logistics
            t.freeze009=ratio>=2.5
            t.audit['plano009']+=ratio>=1
            t.audit['prioridade009']+=ratio>=2
            t.audit['credito009']+=ratio>=2.8
            if ratio>=1: t.plan009=(day,debt,2)
            if ratio>=2.8 and t.negative and getattr(t,'review009',None)!=(t.year,day):
                t.review009=(t.year,day)
                saved=t.commitment
                t.commitment=debt+sum(o['valor'] for o in t.due)
                t.prevent()
                t.commitment=saved
                if t.negative+t.fees!=debt: return forecast(t,day,month)
        else:
            flows,tyres=d43(t,day,month)
            net=t.cash-debt
            low,total,band=policy.risk(net,flows)
            log.write(f'{t.year}\t{t.id}\t{day}\t{month}\t{net}\t{tyres}\t{low}\t{band}\t{dict(flows)!s}\n'.encode())
            if arm=='A2':
                return debt+total+tyres-sum(v.get('pneus',0) for v in flows.values())
            t.band009=band
            t.freeze009=band>=2
        return original(t,day,month)
    T.forecast=forecast

    if arm in ('A3','A4'):
        def budget(t,noise):
            b=decide(t,noise)
            factor=0 if getattr(t,'freeze009',False) else .6 if getattr(t,'band009',0)==1 else 1
            return [int(x*factor) for x in b]
        def permit(t,price):
            return (not getattr(t,'freeze009',False) and optional(t,price)
                    and (arm=='A4' or t.cash-price>=t.reserve*policy.params(t)[0]))
        T.decide,T.optional=budget,permit

def once(code,old,new):
    assert code.count(old)==1,old
    return code.replace(old,new)

if __name__=='__main__':
    assert sys.argv[2] in ARMS
    code=(SOURCE/'diagnostic.py').read_text()
    code=once(code,"assert arm in ('A','C','P50','P100','S6','F','T7')","assert arm in ARMS")
    code=once(code,"cut=arm in ('C','S6')","cut=arm=='FIX'")
    code=once(code,"if arm in ('P50','P100'):","setup_c(T,work,streams)\n    if arm in ('P50','P100'):")
    code=once(code,"arm in ('A','C','P50','P100','S6','F','T7')","arm in ARMS")
    code=once(code,"if arm in ('A','C'):", "if arm=='A0':")
    if sys.argv[2]=='FIX':
        # Lê a parcela de desgaste calculada pelo #111, sem reaplicá-la.
        def record_wear(text):
            line='        flows = [(d, round(parts)) for d in DAYS]'
            extra='        if not lower: self.wear009c=round(parts)*sum(d>=day for d in DAYS)'
            return once(text,line,extra+'\n'+line)
        body="        f=work/'simulate.py'\n        f.write_text(record_wear(f.read_text()))\n"
        code=once(code,'exec(compile',"code=change(code,'    sys.path[:0] =',"+repr(body)+"+'    sys.path[:0] =')\nexec(compile")
    exec(compile(code,str(SOURCE/'diagnostic.py'),'exec'))
