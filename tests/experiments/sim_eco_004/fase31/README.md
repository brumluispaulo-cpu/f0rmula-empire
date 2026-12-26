# AUD-IND30-001 · Guia das evidências

Comece pelo [relatório executivo](RELATORIO-EXECUTIVO.md). A [auditoria](AUDITORIA-CAUSAL.md) explica métodos, exemplos e limites. A [matriz de conformidade](CONFORMIDADE-D113-D125.md) liga as regras ao código. O [registro de problemas](PROBLEMAS-PRIORIZADOS.md) contém hipóteses e propostas não executadas.

## Fontes fixadas

- PR 100, [entrega IND30](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/tree/833b70559fe5694485710f32d0a385c7ffffa7cf/tests/experiments/sim_eco_004/fase30), [código](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/tree/a3541c6cb7cdb1b68864042c165cbed17f6e86ae/tests/experiments/sim_eco_004/fase30/src) e [leituras](../fase30/LEITURAS.md).
- PR 98, [D113–D118 e esclarecimento D117](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/0baf943c90300addae268b890e565a930decb58f/docs/coordenacao/ECO-003-REVISAO-INDUSTRIAL.md), [D119–D123](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/0baf943c90300addae268b890e565a930decb58f/docs/coordenacao/ECO-003-MATERIAIS-FABRICACAO.md), [D124–D125](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/ca228c1b37915eac09057041190ca463903134b8/docs/coordenacao/ECO-003-PRIORIDADE-INDUSTRIAL-IA.md). As três cópias conferem por identificador de blob com as fontes. A aprovação da Beta e da razão custo/km vem das respostas diretas do criador na continuação 30.
- [GDD consolidado na entrega](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/833b70559fe5694485710f32d0a385c7ffffa7cf/docs/GDD-CONSOLIDADO.md), seções de pessoal, componentes e vida útil. As decisões experimentais específicas prevalecem no braço. [D28–D43](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/ca228c1b37915eac09057041190ca463903134b8/docs/coordenacao/ECO-003-DECISOES.md), [D53–D64](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/ca228c1b37915eac09057041190ca463903134b8/docs/coordenacao/ECO-003-REGRAS-DE-JOGO.md), [comercialização](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/ca228c1b37915eac09057041190ca463903134b8/docs/coordenacao/ECO-003-COMERCIALIZACAO.md), [especificação e revisões](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/tree/ca228c1b37915eac09057041190ca463903134b8/docs/coordenacao/sim-eco-004). A revisão 2.6 trata do piso. A 2.7 é exclusiva de T4. A errata 2.4 trata dos seis GPs finais.
- [Resultados da fase 29](../fase29/RELATORIO.md) e arquivos anuais preservados. A auditoria restringe as comparações entre braços ao par comum. O manifesto da T4 suspensa e o da fase 29 foram conferidos, incluindo os parciais listados. Nenhum diretório temporário é usado como mundo completo.

## Reprodução em duas camadas

Os CSVs, relatórios, código e gráficos podem ser verificados na pasta fase31 com `sha256sum -c SHA256SUMS`. A soma do manifesto é informada separadamente. [integridade.csv](tabelas/integridade.csv) lista evidências por origem, incluindo repetições de um arquivo quando há duas referências independentes. Uma cópia normativa local tem hash de inventário, sem pretensão de equivalência a revisão posterior do PR 98.

Para refazer a extração, usar a raiz experimental tests/experiments/sim_eco_004 preservada, Python 3.12, numpy, pandas, zstandard e matplotlib. Definir AUD_REPO para um repositório com os dois commits. A reprodução integral dos cálculos requer os diretórios de dados das fases 28, 29 e 30, manifestos de suspensão, controles e repetições, as cópias normativas em /workspace/docs/coordenacao, model, fase30/src e fase30/entrega. Esses insumos não são todos distribuídos no PR reduzido. O código usa apenas leitura das fases anteriores. Não chamar portao.sh nem run30.py.

```bash
python -B fase31/auditar.py
python -B fase31/graficos.py
```

O primeiro comando verifica a origem e os balanços antes de consolidar. O segundo desenha figuras a partir das tabelas publicadas, sem precisar do simulador. O script de auditoria usa funções puras, cadastros de funcionários e os fluxos determinísticos da abertura. Não chama o ciclo de simulação, o planejador de pedidos ou qualquer sessão esportiva. [Validação executada](VALIDACAO.txt). As figuras podem variar em bytes com a versão das fontes.

## Dicionário de leitura

