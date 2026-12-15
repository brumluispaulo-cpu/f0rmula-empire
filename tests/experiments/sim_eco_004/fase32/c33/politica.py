"""Decisões experimentais IND32. Custos em centavos, exceto a tabela de insumos em dólares."""
from dataclasses import dataclass
from statistics import fmean
from math import ceil, isfinite
from copy import deepcopy
import producao32 as prod
import model
from financeiro32 import autorizar
from planejar32 import PERFIS, anunciado
from industria30 import ENG, PROJECTS

PESOS = dict(agressiva=(20,15,10,50,5), inovadora=(15,20,15,40,10),
             equilibrada=(30,20,20,20,10), formadora=(25,20,35,10,10),
             comercial=(50,15,15,10,10), conservadora=(25,35,25,5,10))
REFERENCIA = dict(B=(65,60,60,50), S=(75,70,70,45), G=(85,80,80,40))


def expectativa(base, limites, mix, adaptado, precisao):
    piso = 25 if adaptado else 40
    f = prod.faixas(mix)
    def media(x, j):
        return prod.media_limitada(x, f[j], precisao, 0 if j == 3 else piso, j == 3)
    notas = []
    for k, z in limites.items():
        x = 100 * (base[k]-z['min'])/(z['max']-z['min'])
        notas.append(media(x if z['sentido']=='+' else 100-x, 2))
    return (media(base['confiabilidade'],0), media(base['durabilidade'],1),
            fmean(notas), media(base['complexidade'],3))


@dataclass(frozen=True)
class Opcao:
    uid: str
    contexto: tuple  # necessidade, tipo, categoria, horizonte e condições
    custo: int
    caixa: int
    km: float
    atributos: tuple
    impedimentos: tuple = ()
    atende_gp: bool = True


def avaliar(uid, contexto, base, limites, mix, adaptado, precisao, estoque, taxa,
            primeira, desenvolvimento, segmentos, financeiro, impedimentos=(), atende_gp=True, ano=1):
    total, compra, _ = prod.custo(mix, estoque, taxa, primeira)
    desembolso = model.money(compra*100,ano) + desenvolvimento
    motivo = autorizar(custo=desembolso, **financeiro)[0]
    notas = expectativa(base, limites, mix, adaptado, precisao)
    return Opcao(uid, contexto, model.money(total*100,ano)+desenvolvimento, desembolso,
                 prod.km_util(segmentos(notas)), notas,
                 tuple(impedimentos)+((motivo,) if motivo else ()), atende_gp)


def escolher(perfil, opcoes, risco=False, jogador=None):
    pesos = PESOS[perfil]
    opcoes = sorted(opcoes, key=lambda o:o.uid)
    if len({o.contexto for o in opcoes})>1 or len({o.uid for o in opcoes})!=len(opcoes):
        raise ValueError('Contexto ou identidade')
    custos, registro = {}, {}
    for o in opcoes:
        if min(o.km,o.custo,o.caixa)<0 or not isfinite(o.km) or len(o.atributos)!=4 or not all(0<=x<=100 for x in o.atributos):
            raise ValueError(o.uid)
        erros = list(o.impedimentos)
        if not o.km: erros.append('km zero')
        if risco and not o.atende_gp and jogador is None: erros.append('cobertura GP')
        registro[o.uid] = dict(erros=erros,custo=o.custo,caixa=o.caixa,km=o.km)
        if not erros: custos[o.uid] = o.custo/o.km
    if jogador is not None and jogador not in custos: raise ValueError('Escolha inviável')
    if not custos: return None,registro
    menor = min(custos.values())
    ranking = []
    for o in opcoes:
        if o.uid not in custos: continue
        c = custos[o.uid]
        a,b,d,x = o.atributos
        notas = (100*menor/c if c else 100,a,b,d,100-x)
        pontos = sum(p*n for p,n in zip(pesos,notas))/100
        registro[o.uid].update(notas=notas,pontos=pontos)
        ranking.append((-pontos,-notas[pesos.index(max(pesos))],o.custo,o.uid))
    return jogador if jogador is not None else min(ranking)[-1],registro


