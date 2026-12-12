# SIM-ECO-004-TESTES — relatório de entrega (FEM-CCD, Fase 1)

**Data:** 12/12/2026 (atualizado para a rev. 1.1, §7, para a rev. 1.2, §8, para a rev. 1.3, §9, e para a rev. 1.4, §10) · **Autorização:** criador, 11/12/2026 20:55 · **Status:** [E] experimento, sem efeito normativo de produção.
**Branch:** `exp/sim-eco-004-ccd-testes`, a partir da `main` `1cff3aa8c739a1915582a625268d15b18a5e3f9a`.
**Escopo:** só `tests/experiments/sim_eco_004_contract/` e uma linha no "Registro de uso" de `docs/REFERENCIAS-EXTERNAS.md` (exigida pelo `COMANDOS.md`). Sem merge, main, produção, CI, APK ou permissões. Simulador não implementado.

## 1. Conferência das fontes

Lidos integralmente em `docs/coord-eco-003-decisoes` @ `07a04bc4c3211f42ffeb3d119bbb3eca551696c2`: `COMANDOS.md`, `ESPECIFICACAO.md`, `catalogo-atributos.json`, `catalogo-pistas.json`, `ECO-003-DECISOES.md`. SHA-256 obtidos (todos iguais aos listados no `COMANDOS.md`):

| Arquivo | SHA-256 |
|---|---|
| `ESPECIFICACAO.md` | `55e8507df48b0fc12f2e8f3d4b92f5e2edb28662364855da50df02125afd7536` |
| `catalogo-atributos.json` | `d10ae9352de1dcc25470c93b9fc3681debfd426c1787de618d1ca54e0642e014` |
| `catalogo-pistas.json` | `55b4200fe7c95cfaf4fd9e1cdba8934828397afe5fccdac9098c229a6baa1a06` |
| `ECO-003-DECISOES.md` | `1894703eb16b44a1d84fc66b7ac0df4a0f2470db02ba39e3cd40e1a02288518e` |

`git diff bf114c9..07a04bc` não altera nenhum dos quatro. As cópias em `dados/` têm os mesmos hashes. Nenhum código da branch `exp/sim-eco-004-cdx` ou de PR do FEM-CDX foi lido, buscado ou importado; o código do #87 também não foi consultado (não era necessário para a suíte).

Divergência entre registro e especificação: nenhuma que exija parar. A D02 é alterada pela própria D11 e o §1 já segue a D11 (A-10 no README).

## 2. Entregáveis

Suíte pytest (`README.md` com execução, convenções C-01..C-14, ambiguidades A-01..A-10, pendências P-CCD-01..04 e matriz decisão → testes), `requirements.txt`, oráculo independente, verificadores de invariantes, catálogos congelados em `dados/`, este relatório.

588 casos coletados: 576 de contrato contra o modelo e verificadores, 6 de infraestrutura (catálogos, independência), 4 de dados (opcionais) e 4 XFAIL de pendência (D08, D14, D18, D19 sem função no §7).

Requisitos do `COMANDOS.md` atendidos por teste: fronteiras do redutor (25,00/25,01% e as demais faixas), insolvência 29/30/119/120, idade 33/34/35/40, multa 7 e 8+, pneus 6/7/10/11, arredondamento a centavo (bancário, com casos x,5), inflação em t = 1, 2 e 15 (e arredondamento único: em t = 15 a composição ano a ano dá outro centavo para 2,0 mi), propriedades estatísticas declaradas para D10 e D11 (D14 sem função, P-CCD-01), invariantes de conservação e de igualdade jogador/IA (assinaturas sem parâmetro de jogador; jogador único equipe 0 nos dados), determinismo por semente e byte a byte.

## 3. Execuções (todas nesta sessão, Python 3.12.3, numpy 2.5.5, pytest 9.2.0)