- seed, id e year são semente, identidade local e ano. category ou categoria usa B, S, G. O perfil é o do ano. n conta anos-equipe, exceto quando a tabela identifica outra unidade. O ano anterior e os seguintes acompanham a identidade, mesmo quando muda de categoria. Campos sem observação ficam vazios. Contadores esparsos sem evento são zero.
- D_ e R_ são rubricas nominais em centavos. Folha, multas e parcelas são valores lançados, nem sempre pagos no mesmo ano. expenses são saídas de caixa, income inclui crédito, loans são entradas de crédito e debt é principal em aberto. Não somar loans a income. Abertura, bloqueios e reserva usam centavos, inclusive o custo do projeto. pct_caixa e pct_eng usam 0–100.
- Sufixo _usd e custos por unidade usam dólares do ano 1. Índices de preço 1,03 elevado a ano menos um. Nos agregados, valores são somas, exceto médias, taxas, razões e campos assinalados. M1, M3, util e fracao usam 0–1. A soma de gps é contagem, gp_media é média. O custo industrial usa desembolso de fabricação, lote e reparos. soma_usd nas fronteiras inclui também projetos.
- vida é a média teórica das peças fabricadas. km_equivalente divide a distância registrada pelo desgaste acumulado em vidas. km_por_fabricada é produtividade de fluxo, não duração de uma unidade individual. R, D, P e C representam confiabilidade, durabilidade, desempenho e complexidade. Misturas seguem a ordem baixa, média, alta, muito alta, rara.
- cap_0 a cap_6 e uso_0 a uso_6 usam a ordem aerodinâmica, carroceria, potência, híbrido, transmissão, chassi e auxiliares. centros é soma de níveis. sem_centro indica ao menos um centro exigido ausente. p1–p7 são motivos da fila, não atributos efetivamente melhorados. A designação dias_sem mede dias-componente.
- Nos arquivos de insolvência, o gatilho corresponde ao início da crise registrada. O arquivo ano_anterior usa o próprio ano da linha. Vincular ano anterior + 1 ao ano do evento pela mesma semente e ID. Os arquivos de contratações não identificam entradas específicas de engenheiros.
- As séries de tecnologia e materiais não devem ser juntadas às equipes como se fossem ordens individuais. Os campos _antes em materiais precedem a aplicação do piso à unidade. classe mista combina insumos. Os índices por perfil padronizados usam pesos fixos. Não há resultados independentes adicionais na repetição.

## Índice de CSVs
- [abertura](tabelas/abertura.csv)
- [ano_anterior](tabelas/ano_anterior.csv)
- [ausencias](tabelas/ausencias.csv)
- [bloqueios_gp1](tabelas/bloqueios_gp1.csv)
- [capacidade](tabelas/capacidade.csv)
- [capacidade_divisao](tabelas/capacidade_divisao.csv)
- [capacidade_equipes](tabelas/capacidade_equipes.csv)
- [capacidade_janela](tabelas/capacidade_janela.csv)
- [cenarios](tabelas/cenarios.csv)
- [ciclo](tabelas/ciclo.csv)
- [ciclos_tecnicos](tabelas/ciclos_tecnicos.csv)
- [curto](tabelas/curto.csv)
- [divisoes](tabelas/divisoes.csv)
- [escolha_motor](tabelas/escolha_motor.csv)
- [eventos_indisponiveis](tabelas/eventos_indisponiveis.csv)
- [fabricas_nivel](tabelas/fabricas_nivel.csv)
- [faltas_carro](tabelas/faltas_carro.csv)
- [fluxos](tabelas/fluxos.csv)
- [fronteiras](tabelas/fronteiras.csv)
- [identidades](tabelas/identidades.csv)
- [insolvencias](tabelas/insolvencias.csv)
- [instalacoes](tabelas/instalacoes.csv)
- [integridade](tabelas/integridade.csv)
- [intervalos](tabelas/intervalos.csv)
- [janela_divisao](tabelas/janela_divisao.csv)
- [janelas](tabelas/janelas.csv)
- [materiais_janela](tabelas/materiais_janela.csv)
- [materiais_semente](tabelas/materiais_semente.csv)
- [materiais_tipo](tabelas/materiais_tipo.csv)
- [material_efeitos](tabelas/material_efeitos.csv)
- [misturas](tabelas/misturas.csv)
- [movimentos](tabelas/movimentos.csv)
- [mudancas_perfil](tabelas/mudancas_perfil.csv)
- [orcamento](tabelas/orcamento.csv)
- [perfil_divisao](tabelas/perfil_divisao.csv)
- [perfis](tabelas/perfis.csv)
- [perfis_padronizados](tabelas/perfis_padronizados.csv)
- [pessoal](tabelas/pessoal.csv)
- [piso](tabelas/piso.csv)
- [pos_insolvencia](tabelas/pos_insolvencia.csv)
- [pressao](tabelas/pressao.csv)
- [primeira_instalacao](tabelas/primeira_instalacao.csv)
- [prioridades](tabelas/prioridades.csv)
- [projetos_tipo](tabelas/projetos_tipo.csv)
- [quadro](tabelas/quadro.csv)
- [recorrencia](tabelas/recorrencia.csv)
- [repeticoes](tabelas/repeticoes.csv)
- [reserva_perfil](tabelas/reserva_perfil.csv)
- [resumo_geral](tabelas/resumo_geral.csv)
- [retomada](tabelas/retomada.csv)
- [tecnologia](tabelas/tecnologia.csv)
- [tecnologia_ciclo](tabelas/tecnologia_ciclo.csv)
- [transicao_gatilho](tabelas/transicao_gatilho.csv)
- [transicoes](tabelas/transicoes.csv)
- [vida_e_faltas](tabelas/vida_e_faltas.csv)
