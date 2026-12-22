"""Reter para o próximo exercício a exposição à multa nas despesas adiáveis."""
def margin(t):
    if t.c!='S' or t.clock<181 or t.fines:
        return 0
    # Metade do investidor é o limite total. Reserva prudencial de metade
    # desse risco, somente para o filtro de despesas opcionais.
    return (t.investor+3)//4

def apply(T):
    optional=T.optional
    def guarded(t,price):
        if not optional(t,price):
            return False
        extra=margin(t)
        if extra and t.cash-price<t.reserve+extra:
            t.audit['bloqueios009f']+=1
            return False
        return True
    T.optional=guarded