| Execução | Resultado |
|---|---|
| Sem `--model-path` | 561 failed (mensagem `--model-path não informado`), 19 passed (infraestrutura e verificadores), 4 skipped (dados), 4 xfailed (pendências) |
| Dublê fiel à especificação (ver §4) | 580 passed, 4 skipped, 4 xfailed |
| 72 mutantes de uma alteração cada | 72/72 detectados |
| 6 variantes com a outra leitura de cada ambiguidade aceita (A-01, A-02, A-03, A-07, rótulos com acento/maiúsculas, `numpy.int64`) | 6/6 passam |
| Testes de dados com CSV sintético correto / com 1 centavo e 1 byte alterados | 16 passed / 2 failed (conservação e determinismo) |
| `pyflakes` na pasta | sem achados |

Não executado: a suíte contra a implementação do FEM-CDX (fora do escopo desta fase, por regra de independência). Regressão Godot não executada localmente: só foram acrescentados Python/JSON numa pasta com `.gdignore`; o CI do PR é o registro.

## 4. Validação da própria suíte

Para provar que os testes passam numa implementação correta e falham numa errada, escrevi um dublê descartável do §7, a partir da especificação, **fora do repositório** (scratchpad da sessão; SHA-256 `d4ef267a7ced5eda053bb205be7834d87ea2e0acb707acd54f1e9c32166a6822`). Não foi versionado para não entregar ao FEM-CDX uma implementação que ele pudesse copiar; não é o simulador. Por ser do mesmo autor do oráculo, o dublê não prova que o oráculo está certo, só que a suíte é coerente e tem poder de detecção; a prova independente é a execução contra o modelo do FEM-CDX na Fase 2.

Achados da validação, corrigidos na suíte:
- O carro de abertura Bronze não tem nenhum termo de aerodinâmica (A-09): o teste passou a usar carros sem alguns componentes, com todas as capacidades definidas.
- O mutante "limiar de condição < 35" sobrevivia: acrescentados os casos de condição 30,5 e 32.
- Ausência de modelo virava ERROR de preparação; agora cada teste falha no corpo (FAILED) com a mensagem.

## 5. Revisão complementar (CLAUDE.md, REF-001)

**Limitação:** o zip `Claude-Code-Game-Studios-1.3.0.zip` não estava acessível nesta sessão (ausente no container e não localizado no Google Drive pelo conector). Nenhum arquivo do pacote foi lido; SHA-256 do zip não reconferido. Revisão feita pelo executor nos eixos de `code-review` (`godot-gdscript-specialist` e `engine-reference/godot` não aplicáveis: nenhum GDScript).

Achados e tratamento:
- R-CCD-01 (aplicado): resumo por decisão usava atributo privado do pytest (`terminalreporter._session`); substituído por `pytest_sessionstart`.
- R-CCD-02 (aplicado): código morto no oráculo e fixture sem uso removidos; comparação de hashes com sentinela `"\0"` reescrita.
- R-CCD-03 (aplicado): mutação de entrada em `payment_order` e igualdade de chamadas repetidas verificadas (`test_funcoes_puras_sem_estado_global`).
- R-CCD-04 (registrado, não aplicado): o modelo é importado pelo nome da pasta (`model`); se outro módulo `model` já estiver em `sys.modules`, seria reutilizado. Sem efeito na execução documentada.
- R-CCD-05 (registrado, não aplicado): tolerâncias estatísticas são de 5σ ou mais; com 300/400 amostras a chance de falso negativo é desprezível, mas o falso positivo não é zero. Sementes fixas tornam o resultado determinístico.

## 6. Limitações

- Convenções de codificação (C-01..C-14) e esquema dos dados (P-CCD-04) são propostas da suíte, não da especificação.
- D08, D14, D18 e D19 não testáveis contra o §7 (P-CCD-01), o que afeta o critério A da D26.
- `salary_reference` de funcionários testada pela forma (razões, linearidade, patamar), pois os valores inicial/intermediário/especialista do GDD não estão na especificação; pilotos também com valores absolutos (leitura em centavos por mês).
- `facility_increments`: sem nomes de instalação no §7, não há teste dos pesos de grupo por perfil; testam-se soma = idade, teto e determinismo.
- Zip CCGS indisponível (§5).

## 7. Atualização para a especificação rev. 1.1 (12/12/2026)

Base: `docs/coord-eco-003-decisoes` @ `cef5b2c64b6bcc99319b32eb6db3bb716902dcfe`. SHA-256 obtidos, todos iguais aos do `COMANDOS.md` rev. 1.1:

| Arquivo | SHA-256 |
|---|---|
| `ESPECIFICACAO.md` | `bab2c9bd36de8f30696663887895f0466277c2071d7fe087da0050b5865f8909` |
| `catalogo-atributos.json` | `d10ae9352de1dcc25470c93b9fc3681debfd426c1787de618d1ca54e0642e014` (inalterado) |
| `catalogo-pistas.json` | `55b4200fe7c95cfaf4fd9e1cdba8934828397afe5fccdac9098c229a6baa1a06` (inalterado) |
| `ECO-003-DECISOES.md` | `54208956e089d00d263d15fc2274cd393c5ec0f7b1c93d19f2f5092c9a4c9b5e` |

`git diff 07a04bc cef5b2c` altera só `COMANDOS.md`, `ESPECIFICACAO.md` (§2.4, §4.2, §6 e cabeçalho) e as linhas D22 e D28 do registro. A tabela do §7 não mudou.

| Mudança | Efeito na suíte |
|---|---|
| D25: túnel r × 1,5 sem o limite de 0,75; piso ±5% mantido | Oráculo corrigido. `test_test_margin_limites` passou a esperar o piso (r = 0,90 → 0,04 → 0,05). Novo `test_test_margin_tunel_sem_teto_rev11` (3 casos, dois em que o teto antigo daria outro valor). O mutante com a regra antiga (teto 0,75) é detectado |
| D22: parcela de GP dividida entre os dois carros | Sem função no §7. Os testes de `sponsor_schedule` (parcela por GP) continuam válidos. Lacuna registrada como P-CCD-05 |
| D28: crise = atraso ≥ 90 dias em 2 temporadas consecutivas | Sem função no §7. Nenhum teste afetado. Registrado como P-CCD-06 |

Execuções após o ajuste: dublê atualizado (SHA-256 `40415301e07c8ddc8acd15929a13b06c48d4786df48bf6e3471e8b0a1e164967`, fora do repositório) com 583 passed, 4 skipped, 4 xfailed; 72/72 mutantes detectados (o do túnel foi trocado pela regra da rev. 1.0); 6/6 variantes de ambiguidade passam; sem modelo, 564 failed com mensagem, 19 passed; `pyflakes` sem achados. 591 casos coletados. O dublê expôs um erro num caso novo da própria suíte (r base calculado errado: precisão 80 dá 0,50, não 0,55), corrigido antes do commit.

Revisão complementar desta rodada: zip do CCGS continua indisponível; revisão pelo executor nos eixos de `code-review`, só nos trechos alterados, sem achados novos além do caso corrigido acima.

## 8. Atualização para a especificação rev. 1.2 (12/12/2026)

Base: `docs/coord-eco-003-decisoes` @ `4c3ef05bfd4ea41d634d1e8a0852c80d5107591e`. SHA-256 obtidos, todos iguais aos do `COMANDOS.md` rev. 1.2:

| Arquivo | SHA-256 |
|---|---|
| `ESPECIFICACAO.md` | `9e0da89b23733e06ba138edf1d3f5daac41f8611e8dac75e8b62fcc0fbeeec37` |
| `catalogo-atributos.json` | `d10ae9352de1dcc25470c93b9fc3681debfd426c1787de618d1ca54e0642e014` (inalterado) |
| `catalogo-pistas.json` | `55b4200fe7c95cfaf4fd9e1cdba8934828397afe5fccdac9098c229a6baa1a06` (inalterado) |
| `ECO-003-DECISOES.md` | `1a5c3e61bd493dffab4927eebcd91c316ad703c5a64f8a0915f8379ba240f282` |

`git diff cef5b2c 4c3ef05` altera `COMANDOS.md`, `ESPECIFICACAO.md` (§0, §3.4, §4.1, §4.2 e cabeçalho) e as linhas D10 e D17 do registro. A tabela do §7 não mudou.

