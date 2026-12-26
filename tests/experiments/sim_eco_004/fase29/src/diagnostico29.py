"""Seção suplementar, calculada a partir das observações verificadas."""
def adicionar(p,tab,read,fmt,dec,pct,link,figs,image,repo):
    import pandas as pd
    from pathlib import Path
    import matplotlib.pyplot as plt
    from matplotlib.ticker import PercentFormatter
    d=read('industria_divisao')
    y=read('industria_ano')
    init=read('montagem_inicial')
    effects=read('assoalho_GP1')
    causes=read('bloqueios_tipo').fillna(0)
    overall=read('industria_geral')
    names={'B':'Bronze','S':'Silver','G':'Gold'}
    arms=list(d.arm.unique())
    def view(headers,cols):
        tab(['Braço','Divisão']+headers,[[a,names[k]]+[fn(r[key]) for key,fn in cols] for k in names for a in arms for _,r in d[(d.categoria==k)&(d.arm==a)].iterrows()])
    p('## Por que a Bronze fica fora das corridas')
    obs=Path('/tmp/observacao29').read_text().strip()
    p(f'As [repetições instrumentadas]({repo}/commit/{obs}) mediram a mesma trajetória nas duas sementes do EXP-A, sem criar novos mundos estatísticos. As observações de EXP-AB estavam incompletas na suspensão e ficam fora desta seção. As saídas retidas coincidiram byte a byte, inclusive os hashes das nove saídas originais. A medição por equipe inclui o jogador de ID 0, sujeito à política da simulação.')
    for arm in arms:
        h=d[(d.arm==arm)&(d.categoria=='B')].iloc[0]
        a=y[(y.arm==arm)&(y.categoria=='B')&(y.ano<=2)]
        p(f'**{arm} na Bronze.** Nas duas primeiras temporadas houve {fmt(a.inicios.sum())} inícios de projeto e {fmt(a.inicios_assoalho.sum())} de assoalho. Em 100 temporadas, o assoalho respondeu por {fmt(h.inicios_assoalho)} de {fmt(h.inicios)} inícios. Faltou uma versão válida em {pct(h.sem_projeto/(h.decisoes-h.atendidas))} das avaliações obrigatórias sem ordem, somando todos os tipos. O mesmo componente pode ser reavaliado antes de vários GPs.')
    p('### Antes do primeiro GP do ano 1')
    tab(['Braço','Semente','Divisão','Equipes','Duplas prontas','Carros prontos','Projetos válidos na abertura¹','Válidos no GP1¹','Sem projeto de assoalho'],[[r.arm,r.seed,names[r.categoria],fmt(r.n),fmt(r.dupla_GP1),fmt(r.carros_GP1),dec(r.abertura_validos),dec(r.validos_GP1),fmt(r.sem_assoalho)] for r in init.itertuples()])
    p('¹ Médias por equipe. A abertura é observada após a configuração anual da T3. O segundo retrato ocorre logo antes de contratar o frete do primeiro GP, após as instalações na base. Um projeto é válido quando existe versão utilizável para fabricar, inclusive uma adaptação admitida pela T3. Uma peça inicial não exige uma nova ordem. Um projeto válido não assegura uma unidade pronta.')
    p('### Retratos no primeiro GP de cada uma das 100 temporadas')
    view(['Equipes-ano','Duplas prontas','Sem projeto de assoalho','Sem disputar GP no ano','Projetos válidos (média)','Projetos no fim (média)'],[('n',fmt),('dupla_GP1',fmt),('sem_assoalho',fmt),('zero_gp',fmt),('validos_GP1',dec),('validos_fim',dec)])
    tab(['Braço','Divisão','Com assoalho¹','Equipes-ano','GPs médios','Anos sem GP','M1'],[[r.arm,names[r.categoria],'sim' if r.projeto_assoalho_GP1 else 'não',fmt(r.equipes_ano),dec(r.media_gp),fmt(r.zero_gp),pct(r.M1)] for r in effects.itertuples()])
    p('¹ Existência do projeto, independentemente da peça instalada. A relação é observacional. Projetos podem ser concluídos depois do primeiro GP e a mudança de categoria altera a composição dos grupos.')
    p('### Desenvolvimento e fabricação')
    view(['Inícios','Conclusões','Inícios de assoalho','Dias de desenvolvimento','Dias de fábrica','Fábrica','Centros'],[('inicios',fmt),('conclusoes',fmt),('inicios_assoalho',fmt),('prazo_dev',dec),('prazo_fab',dec),('util_fab',pct),('util_dev',pct)])
    p('Prazos médios ponderados por ordem. O desenvolvimento mede dias entre início e reconhecimento da conclusão, inclusive testes e revisões. A fabricação usa o prazo técnico por unidade, excluídas montagem e espera. A decisão de urgência também cobra o tempo de montagem. As ocupações medem postos-dia. Médias baixas podem coexistir com falta de vagas em datas específicas.')
    p('### Materiais e limites financeiros')
    view(['Materiais no GP1','Materiais por dia','Caixa no GP1','Após reserva','Verba para desenvolver','Limite para fabricar','Sem verba dev.'],[('materiais_GP1',lambda x:fmt(x,4)),('media_materiais',lambda x:fmt(x,4)),('caixa_GP1_real',fmt),('livre_GP1_real',fmt),('dev_GP1_real',fmt),('fab_GP1_real',fmt),('sem_dev_GP1',fmt)])
    p('As seis primeiras colunas numéricas são médias. A última conta anos-equipe. Os saldos e limites são US$ do primeiro ano no instante anterior ao frete do GP1. A margem de fabricação obrigatória usa o menor valor entre caixa e teto remanescente após compromissos protegidos. O desenvolvimento ainda requer saldo acima da reserva, orçamento de engenharia, equipe técnica e ausência de impedimento por atraso ou recuperação. São limites antes da escolha do projeto. Eles não asseguram o pagamento de um projeto específico.')
    p('### Decisões de fabricação obrigatória')
    view(['Avaliações','Inícios','Sem projeto','Sem posto','Prazo','Depósito','Caixa','Teto','Sem bloqueio'],[(k,fmt) for k in ['decisoes','atendidas','sem_projeto','sem_posto','prazo','almoxarifado','caixa','teto','sem_bloqueio']])
    p('Cada avaliação considera uma posição obrigatória que ainda precisa de ordem na rotina de serviço. Orçamentos simulados, reposição preventiva, posições cobertas por pedido e as que a rotina reservou a partir do estoque ficam fora dessa contagem. A mesma posição pode gerar novas tentativas. Classificação exclusiva na ordem da tabela. Se houver mais de uma barreira, só a primeira é contada. Materiais ausentes podem ser comprados com a ordem, elevando o desembolso.')
    p('### Havia dinheiro, matéria-prima, projeto e vaga, mas a IA não iniciou a fabricação?')
    for r in overall.itertuples():
        p(f'**{r.arm}** · {fmt(r.ids_quatro)} de {fmt(r.identidades)} identidades equipe-mundo tiveram ao menos uma recusa com os quatro recursos. Foram {fmt(r.quatro)} recusas em {fmt(r.anos_quatro)} anos-equipe. Ao exigir também prazo suficiente, margem no teto e espaço no almoxarifado, restaram {fmt(r.sem_justificativa)} recusas de {fmt(r.ids_sem_justificativa)} identidades. Em {fmt(r.ids_tipos_sem_inicio_no_ano)} identidades houve ao menos um tipo recusado com os quatro recursos que não foi fabricado em nenhum momento daquele ano.')
    view(['Identidades com recusa','Anos-equipe','Recusas','Prazo curto','Depósito','Teto','Sem impedimento'],[(k,fmt) for k in ['ids_quatro','anos_quatro','quatro','quatro_prazo','quatro_almoxarifado','quatro_teto','sem_justificativa']])
    p('A unidade de identidade é a combinação de semente e ID, com 84 por braço. A mesma identidade pode mudar de divisão. O teste dos quatro recursos usa caixa bruto suficiente para a peça com o estoque existente, matéria-prima integral em mãos, versão válida e posto de fábrica livre no instante da avaliação. A recusa vale para aquela decisão e pode ser revertida depois. O critério anual compara tipos, sem atribuir uso a um carro específico. A tabela '+link('casos_recusa')+' traz o primeiro exemplo por equipe, ano e motivo, com valores nominais em centavos e prazo incluindo montagem.')
    p('A inexistência de recusas com os quatro recursos simultâneos não exclui decisões ruins de planejamento. O estoque físico de materiais é medido após as saídas do dia. Na produção obrigatória é possível adquirir materiais junto com a ordem. O campo sem_material_em_estoque nos bloqueios por tipo pode coincidir com outras restrições e não é um motivo exclusivo.')
    p('### Evolução anual')
    fig,axes=plt.subplots(1,1,figsize=(12,5),sharex=True,squeeze=False)
    fig.subplots_adjust(top=.81,bottom=.13,left=.08,right=.97,hspace=.36)
    fig.suptitle('Participação sem mercado externo',x=.015,y=.98,ha='left',fontsize=17,fontweight='bold')
    for ax,a in zip(axes.flat,arms):
        for k,color in zip(names,['#b7491d','#2860a5','#007965']):
            j=y[(y.arm==a)&(y.categoria==k)]
            ax.plot(j.ano,j.M1,label=names[k],color=color,lw=1.6)
        ax.set_title(a,loc='left',fontsize=11)
        ax.set_xlim(1,100);ax.set_ylim(0,1.02);ax.yaxis.set_major_formatter(PercentFormatter(1));ax.set_xticks([1,5,10,25,50,75,100]);ax.grid(color='#dbe3ec')
    fig.legend(*axes.flat[0].get_legend_handles_labels(),ncol=3,loc='upper left',bbox_to_anchor=(.01,.94),frameon=False)
    fig.text(.015,.02,'Temporada  •  Percentual de sessões com ao menos um carro  •  Duas sementes, 24 GPs por ano',fontsize=9)
    fig.savefig(figs/'sem_mercado.png',dpi=165);plt.close(fig)
    image('sem_mercado','Participação anual da Bronze, Silver e Gold no EXP-A')
    wide=y.pivot(index='ano',columns=['arm','categoria'],values='M1')
    tab(['Ano']+[a+' '+names[k] for a in arms for k in names],[[i]+[pct(wide.loc[i,(a,k)]) for a in arms for k in names] for i in [*range(1,11),15,20,25,30,40,50,60,70,75,80,90,100]])
    p('A tabela '+link('industria_ano')+' apresenta todos os 100 anos, incluindo inícios, conclusões, montagem, saldos e utilização. As linhas individuais estão em '+', '.join(link(f'equipes_{a}_{s}') for a in arms for s in (530001,530002))+'. Prazos em branco significam ausência de ordem ou conclusão.')
    p('### Desenvolvimento e corridas da Bronze nos primeiros dez anos')
    tab(['Braço','Ano','Projetos iniciados','Concluídos','Inícios de assoalho','Duplas no GP1','GPs/equipe','Sem GP'],[[i.arm,i.ano,fmt(i.inicios),fmt(i.conclusoes),fmt(i.inicios_assoalho),fmt(i.dupla_GP1),dec(i.gps),fmt(i.zero_gp)] for i in y[(y.categoria=='B')&(y.ano<=10)].itertuples()])
    p('### Implementação, regras e comportamento da IA')
    p('**Implementação.** A auditoria verifica se uma recusa tem impedimento observável. A etiqueta herdada “sem oferta” agrega situações diferentes e não serve como explicação técnica em A ou AB. A tabela '+link('bloqueios_tipo')+' usa os dados internos da decisão. Uma recusa sem impedimento seria indício para investigação. Os controles não constituem uma prova de ausência de qualquer defeito.')
    p('**Regras.** A T3 deixa sem versão na abertura as duas asas, o assoalho, os sidepods e a cobertura, além dos freios fora da Bronze. O mercado fechado elimina a alternativa de compra. A fábrica precisa de versão válida e tempo para fabricar e montar. Mais espaço de carga não cria o componente que falta na base.')
    p('**IA.** A seleção herdada prioriza ganho estimado por custo e não assegura prioridade ao primeiro kit. O perfil ineficiente sorteia o projeto. O modelo permite avançar em outros tipos enquanto uma peça indispensável para competir continua sem versão válida. Essa é uma limitação da política para o objetivo de comparecimento. Não se estimou o efeito de uma estratégia alternativa e nenhuma regra foi alterada para o diagnóstico.')
