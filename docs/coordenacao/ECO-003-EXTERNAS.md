# ECO-003 — Revisão da qualidade dos componentes externos (D92–D95)

13/12/2026, 18:40. Status: **aprovado pelo criador**; decisões **experimentais [E]**, sem efeito normativo no GDD. **Sem simulação, implementação ou merge autorizados** (orientação 10). Arquivo novo; nenhum hash anterior muda. Texto exato do criador: anexo ao final.

## 1. Decisões

| ID | Regra | Conteúdo |
| --- | --- | --- |
| **D92** | 01 | Atributos da peça **nova externa** sorteados individualmente, decimais: confiabilidade, durabilidade, complexidade e desempenho normalizado, cada um entre 30 e 50. Faixa 30–40 com 62,962963% (densidade 70% maior) e faixa 40–50 com 37,037037%, uniforme dentro de cada faixa. Conversão às unidades físicas respeita limites regulamentares e o sentido de melhoria de cada atributo. Condição inicial 100%. |
| **D93** | 02 | **Usada** = mesma distribuição da D92, depois: confiabilidade −U(5,15) pontos; durabilidade −U(5,15); complexidade sem redução; desempenho ×0,95; condição física U(50%,75%). Faixas: 15–45, 15–45, 30–50, 28,5–47,5, 50–75%. Nenhum atributo normalizado acima de 50. |
| **D94** | 03 | Fim da circulação de usadas entre equipes: ofertas sempre geradas pelo mercado; peça vendida não volta ao mercado; sem negociação direta ou indireta; venda continua pela fórmula comercial (D69), com receita, condição comercial e liberação do almoxarifado inalteradas. **Consolida e amplia a D91.** |
| **D95** | 04 | Preservados: preço da nova externa (150%), tabela de preço da usada (D74), frete US$ 5.000 corrigido, prazo de 2 dias, 8 ofertas/mês, validade até o fim do mês, restrições por categoria e tipo, igualdade jogador/IA. |

## 2. Disposições anteriores substituídas (e preservadas)

| Anterior | Situação |
| --- | --- |
| D58: nova externa 50/50/50 fixa | **Substituída** (atributos). Preço 150% **mantido**. |
| D59: usada = 50 − U(5,15); complexidade 50; desempenho ×0,95; condição U(50,75) | **Atributos substituídos** (parte da distribuição D92). Reduções, desempenho ×0,95 e condição **mantidos**. |
| D52: geração U(50,75) com atributos da D59 | Atributos substituídos como acima; condição mantida. |
| D75: prioridade a peças vendidas pelas equipes | **Já revogada pela D91**; D94 confirma. Mantidos: 8 ofertas/mês, validade, mesma categoria, sem motor/câmbio/ERS, compra única por peça física. |
| D73: "mercado de usados" como destino; preservar atributos e histórico na transferência; vendedora recebe antes da transferência | **Substituída** quanto ao destino de mercado e à transferência (não há mais transferência). Ver ambiguidade A7. |
| O6 (disputa por peça entre equipes) | **Sem objeto** (já pela D91). |
| D74, D60 (fórmula), D69, D90, D89 | **Mantidas.** A D60 recebe entradas diferentes, fórmula igual. |

## 3. Conferência (verificada por conta, não por simulação)

- 70% mais provável: 1,7 : 1 de densidade → 1,7/2,7 = 17/27 = 62,962963% e 10/27 = 37,037037%. **Confere.**
- Cada atributo da nova: média 38,70; desvio ≈ 5,63 (antes: 50 fixo). Usada: confiabilidade e durabilidade média ≈ 28,70; desempenho ≈ 36,77; condição 62,5%.
- Utilidade D60 com atributos na média: nova ≈ 0,459 contra 0,669 antes (−31%), ou seja, custo efetivo da externa **≈ +46%**. É o efeito desejado (fabricação mais atrativa). A usada, com preço 60–75% da nova mas atributos bem menores, tende a perder quase toda escolha; o mercado de usadas, que já quase sumiu no piloto, pode sumir. **Medir, não corrigir.**
- A fabricada nos mundos R4 vinha com confiabilidade média ≈ 38–46 nos anos do ciclo (verificado em 530001 só): a externa passa a ficar no mesmo patamar. Hipótese minha, a medir.
- Em duas peças do mesmo tipo e ano, a dispersão (±5,6) passa a decidir muita compra: pode haver sorteio de peças bem ruins (30) a preço cheio.