| Mudança | Efeito na suíte |
|---|---|
| §4.1/D10: sorteio em [L, U] ("+") e [B, W] ("−"), sempre dentro de [min, max] do catálogo | `faixa_abertura` do oráculo reescrito. No catálogo atual a faixa muda em 4 casos: `cambio.eficiencia_transmissao` B/S/G (0,92·ref abaixo do mínimo; B 85,56 → 90) e `motor.rpm_max` G (11.960 → 12.000); nos atributos "−", B e W nunca são cortados. Testes novos: 100% dos valores em [min, max] sem tolerância; as 4 fronteiras (nenhum valor abaixo de L = min); L e U calculados à mão; L ≤ ref ≤ U e B ≤ ref ≤ W em todo o catálogo |
| §0: saturação geral | Testes de faixa novos: `retirement_prob` em [0, 1] (idades 16–80 × status × top 5 × tipo); `market_value` em [0, 100]; `capability_scores` em [0, 100] (42 carros dentro do catálogo); `project_gain` sem passar do limite; `knowledge_after_regulation` em [0, 100] |
| §3.4/D17: aposentadoria de piloto limitada a 100% | Oráculo com `min(1, …)`. Teste novo com a fronteira 41 anos (0,91) / 42 anos (1,04 → 1), o teto de 0,85 aplicado à base e o top 5 trazendo o valor de volta para baixo de 1. A-06 resolvida |
| §4.2: regulamento move só o limite de desempenho | Sem função no §7 (P-CCD-07, A-11). O oráculo monta o catálogo pós-regulamento (`max` ×1,03 em "+", `min` ×0,97 em "−", o outro limite igual). Testes: a capacidade de um carro no limite antigo de desempenho cai abaixo de 100; no limite de pior desempenho continua 0 (nada fica inválido); o modelo usa o catálogo recebido; `project_gain` tem ganho 0 antes e 3% do limite depois |

**Execuções após o ajuste:**
- Dublê ainda na rev. 1.1: 14 falhas, todas em testes novos ou alterados da D10 e da D17. Isso confirma que esses testes detectam a regra antiga.
- Dublê atualizado para a rev. 1.2 (SHA-256 `f1723e04216e6572c3ea93c80592193bffe1788b43e3300effbe9dde2e44466b`, fora do repositório): 616 passed, 4 skipped, 4 xfailed.
- Mutantes: 78/78 detectados. São os 72 anteriores (2 adaptados à nova forma do sorteio) e 6 da rev. 1.2: L sem o mínimo do catálogo, W sem o máximo, aposentadoria sem saturação, saturação antes dos fatores, capacidade que ignora o catálogo recebido e ganho que passa do limite.
- Variantes de ambiguidade: 6/6 passam.
- Sem modelo: 592 failed com mensagem clara, 24 passed.
- `pyflakes` sem achados; 624 casos coletados.

Dois erros da própria suíte foram corrigidos antes do commit:
- O oráculo passou a importar `copy`, que não estava na lista do teste de independência.
- O primeiro desenho do teste de regulamento movia `*.pressao_alta_vel` em um só componente, o que desfaz a coincidência das duas leituras da A-04.

### Achados da saturação (§0: "reportar"), P-CCD-08

Os dois são verificáveis por cálculo, ficam fora do §7 e não foram corrigidos pela suíte.

1. **Fadiga acumulada acima de 100.** No pior caso da D20 (chuva ×1,2, agressividade 5 ×1,3), supondo dia 1 = TL1 + TL2 (70 min), quali de 15 min no dia 2 e corrida de 90 min no dia 3, com 50% de recuperação entre dias, a fadiga no fim da corrida fica assim:

   | Resistência física | Fadiga por minuto | Fadiga no fim da corrida |
   |---|---|---|
   | 0 | 0,975 | 112,1 |
   | 20 | — | 103,2 |
   | 26 | — | 100,5 |
   | 30 | — | 98,7 |
   | 50 | — | 89,7 |

   Com entradas válidas, a regra passa de 100 quando a resistência física é ≤ 26. A saturação corta o valor, mas o §0 pede que o caso seja reportado. A distribuição das sessões pelos dias do evento é suposição minha: o §3.4 só dá os minutos de cada sessão.
2. **Índices de aerodinâmica acima de 100 depois de várias mudanças de regulamento.** A nota do catálogo diz que os atributos "indice" vão de 0 a 100, mas o `max` ×1,03 a cada mudança (anos 6, 11, 16, …) passa de 100:
   - Gold (max 90): na 4ª mudança, temporada 21 (101,3);
   - Silver (85): na 6ª mudança, temporada 31;
   - Bronze (80): na 8ª mudança, temporada 41.

   A saturação do §0 usa o [min, max] do catálogo vigente, não 0–100; a especificação não diz qual dos dois prevalece.

