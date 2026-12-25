# SEC-020-A — Relatório de entrega: saves adulterados que travavam a carreira ou congelavam o aplicativo

Status: **aguardando auditoria (FEM-CCH)** | Alvo: v0.2.0 | Data: 25/12/2026
Branch: `dev/sec-020-a` | Base: `main` @ `553af24` | Executor: FEM-CCD (Claude Code)
Autorização: criador, 25/12/2026 | Trata: PEND-SEC020-01 a 05 (relatório SEC-020, [PR nº 167](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/167))
Contratos: [CONTRATOS-TECNICOS.md §12.1](../CONTRATOS-TECNICOS.md), [SALVAMENTOS.md §6](../SALVAMENTOS.md)

## 1. Resultado

**Os saves adulterados dos cinco achados graves são recusados ao abrir.** O slot aparece como corrompido e, se houver uma cópia anterior boa, ela é usada. O save de 5 KB que congelava a tela de saves por 26,6 s agora a ocupa por 3,2 s.

Regras de jogo, valores, formato e versões do save não mudam. Todos os saves de versões anteriores guardados nos testes continuam abrindo.

**Resta um custo, para decisão do criador:** um razão de 122 mil lançamentos, logo abaixo do teto, ainda leva cerca de 18 s para abrir (§5).

## 2. O que mudou

| Pendência | Correção | Onde |
| --- | --- | --- |
| 01 Listas e prazo sem limite | Teto de valores: 1.000.000 no estado e na prova, 100.000 em cada seção. A leitura para ao passar do teto | `snapshot_limits.gd`, chamado por `CareerSnapshot.validate` |
| 03 Contadores no máximo | Nenhum inteiro do save passa de ±10^13 | idem |
| 04 Valores enormes | O mesmo teto: US$ 100 bilhões por valor. A soma de tudo o que cabe num save, com cada valor no teto, ainda cabe no inteiro | idem |
| 02 Manutenção registrada duas vezes | Recusa `maintenanceFrom` com parcelas de manutenção já registradas | `facilities_module.gd` (`_validate_restored`) |
| 05 Hora já passada | O `calendar`, que conhece a hora, recusa o save em que um vencimento já passou | `calendar_module.gd` (`_validate_restored`) |

**Por que não só nos validadores das seções.** A 02 e a 05 dependem de duas seções ao mesmo tempo, e cada validador só vê a própria. Por isso o descritor de módulo ganhou uma chave opcional, `validateRestored`, chamada só ao abrir um save. Os tetos ficam na base e valem para todas as seções, inclusive as futuras.

**Os tetos não valem na sessão viva.** Se valessem, um save adulterado para ficar exatamente no teto travaria no primeiro turno, que é o defeito a corrigir. Um teste abre um save no teto e joga até 26/3.

**Achado durante a correção, com o mesmo sintoma da 02:** uma parcela de manutenção para uma instalação que ainda não existe trava o turno quando a obra em andamento cria essa instalação. Também passou a ser recusada.

## 3. Provas

`tests/integration/test_sec020_a_tampered_saves.gd`: 14 testes. Cada save adulterado passa pelo arquivo, com o hash refeito, e pela restauração de produção.

| Pendência | Casos |
| --- | --- |
| 01 | Empréstimo de 1.000.000 de meses; 10 mil obrigações; 10 mil ofertas; 130 mil lançamentos |
| 02 | `maintenanceFrom` de amanhã com parcelas; parcela de instalação futura |
| 03 | `confirmedSequence`, `nextEntitySequence` e `installment` no máximo |
| 04 | Caixa no máximo; total das obrigações no máximo; contrato de 9 × 10^18 |
| 05 | Os casos do relatório nos três módulos: transmissão, aviso, marco de insolvência, `maintenanceFrom` e obra |
| Válidos | Carreira nova e em andamento; 1.000 obrigações com 5.000 lançamentos; vencimento mais tarde no mesmo dia; carreira encerrada; valor exato de cada teto |

**Mutações:** 20 de 20 detectadas. A M17 (carreira encerrada recusada) escapou na primeira rodada; o teste ganhou um vencimento não processado no instante do fim.

| Mutação | Alvo |
| --- | --- |
| M01 a M10 | Tetos: retirados um a um, trocados, só no primeiro nível, sem negativos, fora da validação |
| M11 a M14 | Manutenção: cada condição retirada; recusa larga demais |
| M15 a M17 | Calendário: sem conferência; igualdade aceita; carreira encerrada recusada |
| M18 a M20 | Abertura sem conferência entre seções; troca entre culpa do save e do aplicativo |

**Testes antigos ajustados:**

| Teste | Mudança |
| --- | --- |
| `test_dev015_t07_saves`, parcela no maior inteiro | Continua recusada, agora por `integer_out_of_range` |
| `test_dev013_turns`, sequência esgotada | Nenhum save abre mais com a sequência no fim; o teste põe a sessão viva nesse estado |

## 4. Tempos

Nesta máquina, no Linux; nada foi medido em Android.

| Medida | Antes | Depois |
| --- | ---: | ---: |
| Tela de saves com o empréstimo de 1.000.000 de meses | 26,6 s | 3,2 s |
| Abrir o save normal de prova (mediana de 15) | 121 ms | 142 ms |
| Capturar o save normal (mediana de 15) | 9,8 ms | 10,6 ms |

Turnos e comandos não passam pelo código novo.

## 5. Limitações e pendências

- **PEND-SEC020A-01 — teto do razão.** O maior razão aceito (cerca de 125 mil lançamentos) demora: medi 17,7 s com 122 mil. Um teto menor reduziria o tempo, mas uma carreira longa de verdade que chegasse a ele não poderia mais ser salva. Preferi a folga. Decisão do criador: manter, ou definir quantas temporadas uma carreira pode ter e calcular o teto por isso.
- **Arquivo muito grande recusado tarde.** O leitor aceita até 4 milhões de valores antes de os tetos entrarem. Um arquivo de 8 KB com 3,9 milhões leva cerca de 6 s para ser recusado. O limite é do codec, fora do escopo.
- **Save adulterado logo abaixo de um teto:** abre e joga, mas deixa de poder ser salvo quando passar dele. Nenhuma carreira normal chega perto.
- **Módulos futuros:** uma seção que precise de mais de 100.000 valores tem de rever o teto na própria entrega.
- **PEND-SEC020-06 a 13** não foram tratadas. O teto também barra parte dos exemplos da 04, 09, 10 e 12 com números absurdos, mas os achados continuam abertos.

## 6. Revisão complementar

Nenhum arquivo do pacote CCGS foi lido: o zip não está disponível nesta sessão. A revisão própria seguiu os eixos `code-review`, `security-audit`, `godot-gdscript-specialist` e `perf-profile`:

- a ordem de restauração foi preservada: o que é futuro ou desconhecido sai como incompatível antes dos tetos;
- seção gerada ou convertida por este build não vira culpa do save, e a cópia é preservada;
- os tetos param de ler assim que são passados e não seguem recursão.
