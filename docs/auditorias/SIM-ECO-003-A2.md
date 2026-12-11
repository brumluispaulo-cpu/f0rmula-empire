# SIM-ECO-003-A2 — Auditoria técnica do simulador experimental

**FEM-CCD (Claude Code) · 11/12/2026 · auditoria estática e preparação, sem efeito normativo**

Autorização: Luis Paulo autorizou a preparação da SIM-ECO-003. Esta entrega cobre só auditoria e preparação. Não houve alteração de código, nova simulação, merge, PR ou APK. A correção das sete falhas herdadas aparece aqui apenas como plano (§4) e não foi executada.

## 0. Fontes e SHAs consultados

| Fonte | Ref / SHA |
| --- | --- |
| `main` (base da branch desta auditoria) | `1cff3aa8c739a1915582a625268d15b18a5e3f9a` |
| **Base experimental: PR #87 `sim/eco-001`** | **`1a751dfc0a14b995749fcebf92afc487c6447eac`** |
| #78 ORG-001 | `6275800dfbe614a3750b104c45f58d22d4daa90c` |
| #79 ORG-002 | `f0d644734a3c72daa58b0cd4a403145547c1b4d9` |
| #80 ORG-003 (AGENTS.md, CLAUDE.md, REGRAS-OBRIGATORIAS) | `a5b80e6629ac6ae19d40438653737258b17d2f3a` |
| #81 ORG-004 | `979dc19be777f69a0ac3aadd5fdd454998f0cd2c` |
| #82 ORG-005 | `75074e972c63ff4fbc1684ea802455e66dff477c` |
| #83 AUD-ORG-001 | `3aa45fa9641cbca62b0bfd25684368054783e804` |
| #88 SIM-ECO-002-A | `931b719388b6307d4d83797bb48e5312ed37656c` |
| #89 SIM-ECO-002-B | `e4fd501205a07f4115405cfe0e76043f60ce0da1` |
| #90 SIM-ECO-002-C | `68a7f10f4315f29b64d591772f88a39d69d87b59` |
| #91 SIM-ECO-002-E-R1 | `97f4c95ae1a686bdd6b0d6df51ba31390ddb1774` |
| #92 SIM-ECO-002-E (CCH) | `8b01381f670dc937591fa959490712e7e218af20` |
| #93 SIM-ECO-002-F | `54ba6757a07bf3f0a4acc95bb1b55adff3c66103` |
| #94 SIM-ECO-002-D | `8451fb993f295c1644c3f3b28cb175c0b9a441a2` |
| #95 SIM-ECO-002-G | `0e82803d179cedc0ffb9b306deff5839ba7d87df` |
| LAB-003 (`economic_balance`) | `9328941581733931ca81aec405ddf4cd8aab3588` |
| LAB-004 (`team_ai`) | `44e3d1979f0e8f107b47596d61b4ba8f9a1f318b` |

Arquivos auditados em `1a751df` (blob abreviado; SHA-256 quando fixado pelos experimentos):

| Arquivo | Blob | SHA-256 |
| --- | --- | --- |
| `tests/experiments/sim_eco_001/simulate.py` (1181 linhas) | `3d420f0b9fe4` | `0b17b9d9a0943c7f60e6e9e71b55215b1bf6d01a548d2bd1d869b7747ef6ddd5` |
| `tests/experiments/sim_eco_001/lab_data.json` | `278ae852422e` | `eef613aa5e2ebbcf33fbf0f4ba8b66fda2c0efcd897eba63a4631ed7a74d4375` |
| `tests/experiments/sim_eco_001/export_labs.gd` | `a55671901bb8` | `fd99444031aad574b9a3f7caf46ee9a25c402a81a7795b4426832a6c084ea932` |
| `tests/experiments/sim_eco_001/reproduce_labs.sh` | `3e677dde8b75` | — |
| `tests/experiments/sim_eco_001/test_simulate.py` | `a1bf929758b9` | — |
| `tests/experiments/sim_eco_001/METODOLOGIA.md` / `RELATORIO.md` | `3083e5eba3d3` / `aad1f1a049df` | — |
| `tests/experiments/sim_eco_001/results/regressao.log` | `ac382ec2515e` | — |
| `tests/experiments/sim_eco_001/results/tables/trajetorias_por_perfil.csv` | `895d6d3a56b4` | — |
| `tools/dependency_checker.gd` | `78f8692b643b` | — |
| Os 7 testes afetados (§3.10) | ver §3.10 | — |

CI consultada: PR #87, job [149722352479](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/actions/runs/48707524215/job/149722352479) em `1a751df`: `smoke` **falhou**, com 424 testes, 417 aprovados e 7 falhos. Os comentários de CI nos PRs #88, #89 e #92 relatam as mesmas 7 falhas, e o corpo do #95 também. Não há parecer de auditoria do ChatGPT registrado nos PRs #87–95 até o momento desta consulta (nenhum review e nenhum comentário além dos relatórios de CI do executor).

**Dependência estrutural.** Todos os experimentos #88–95 importam `../sim_eco_001/simulate.py` sem editá-lo. #89, #90, #91, #92, #93 e #94 fixam o SHA-256 `0b17b9d9…` do simulador, e #95 fixa também `lab_data.json` (`eef613aa…`) (`run_g.py:19`). Os PRs #88–95 têm base `sim/eco-001`, então herdam `export_labs.gd`. Qualquer achado abaixo vale para toda a família.