**Revisão complementar desta rodada:** o zip do CCGS continua indisponível. Fiz a revisão nos eixos de `code-review`, só nos trechos alterados.

## 9. Atualização para a especificação rev. 1.3 (12/12/2026)

**Fontes:** branch `docs/coord-eco-003-decisoes`, commit `a5d7c6a391dd32999aec2836b1996bb0a7114e56`. O diff para `4c3ef05` toca só `ESPECIFICACAO.md` (cabeçalho, quatro linhas do §7 e a nova §11) e `COMANDOS.md` (hash e número da revisão). Os quatro SHA-256 conferem com o `COMANDOS.md`:

| Arquivo | SHA-256 |
|---|---|
| `ESPECIFICACAO.md` | `2083d48bb99214c06aa4bd5fbcb592b593c79f8ea39c8c723af6e414a5509167` (mudou) |
| `ECO-003-DECISOES.md` | `1a5c3e61bd493dffab4927eebcd91c316ad703c5a64f8a0915f8379ba240f282` |
| `catalogo-atributos.json` | `d10ae9352de1dcc25470c93b9fc3681debfd426c1787de618d1ca54e0642e014` |
| `catalogo-pistas.json` | `55b4200fe7c95cfaf4fd9e1cdba8934828397afe5fccdac9098c229a6baa1a06` |

**O que mudou na suíte:**

| Ponto da rev. 1.3 | Ajuste |
|---|---|
| §7 `offer_score(..., admin_bonus=0.0, noise=1.0)` e L06 | Aridade 8; chamadas passam `admin_bonus` na 7ª posição; testes de `(base + admin_bonus) × noise` com contratos 0/25/50/75/100 e ruído 0,97/1/1,03; fronteira do livre (base 0,80 rejeita, +0,05 aceita, −0,05 rejeita); padrões 0,0 e 1,0. Em vaga de reserva, a posição do bônus em relação ao ×0,8 tem duas leituras (A-12): aceitas as duas |
| §7 `retirement_prob(kind, age, reserve_or_free, top5)` e L07 | `reserve_or_free` bool; o teste de "contrato vigente" saiu (a regra dos 40 é do chamador) e entrou o teste de que a função devolve a base também abaixo de 40 (35 anos → 0,10); fronteiras da rev. 1.2 (41/42 anos, top 5) mantidas com o bool |
| §7 `tyre_purchase_valid(dry, wet)` e L14 | Nomes dos parâmetros; mais 8 casos de fronteira (Σ 10 com cada seco = 1, seco ausente com Σ válido, chuvas 3+7, 7+3, 3+8, 8+0) |
| §7 `sponsor_schedule -> (sign, 48 cotas, final)` e DIV-03 | Oráculo novo e exato; testes de soma = V, 48 cotas inteiras, +1 centavo nas primeiras (B 1.000 → 16 de 9 e 32 de 8; B 1.001 → 17 de 9), resto 0 e 47, gp_total < 48 (V = 47) e V = 0. A leitura dupla da A-02 e a tolerância de 13 centavos saíram |
| L15 enumerações | Fases e gravidades comparadas por igualdade exata (a normalização da C-13 saiu); `normal` incluída nas fases; instalações de `facility_increments` dentro da lista da L15, sem centro híbrido na Bronze e almoxarifado ≤ 5; obrigações na forma `{"tipo", "valor", "vencimento"}` (a suíte usava `vencimento_dia` e `id`); carro com `condicao` aceito em `opening_attributes` e ignorado por `capability_scores` |
| L10 | Lista de atributos do regulamento resolvida no catálogo (cada padrão existe; cada `*` cobre faixas iguais); índices saturam em 100: fronteiras G 3ª/4ª, S 5ª/6ª e B 7ª/8ª mudança, com `capability_scores` no catálogo saturado |
| `insolvency_phase(0)` | A L15 inclui `normal` sem dizer que `days` a produz; o §2.6 dá Alerta para 0–29 dias. Dia 0 aceita `alerta` ou `normal` (A-13); dias ≥ 1 exatos |

