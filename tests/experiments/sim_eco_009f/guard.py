"""Trava de folha da Silver. Usa somente dados disponíveis na proposta."""
def veto(t,bid,old):
    if t.c!='S' or old is None or bid<=old.salary:
        return False
    monthly=t.wage+bid-old.salary+t.maintenance+sum(l[2] for l in t.loans)
    return 5*(12*monthly+sum(t.fines))>3*t.guarantee

def install(work):
    p=work/'people.py'
    key='                if worst and (t.cash - bid * 12 < t.reserve or bid > t.budget[2]):'
    src=p.read_text()
    assert src.count(key)==1
    p.write_text(src.replace(key,key+'''
                    continue
                from guard import veto
                if veto(t,bid,worst):
                    t.audit["vetos009f"]+=1'''))
