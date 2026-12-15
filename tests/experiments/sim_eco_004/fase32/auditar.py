"""Verificação anterior ao cenário. Executar na raiz de sim_eco_004 com os PRs disponíveis."""
import csv,hashlib,re,subprocess,os
from pathlib import Path
p=Path('fase32')
git=['git','-C',os.environ.get('REPO','/workspace/publicacao')]
base='tests/experiments/sim_eco_004'
def tree(rev,path,local):
    lines=subprocess.check_output(git+['ls-tree','-r',rev,path],text=True).splitlines()
    assert lines
    count=0
    for row in lines:
        _,_,h,k=row.split()
        if k.endswith(('/.gdignore','/requirements.txt')):continue
        f=Path(local)/Path(k).relative_to(path)
        assert blob(f)==h,f
        count+=1
    print(rev,path,count)
def blob(f):
    b=f.read_bytes()
    return hashlib.sha1(b'blob %d\0'%len(b)+b).hexdigest()
tree('a3541c6cb7cdb1b68864042c165cbed17f6e86ae',base+'/fase30/model','model')
tree('a3541c6cb7cdb1b68864042c165cbed17f6e86ae',base+'/fase30/src','fase30/src')
tree('833b70559fe5694485710f32d0a385c7ffffa7cf',base+'/fase30/tabelas','fase30/entrega/tabelas')
tree('a79a413661826c70e867c0d29ecdfb89e2ce1ba9',base+'/fase31','fase31')
tree('a2f28f5c93f590a43fd393ce56646eb265617407',base+'_contract','../sim_eco_004_contract')
for k in ['fase30/versao.sha256','fase29/suspensa.sha256','fase29/t4.sha256']:
    subprocess.run(['sha256sum','--quiet','-c',k],check=True)
for k in ['fase31']+[f'{d}/53000{s}' for d in ('fase30/dados/IND30','fase29/dados/T3','fase29/dados/EXP-AB','fase28/dados/T4') for s in (1,2)]:
    subprocess.run(['sha256sum','--quiet','-c','SHA256SUMS'],cwd=k,check=True)
    print('SHA256SUMS OK',k)
src=p/'fontes'
with (p/'tabelas/fontes.csv').open() as f:
    oficiais={r['documento']:r['git_blob_PR98'] for r in csv.DictReader(f)}
assert len(oficiais)==26
for nome,h in oficiais.items():
    assert blob(src/nome)==h,nome
assert len(list(src.rglob('*.md')))==len(oficiais)
with (p/'tabelas/fontes.csv').open('w') as out:
    w=csv.writer(out)
    w.writerow(['documento','git_blob_PR98','sha256'])
    for f in sorted(src.rglob('*.md')):w.writerow([str(f.relative_to(src)),blob(f),hashlib.sha256(f.read_bytes()).hexdigest()])
idx=(src/'ECO-003-INDICE-DECISOES.md').read_text()
rows=[list(map(str.strip,x.split('|'))) for x in idx.splitlines() if re.match(r'^\| D\d+',x)]
assert [int(x[1][1:]) for x in rows]==list(range(1,194))
notes={}
def mark(keys,msg):
    for i in keys:notes[i]=msg
mark([2],'D11 redefine idades')
mark([3,8,9,10,11,18],'Abertura conforme D09–11, D115 e D117. D185 sem retroação')
mark([4,12,42,46,51,52,58,59,60,73,74,75,91,92,93,95,99,100,101,102,103],'Inativo no mercado externo fechado de EXP-AB')
mark([23,25,30,53,54,55,56,57],'Conciliar D116, D132, D137, D174 e D185–193. Revisão e teste sem nascimento')
mark([26,61,85,97],'Medir sem recalibrar. M2 decorre do mercado fechado')
mark([27,38,83],'D160–167. D27 preserva penalidades e ordem de pagamento')
mark([28,35,37,41,43],'D126–131 substituem reserva agregada e bloqueio de projeto essencial. Preservar travas líquidas')
mark([36,63,64,79,88],'D132–136, D144–159 e D175 substituem suspensão final e prioridade por risco físico no desenvolvimento')
mark([39,47],'EXP-AB altera só capacidade extra por carro para 14/19/24/29/34')
mark([48,49],'Interface fora do simulador A0. Manter escolha humana')
mark([67,68,77,81,89,94,96,98],'Saída registrada. Zero vai à sucata. D173 protege estoque futuro compatível')
mark([69,80,82],'Rever custo equivalente e cotação por classe com D177')
mark([86,87],'Histórico de rodadas. Sem reexecução integral')
mark([90],'Fabricação própria estendida pela base EXP-AB')
mark([104,122,184],'D185 prevalece nos pisos de novas peças')
mark(range(105,113),'T4 excluída. Só comparação com mundos completos')
mark([113],'D138–139 exigem material na abertura e mantêm meia taxa')
mark([114,115,116,117,118],'Preservar. D140 soma construção, D152 mantém limites, D160 protege patrimônio existente')
mark([119,120,121,123],'D177–185 e D189–190. Preservar Beta individual e mistura ponderada')
mark([124,125],'D132–136 separam prioridades. Preservar cobertura total')
for a,b,dep in [(126,131,'D27/28/37/43 e D151'),(132,136,'D125/126/143/186'),(137,143,'D113–116/151/188–190'),(144,151,'D130/134/137/175'),(152,159,'D115/126/132'),(160,167,'D27/38/117/128'),(168,176,'D54/77/147/193'),(177,184,'D119–123/185/190'),(185,192,'D137/170/174/193'),(193,193,'D54/170/174/185/187')]:
    for i in range(a,b+1):notes.setdefault(i,'Aplicar com '+dep)
pending={132,135,143,154,155,159,160,161,162,181,182,186,187,188}
with (p/'tabelas/decisoes.csv').open('w') as out:
    w=csv.writer(out)
    w.writerow(['id','documento','extrato_indice','precedencia','pendencia_de_criterio'])
    for i,r in enumerate(rows,1):
        doc=r[5].strip('`')
        assert (src/doc).is_file(),doc
        w.writerow([r[1],doc,r[4],notes.get(i,'Preservar escopo IND30'),'sim' if i in pending else ''])
print('193 decisões em ordem, sem lacunas ou duplicatas')
