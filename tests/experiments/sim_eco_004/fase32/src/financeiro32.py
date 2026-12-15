"""D126–131 e D160–167. Valores inteiros em centavos, datas absolutas."""
from dataclasses import dataclass
from collections import defaultdict

MESES=dict(agressiva=1,inovadora=2,equilibrada=3,formadora=3,comercial=4,conservadora=5)
GARANTIAS={'investidor','patrocinio_incondicional','tv_incondicional'}

@dataclass(frozen=True)
class Parcela:
    chave:str
    dia:int
    valor:int
    grupo:int
    pago:int=0
    origem:str=''
    def __post_init__(self):
        if not 0<=self.pago<=self.valor or self.grupo not in range(5):
            raise ValueError(self)
    @property
    def saldo(self):
        return self.valor-self.pago

def projetar(hoje,caixa,parcelas,ate=None):
    """Saldo por vencimento. Agrupar pagamentos parciais antes da projeção."""
    contas={}
    fluxo=defaultdict(int)
    for p in parcelas:
        if p.chave in contas:
            if contas[p.chave]!=p:raise ValueError('Empenhos conflitantes')
            continue
        contas[p.chave]=p
        if not p.saldo or (ate is not None and p.dia>ate):continue
        if p.grupo==0:
            # Recebíveis vencidos ou ainda não efetivados hoje não pagam hoje.
            if p.origem in GARANTIAS and p.dia>hoje:fluxo[p.dia]+=p.saldo
        else:fluxo[max(hoje,p.dia)]-=p.saldo
    total=minimo=0
    trilha=[]
    for dia,delta in sorted(fluxo.items()):
        total+=delta
        minimo=min(minimo,total)
        trilha.append((dia,delta,caixa+total))
    return -minimo,trilha

def autorizar(hoje,caixa,teto,custo,grupo,perfil,folha_manut,parcelas,quitando=None,restricao=False):
    """Operação nova ou baixa de um empenho exato. Teto já líquido de outros compromissos."""
    if min(caixa,custo,folha_manut)<0 or grupo not in (1,2,3,4):raise ValueError()
    contas={p.chave:p for p in parcelas}
    if len(contas)!=len(parcelas):raise ValueError('Empenho duplicado')
    if quitando is not None:
        p=contas[quitando]
        if p.grupo!=grupo or p.saldo!=custo:raise ValueError('Baixa incompatível')
        del contas[quitando]
    # Grupo 1 tem sua ordem de liquidação própria no motor.
    protegidos=[p for p in contas.values() if p.grupo<=2]
    reserva,trilha=projetar(hoje,caixa-custo,protegidos)
    margem=MESES[perfil]*folha_manut if grupo>=3 else 0
    causa=('caixa' if custo>caixa else 'teto' if custo>teto else
           'restricao' if restricao and grupo>=3 else
           'vencimentos' if grupo>1 and caixa-custo<reserva else
           'margem' if grupo>=3 and caixa-custo<reserva+margem else '')
    return causa,reserva,margem,trilha

def alienar(vencido,caixa,ativos):
    """D161–162. Recebe apenas excedentes elegíveis, em ordem de preferência intragrupo."""
    vendidos=[]
    for ordem,ident,realizar in sorted(ativos,key=lambda a:a[0]):
        if caixa>=vencido:break
        if ordem not in range(1,8) or ident in vendidos:raise ValueError(ident)
        valor=realizar()
        if valor<0:raise ValueError(valor)
        vendidos.append(ident)
        caixa+=valor
    return vendidos,caixa,max(0,vencido-caixa)

def estagio(atraso):
    return ('insolvencia' if atraso>=120 else 'crise' if atraso>=90 else
            'alerta' if atraso>=0 else 'normal')

@dataclass
class Recuperacao:
    inicio:int
    ultimo:int|None=None
    regulares:int=0
    def monitorar(self,dia,vencido,caixa,fluxo,carros,capacidade):
        if dia!=(self.inicio if self.ultimo is None else self.ultimo+1):
            raise ValueError('Dia omitido ou repetido')
        self.ultimo=dia
        self.regulares=0 if vencido else self.regulares+1
        reserva,_=projetar(dia,caixa,fluxo,dia+90)
        return self.regulares>=90 and caixa>=reserva and carros==2 and capacidade

def calendario(t,hoje,liquidados=(),industria=()):
    """D127–131. Datas relativas ao ano da equipe. Sem receita incerta da IND30.
    'industria' já vem líquida de cobertura D151. Um lançamento por chave.
    """
    from race import FIRST
    import model
    itens={}
    def incluir(p):
        if p.chave in itens:raise ValueError(p.chave)
        if p.saldo and p.chave not in liquidados:itens[p.chave]=p
    for i,o in enumerate(t.due):
        incluir(Parcela(f'fatura/{i}',o['vencimento']-365*(t.year-1),o['valor'],1))
    saldos=[l[0] for l in t.loans]
    for j in range(t.paid_month+1,12):
        n=j-t.paid_month-1
        multa=j-max(1,t.paid_month+1)
        for k,v in [('folha',t.wage),('manutencao',t.maintenance),
                    ('academia',len(t.school)*t.cost(15000)),
                    ('multa',t.fines[multa] if 0<=multa<len(t.fines) else 0)]:
            incluir(Parcela(f'{k}/{j}',FIRST[j],v,1))
        for i,(_,prazo,valor) in enumerate(t.loans):
            if prazo<=n:continue
            saldos[i]+=model.pct(saldos[i],1)
            parcela=valor if prazo>n+1 else saldos[i]
            saldos[i]-=parcela
            incluir(Parcela(f'divida/{i}/{j}',FIRST[j],parcela,1))
    estado=t.locks()
    assert estado['variant']=='V2'
    m=estado['marketing'][0 if estado['delay']>=30 else estado['level']]
    for gp,dia in enumerate(estado['days']):
        if dia<hoje:continue
        for k in ('fuel','e1','tyre_price'):
            incluir(Parcela(f'{k}/{gp}',dia,estado[k],2))
        if dia>estado['marketing_paid_until']:
            incluir(Parcela(f'marketing/{gp}',dia,m,1))
    for p in industria:incluir(p)
    return list(itens.values())