Resolvidos pela rev. 1.3: A-02, A-11, P-CCD-05 e os dois achados da P-CCD-08 (fadiga: SAT-07; índices: L10). Novas: A-12, A-13 e P-CCD-09 (regras do §11 sem função no §7).

**Execuções (Python 3.12.3, numpy 2.5.5, pytest 9.2.0), 694 casos coletados:**

| Execução | Resultado |
|---|---|
| Dublê da rev. 1.2 contra a suíte nova | 92 falhas, todas nos pontos acima: aridade de `offer_score`, `offer_score` ×24, `retirement_prob` ×13, `sponsor_schedule` ×25, `insolvency_phase` ×11 (rótulos acentuados), `facility_increments` ×18 (nomes fora da L15) |
| Dublê atualizado para a rev. 1.3 (fora do repositório, SHA-256 `550e0964…07a5`) | 686 passaram, 4 pulados (dados), 4 xfail (D08, D14, D18, D19) |
| Sem modelo | 661 falharam com a mensagem de modelo ausente, 25 passaram (estrutura e oráculo), 4 pulados, 4 xfail |
| Mutantes | 89/89 detectados (13 novos; 2 da rev. 1.2 retirados por falta de objeto) |
| Variantes com a outra leitura de ambiguidades | 6/6 passam (A-01, A-03, A-07, A-12, A-13, `numpy.int64`); A-02 e C-13 deixaram de ser variantes e viraram mutantes |
| pyflakes | limpo |

O dublê da rev. 1.2 usava nomes de instalação inventados (`centro_motor`, `simulador`), e o teste novo da L15 os pegou: é o tipo de divergência de convenção que a L15 fecha.

**Revisão complementar desta rodada:** o zip do CCGS continua indisponível. Fiz a revisão nos eixos de `code-review`, só nos trechos alterados. Achado e corrigido: o gerador de obrigações de `test_payment_order` usava `rng.choice(np.arange(1, 10**8), ...)`, que materializa o intervalo inteiro (793 MB de pico medidos) para sortear 25 valores; troquei por `rng.choice(10**8 - 1, ...) + 1` (30 MB), sem mudar a propriedade testada.

## 10. Atualização para a especificação rev. 1.4 (12/12/2026)

**Fontes:** branch `docs/coord-eco-003-decisoes`, commit `63f88574923304d14a6ae8b22d2ea4c50fe22c68`. O diff para `a5d7c6a` toca só `ESPECIFICACAO.md` (cabeçalho e o novo §12, sem alterar regras) e `COMANDOS.md` (hash e número da revisão). Os quatro SHA-256 conferem com o `COMANDOS.md`: `ESPECIFICACAO.md` `eeb233f017acd6ed1a79cef7994803fd8307358ebc18926e3e345bc5172e4f3a` (mudou); `ECO-003-DECISOES.md` `1a5c3e61…f282`, `catalogo-atributos.json` `d10ae935…e014` e `catalogo-pistas.json` `55b4200f…1a06` inalterados.

O coordenador aprovou o PR até `59bcfab` (rev. 1.2). Esta rodada parte de `a23bed7`, que já trazia a rev. 1.3 (§11) descrita no §9 deste relatório; os pontos da §11 listados no comando (DIV-01..04, SAT-01..11, L01..L15, contrato com `admin_bonus`, `reserve_or_free`, `dry`/`wet`, 48 cotas, enumerações da L15) já estavam testados lá e não mudaram.

**O que mudou na suíte (arquivo novo `test_funcoes_rev14.py`):**

