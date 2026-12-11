# SIM-ECO-003 · FEM-CCD — Registro prévio de hipóteses e especificação das correções

Registrado **antes da execução integral** (commit deste arquivo precede os dados brutos). Experimental, sem efeito normativo. Nenhuma hipótese abaixo é regra oficial. Os valores não serão ajustados após a execução.

Base: simulador original `tests/experiments/sim_eco_001/simulate.py` @ `1a751dfc` (SHA-256 `0b17b9d9…`), lido e nunca editado. `ccd_engine.py` compila uma cópia em memória com substituições textuais exatas (cada trecho deve ocorrer uma vez) e uma subclasse.

## 1. Classificação das causas (auditoria A2 revista contra o GDD consolidado)

| Ref. A2 | Achado | Classificação | Tratamento em S1 |
| --- | --- | --- | --- |
| F01 | Fadiga sem limite (+1,5/GP, sem recuperação) premia equipes bloqueadas | **Divergência normativa** (GDD §4: "fadiga separada, recuperação progressiva"; §8: 0–100, recuperação entre sessões, tabela de 0–5%) | H-CCD-01 |
| F02 | `staff_skill` sem teto/depreciação | **Divergência normativa** (GDD §3: atributos 0–100, evolução, envelhecimento, aposentadoria) | H-CCD-02/04/05 |
| F03 | Contratação soma habilidade ao titular e o rejuvenesce; talento criado do nada | **Divergência normativa** (GDD §3/§4: profissionais individuais, nome/idade/atributos/histórico, contratar rival paga multa) | H-CCD-02/03 |
| F04 | `salary_pct` do lance sem custo | **Divergência normativa** (GDD §3: escolha por salário, duração e reputação; salário é pago) | H-CCD-03 |
| F05 | Funcionários e mecânicos sem idade/aposentadoria; mecânicos convergem a 100 | **Divergência normativa** | H-CCD-04/05/06 |
| F06 | Perfil ineficiente sintético dominando o mercado sem pagar | Simplificação experimental do SIM-ECO-001; a vantagem gratuita decorre de F03/F04 | Corrigido via F03/F04; definição do perfil preservada (×0,37, −2) — sem penalidade nova |
| F07 | Promoção por acesso acumulado; rebaixamento só como contrapartida | **Normativo** (GDD §1: "prioridade por pontos acumulados…", "sem promoção elegível manter grid") — A2-F07 era **erro da auditoria A2** | Mantido |
| F08 | Marcador do jogador sem efeito; IA continua | Parcialmente **normativo** (GDD §2: "IA sem falência definitiva") | Mantido; exportados temporada/categoria do primeiro marcador para censura |
| F09 | Desempate por índice | Normativo para promoção ("ID estável") | Mantido |
| F10 | Reputação sem decaimento | Normativo (tabela de eventos não prevê decaimento) | Mantido |
| F11 | Acidentes independentes do piloto | Simplificação experimental | Mantido (fora do escopo) |
| — | Investidores/multas (escada intermediária, 65% a partir de 8 posições) | Parâmetro não aprovado herdado de C0 | Mantido igual em todos os cenários |

## 2. Hipóteses experimentais