## 4. Testes estatísticos e de reprodução propostos (N ≥ 10⁶ sorteios por atributo e categoria)

- **E1** fração em [30,40) = 62,962963% (teste binomial, IC 99,9%); **E2** uniformidade em cada faixa (KS, p>0,001); **E3** suporte exato [30,50]; média 38,7037 e desvio 5,626 dentro de 0,1%.
- **E4** independência entre os 4 atributos (|r| < 0,005).
- **E5 (usada)** conf./dur. = N − U(5,15) em [15,45]; compl. igual à nova; desempenho = 0,95×N em [28,5; 47,5]; condição em [50,75]; **nenhum valor normalizado > 50**; reduções uniformes (KS).
- **E6 conversão física:** para cada atributo, normalizado → físico → normalizado devolve o mesmo valor (tolerância 1e-9); o limite regulamentar nunca é ultrapassado; atributos em que menor é melhor (tempo, massa etc.) mantêm o sentido: normalizado maior = físico melhor. Tabela por categoria e tipo.
- **E7 semente:** mesma semente, mesmo conteúdo byte a byte; fluxo de sorteio próprio (adicionar sorteio noutro módulo não desloca estes).
- **E8** nenhuma peça vendida reaparece nas ofertas (conservação); **E9** salvar/carregar preserva decimais.
- **E10** utilidade D60 e custo efetivo por origem (MED-02) antes e depois, nos mesmos mundos.

## 5. Ambiguidades (sem inventar regra)

- **A7 — destino físico das vendidas.** Com D94, as compatíveis com condição 50–100% não têm mais destino "mercado de usados". Leitura minha: saem de circulação como "mercado de terceiros" (mesmo termo da D90), valor pela D69; 0 < condição < 50 e incompatíveis: reciclagem (D73); condição zero: sucata (D89). Só muda o rótulo no MED-04, não o caixa. **Decisão pedida ao criador.**
- **A8 — desempenho normalizado:** peça tem vários atributos de desempenho (um por atributo físico). Leitura: **cada um** sorteado individualmente, 30–50.
- **A9 — decimais:** quantas casas guardar no save. Leitura técnica: dupla precisão, comparação por tolerância; decisão do Codex com teste E9.
- **A10 — U(5,15) e U(50,75):** contínuos (decimais), coerente com a D92. Leitura minha.
- **A11 — peça nova de peça sem atributo de desempenho** (ex.: se algum tipo não tem): não sorteia. Verificar no GDD ao implementar.

## 6. Impacto sobre rodadas

A rodada T já executada (D58/D59 antigas, 50 fixo) **não reflete** a D92–D95. Para medir o efeito é preciso novo braço ("T2") com autorização expressa. Nada é rodado até lá.

## Anexo — texto exato do criador (13/12/2026 18:40)
"REGRA 01 — Atributos das peças novas externas: … confiabilidade, durabilidade, complexidade e desempenho normalizado 30–50; faixa 30–40 com 62,962963% e acima de 40 até 50 com 37,037037%; uniforme dentro de cada faixa; condição física inicial 100%. REGRA 02 — usadas: mesma distribuição inicial, confiabilidade e durabilidade −5 a 15 pontos, complexidade sem redução, desempenho −5% relativo, condição 50%–75%; nenhum valor normalizado acima de 50. REGRA 03 — Fica eliminada a circulação de componentes usados entre equipes; ofertas geradas pelo mercado; vendidos não retornam; sem negociação direta ou indireta. REGRA 04 — preservados: preço da nova externa, tabela de preços das usadas, frete US$ 5.000, prazo de dois dias, oito ofertas mensais, validade até o fim do mês, restrições por categoria e tipo, igualdade jogador/IA. Orientações 1–10 ao FEM-CCH; objetivo: tornar a fabricação própria mais atrativa, preservando a compra externa como alternativa operacional." (resumo fiel; o texto completo foi recebido na conversa e as tabelas acima o reproduzem sem alteração de valores.)
