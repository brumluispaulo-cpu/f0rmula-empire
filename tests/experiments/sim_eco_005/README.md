# SIM-ECO-005 · FEM-CDX

Experimento isolado, base 1f74f13 do PR #100. Controle F123 da fase 17 (A0, V2, C3).
Sementes pareadas 530001–530008, 42 equipes × 100 anos. Repetir as duas primeiras por braço antes da expansão e comparar os sete arquivos comprimidos e o manifesto. As repetições não aumentam a amostra.

D97 segue fase29/src/resultados.py. M1 ≥99% de 96 sessões por equipe-ano com ao menos um carro, M2 ≥50% das unidades obtidas por fabricação (sem abertura, reparos ou testes), M3 <10% de insolvências em cada temporada. Crises são contadas em equipes-ano.

Rodadas industriais e comerciais conforme §11 do GDD consolidado 7430e81. Sem mudanças em acerto, treinos ou pit stop. Resultados parciais são provisórios.

## Reprodução

Python 3.12 com requirements.txt de sim_eco_004. Usar checkout integral, ou incluir os módulos Python da raiz de sim_eco_004, model/ e fase17/src/. Extrair a suíte do PR #99 em a2f28f5 para $SUITE e instalar as dependências dela em $SUITE/venv. O contrato calcula a exportação e a projeção direta dos dois mundos iniciais de cada braço. Os testes de contrato usam a API pública herdada. As alterações do motor têm testes específicos separados.

Em sim_eco_005, executar `bash batch.sh Base 1 2` e depois `SUITE=/caminho bash gate.sh Base`. Repetir para Industria e Completo com contagem 4 e 6. Depois executar batch.sh com início 3, 5 e 7, alternando os braços. O último argumento é o número acumulado de mundos. series.sh também publica os relatórios no PR indicado em PR. Não usar -O. Para testes locais, em sim_eco_004 executar `python3 -B ../sim_eco_005/src/test005.py` e o mesmo com test17.py.

## Hipóteses da simulação

- A Base executa o código da fase 17 sem mudar o motor. A presença é registrada à parte por ano, equipe e GP, em bytes de 0 a 4. A corrida conta quando há largada. A primeira coleta de M1 para as sementes iniciais da Base ocorre na repetição, com conferência dos sete arquivos originais.
- Indústria e Completo usam uma cópia isolada de fase17/src. A fila diária recebe demandas de reserva e desgaste sem posto, atende em ordem entre as elegíveis e compra faltas de materiais no início. Pedidos em espera atravessam o ano se o projeto continuar válido. A política não agenda produção dedicada ao ano futuro nem cancela obras em curso. Não há estornos por cancelamento ativo na amostra. A prévia é uma decisão do planejador, sem interface. A inspeção não adiciona sorteios. A vaga é reservada desde o pedido iniciado. Excedente bloqueia novas entradas. As cotas já eram conjuntos de unidades por assento. O corte de transporte é meio dia antes do GP, que representa a abertura do evento no relógio diário.
- O efeito médio de massa usa o desvio proporcional do peso da peça frente à referência do catálogo da fase 17, aplicado aos kg da rodada 68. Piloto e estrutura se cancelam. Combustível médio equivale à metade de um percurso de 305 km a 0,75 kg/l, com consumo de cada divisão. O adicional é de 0,030 s/kg na volta de referência de 90 s.
- No Completo, cada divisão tem cinco fabricantes. Especialidades seguem a lista liberada em rodízio. A reputação muda por ano em arredondar(10 × (fração das vendas com qualidade na metade superior − 0,5)), limitada a 0–100, sem mudança sem vendas. Essa fórmula é hipótese experimental. Uma qualidade sorteada por oferta posiciona seus atributos nas faixas regulamentares. A estimativa da nova é fixa no mês. O frete comum usa o valor da fase 17 para peças usadas. O mercado mensal traz dez usadas além do catálogo de novas. O modelo preserva as lacunas de projetos na abertura da fase 17, mesmo para peças que passam a ser de fabricação exclusiva.
- Venda em crise aos 90 dias, reavaliando o saldo após cada venda. Consideram-se excedentes as reservas além das duas melhores por tipo, disponíveis e fora de transporte. As demais rotinas de insolvência são herdadas. COM-03 compara a venda imediata de cada compra externa ao desembolso efetivo, incluindo frete quando cobrado. Custo equivalente é fabricação com materiais. Não se impõe teto. Essa medição não cobre arbitragem por troca de categoria ou indexação futura.

## Evidências

- O histórico F123 está em [fase17/dados/F123](../sim_eco_004/fase17/dados/F123). Os oito manifestos são idênticos aos da nova execução. Para conferir localmente, em sim_eco_005 use `mkdir -p dados && ln -s ../../sim_eco_004/fase17/dados/F123 dados/F123` apenas se o controle ainda não foi executado e o histórico está disponível.
- logs reúne os portões, tempos em segundos, URLs das parciais e comparação histórica. observacao contém um byte por GP na ordem ano 1–100, equipe 0–41, GP 1–24. Os sete CSVs originais continuam sob o mesmo contrato. O Completo tem também reputacao.csv.zst. Os tempos ficam fora dos manifestos.
- Em um diretório novo para reprodução integral, reserve dados/ e replay/ para o motor, sem cópias anteriores. Após os três portões e os 24 mundos, `python3 -B consolidate.py` confere os manifestos, reconcilia caixa, presença e aquisições e gera as tabelas. dados.sha256 traz os hashes individuais. Em tabelas/financeiro o campo braco preserva A0. A pasta identifica o cenário.
- Para conferir o controle histórico por semente, compare os SHA256SUMS correspondentes em dados/F123 e ../sim_eco_004/fase17/dados/F123. A validação de D97 usa mundos inteiros. As médias em medias.csv têm peso igual por semente e pareado.csv traz a diferença dentro da mesma semente. Em anual.csv, falta_* conta ausências por carro, sem_largada conta equipes sem nenhum GP no ano, fila_dias acumula pedidos-dia e espera_posto soma os pedidos em espera nos fechamentos sem posto livre antes do planejamento. As colunas de fila e mercado sem instrumento no braço ficam vazias.