Método: leitura linha a linha de `simulate.py`, rastreamento de cada variável de estado até as suas leituras, e cálculos analíticos (esperanças e limites) sobre as fórmulas. Nenhuma simulação foi executada. As verificações auxiliares, todas reproduzíveis, foram: distribuição de políticas e portes pelo mapeamento de índices, demonstração de `np.lexsort` com três equipes sintéticas, e agregação da tabela publicada `trajetorias_por_perfil.csv`. O Godot não está disponível neste ambiente. As falhas de CI vêm dos logs publicados.

Notação: `Lnnn` = linha de `simulate.py` em `1a751df`.

## 1. Resumo executivo

| ID | Sev. | Área | Achado |
| --- | --- | --- | --- |
| A2-F01 | **Crítica** | Escore / fadiga | A fadiga de piloto cresce sem limite (+1,5 por GP disputado) e nunca zera, nem entre temporadas. A penalidade é −0,09·fadiga. Isso premia esportivamente quem é bloqueado, ou seja, as equipes insolventes. |
| A2-F02 | **Crítica** | Habilidade | `staff_skill` não tem teto nem depreciação e entra no desgaste e no ganho tecnológico de forma ilimitada. |
| A2-F03 | Alta | Mercado | Contratar piloto **soma** habilidade ao titular e o rejuvenesce. O talento é criado do nada, e não existe oferta nem saída. |
| A2-F04 | Alta | Mercado | O escore do lance usa `salary_pct` sem custo. Conservadora nunca vence ineficiente na mesma vaga (136 < 140). |
| A2-F05 | Alta | Envelhecimento | Só pilotos envelhecem. Funcionários e mecânicos não envelhecem, não saem e não são substituídos, e mecânicos convergem para 100. |
| A2-F06 | Alta | Perfis | "Ineficiente" é sintético (não existe no LAB-004). Ganha o mercado, o marketing máximo (reputação ×2 / ×0,5) e o treino máximo. A ineficiência real se resume a ×0,37 no retorno de P&D e −2 de ritmo. |
| A2-F07 | Alta | Promoção | O promovido é escolhido primeiro pelo **acesso acumulado**, não pela posição. O acesso não decai. O rebaixamento só acontece como contrapartida de uma promoção. |
| A2-F08 | Alta | Jogador × IA | O marcador de encerramento não tem nenhum efeito: a equipe continua competindo, e a IA não tem marcador equivalente. O "jogador" é sempre a equipe 0 (pequena, conservadora, Bronze) e vence os desempates. |
| A2-F09 | Média | Escore | O desempate por índice favorece a equipe 0. Na configuração principal, uma equipe sem pontos pode ser "campeã" e receber 25 de acesso. |
| A2-F10 | Média | Reputação | A reputação não decai, satura em 100 e tem o multiplicador de marketing aplicado também a promoção, expiração e investidor. |
| A2-F11 | Média | Confiabilidade | Os acidentes independem de piloto, fadiga e mecânicos. A falha mecânica depende do pior componente e de no máximo 2 reparos (75/70/65). |
| A2-F12 | Baixa | RNG | Colunas aleatórias reutilizadas para eventos distintos criam correlações espúrias. |
| A2-F13 | Baixa | Higiene | Variável morta. `tech` passa de 70 dentro da temporada. `reached_silver/gold` só conta promoção. |
| A2-F14 | Alta (processo) | Sete falhas | `export_labs.gd` faz `preload` de 4 scripts ausentes da árvore, o que gera 7 falhas na CI. O `regressao.log` do #87 (424/424) não corresponde à árvore publicada. |

## 2. Mapa de estado (variáveis, inicialização, escrita e leitura)

| Variável | Inicialização | Escritas | Leituras | Limite |
| --- | --- | --- | --- | --- |
| `driver_skill[n,2]` | L230: `U·12+36` → 36–48 | L608 (aposentadoria → 35–53), L639 (+0,7–2,7 vaga 0), L700 (+0,7 vaga 1), L1049 (declínio ≥33 anos) | L977 (`·0,42`) | L1050 `clip(20,82)`, só no fechamento |
| `driver_age[n,2]` | L231: 21–35 | L607 (18–25), L640 (22–28, vaga 0), L1048 (+1/ano) | L606, L618, L1049 | nenhum |
| `driver_fatigue[n,2]` | L232: 0 | L971 | L977 (`·0,09`) | **nenhum** |
| `staff_skill[n]` | L229: `U·9+30` → 30–39 | L643 (+0,7–2,7), L679/L680 (±1,6), L1097 (×0,8) | L661, L664, L769, L946 | **nenhum** |
| `mechanics[n,4]` | L233: 40–60 | L646 (+0,28–1,08), L786 (treino) | L968 (média) | L786 `min(100)` |
| `tech[n]` | L237: 3/6/9 | L386 (×0,58 a cada 5 anos), L526, L769, L772, L1051 (×0,94), L1098 (×0,8) | L941, L974 | L1051 `clip(0,70)`, só no fechamento |
| `rep[n]` | L236: 10 | L278–280 (via `reputation`) | L399, L402, L410, L425, L427, L550, L614, L672 | `clip(0,100)` |
| `access[n]` | 0 | L1047 (+25/15/5) | L707, L1062, L1082 | nenhum; zera só na troca de categoria (L1093) |
| `game_over`, `financial_drop` | False | L312, L313, L1105 | L1073; saída L1144 | aderente (sticky) |
| `youth_total/age` | 0/16 | L752, L1052, L650–651 | L648, L691 | — |

## 3. Achados por tema

### 3.1 Mercado de talentos (`recruit` L599–653, `staff_market` L655–680, `academy_market` L682–701)