| §12 | Testes |
|---|---|
| 12.1 tabela salarial | `salary_reference` dos 7 funcionários em valores absolutos (centavos/mês) nos valores de mercado 0, 15, 30, 37, 45, 60, 75, 90 e 100, e com I(t) em t = 2 e 15 |
| `opening_balance` (D08, com D01/D05/D07) | Estreante Bronze: `day1_payment` = 1,4 mi × I(t), já descontado de `cash` (as duas leituras da A-01 continuam), patrimônio = pagamento do dia 1, sem dívida nem estoque; idade ≥ 1: nada pago, `cash` = abertura; patrimônio monotônico nos níveis e corrigido por I(t). Os custos por nível não estão na especificação, então só a monotonia é testada |
| `initial_staff_counts` (D18) | 4 quadros completos; desenvolvimento 2/NV com máximo 8 (fronteira 4 → 8, 5 → 8); engenheiros max(2, 3·Σ centros) (0 → 2, 1 → 3); túnel, supercomputador e almoxarifado fora da soma |
| `market_top_up` (D14) | Fronteiras nos múltiplos de 5 (5 → 1, 6 → 2, 10 → 2, 11 → 3) e nos livres que já bastam (20 com 3 → 1, com 4 → 0); 8 funções simultâneas |
| `academy_transfer_fee` (D19) | 150%, com os meios centavos indo para o par (1 → 2, 3 → 4, 5 → 8, 7 → 10) |
| `sponsor_gp_payment` (D22) | Cotas distintas revelam o índice usado: só os carros que largaram recebem, numeração consistente nos 24 GPs (A-14: a partir de 0 ou de 1); temporada completa = soma das 48 cotas; sem largar = 0 |
| `profile_change` (D28) | Fronteiras da sequência (1/2), de u (0,15 e 0,30) e da precedência da crise, para os 6 perfis |
| `regulated_limits` (D23/L10) | Todos os atributos da L10 contra o oráculo, n = 0..10, nas 3 categorias; saturação dos índices na 3ª/4ª (G), 5ª/6ª (S) e 7ª/8ª (B) mudança; atributo não índice sem teto; `affected = False` e n = 0 sem efeito |
| `fatigue_after_event` (D20/SAT-07) | Caso do achado da P-CCD-08 (112,1 → 100), 98,7 abaixo do teto, recuperação de 50% entre dias, faixa [0, 100] em toda a grade; saturação num dia intermediário aceita as duas leituras (A-15) |
| Cobertura | `DECISOES_SEM_FUNCAO_NO_CONTRATO` ficou vazio; os 4 XFAIL de D08, D14, D18 e D19 saíram e o teste de cobertura passou a exigir teste contra o modelo para as 33 decisões |

Resolvidos pela rev. 1.4: P-CCD-01 (exceto a proporção estatística de especiais da D14, que segue em P-CCD-09), P-CCD-06, P-CCD-07 e P-CCD-08. Novas: A-14, A-15 e a convenção C-15 (as "4 básicas" do §1 = sede, fábrica, garagem, almoxarifado).

**Execuções (Python 3.12.3, numpy 2.5.5, pytest 9.2.0), 957 casos coletados:**

| Execução | Resultado |
|---|---|
| Dublê da rev. 1.3 contra a suíte nova | 253 falhas, todas nas 8 funções novas e na tabela 12.1 |
| Dublê atualizado para a rev. 1.4 (fora do repositório, SHA-256 `b19f96ca…cff8`) | 953 passaram, 4 pulados (dados), **nenhum XFAIL** |
| Sem modelo | 928 falharam com a mensagem de modelo ausente, 25 passaram, 4 pulados |
| Mutantes | 120/120 detectados (31 novos para o §12; 2 retirados por serem equivalentes, ver abaixo) |
| Variantes com a outra leitura de ambiguidades | 8/8 passam (A-01, A-03, A-07, A-12, A-13, A-14, A-15, `numpy.int64`) |
| pyflakes | limpo |

**Erro meu encontrado pelos mutantes:** eu tinha posto em `test_market_top_up` um comentário dizendo que `0,2·15` em float daria 3,0000000000000004, e um mutante com `math.ceil(0.2 * e)` para provar isso. O mutante sobreviveu: `0.2*15` dá exatamente 3.0 e `ceil(0,2·e)` coincide com `ceil(e/5)` para todo e de 0 a 2000 (verificado). O comentário saiu e o mutante foi retirado como equivalente, junto com "pagamento do dia 1 para idade 0 em qualquer categoria", também equivalente porque só a Bronze tem idade 0 (D02/D11).

**Revisão complementar desta rodada:** o zip do CCGS continua indisponível. Fiz a revisão nos eixos de `code-review`, só nos trechos alterados; o único achado foi o comentário falso acima.

