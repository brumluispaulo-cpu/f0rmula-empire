# SIM-ECO-004 — suíte de contrato independente (FEM-CCD)

**ID:** SIM-ECO-004-TESTES · **Status:** [E] experimento, sem efeito normativo de produção · **Data:** 12/12/2026 (atualizada para a especificação rev. 1.3)
**Fontes (únicas):** `docs/coordenacao/sim-eco-004/ESPECIFICACAO.md` **rev. 1.3**, `catalogo-atributos.json`, `catalogo-pistas.json` e `docs/coordenacao/ECO-003-DECISOES.md`, branch `docs/coord-eco-003-decisoes`, commit `a5d7c6a391dd32999aec2836b1996bb0a7114e56` (rev. 1.2: `4c3ef05`; rev. 1.1: `cef5b2c`; rev. 1.0: `07a04bc`), com os SHA-256 do `COMANDOS.md` conferidos. Nenhum código do FEM-CDX foi lido, buscado ou importado.

A suíte testa o contrato do §7 (funções puras, centavos inteiros) contra **qualquer** implementação apontada por `--model-path`. Os valores esperados vêm do oráculo próprio (`oraculo.py`), escrito a partir da especificação; nenhum módulo de cálculo da suíte importa o modelo (`test_oraculo_nao_importa_o_modelo` verifica isso pela AST).

## Como executar

Python 3.12 e as versões de `requirements.txt`:

```bash
python3.12 -m venv .venv && .venv/bin/pip install -r tests/experiments/sim_eco_004_contract/requirements.txt
.venv/bin/python -B -m pytest tests/experiments/sim_eco_004_contract --model-path tests/experiments/sim_eco_004
```

- `--model-path` aponta para a pasta que contém `model/` (ou para a própria pasta do pacote). O pacote é importado pelo nome da pasta (`model`).
- Sem `--model-path`, ou com função do §7 ausente, cada teste de contrato **falha** (FAILED) com a mensagem `--model-path não informado` ou `função do contrato §7 ausente no modelo: <nome>`. Nada é pulado em silêncio.
- Opcional, sobre os dados do piloto: `--data-path <pasta>` (com `registros_financeiros.csv`) e `--data-path-rerun <pasta da 2ª execução>`. Sem eles, os 4 testes de dados aparecem como SKIPPED com o motivo (são os únicos pulos da suíte).
- Ao final, o pytest imprime a seção "SIM-ECO-004: testes por decisão (total / contra o modelo)".
- Os catálogos em `dados/` são cópias byte a byte dos congelados; a suíte confere os SHA-256 a cada execução e falha se divergirem.
- `.gdignore` impede o Godot de importar a pasta.

## Organização

| Arquivo | Conteúdo |
|---|---|
| `conftest.py` | opções, carga do modelo, `contrato(nome)` (falha clara), catálogos com hash, marcador `decisao`, resumo por decisão |
| `oraculo.py` | valores esperados calculados de forma independente (Decimal, arredondamento bancário único) |
| `convencoes.py` | codificação dos argumentos (C-01..C-14) e mapa função → decisões |
| `invariantes.py` | verificadores independentes de conservação, jogador único e determinismo byte a byte |
| `test_*.py` | testes; cada um marcado com `@pytest.mark.decisao("Dnn", ...)` (coleta recusa teste sem marca) |

Funções com RNG recebem um `numpy.random.Generator` novo por chamada (`PCG64(SeedSequence(semente))`). Amostras e tolerâncias estatísticas estão declaradas no docstring de cada teste: D10 (300 equipes por categoria, médias U(55,75)/U(40,60) ± 0,6, percentis do fator, equilíbrio ±1,5% com folga de 0,1 p.p.), D11 (400 mundos, frequência por idade ± 5σ binomial), D33 (20.000 sorteios, ± 5σ). Para D14 não há função no §7 (P-CCD-01).

## Convenções de interface assumidas (para confirmação do coordenador)