class Biblioteca:
    """Uma instância por equipe e tipo. As peças físicas ficam fora da biblioteca."""
    def __init__(self, ciclo):
        self.ciclo = ciclo
        self.livros = {ciclo:{}}
        self.historico = {}
        self.iniciadas = {}

    def abrir(self, ano, gps):
        if not anunciado(ano,gps) or ano//5!=self.ciclo: raise ValueError('Anúncio')
        self.livros.setdefault(self.ciclo+1,{})

    def registrar(self,ciclo,uid,versao,acao,alvo=None):
        prod.decisao(self.livros[ciclo],self.historico,uid,deepcopy(versao),acao,alvo)

    def iniciar(self,ciclo,ordem,*args):
        if ordem.primeira or ordem.uid in self.iniciadas: raise ValueError('Ordem inválida')
        projeto = deepcopy(self.livros[ciclo][ordem.versao])
        if ordem.iniciar(*args):
            self.iniciadas[ordem.uid] = (ciclo,ordem,projeto)
            return True
        return False

    def concluir(self,uid,dia,limites,adaptado,rng):
        ciclo,ordem,projeto = self.iniciadas[uid]
        if ciclo not in self.livros: raise ValueError('Obsoleta')
        return ordem.concluir(dia,projeto,limites,adaptado,rng)

    def virar(self,seed,equipe,tipo,antes,depois):
        n = self.ciclo+1
        motivo,ids,alvo,livro = prod.transicao(seed,equipe,tipo,n,self.livros[self.ciclo],
                                               self.livros[n],antes,depois)
        if alvo is not None:
            for chave,v in livro.items(): self.historico[chave]=(deepcopy(v),motivo,alvo)
        self.livros = {n:livro}
        self.ciclo = n
        return motivo,ids,alvo


def objetivo(cat, atributos, adaptado=False):
    if atributos is None: return 'essencial'
    if adaptado: return 'substituir adaptação'
    for i,nome in enumerate(('confiabilidade','durabilidade','desempenho','complexidade')):
        if (atributos[i]-REFERENCIA[cat][i])*(1 if i<3 else -1)<0: return nome
    return 'opcional'


def opcional(perfil, existentes, nova, indice, entrega, uso, fim):
    if not existentes or not entrega<=uso<=fim: return False
    uid,log = escolher(perfil,[*existentes,nova])
    if uid!=nova.uid: return False
    return all(log[uid]['notas'][indice]>log[v.uid]['notas'][indice]
               and log[uid]['pontos']>log[v.uid]['pontos']
               for v in existentes if not log[v.uid]['erros'])


def dimensionar(perfil,nivel,tarefas,atuais):
    # Uma área. Tarefas com janelas [início,fim), especialidade e pessoas simultâneas.
    carga = [dict() for _ in range(90)]
    vagas = [0]*90
    for a,b,esp,n in tarefas:
        if b<=a or not 1<=n<=5: raise ValueError('Agenda')
        for dia in range(max(0,a),min(90,b)):
            vagas[dia]+=1
            carga[dia][esp]=carga[dia].get(esp,0)+n
    u = sum(PERFIS[perfil][1:3])/200
    media = ceil(sum(sum(d.values()) for d in carga)/(90*u))
    falta = {}
    for d in carga:
        for esp,n in d.items(): falta[esp]=max(falta.get(esp,0),n-atuais.get(esp,0))
    alvo = max(media,sum(atuais.values())+sum(falta.values()))
    return dict(media=media, vagas=max(0,max(vagas)-PROJECTS[nivel]),
                carencia=falta, excedente=max(0,alvo-ENG[nivel]),
                contratar=min(max(0,ENG[nivel]-sum(atuais.values())),alvo-sum(atuais.values())))


def ampliar(ocupacao,demanda,disponivel,obra,fluxos,excecao_prazo=False):
    # Fluxos incrementais de três temporadas, benefícios apenas após entrega.
    if len(ocupacao)!=90 or len(fluxos)!=3 or any(not 0<=x<=1 for x in ocupacao):
        raise ValueError('Horizonte')
    retorno = sum(beneficio-manutencao-pessoal for beneficio,manutencao,pessoal in fluxos)-obra
    return demanda and disponivel and (fmean(ocupacao)>.8 or excecao_prazo) and retorno>0


def liquidar(vencido,caixa,ativos,protegidos,preferencia,escolhas=None):
    """Ativos por nível, em centavos. Preferência técnica dada pela equipe."""
    vendidos, trilha = [],[]
    niveis = {a['id']:a['nivel'] for a in ativos}
    if len(niveis)!=len(ativos): raise ValueError('Ativo repetido')
    fila = iter(escolhas) if escolhas is not None else None
    while caixa<vencido:
        disponiveis = {}
        for a in ativos:
            k=a['id']
            if k in protegidos or niveis[k]<=a['piso']: continue
            valor=a['valores'][niveis[k]-1]*a['percentual']//100
            if valor>0: disponiveis[k]=(a['grupo'],valor,a)
        if not disponiveis: break
        grupo=min(x[0] for x in disponiveis.values())
        candidatos={k:v for k,v in disponiveis.items() if v[0]==grupo}
        if grupo==4 and fila is not None:
            k=next(fila,None)
            if k is None: break
            if k not in candidatos: raise ValueError('Venda vedada')
        else:
            k=min(candidatos,key=lambda i:(preferencia(candidatos[i][2],niveis[i],candidatos[i][1]),i))
        valor=candidatos[k][1]
        trilha.append((sorted(candidatos),k,niveis[k],valor))
        niveis[k]-=1
        caixa+=valor
        vendidos.append(k)
    return caixa,max(0,vencido-caixa),trilha