- **H-CCD-01 Fadiga.** Carga por evento = original `3 + 5·U` (mesma coluna aleatória), limitada a 0–100, recuperação integral entre eventos. Penalidade = interpolação linear da tabela do GDD (0/0/0,5/1,5/3/5% em 0/20/40/60/80/100) × 100 pontos de ritmo. Limitação: a carga 3–8 fica abaixo de 20 e a penalidade é nula; não há modelagem de esforço por volta.
- **H-CCD-02 Pessoas individuais.** Por equipe: 2 pilotos titulares, 4 engenheiros-chave e 4 chefes de mecânica, cada um com ID estável por mundo, idade, habilidade agregada 0–100, potencial ≤100, contrato (anos) e percentual salarial. `staff_skill` = média dos engenheiros; `mechanics` = habilidades dos 4 chefes (mesmos usos do original). Folha por contagem do original mantida; os indivíduos representam a qualidade do departamento. Iniciais: pilotos idênticos a C0 (habilidade e idade), potencial = hab + 4 + 26U; engenheiros média = `staff_skill` original ±6, idade 28–54; chefes = 4 atributos originais, idade 24–50.
- **H-CCD-03 Mercado e contratos.** Janelas 0/3/6/9 e sorteios de interesse e papel do original. Mercado livre por mundo (até 96 por papel), com 8 pilotos, 12 engenheiros e 12 chefes novos por ano (pilotos 18–22 anos, hab 30–52; engenheiros 24–31, 22–47; chefes 22–29, 32–57; potencial = hab + 8 + 45U). Equipe interessada só contrata quem supera em ≥3 o pior titular do papel; o contratado **substitui** o pior titular, que volta ao mercado com a mesma identidade. Candidato escolhe por `pct + 6·anos + 0,2·rep + 10U` (forma do original), máx. 16 melhores livres avaliados. Custo: taxa 350 mil indexada, rescisão de 25% dos salários restantes do dispensado e **folha com o percentual ofertado** (`salary_pct` 100/110/130/140) enquanto durar o contrato; renovação a 100%. Salário de piloto pela faixa da habilidade (limites 40/52/64/76 → Iniciante…Excepcional). Engenheiros e chefes: contratação exige folga no teto para taxa + rescisão + folha restante do ano. Transferência entre empregadores (mês 6) move a pessoa real, multa à equipe anterior, que repõe a vaga pelo mercado livre.
- **H-CCD-04 Aposentadoria e declínio.** Pilotos: original (≥35, `min(0,85; 0,11·(idade−34))`), declínio GDD 1–3/ano a partir de 33. Engenheiros/chefes: aposentadoria ≥62, `min(0,9; 0,2·(idade−61))`; declínio 1–2/ano a partir de 58. Vaga aberta preenchida no mês 0 pelo melhor livre, a 100%, sem taxa (mesma regra para todos).
- **H-CCD-05 Evolução.** Ganho anual ≤ limite etário do GDD (6/4/3/2/1) e ≤ potencial. Pilotos: limite × fração de largadas × (0,5–1). Engenheiros: limite × min(1, projetos/6) × (0,5–1). Transições: engenheiros ×0,8 (GDD §1), pilotos sem perda.
- **H-CCD-06 Treino de mecânicos.** Ganho mensal original (`sessões·eficiência·0,13`) limitado pela folga anual etária e pelo potencial de cada chefe.
- **H-CCD-07 Academia.** O formado é pessoa nova (24 anos, hab 34–50, potencial hab+15–55); a compradora paga 150% e só o contrata se superar o pior titular em ≥3; senão ele vai ao mercado.
- **H-CCD-08 RNG.** Sorteios novos em canais próprios (70–75) do `Randoms` original; canais originais intactos. A estrutura altera estados (contratações, ritmo), logo as trajetórias divergem de C0 após os primeiros eventos: o pareamento por semente controla o mundo inicial e o calendário de sorteios, não a trajetória.
- **H-CCD-09 Capital inicial (S3–S4).** Crédito único no caixa antes de abrir o ano 1: 20/25/30% do teto da categoria inicial, por porte. Entra em `open_cash` e patrimônio, nunca em receita. Participa normalmente do caixa livre do redutor do investidor (interação investigada).
- **H-CCD-10 Seção 6 (S2–S4).** Mesmas tabelas e mecânica de substituição da estratégia F (#93): marketing/logística/combustível como % do teto por GP (÷24), TV 3,5/8,1/16 mi indexados (como em C0 `receita_indexada`), patrocínio 45/35/25% assinatura, 40/50/60% corridas, 15% encerramento.
- **H-CCD-11 Investidores progressivos (S4).** `capital = base × 80/70/60%` por categoria (redução 20/30/40%); redutor, metas, multas e bônus inalterados. Demais cenários: 60% em todas.
- **H-CCD-12 Marcador.** Inalterado; exporta `first_marker_season/tier`.

## 3. Protocolo

128 mundos, sementes 530001–530128, 100 temporadas, 42 equipes (16/14/12), 24 GPs. C0 reutilizado (regenerado e conferido por SHA-256 `63cac89…`). Python 3.12.3 (3.12.14 não disponível neste ambiente), NumPy 2.3.5, pandas 2.2.3, Matplotlib 3.10.8. IC95% pareado por semente, 2.000 reamostragens por mundo.