O §7 fixa nomes, ordem dos argumentos e tipo de retorno, mas não a codificação de alguns argumentos. A suíte adota:

| ID | Convenção |
|---|---|
| C-01 | Categoria `"B"`, `"S"`, `"G"`; idade 0 = estreante |
| C-02 | Perfis `inovadora, conservadora, agressiva, formadora, comercial, equilibrada` |
| C-03 | Funções de pessoal `engenheiro_projeto, engenheiro_corrida, tecnico, mecanico, comercial, administrativo, desenvolvimento, piloto` (confirmadas pela L15); atributos com a grafia do §3.1; os 16 de piloto do GDD-CONSOLIDADO sem acento (`velocidade, classificacao, consistencia, ultrapassagem, defesa, frenagem, reflexos, controle_pneus, gestao_combustivel, gestao_energia, chuva, resistencia_fisica, concentracao, feedback_tecnico, adaptabilidade, aprendizado`) |
| C-04 | `retirement_prob(kind, age, reserve_or_free, top5)`: kind `piloto`/`funcionario`; `reserve_or_free` bool (**alterada pela L07, rev. 1.3**; antes era status textual). A regra "com contrato vigente só se ≥ 40" fica com o chamador |
| C-05 | Agressividade: nível inteiro 1..5 (confirmada pela L15) |
| C-06 | Clima: `normal`, `calor`, `chuva` (confirmada pela L15) |
| C-07 | Modalidade: `rapido`, `normal`, `prolongado` (confirmada pela L15) |
| C-08 | Tipo de teste: `sc`, `tunel`, `pista` (confirmada pela L15) |
| C-09 | Pneus: `tyre_purchase_valid(dry, wet)`, `{"macio","medio","duro"}` e `{"intermediario","chuva"}` → número de jogos (confirmada pela L14) |
| C-10 | Obrigações na forma da L15: `{"tipo": salario\|manutencao\|fornecedor\|parcela\|multa, "valor": centavos, "vencimento": dia}` (**alterada na rev. 1.3**: a suíte usava `vencimento_dia` e uma chave `id`); nada some, duplica ou muda |
| C-11 | Carro (L15): `{componente: {atributo: valor, "confiabilidade", "durabilidade", "complexidade", "condicao"}}` com nomes do catálogo; `opening_attributes` inclui os três primeiros em cada componente, aceita `condicao` em [0, 100] sem exigi-la, e devolve ao menos os componentes presentes na abertura; `capability_scores` ignora os atributos gerais |
| C-12 | `E, M, K, V` em 0..1; `fatigue_pen` em fração; `reducer_pct` em inteiro 0..100; `salary_reference` em centavos por mês; `capability_scores` recebe o JSON do catálogo já carregado |
| C-13 | Rótulos (L15, **comparação exata desde a rev. 1.3**): fases `normal/alerta/restricao/insolvencia`, gravidades `leve/moderado/grave/total`; instalações `sede, fabrica, garagem, almoxarifado, tunel, supercomputador, treinamento, centro_aero, centro_carroceria, centro_potencia, centro_hibrido, centro_transmissao, centro_chassi, centro_auxiliares` |
| C-14 | `incident_severity(u)`: intervalos `[0;0,50)`, `[0,50;0,80)`, `[0,80;0,95)`, `[0,95;1)` |

## Ambiguidades da especificação (a suíte não escolhe; aceita as leituras ou evita o caso)