def instalacao(uid,tipo,valores,aplicavel=True):
    piso = int(tipo in ('sede','fabrica','garagem','almoxarifado') or
               ((tipo=='centro' or tipo.startswith('centro_')) and aplicavel))
    return dict(id=uid,grupo=4,nivel=len(valores),piso=min(len(valores),piso),
                percentual=60,valores=tuple(valores))


def requisitos(cat,niveis,exigidas):
    return sorted(k for k in exigidas if niveis.get(k,0)<dict(B=1,S=3,G=5)[cat])


def contratar(plano, candidatos, financeiro):
    """Propostas já classificadas por adequação à agenda de uma área."""
    faltas = plano['carencia'].copy()
    custo = 0
    aceitos, motivos = [], {}
    for uid,esp,disponivel,competente,contrato,valor in candidatos:
        if uid in motivos or valor<0: raise ValueError(uid)
        motivo = ('capacidade' if len(aceitos)>=plano['contratar'] else
                  'especialidade' if not faltas.get(esp) else
                  'agenda' if not disponivel else 'competência' if not competente else
                  'contrato' if not contrato else autorizar(custo=custo+valor,**financeiro)[0])
        motivos[uid] = motivo
        if not motivo:
            aceitos.append(uid)
            custo+=valor
            faltas[esp]-=1
    return aceitos,custo,motivos


class Oficina:
    """Integração em escopo de equipe. Estoque livre exclui os empenhos."""
    def __init__(self,caixa,teto,estoque,ano=1):
        self.ano=ano
        self.caixa,self.teto = caixa,teto
        self.estoque = list(estoque)
        self.empenhos,self.ordens,self.pecas = {},{},{}
        self.consumo = [0]*5
        self.trilha = []

    def reservar(self, ordem, taxa, desenvolvimento, agenda, financeiro):
        if ordem.uid in self.ordens or (not ordem.primeira and desenvolvimento):
            raise ValueError(ordem.uid)
        _,pagamento,comprar = prod.custo(ordem.mix,self.estoque,taxa,ordem.primeira)
        valor = model.money(pagamento*100,self.ano)+desenvolvimento
        motivo,reserva,margem,_ = autorizar(caixa=self.caixa,teto=self.teto,custo=valor,**financeiro)
        if not agenda: motivo='prazo ou capacidade'
        self.trilha.append((ordem.uid,motivo,reserva,margem,valor,comprar))
        if motivo: return False
        self.caixa-=valor
        self.teto-=valor
        self.estoque=[e+c-n for e,c,n in zip(self.estoque,comprar,ordem.mix)]
        self.empenhos[ordem.uid]=ordem.mix
        self.ordens[ordem.uid]=ordem
        return True

    def iniciar(self,uid,dia,vagas,biblioteca,ciclo):
        ordem=self.ordens[uid]
        livre=sum(o.inicio is not None and not o.entregue for o in self.ordens.values())<vagas
        args=(dia,livre,self.empenhos,self.consumo)
        if ordem.primeira:
            if ciclo not in biblioteca.livros: raise ValueError('Ciclo')
            return ordem.iniciar(*args)
        return biblioteca.iniciar(ciclo,ordem,*args)

    def entregar(self,uid,dia,biblioteca,limites,adaptado,rng,projeto=None):
        o=self.ordens[uid]
        if o.primeira:
            if projeto is None: raise ValueError('Projeto')
            unidade=o.concluir(dia,projeto,limites,adaptado,rng)
        else:
            unidade=biblioteca.concluir(uid,dia,limites,adaptado,rng)
        if unidade is not None:
            self.pecas[uid]=unidade
            self.trilha.append((dia,unidade))
        return unidade


def trechos(cat,pecas,sessoes,disponivel,validade):
    """Cenário condicional de uso do carro completo, com danos previstos por sessão.
    pecas = (vida base, durabilidade, confiabilidade, complexidade, condição).
    Cada sessão já considera km utilizáveis e danos incidentais do cenário.
    """
    taxas=[100/model.theoretical_life(v,d,cat) for v,d,*_ in pecas]
    den=sum(u[3] for u in pecas)
    conf=sum(u[2]*(u[3] if den else 1) for u in pecas)/(den or len(pecas))
    hp=[u[4] for u in pecas]
    for dia,km,temp,agressividade,danos in sessoes:
        if dia<disponivel: continue
        if dia>validade: break
        if len(danos)!=len(hp) or min(danos)<0 or not 1<=agressividade<=5:
            raise ValueError('Condições')
        hp=[x-y for x,y in zip(hp,danos)]
        if min(hp)<=0: break
        desgaste=(.75,.90,1,1.2,1.45)[agressividade-1]*(1.5 if temp>110 else 1)
        distancia=min(km,min(x/(t*desgaste) for x,t in zip(hp,taxas)))
        yield distancia,model.failure_hazard(conf,min(hp),temp,agressividade)
        hp=[x-distancia*t*desgaste for x,t in zip(hp,taxas)]
        if distancia<km or min(hp)<=0: break