**Fórmulas.**
- Janelas: meses 0, 3, 6 e 9 (L609). Cada equipe sorteia **um** candidato entre 6 vagas: `candidate=(rnd[:,0]*6)` (L612). As vagas 0–1 são de piloto, as 2–3 de funcionário (`sport_hiring`, dentro do teto) e as 4–5 de outros (mecânicos).
- Interesse: `late_since<0 & cash>reserve & rnd<0,36` (L615). Usa `cash`, não `cash−arrears`, ao contrário das outras verificações.
- Escore: `score = salary_pct + 6·staff_years + 0,2·rep + 10·U` (L614). O vencedor é o `argmax` do mundo por vaga (L628–631), com no máximo um por vaga e janela.
- Custo: `optional_hire = 350.000` indexado (L620), mais a rescisão. Para piloto, `fee_driver` só é cobrada se o titular da vaga 0 tiver mais de 33 anos (L618). Para funcionário, `fee_staff = 25% · salário-banda-5 · meses restantes` (L619).
- Efeito: vaga 0 → `driver_skill[:,0] += gain` e idade nova de 22–28 (L639–640). Vaga 2–3 → `staff_skill += gain` (L643). Vaga 4–5 → `mechanics += 0,4·gain` (L646). `gain = 0,7 + 2·U` (L616).
- Transferência entre empregadores (mês 6): no máximo uma por mundo, ±1,6 de `staff_skill` (L655–680). É o **único** fluxo que conserva talento.
- Academia: o comprador ganha +0,7 na vaga 1 (L700). O preço é 150% do investido (L691).

**Problemas.**
1. **A2-F03, talento sem conservação.** O candidato não vem de um conjunto finito e nenhuma equipe perde o profissional, salvo em `staff_market`. A soma de habilidade do mundo cresce sem limite.
2. **A2-F03, o contratado não substitui o titular.** A vaga 0 recebe o incremento sobre a habilidade atual e uma idade nova. Um piloto de 82 de habilidade "rejuvenesce" a cada contratação e adia o declínio, que começa aos 33 anos (L1049). Contratar piloto não altera `driver_salary` (definido só em L604, na renovação). A vaga 1 nunca é contratada pelo mercado, só recebe +0,7 da academia.
3. **A2-F04, lance sem custo e com resultado determinado.** `salary_pct` (100/110/130/140) não entra em nenhuma despesa: ocorre só em L33 e L613–614. Limites: conservadora tem máximo de 100+6·1+0,2·100+10 = **136**, e ineficiente tem mínimo de 140+6·1 = **146**. A conservadora **nunca** vence uma ineficiente que dispute a mesma vaga, e o ruído (0–10) é menor que as diferenças entre políticas (10–40).
4. A competição depende de quantas equipes sortearam a mesma vaga (≈ 42·0,36/6 ≈ 2,5 ofertas por vaga e janela). Quem vence é quase sempre a política de maior `salary_pct`, o que concentra talento nas políticas agressiva e ineficiente.

### 3.2 Acumulação de habilidade (pilotos, funcionários, mecânicos)

- **Pilotos.** Ganham +0,7–2,7 por vitória na vaga 0. As perdas são só pela idade: −0,18 a −0,54 por ano a partir dos 33 (L1049). O teto de 82 só se aplica no fechamento (L1050). Contribuição ao ritmo: 0,42 × (20–82) = **8,4–34,4 pontos**.
- **Funcionários (A2-F02).** Não há `clip` em nenhum ponto (ver a tabela do §2). Entradas: até 2 vitórias por mundo e janela (vagas 2 e 3), ou seja, até 8 por mundo e ano, além de +1,6 por transferência. Saídas: −1,6 numa venda e ×0,8 na troca de categoria. Leituras sem limite:
  - Desgaste: `wear = 100/(LIFE·(0,92+staff/610))` (L946). Com `staff` = 35 o fator é 0,977. Com 200 é 1,248, ou seja, −22% de desgaste. Não há saturação.
  - P&D: `tech += 1,2 + staff/100` por projeto (L769). Com `staff` = 200 o ganho é 3,2, contra 1,55 com 35.
  - O mercado de funcionários seleciona o vendedor por `argmax(staff_skill)` (L664). O efeito realimenta a si mesmo.
- **Mecânicos.** O treino soma `sessões·(0,5–1)·0,13` por mês (L786). A ineficiente e a agressiva fazem 4 sessões, o que dá ≈ +0,26–0,52 por mês. Não há depreciação, então todas as equipes que treinam convergem para 100. Bônus de pit: `(média−50)·0,045` (L968), no intervalo −0,45 a +2,25. **A2-F05**: o atributo deixa de diferenciar as equipes no longo prazo.
- `tech` passa de 70 durante a temporada, porque o `clip` só ocorre em L1051 (A2-F13).

### 3.3 Envelhecimento e substituição

- Pilotos: +1 ano por temporada (L1048). Aposentadoria só no mês 0, para idade ≥ 35, com probabilidade `min(0,85;(idade−34)·0,11)` (L606). O substituto recebe 18–25 anos e habilidade 35–53 (L607–608). A fadiga **não** é zerada na troca de piloto (L971). Não há idade máxima.
- O mercado redefine a idade da vaga 0 (L640). Com contratações frequentes, a vaga 0 nunca chega aos 33 e **nunca sofre declínio** (A2-F03).
- Funcionários, mecânicos e outros: não têm idade, aposentadoria, saída voluntária nem fim de contrato que remova a habilidade (A2-F05). `staff_years` mexe só na folha e no escore do lance.
- Academia: um aluno representativo por equipe. A idade avança só com investimento (L1052), e aos 24 anos o aluno é vendido ou descartado (L648–651). O jovem nunca entra na própria equipe.
- Variável morta: `self.drivers_age_now = rnd[:,15]` (L753) não é lida em lugar nenhum (A2-F13).

