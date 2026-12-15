"""D132–159 e D168–176. Funções sem alteração de estado do controle."""
from math import ceil
from collections import Counter
from industria30 import ENG,PROJECTS
# meses não entram na meta física
PERFIS={
    # equivalentes, mínimo e máximo de utilização, fração opcional futura em %
    'agressiva':(.5,75,90,30),'inovadora':(1,65,85,70),
    'equilibrada':(1,70,85,50),'formadora':(1.5,60,80,60),
    'comercial':(1,80,95,40),'conservadora':(2,85,95,60)}
def meta(perfil,cat):
    return ceil(PERFIS[perfil][0]*dict(B=39,S=62,G=79)[cat])
def anunciado(ano,gps):
    return ano%5==0 and gps>=12

def demanda(dias,utilizacao,nivel):
    if dias<0 or not 0<utilizacao<=100 or not 0<=nivel<=10:raise ValueError()
    n=ceil(dias*100/(90*utilizacao))
    return min(n,ENG[nivel]),max(0,n-ENG[nivel])

def alocar(nivel,grupos,candidatos):
    usados=[uid for grupo in grupos for uid in grupo]
    if len(usados)!=len(set(usados)) or len(usados)>ENG[nivel]:raise ValueError()
    if len(grupos)>=PROJECTS[nivel]:return []
    livres=[uid for uid in dict.fromkeys(candidatos) if uid not in usados]
    return livres[:min(5,ENG[nivel]-len(usados))]

def faixa(condicao):
    if not 0<=condicao<=100:raise ValueError()
    return sum(condicao<=x for x in (80,60,40,20,0))

def prioridade_fisica(incompleto,quebrou,km,proximo,preventiva,estoque,superior):
    return next((i for i,v in enumerate((incompleto,quebrou,km<proximo,preventiva,estoque,superior),1) if v),None)

def desenvolvimento(valido,adaptado,confiab,durabilidade,desempenho,referencias):
    if not valido:return 1
    if adaptado:return 2
    if confiab<referencias[0]:return 3
    if durabilidade<referencias[1]:return 4
    if desempenho<100-1e-10:return 5
    return 6

def cobertura(demandas,recursos):
    """Cada demanda tem chave da posição, tipo/ciclo/categoria, data e prioridade.
    Cada recurso tem ID, compatibilidade, data já com montagem e destino empenhado.
    """
    pedidos={}
    for k,t,d,p in demandas:
        if k in pedidos:
            tipo,data,prior=pedidos[k]
            if t!=tipo:raise ValueError(k)
            d,p=min(d,data),min(p,prior)
        pedidos[k]=(t,d,p)
    disponiveis={}
    for uid,t,d,k in recursos:
        if uid in disponiveis and disponiveis[uid]!=(t,d,k):raise ValueError(uid)
        disponiveis[uid]=(t,d,k)
    resultado={}
    for k,(tipo,dia,prior) in sorted(pedidos.items(),key=lambda item:(item[1][2],item[1][1])):
        candidatos=[(dest is None,d,uid) for uid,(t,d,dest) in disponiveis.items()
                    if t==tipo and d<=dia and dest in (None,k)]
        uid=min(candidatos)[2] if candidatos else None
        if uid is not None:del disponiveis[uid]
        resultado[k]=uid
    return resultado

def horizontes(dias,hoje):
    futuros=[d for d in dias if d>=hoje]
    return futuros,futuros[:6],futuros[:2]

def inicio_limite(vencimento,fornecimento,desenvolvimento,fabricacao,montagem,frete,primeira):
    etapas=[fornecimento,desenvolvimento,fabricacao*(.5 if primeira else 1),montagem,frete]
    if min(etapas)<0:raise ValueError(etapas)
    return vencimento-ceil(sum(etapas))

def compra_liquida(meta,essencial,preventiva,estoque,empenhado,a_tempo,espaco):
    """A meta de estoque e a previsão preventiva podem se sobrepor."""
    if min(meta,essencial,preventiva,estoque,empenhado,a_tempo,espaco)<0 or empenhado>estoque:raise ValueError()
    disponivel=estoque-empenhado+a_tempo
    falta=max(0,essencial-disponivel)
    restante=max(0,disponivel-essencial)
    opcional=max(0,max(meta,preventiva)-restante)
    return min(espaco,falta),min(max(0,espaco-falta),opcional),max(0,falta-espaco)
