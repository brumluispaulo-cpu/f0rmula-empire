# SIM-ECO-004-TESTES — relatório de entrega (FEM-CCD, Fase 1)

**Data:** 12/12/2026 (atualizado para a rev. 1.1, §7) · **Autorização:** criador, 11/12/2026 20:55 · **Status:** [E] experimento, sem efeito normativo de produção.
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