### 3.4 Escore esportivo (`gp` L912–1017, `close` L1019–1056)

Ritmo por carro (L974–977):

```
pace = aptidão[−1,6; 11,6] + tech[0; 70+] + pit[−0,45; 2,25] + 12·potência/limite[≈10,4; 12,4]
     − 2·[ineficiente] − 16·[fraco, só cenário] + 8·consumo[0; 0,32]
     + 0,42·driver_skill[8,4; 34,4] − 0,09·fatigue[0; ∞) − 0,8·perda_componentes
classificação: pace + 35·U − 130·[cota]                          (L978)
corrida:       pace + 51·U − 0,25·grid − 43·[incidente/quebra]     (L984)
```

- **A2-F01 (crítica), fadiga ilimitada.** `fatigue ← max(0, fatigue−4) + corre·(3+5·U)` (L971). Com fadiga ≥ 4, E[Δ] = −4 + 5,5 = **+1,5 por GP disputado**. Num GP bloqueado, a fadiga cai 4. Não há reinício anual, nem na troca de piloto, nem na troca de categoria. Em ordem de grandeza: uma equipe que corre os 24 GPs acumula ≈ 36 por ano. No ano 30 a fadiga é ≈ 1.080, o que significa −97 de ritmo. Uma equipe do Bronze que perde 21 de 24 GPs (mediana do ano 30 no RELATORIO do #87) fica perto de 0. Ao voltar a correr, ela larga com cerca de +97 pontos de vantagem, mais que a soma do ruído máximo (35 + 51) e da faixa do piloto (26). Mesmo entre equipes que correm tudo, o desvio-padrão da fadiga cresce como 1,44·√N. Em 2.400 GPs isso dá ≈ 71 de fadiga, ou 6,4 de ritmo. **Isso compromete as conclusões esportivas de longo prazo de #87–95** (concentração, HHI, campeãs recorrentes, chegada à Gold), e esse impacto precisa ser medido.
- O componente comum da potência é quase constante: o limite de 500/800/1150 nunca é atingido, porque `tech` ≤ 70 (L940–943). A variação fica em ≈ 1 ponto, e o fornecedor de combustível pesa pouco.
- Em pontos acumulados, o fator dominante é o estoque (`tech` + piloto + fadiga), não o ruído. Isso favorece a concentração.
- Classificação anual: `points·10⁴ + vitórias·100 − GPs bloqueados` (L1021). A posição no GP usa `points·1000 + Σ(100−posição)` (L999).
- **A2-F09, desempate.** `ranks` usa `argsort(kind="stable")` (L148–151), então o empate é decidido pelo menor índice. No fechamento, equipes com 0 pontos e o mesmo número de bloqueios empatam, e a equipe 0 (o marcador de jogador) fica à frente. Com `sporting_floor=False` (principal), `champion=(position==1)`, mesmo sem pontos (L1024), e o 1º sem pontos recebe 25 de acesso (L1046–1047). A METODOLOGIA reconhece o critério ("ID estável"), mas não o viés a favor da equipe 0.

### 3.5 Engenharia, desgaste e confiabilidade

- Desgaste por sessão: `distância{115,35,305} · 100/(LIFE·(0,92+staff/610)) · cfg.wear · (1+FUEL_WEAR) · (0,93 se chuva)` (L944–948, L952, L957, L981). Com staff de 35 e vida 1.500 (freio), são ≈ 31 pontos por GP, ou troca a cada ~3 GPs. A dependência ilimitada de `staff_skill` foi tratada em A2-F02.
- Substituição: o limiar de condição por política é 13/18/22/24 (L843). A troca usa sobressalente, com limite de transporte de `10+5·log` (L846). Depois vem o reparo de peças elegíveis (no máximo 2, recuperando 30–50%, L855–861) e, por fim, a fabricação ou compra (L864).
- Confiabilidade: `75 − 5·reparos`, com mínimo entre os componentes (L895), portanto apenas 75/70/65. Falha: `0,009 + max(0,48−pior_condição)/1800 + (75−conf)·0,0006`, multiplicado por {0,8; 0,6; 1,5} na sessão (L896–897). A contribuição da confiabilidade é no máximo +0,006. O fator dominante é a **pior** condição entre 13–15 peças.
- **A2-F11.** Acidente: `U < {0,024; 0,016; 0,052}·crash·(1+0,65·chuva)` (L892). Não depende de `driver_skill`, fadiga, mecânicos, posição nem política. Severidade: 35–100, com ×1,25 em falhas (L905).
- Emergência: uma por GP, com custo 2× o externo e sem motor nem câmbio (L867–886).
- Cotas: a penalidade de −130 na classificação (L978) depende de `used_quota`, que zera a cada temporada (L346).
- Engenharia: `tech += projeto·(1,2+staff/100)·retorno·(0,37 se ineficiente)` (L769). Teste: +0,35 (L772). Pré-temporada: +0,5 (L526). Mudança de regulamento a cada 5 anos: ×0,58 (L386). Decaimento anual: ×0,94 (L1051).

### 3.6 Reputação e contratação

- Ganhos e perdas (L278–280): vitória +0,5 ou pódio +0,2 por GP (L1015), meta do investidor +4/+2/−3 (L1039), título +5 (L1040), promoção +5 e rebaixamento −5 (L1099), expiração de 90 dias −10 (L311).
- Multiplicador de marketing (`POS_REP`/`NEG_REP`, L41–42). Ele vale para **todas** as variações, inclusive promoção, título e expiração, e não só para eventos comerciais. Marketing nível 5 (agressiva e ineficiente, L338) dobra os ganhos e reduz as perdas à metade. Durante atraso, o nível vai a 1 (L342).
- **A2-F10.** Não há decaimento. As vencedoras de longo prazo saturam em 100, e a diferenciação se perde no topo. Usos de `rep`: interesse do investidor (limiares 30/50, L399), renovação (L402), aporte ×(0,75+0,005·rep) (L410), patrocínio (L425, L427), crédito (rep ≥ 5, L550), lance (0,2·rep, L614) e mercado de funcionários (L672). A reputação só entra no lance com peso 0,2, menor que `salary_pct`.

### 3.7 Perfis administrativos e o perfil ineficiente

Mapeamento: `policy = (team//3) % 4` e `size = team % 3` (L225–226). Por categoria, no início:

| Categoria | Cons. | Equil. | Agress. | Inef. | Portes P/I/G |
| --- | --- | --- | --- | --- | --- |
| Bronze (16) | 6 | 4 | 3 | 3 | 6/5/5 |
| Silver (14) | 3 | 5 | 3 | 3 | 4/5/5 |
| Gold (12) | 3 | 3 | 3 | 3 | 4/4/4 |

As amostras são desbalanceadas no Bronze e no Silver. As comparações entre perfis devem ser ponderadas.

**A2-F06.** As políticas 0–2 vêm do LAB-004 (`lab_data.json → profiles`). A **ineficiente não existe no LAB-004**: é um dicionário literal em L32–33 (`salary_pct 140`, `years 3`, `reserve_months 1`). Inventário de todos os pontos em que a política 3 é parametrizada:

| Linha | Parâmetro | Ineficiente | Efeito |
| --- | --- | --- | --- |
| L338 | marketing | nível 5 (= agressiva) | reputação ×2 nos ganhos e ×0,5 nas perdas → **vantagem** |
| L339 / L340 | logística / combustível | 5 / 5 | +1,75% de potência, +0,32 de ritmo, +6% de desgaste |
| L397 | perfil do investidor | 2 (+porte) | aporte menor que o da agressiva |
| L412 / L548 / L605 | prazo do investidor / crédito / contrato | 2 / 36 meses / 3 anos | — |
| L602–604 | banda salarial / piloto | 3 / US$ 150 mil | folha alta (custo real) |
| L613 | `salary_pct` | 140 | **vence o mercado sem custo** |
| L709–729 | instalações | alvo 5, taxa 0,63 | gasto elevado |
| L768 | probabilidade de projeto | 0,67 | gasto elevado |
| **L769** | retorno de P&D | **×0,37** | **ineficiência principal** |
| L782–786 | treino | 4 sessões × 4 h | custo máximo, **mecânicos melhores** |
| L819–820 / L843 | pneus / troca de peça | mais jogos / limiar 24 | gasto elevado |
| **L973** | ritmo | **−2** | ineficiência direta |

Conclusão: o perfil mistura "gastador" com "ineficiente". Ele recebe vantagens estruturais que não pagam o custo correspondente (mercado, reputação, mecânicos). A ineficiência administrativa propriamente dita, como decisões erradas, atrasos, desperdício ou má alocação, não é modelada. Os resultados publicados mostram desempenho esportivo fraco: chegada à Gold aos 100 anos, para quem parte do Bronze, de 0,8% contra 49,7–74,3% das outras políticas (agregação de `trajetorias_por_perfil.csv`). O motor desse resultado é o ×0,37 sobre a P&D, um único parâmetro. Não é a ineficiência administrativa.

### 3.8 Promoção e rebaixamento (`transitions` L1058–1105)

- Acesso: +25/15/5 para 1º/2º/3º (L1046–1047), sem decaimento. Só zera na troca de categoria (L1093).
- Aptidão: `posição ≤ 3 & acesso ≥ 50 & tier < 2` (L1062), mais as instalações mínimas do destino (L1066) e caixa livre ≥ US$ 5 mi / 15 mi reais, descontado o maior entre empréstimo sacado e dívida (L1061, L1065, L1067).
- **A2-F07, ordem de escolha.** `np.lexsort((team, −points, position, −access))` usa a **última** chave como primária. Por isso a promovida é a equipe de **maior acesso acumulado**, e a posição só desempata. Demonstração com três equipes aptas: posições 1/2/3, pontos 100/60/30, acesso 60/75/55 → `np.lexsort(...)[0] = 1`. Promove-se a 2ª colocada, não a campeã. A METODOLOGIA ("Top 3") não declara esse critério.
- Rebaixamento: `lexsort((team, −position, ~min_down))` (L1083), com prioridade às equipes em atraso ou `financial_drop`, seguidas da pior posição. **Só ocorre se houver promoção na mesma fronteira** (L1080). Sem uma equipe apta abaixo, a última da categoria superior permanece. Não há rebaixamento esportivo autônomo, o que sustenta a estagnação e a concentração (HHI 0,247 → 0,562 em #95).
- Uma troca por fronteira e por mundo. A fronteira Silver→Gold é processada antes da Bronze→Silver (L1077).
- Efeitos da troca: acesso, tempo de casa, investidor e patrocínios zerados sem rescisão (L1093–1096), `staff_skill` ×0,8, `tech` ×0,8, peças vendidas e pneus zerados. **Preservados**: `driver_skill`, `mechanics`, fadiga, dívida e reputação ±5·multiplicador.
- `reached_silver/gold` (`ever_both`, L1089) só registra promoções. As equipes que já começam no Silver ou no Gold ficam com `False`, e as análises precisam usar `starting_tier`.

### 3.9 Assimetria entre o marcador do jogador e a continuidade da IA

- O marcador é sempre a equipe 0 (L227): porte pequeno, política conservadora, Bronze (verificado pelo mapeamento do §3.7). A coorte "jogador" tem 1 equipe por mundo e um único perfil, e os resultados não se generalizam.
- Marcador: `game_over |= expirou(≥90 dias) & jogador & Bronze` e `financial_drop |= … & tier>0` (L312–313).
- **A2-F08.** `game_over` **não é lido** por nenhuma regra. A equipe continua competindo, recebendo receitas, contratando e influenciando os adversários por 100 anos. O teste `test_player_ai_same_rules_for_matching_inputs` (`test_simulate.py:148`) confirma que as saídas são idênticas sem o marcador. Toda métrica do jogador depois do marcador é contrafactual, e os dados brutos não trazem a data nem a temporada em que o marcador foi acionado (só o booleano aderente `game_over_proxy`).
- A IA não tem marcador, saída nem substituição. Uma equipe da IA insolvente permanece indefinidamente, sofrendo só −10 de reputação, o bloqueio de GPs e a prioridade no rebaixamento. A comparação entre "84,4% do jogador acionaram o marcador" e as taxas de insolvência da IA mede eventos diferentes.
- `financial_drop` só define a prioridade de saída **se** houver promoção na fronteira (L1073, L1083). Sem substituta, um jogador insolvente no Silver ou no Gold permanece, o que a METODOLOGIA reconhece como lacuna.
- O jogador vence os desempates por índice (A2-F09), e a fadiga premia o bloqueio (A2-F01), o que afeta justamente a coorte pequena do Bronze em crise.

### 3.10 Sete falhas herdadas de `export_labs.gd`

**Causa única.** `tests/experiments/sim_eco_001/export_labs.gd`, linhas 3–6:

```
const Inputs = preload("res://tests/experiments/economic_balance/economic_inputs.gd")
const Rules  = preload("res://tests/experiments/economic_balance/economic_rules.gd")
const AI     = preload("res://tests/experiments/team_ai/inputs.gd")
const Policy = preload("res://tests/experiments/team_ai/policy.gd")
```

Esses quatro arquivos existem só nos commits dos LABs (`9328941`, `44e3d19`) e não estão na árvore de `1a751df` (`export_labs.gd` é o único `.gd` sob `tests/experiments`). O `reproduce_labs.sh` copia o exportador para uma caixa de areia **com** os LABs extraídos, e por isso funciona lá. No repositório, `tools/dependency_checker.gd` varre `res://tests` (`SCAN_ROOTS`, L7–11). Em L155–160, toda referência `.gd`/`.tscn` ausente de `sources` vira a violação `"referência inexistente"`. A camada `tests` aceita qualquer dependência (L26), mas a verificação de existência vem antes e se aplica a todas as camadas.

**Os 7 testes** (todos fazem `assert Checker.check(Checker.collect_project_sources()) == []`):

| Teste | Linha da asserção | Blob |
| --- | --- | --- |
| `tests/integration/test_dev003_t10_scope.gd::test_ui_dependencies_and_purity` | 31–32 | `3d5d95834dce` |
| `tests/integration/test_dev004_t10_scope_export.gd::test_layers_and_dependencies` | 23–24 | `038ec155c968` |
| `tests/integration/test_dev006_t08_architecture.gd::test_checker_and_layers` | 27–28 | `844c912dd32c` |
| `tests/integration/test_dev007_t09_architecture.gd::test_layers_and_new_screens` | 29–30 | `a836ff4a9c36` |
| `tests/integration/test_dev008_t05_t07_policy_determinism.gd::test_t07_paths_isolation_and_architecture` | 104–118 | `0be19f4e63b7` |
| `tests/unit/test_dev005_t10_r05.gd::test_old_rules_preserved_and_project_clean` | 63 | `d4a42e726c5f` |
| `tests/unit/test_t02_dependencies.gd::test_project_has_no_violations` | 10–13 | `de4314e8f07b` |

**Evidência.** CI do #87, job 149722352479: `RESUMO: 72 arquivos, 424 testes, 417 aprovados, 7 falhos`. As mensagens de cada teste listam as 4 referências inexistentes. O mesmo quadro aparece em #88 (run 48710499422), #89 (job 149734580515), #92 (run 48716810446) e nos `regressao.log`/`godot.log` locais de #89–95.

**Inconsistência de evidência.** `results/regressao.log` do #87 registra `424 aprovados, 0 falhos`, mas foi gerado num ambiente em que `export_labs.gd` não estava sob `res://tests`. Ele não representa a árvore publicada em `1a751df`, enquanto o corpo do #87 cita "424 da regressão" como evidência. Isso deve constar no parecer, sem reescrever o log histórico.

## 4. Plano de correção isolada das sete falhas (não executado)

**ID proposto: SIM-ECO-001-FIX-01.** O objetivo é zerar as violações do verificador sem alterar o comportamento do simulador nem os artefatos fixados.

**Alternativas avaliadas:**

| Opção | Descrição | Avaliação |
| --- | --- | --- |
| **A (recomendada)** | Renomear `export_labs.gd` para uma extensão não varrida (ex.: `export_labs.gd.txt`), conteúdo byte a byte idêntico. Ajustar a linha `cp` de `reproduce_labs.sh` para copiar `export_labs.gd.txt` como `$sandbox/tests/experiments/export_labs.gd` | Mínima. O verificador só coleta `.gd`/`.tscn` (L81). Não toca em produção, nas ferramentas nem nos testes. O `simulate.py` e o `lab_data.json` ficam intactos, e os pins de #89–95 continuam válidos |
| B | Trazer os 4 scripts dos LABs para dentro da pasta e reapontar os `preload` | Integra código dos LABs ao repositório (AGENTS §3: "LABs não integrados por padrão"). Arrasta dependências transitivas (`core/contracts/result.gd`, `core/domain/values/money.gd`, `int64.gd`, `persistence/catalogs/catalog_file_reader.gd`) e expõe os LABs às regras de camada. Rejeitada |
| C | Remover o exportador do repositório e fazer o `reproduce_labs.sh` obtê-lo do histórico (`git show 792c729:…`) | Viável, mas a reprodução passa a depender do histórico git. Fica como segunda opção |
| D | `.gdignore` na pasta | O verificador usa `DirAccess` e não respeita `.gdignore`, então exigiria mudar `tools/dependency_checker.gd`, que é compartilhado com a produção. Fora de escopo. Rejeitada |
| E | Montar o caminho em tempo de execução para escapar do verificador | Burla do controle. Proibida (AGENTS §5.4) |

**Passos (opção A):**
1. Branch exclusiva a partir de `sim/eco-001@1a751df` (ex.: `fix/sim-eco-001-export-labs`), com PR em rascunho e base `sim/eco-001`. Sem tocar na `main`.
2. `git mv tests/experiments/sim_eco_001/export_labs.gd tests/experiments/sim_eco_001/export_labs.gd.txt`. O conteúdo não muda, e o SHA-256 continua `fd994440…`.
3. Em `reproduce_labs.sh`, trocar somente `cp export_labs.gd …` por `cp export_labs.gd.txt "$sandbox/tests/experiments/export_labs.gd"`. Atualizar a menção na METODOLOGIA, se houver, e acrescentar uma nota datada ao relatório do #87 sobre o `regressao.log`.
4. Verificações de aceite:
   - `simulate.py` com SHA-256 `0b17b9d9…` e `lab_data.json` com `eef613aa…`, inalterados.
   - Regressão Godot 4.7.2 `tools/run_tests.sh`: **424/424**, 0 violações do `dependency_checker`.
   - `reproduce_labs.sh` (Godot 4.7.2 e acesso ao repositório): `cmp lab_data.json` sem diferença, e LAB-003 11/11 e LAB-004 8/8.
   - `python -m unittest test_simulate`: 14/14 (sem nova simulação longa).
   - CI verde no SHA final.
   - `git diff --stat` limitado aos 2 arquivos, mais documentação.
5. Propagação: #88–95 apontam para `sim/eco-001`, mas os HEADs das branches deles contêm o arquivo antigo. Depois da correção aprovada e integrada em `sim/eco-001`, cada branch precisa de um merge de `sim/eco-001` (sem rebase nem force-push), feito pelo respectivo executor ou com autorização, e de uma CI nova em cada HEAD. Os pins de SHA dos experimentos não mudam.
6. Reversão: um `git revert` do commit único.
7. Não fazer: alterar `tools/dependency_checker.gd`, os 7 testes, a CI, o `simulate.py` ou o `lab_data.json`. Não regenerar resultados.

Autorizações necessárias: início da correção, merge em `sim/eco-001` e propagação para os PRs #88–95.

## 5. Informações adicionais a exportar nos próximos experimentos

Hoje a saída (L1130–1146) não traz o estado de pessoas, a decomposição do ritmo nem a cronologia dos marcadores. Sugestão por equipe e temporada, salvo indicação:

| Grupo | Campos | Justificativa |
| --- | --- | --- |
| Pilotos | `driver_skill_0/1`, `driver_age_0/1`, `driver_fatigue_0/1` (fim do ano e máximo), `driver_salary`, aposentadorias por vaga | Medir A2-F01, F03 e F05 |
| Funcionários / mecânicos | `staff_skill`, `mechanics_mean` (e os 4 atributos), `salary_band`, `staff_years`, sessões de treino | Medir A2-F02 e F05 |
| Mercado (log de eventos por mundo, janela e vaga) | ofertantes, vencedor, escore e os seus componentes (`salary_pct`, anos, rep, ruído), ganho, taxa, transferências de funcionários (vendedor e comprador), academia | Medir A2-F03 e F04 e a concentração de talento |
| Decomposição do ritmo (média anual por carro) | aptidão, tech, pit, potência, eficiência, consumo, `0,42·skill`, `0,09·fadiga`, perda de componentes, ruído realizado | Atribuir os resultados esportivos aos fatores |
| Resultados | largadas, classificadas, abandonos por causa (acidente, falha, falha tardia, cota), posição média de grid e chegada, pole, vitórias por piloto | Separar a confiabilidade do ritmo |
| Engenharia | condição média e mínima, reparos por unidade, confiabilidade mínima, `tech` antes e depois do decaimento e do clip, projetos, testes | Medir A2-F11 e F13 |
| Reputação | variação por fonte (GP, investidor, título, troca, expiração) e multiplicador aplicado | Medir A2-F10 |
| Promoção | chaves de ordenação (acesso, posição, pontos), aptas por fronteira, motivo da escolha, `min_down`, trocas ocorridas e não ocorridas | Medir A2-F07 |
| Marcadores | dia e temporada do primeiro `game_over`/`financial_drop`, categoria nesse momento, flag `pos_marcador`, episódios de 90 dias da IA com a mesma régua | Censurar as métricas do jogador (A2-F08) |
| Empates | quantidade de empates resolvidos por índice no fechamento e se a equipe 0 se beneficiou | Medir A2-F09 |
| Proveniência | SHA-256 do simulador e do `lab_data.json`, config serializada, sementes, versão de Python/NumPy no cabeçalho ou manifesto | Rastreabilidade |

## 6. Riscos

1. **R1 (alto).** As conclusões esportivas de longo prazo de #87–95 (concentração, campeãs recorrentes, chegada à Gold, efeito das estratégias sobre a participação) podem ser artefatos de A2-F01, F02 e F07. As conclusões puramente financeiras do primeiro ano são menos afetadas, mas o feedback esportivo → receita contamina os horizontes longos.
2. **R2.** Os pins de SHA-256 nos experimentos #89–95 impedem que qualquer correção em `simulate.py` seja usada por eles sem nova versão. A SIM-ECO-003 deve ter simulador próprio versionado (ex.: `sim_eco_003/simulate.py` derivado), e não editar o comum.
3. **R3.** As comparações entre perfis estão desbalanceadas (§3.7), e a coorte "jogador" é um perfil único.
4. **R4.** O `regressao.log` do #87 é uma evidência que não corresponde à árvore publicada (§3.10).
5. **R5.** As correlações de RNG (A2-F12) são pequenas, mas não auditáveis sem exportar as sementes por canal.
6. **R6.** O CCGS 1.3.0 (REF-001) não está disponível nesta sessão (§8), e o Godot também não, então não houve execução local.

## 7. Recomendações (para decisão do criador; nenhuma aplicada)

| ID | Recomendação | Achados |
| --- | --- | --- |
| SIM3-A2-P01 | Executar SIM-ECO-001-FIX-01 (§4) antes de qualquer novo PR experimental | F14 |
| SIM3-A2-P02 | Fadiga com recuperação entre GPs e reinício anual, ou limite superior. Teste de oráculo: fadiga estacionária e limitada | F01 |
| SIM3-A2-P03 | Habilidades com teto e depreciação. Contratação **substitui** o titular, a partir de um conjunto finito de candidatos com habilidade própria e saída do empregador anterior | F02, F03, F05 |
| SIM3-A2-P04 | Lance com custo salarial real (`salary_pct` aplicado à folha do contratado) | F04 |
| SIM3-A2-P05 | Redefinir "ineficiente" como perfil de decisão (atraso, desperdício, má escolha) com os mesmos acessos de mercado e marketing, ou renomeá-lo para "gastador" e especificá-lo | F06 |
| SIM3-A2-P06 | Ordem de promoção: posição primeiro e acesso como requisito. Acesso com janela temporal. Avaliar rebaixamento por desempenho | F07 |
| SIM3-A2-P07 | Modelar o efeito do marcador (encerramento ou saída) ou censurar as métricas depois dele. Aplicar uma régua equivalente à IA e randomizar o perfil da equipe-marcador | F08, F09 |
| SIM3-A2-P08 | Desempate final por sorteio com semente, não por índice | F09 |
| SIM3-A2-P09 | Reputação com decaimento, e marketing só sobre eventos comerciais | F10 |
| SIM3-A2-P10 | Acidente dependente de piloto e fadiga, e confiabilidade de catálogo por peça | F11 |
| SIM3-A2-P11 | Canais de RNG dedicados por evento | F12 |
| SIM3-A2-P12 | Exportações do §5 e, antes da SIM-ECO-003, reanálise dos dados brutos existentes de #87 para quantificar o efeito de F01 (correlação entre GPs bloqueados no ano anterior e resultado) | F01–F09 |

Todas as recomendações P02–P11 mudam o modelo e, portanto, o escopo experimental. Elas dependem de especificação e autorização e **não** devem ser aplicadas por conta própria (CLAUDE.md, instrução 7).

## 8. Revisão complementar (REF-001)

- Recursos CCGS 1.3.0: **não disponíveis**. Não há zip nem `/root/ccgs-1.3.0-ref/` nesta sessão efêmera, e a limitação fica registrada aqui. Nenhum recurso foi usado, então não cabe linha no "Registro de uso" de `docs/REFERENCIAS-EXTERNAS.md`.
- Entrega exclusivamente documental: revisão de código (`code-review`) não aplicada porque não há alteração de código. Revisão documental feita: conferência de cada linha citada contra `1a751df`, dos SHAs contra `git rev-parse` e `sha256sum`, e das contagens de CI contra os logs dos jobs.
- Não houve hooks, scripts do pacote nem instalação.

## 9. Handoff ao auditor

Conferir: (a) as linhas citadas em `simulate.py@1a751df`; (b) a derivação de E[Δfadiga] = +1,5 (L971); (c) o limite 136 < 146 do lance (L33, L613–614, `lab_data.json → profiles`); (d) a ordem do `lexsort` (L1082); (e) a causa das 7 falhas (`export_labs.gd:3–6`, `dependency_checker.gd:155–160`) e os logs de CI citados; (f) a viabilidade da opção A do §4.

Estado: sem merge, sem PR, sem APK, sem nova simulação, sem alteração de código. Este relatório foi publicado somente como commit documental na branch de trabalho da sessão.