| ID | Ponto | Tratamento |
|---|---|---|
| A-01 | Caixa e teto do estreante Bronze: um valor (7,0 / 27 mi × I) ou soma de dois valores arredondados (D05 + D01 contabilizados separadamente) | aceita as duas (diferença ≤ 1 centavo) |
| A-02 | ~~Patrocínio: parcela final literal ou resíduo~~ | **resolvida na rev. 1.3** (DIV-03: 48 cotas, soma exata = V) |
| A-03 | Adicional expresso com n > 1 e t > 1: `n × arred(f × I)` ou `arred(n × f × I)` | aceita as duas |
| A-04 | Termo `*` em §5.1: média das posições ou posição da média (pesos em kg com faixas diferentes) | casos de teste em que as duas coincidem |
| A-05 | `facility_increments` devolve incrementos ou níveis | exige soma = idade (leitura do nome "increments"); teto de nível vale nas duas |
| A-06 | ~~Aposentadoria de piloto acima de 1~~ | **resolvida na rev. 1.2** (D17: probabilidade final limitada a 100%); fronteira 41/42 anos testada |
| A-07 | Sinal de `project_gain` no sentido "−" | compara a magnitude |
| A-08 | Teste de pista: r × 1,2 sem teto explícito; com r = 0,60 daria 0,72. A rev. 1.1 tirou o teto do túnel ("sem limite adicional"), o que sugere o mesmo para a pista, mas o texto da pista não mudou | casos de pista com r ≤ 0,50 (mantido) |
| A-09 | Carro de abertura Bronze não tem nenhum termo de aerodinâmica (todos nos componentes faltantes da D09); a nota não é definida pelo §5.1 | não testado; carro incompleto não larga (§5.3) |
| A-11 | ~~Regulamento: conjunto de atributos não listado~~ | **resolvida na rev. 1.3** (L10); ainda sem função no §7 que aplique a mudança: os testes montam o catálogo pós-regulamento com a lista da L10 (P-CCD-07) |
| A-12 | `offer_score` em vaga de reserva com `admin_bonus` ≠ 0: o §3.3 lista "+ ajuste administrativo" antes do ×0,8; a L06 diz só `(base + admin_bonus) × noise` | aceita as duas; sem reserva ou com bônus 0 a comparação é exata |
| A-13 | Fase `normal` (L15): a L15 a inclui, mas o §2.6 dá Alerta para 0–29 dias e não diz qual `days` produz `normal` | `insolvency_phase(0)` aceita `alerta` ou `normal`; dias ≥ 1 exatos |
| A-10 | D02 × D11: a D11 altera a distribuição de idades; o §1 segue a D11 | testes seguem a D11 (máx. B8/S15/G20; Gold ≥ 6) |

## Pendências para o coordenador

- **P-CCD-01** — D08, D14, D18 e D19 não têm função no §7: não são testáveis contra o modelo (aparecem como XFAIL com o motivo). A D26-A exige "teste unitário aprovado para cada decisão D01–D25", o que inclui D08, D14, D18 e D19; e o `COMANDOS.md` pede propriedades estatísticas para D14, que não tem função com RNG no §7. Incluí-las exige nova revisão do §7 (a especificação proíbe alterar a tabela sem revisão). A D08 tem só cobertura indireta (o caixa de abertura do estreante não desconta as instalações).
- **P-CCD-05** (rev. 1.1) — ~~Parcela de GP por carro sem função no §7~~ **resolvida na rev. 1.3**: `sponsor_schedule` devolve as 48 cotas (DIV-03), testadas com soma exata e +1 centavo nas primeiras. Ficam com o chamador, sem teste: cota de carro que não larga não é paga, e a meta saturada em [1, grid] (L01; `sponsor_final` não recebe o grid).
- **P-CCD-06** (rev. 1.1) — O gatilho de crise da mudança de perfil (D28: atraso ≥ 90 dias em 2 temporadas consecutivas) não tem função no §7 nem coluna no esquema de dados proposto; não testado.
- **P-CCD-07** (rev. 1.2) — A mudança de limites no regulamento não tem função no §7. A rev. 1.3 listou os atributos (L10) e a saturação dos índices; os testes aplicam essas regras pelo oráculo e verificam as consequências em `capability_scores` e `project_gain`.
- **P-CCD-08** (rev. 1.2) — ~~fadiga acumulada > 100; índices > 100 após mudanças de regulamento~~ **resolvida na rev. 1.3**: SAT-07 (fadiga em [0, 100], fora do §7, sem teste) e L10 (max = min(100; max × 1,03), testada na fronteira da 3ª/4ª mudança na Gold, 5ª/6ª na Silver e 7ª/8ª na Bronze).
- **P-CCD-09** (rev. 1.3) — Regras do §11 sem função no §7, portanto sem teste contra o modelo: DIV-01 (D14, continua XFAIL), DIV-02 (estimativa com margem só sobre o ganho), DIV-04 (A3), SAT-02..SAT-07 e SAT-09..SAT-11 (SAT-01 e SAT-08 já têm testes de faixa em `retirement_prob` e `knowledge_after_regulation`), L01..L05, L08, L09, L11..L13.
- **P-CCD-02** — A L15 confirmou ou fixou C-01, C-03, C-04 (alterada), C-05..C-11 e C-13; continuam a confirmar C-02 (perfis), C-12 (escalas) e C-14 (intervalos da gravidade).
- **P-CCD-03** — Decidir as ambiguidades em aberto: A-01, A-03..A-05, A-07..A-10, A-12 e A-13.
- **P-CCD-04** — Os testes de dados exigem `registros_financeiros.csv` com as colunas `mundo, braco, ano, equipe, jogador, perfil, caixa_inicial, receitas_operacionais, aportes_capital, despesas, caixa_final` (centavos inteiros). O esquema não está na especificação; é proposta da suíte.

## Dados (opcional)

`test_invariantes.py` testa os verificadores com registros sintéticos (sempre) e, com `--data-path`, aplica-os aos dados: caixa final = inicial + receitas + aportes − despesas em cada linha e continuidade ano a ano; exatamente um jogador (equipe 0) por mundo/braço/ano; com `--data-path-rerun`, igualdade byte a byte de todos os arquivos das duas execuções, exceto `*.log`.

## Matriz decisão → testes

"Casos" conta cada combinação parametrizada; "contra o modelo" conta os casos que chamam o modelo. Um caso pode cobrir mais de uma decisão. Total coletado: 694 casos.

| Decisão | Casos | Contra o modelo | Testes |
|---|---|---|---|
| D01 | 23 | 22 | `test_first_year_cap_estabelecidas` ×9, `test_first_year_cap_estreante_bronze` ×3, `test_first_year_cap_t1_nominal`, `test_opening_cash_bonus_so_na_bronze` ×2, `test_opening_cash_estreante_bronze` ×3, `test_opening_cash_valores_nominais_t1`, `test_funcao_do_contrato_existe_com_aridade` ×2, `test_igualdade_jogador_ia_por_assinatura`, `test_dados_conservacao_financeira` |
| D02 | 13 | 13 | `test_funcao_do_contrato_existe_com_aridade`, `test_age_distribution_contagem_exata_por_faixa` ×12 |
| D03 | 3 | 3 | `test_missing_components_contagem_por_carro` ×3 |
| D04 | 17 | 17 | `test_funcao_do_contrato_existe_com_aridade` ×2, `test_express_order_inflacao` ×6, `test_express_order_t1` ×9 |
| D05 | 42 | 36 | `test_opening_cash_arredonda_uma_vez`, `test_opening_cash_bonus_so_na_bronze` ×2, `test_opening_cash_estabelecidas` ×27, `test_opening_cash_estreante_bronze` ×3, `test_opening_cash_valores_nominais_t1`, `test_funcao_do_contrato_existe_com_aridade`, `test_igualdade_jogador_ia_por_assinatura`, `test_conservacao_aceita_registros_corretos`, `test_conservacao_detecta_um_centavo` ×4, `test_dados_conservacao_financeira` |
| D06 | 28 | 28 | `test_funcao_do_contrato_existe_com_aridade`, `test_igualdade_jogador_ia_por_assinatura`, `test_reducer_pct_caixa_menor_que_capital`, `test_reducer_pct_estreante_exemplo_registro`, `test_reducer_pct_fronteiras_renovacao` ×12, `test_reducer_pct_primeiro_contrato_desconsidera_abertura` ×12 |
| D07 | 47 | 47 | `test_first_year_cap_estabelecidas` ×9, `test_first_year_cap_estreante_bronze` ×3, `test_first_year_cap_exemplo_d07_t15`, `test_opening_cash_estabelecidas` ×27, `test_opening_cash_estreante_bronze` ×3, `test_opening_cash_exemplo_d07_t15`, `test_funcao_do_contrato_existe_com_aridade` ×2, `test_igualdade_jogador_ia_por_assinatura` |
| D08 | 5 | 4 | `test_opening_cash_estreante_bronze` ×3, `test_decisao_sem_funcao_no_contrato`, `test_igualdade_jogador_ia_por_assinatura` |
| D09 | 11 | 11 | `test_capability_scores_renormaliza_componentes_ausentes` ×3, `test_missing_components_contagem_por_carro` ×3, `test_missing_components_lista_fixa` ×3, `test_funcao_do_contrato_existe_com_aridade`, `test_igualdade_jogador_ia_por_assinatura` |
| D10 | 37 | 31 | `test_faixa_abertura_contem_ref_e_fica_no_catalogo`, `test_faixa_abertura_oraculo_fronteiras_rev12` ×4, `test_opening_attributes_dentro_do_catalogo_sem_folga` ×3, `test_opening_attributes_determinismo_por_semente` ×3, `test_opening_attributes_equilibrio_por_equipe` ×3, `test_opening_attributes_estrutura` ×3, `test_opening_attributes_faixas_por_atributo` ×3, `test_opening_attributes_fronteira_do_catalogo` ×4, `test_opening_attributes_gerais_e_uma_casa` ×3, `test_opening_attributes_indices_com_uma_casa` ×3, `test_opening_attributes_propriedades_estatisticas` ×3, `test_catalogo_atributos_integridade`, `test_funcao_do_contrato_existe_com_aridade`, `test_igualdade_jogador_ia_por_assinatura`, `test_theoretical_life_faixa_da_abertura` |
| D11 | 55 | 55 | `test_funcao_do_contrato_existe_com_aridade` ×2, `test_age_distribution_contagem_exata_por_faixa` ×12, `test_age_distribution_determinismo`, `test_age_distribution_maximos_da_d11`, `test_age_distribution_uniforme_na_faixa` ×2, `test_facility_increments_determinismo`, `test_facility_increments_nomes_da_L15_e_restricoes` ×18, `test_facility_increments_um_por_ano` ×18 |
| D12 | 25 | 25 | `test_funcao_do_contrato_existe_com_aridade` ×2, `test_igualdade_jogador_ia_por_assinatura`, `test_cancel_refund` ×6, `test_express_order_inflacao` ×6, `test_express_order_sem_pecas`, `test_express_order_t1` ×9 |
| D13 | 24 | 24 | `test_market_value_atributos_iguais` ×24 |
| D14 | 1 | 0 | `test_decisao_sem_funcao_no_contrato` |
| D15 | 61 | 61 | `test_funcao_do_contrato_existe_com_aridade` ×2, `test_market_value_atributos_iguais` ×24, `test_market_value_bonus_ate_23` ×4, `test_market_value_em_0_100`, `test_market_value_engenheiro_pesos`, `test_market_value_piloto_pesos`, `test_salary_reference_funcionario_forma` ×7, `test_salary_reference_inflacao` ×8, `test_salary_reference_piloto_interpolacao_linear` ×4, `test_salary_reference_piloto_pontos` ×6, `test_salary_reference_piloto_teto_90` ×2, `test_salary_reference_piloto_valores_absolutos_t1` |
| D16 | 59 | 59 | `test_funcao_do_contrato_existe_com_aridade` ×2, `test_accepts_empregado` ×4, `test_accepts_livre` ×4, `test_offer_score_admin_bonus_antes_do_ruido_L06` ×15, `test_offer_score_admin_bonus_com_reserva` ×2, `test_offer_score_admin_bonus_muda_a_decisao_no_limiar`, `test_offer_score_duracao_por_idade` ×24, `test_offer_score_geral` ×5, `test_offer_score_neutra`, `test_offer_score_padroes_admin_0_ruido_1` |
| D17 | 40 | 40 | `test_funcao_do_contrato_existe_com_aridade`, `test_retirement_prob_funcionario` ×9, `test_retirement_prob_piloto_multiplicadores` ×5, `test_retirement_prob_piloto_satura_em_1_rev12` ×7, `test_retirement_prob_piloto_titular` ×9, `test_retirement_prob_regra_dos_40_fica_com_o_chamador_L07` ×5, `test_retirement_prob_reserve_or_free_e_bool_L07` ×3, `test_retirement_prob_sempre_em_0_1` |
| D18 | 1 | 0 | `test_decisao_sem_funcao_no_contrato` |
| D19 | 1 | 0 | `test_decisao_sem_funcao_no_contrato` |
| D20 | 47 | 47 | `test_funcao_do_contrato_existe_com_aridade`, `test_fatigue_per_minute` ×45, `test_fatigue_per_minute_valores_de_referencia` |
| D21 | 100 | 100 | `test_first_year_cap_estabelecidas` ×9, `test_first_year_cap_estreante_bronze` ×3, `test_inflation_t15_exemplo_do_registro`, `test_inflation_valores` ×4, `test_opening_cash_arredonda_uma_vez`, `test_opening_cash_estabelecidas` ×27, `test_opening_cash_estreante_bronze` ×3, `test_funcao_do_contrato_existe_com_aridade`, `test_investor_settlement_arredondamento_bancario` ×6, `test_sponsor_final_arredondamento` ×4, `test_sponsor_schedule_cotas_e_soma_exata_DIV03` ×21, `test_salary_reference_inflacao` ×8, `test_cancel_refund` ×6, `test_express_order_inflacao` ×6 |
| D22 | 42 | 42 | `test_funcao_do_contrato_existe_com_aridade` ×2, `test_sponsor_final_abaixo_da_meta` ×6, `test_sponsor_final_acima_da_meta` ×5, `test_sponsor_final_arredondamento` ×4, `test_sponsor_schedule_cotas_e_soma_exata_DIV03` ×21, `test_sponsor_schedule_divisao_exata` ×3, `test_sponsor_schedule_fronteira_do_resto_DIV03` |
| D23 | 21 | 21 | `test_funcao_do_contrato_existe_com_aridade` ×2, `test_knowledge_after_regulation` ×7, `test_knowledge_after_regulation_em_0_100`, `test_xp_needed_faixas` ×11 |
| D24 | 24 | 24 | `test_funcao_do_contrato_existe_com_aridade`, `test_investor_settlement_arredondamento_bancario` ×6, `test_investor_settlement_bonus` ×7, `test_investor_settlement_multa` ×10 |
| D25 | 16 | 16 | `test_funcao_do_contrato_existe_com_aridade`, `test_test_margin` ×10, `test_test_margin_limites`, `test_test_margin_sequencia_converge_ao_piso`, `test_test_margin_tunel_sem_teto_rev11` ×3 |
| D26 | 39 | 22 | `test_toda_decisao_tem_teste_ou_pendencia`, `test_capability_scores_em_0_100` ×3, `test_opening_attributes_dentro_do_catalogo_sem_folga` ×3, `test_opening_attributes_determinismo_por_semente` ×3, `test_opening_attributes_fronteira_do_catalogo` ×4, `test_funcoes_puras_sem_estado_global`, `test_igualdade_jogador_ia_por_assinatura`, `test_age_distribution_determinismo`, `test_facility_increments_determinismo`, `test_conservacao_aceita_registros_corretos`, `test_conservacao_detecta_quebra_de_continuidade`, `test_conservacao_detecta_um_centavo` ×4, `test_conservacao_recusa_dinheiro_nao_inteiro` ×4, `test_dados_conservacao_financeira`, `test_dados_determinismo_byte_a_byte`, `test_dados_esquema_csv_legivel`, `test_dados_jogador_unico`, `test_determinismo_detecta_um_byte`, `test_jogador_unico_equipe_zero`, `test_market_value_em_0_100`, `test_retirement_prob_sempre_em_0_1`, `test_knowledge_after_regulation_em_0_100`, `test_project_gain_nunca_ultrapassa_o_limite` ×2 |
| D27 | 17 | 17 | `test_insolvency_phase` ×8, `test_insolvency_phase_90_dias_nao_e_insolvencia`, `test_insolvency_phase_dia_0`, `test_insolvency_phase_rotulos_da_L15`, `test_payment_order` ×3, `test_payment_order_lista_vazia`, `test_funcao_do_contrato_existe_com_aridade` ×2 |
| D28 | 21 | 19 | `test_igualdade_jogador_ia_por_assinatura`, `test_facility_increments_um_por_ano` ×18, `test_dados_jogador_unico`, `test_jogador_unico_equipe_zero` |
| D29 | 14 | 14 | `test_funcao_do_contrato_existe_com_aridade`, `test_theoretical_life` ×12, `test_theoretical_life_faixa_da_abertura` |
| D30 | 31 | 30 | `test_regulamento_L10_resolve_no_catalogo`, `test_regulamento_indices_saturam_em_100_L10` ×7, `test_regulamento_move_so_o_limite_de_desempenho` ×3, `test_regulamento_reabre_espaco_de_desenvolvimento` ×2, `test_funcao_do_contrato_existe_com_aridade` ×2, `test_project_gain_fator_F_parametrizavel`, `test_project_gain_nunca_ultrapassa_o_limite` ×2, `test_project_gain_sentido_mais` ×4, `test_project_gain_sentido_menos` ×3, `test_project_quality` ×5, `test_project_quality_extremos_e_modalidade` |
| D31 | 67 | 64 | `test_capability_scores_carro_referencia` ×3, `test_capability_scores_em_0_100` ×3, `test_capability_scores_ignora_atributos_gerais_L15` ×2, `test_capability_scores_peso_individual_e_renormalizacao_bronze`, `test_capability_scores_posicao_uniforme` ×12, `test_capability_scores_renormaliza_componentes_ausentes` ×3, `test_capability_scores_termo_estrela`, `test_failure_hazard` ×17, `test_failure_hazard_calibracao_3pct`, `test_failure_hazard_multiplicadores`, `test_lap_delta` ×6, `test_lap_delta_amplitude_3pct`, `test_regulamento_L10_resolve_no_catalogo`, `test_regulamento_indices_saturam_em_100_L10` ×7, `test_regulamento_move_so_o_limite_de_desempenho` ×3, `test_catalogo_atributos_integridade`, `test_catalogo_pistas_integridade`, `test_funcao_do_contrato_existe_com_aridade` ×3 |
| D32 | 24 | 24 | `test_funcao_do_contrato_existe_com_aridade`, `test_tyre_purchase_chuva` ×12, `test_tyre_purchase_secos` ×11 |
| D33 | 11 | 11 | `test_incident_severity_frequencias`, `test_incident_severity_fronteiras` ×9, `test_funcao_do_contrato_existe_com_aridade` |
| INFRA | 11 | 0 | `test_faixa_abertura_contem_ref_e_fica_no_catalogo`, `test_faixa_abertura_oraculo_fronteiras_rev12` ×4, `test_catalogo_atributos_integridade`, `test_catalogo_pistas_integridade`, `test_oraculo_nao_importa_o_modelo` ×4 |
