# Rev. 2.5 — braço T2 (todas as regras vigentes) e metas de aceite M1–M3 (D96–D97)

13/12/2026, 18:46. Arquivo novo; não altera hashes anteriores. Em divergência com o §23 e as errata, **prevalece este arquivo** quanto ao T2.

## 1. Decisões [experimentais]
- **D96 — A7 aprovada** (criador, 18:46: "Aprovo"): peças vendidas compatíveis, condição 50–100%, saem de circulação como **"mercado de terceiros"**, valor pela D69; 0 < condição < 50 e incompatíveis: reciclagem (D73); condição zero: sucata (D89). Sem entrada no mercado de usadas (D91/D94).
- **D97 — Rodada T2 e metas** (criador, 18:46: "vamos rodar novo simulação com todos as regras vigentes e ver qual será o resultado"). Metas, texto do criador: "Correr em 99% as sessões, só será aceito o fato de uma equipe não correr um final de semana de equipe se ela conseguir bater e estragar o carro 2 vezes seguidas em um final de semana" / "Aumento para no mínimo 50% das peças sendo fabricadas" / "Menos de 10% das equipes podem quebrar e acho aceitável" / "E qualquer outro parâmetro que achar vital para equilibrar o jogo".

## 2. Braço T2
T2 = R4 (D50–D61) + D62–D64 + D65–D84 (com O1–O12) + D85 (medição) + **D88–D91** + **D92–D96**. Regras de `ECO-003-EXTERNAS.md` (atributos 30–50, usada derivada) substituem os atributos fixos da D58/D59. Mundos 530001–530008, 100 temporadas, 42 equipes, portão em 530001–530002 com repetição byte a byte; sem calibração. Comparar com C3, R4, F123 e **T** (rodada anterior, D58/D59 antigas). Testes E1–E10 de `ECO-003-EXTERNAS.md` entram como testes unitários. Fluxo de sorteio próprio para os atributos da externa/usada.

## 3. Metas (leituras do coordenador; o Codex mede todas as variantes e não escolhe)
- **M1 — participação em sessões ≥ 99%.** Sessão = treino 1, treino 2, classificação e corrida (D40): 96 por equipe-ano. Ausência **aceita** só se a equipe sofreu **dois incidentes com dano ao carro, seguidos, no mesmo fim de semana**; qualquer outra ausência (prazo, caixa, desgaste, peça, quebra única) conta contra a meta. Medir: taxa global e por categoria, fração de equipe-anos abaixo de 99%, ausências por motivo, ausências aceitas. **Se o modelo só gera um incidente por fim de semana, as ausências aceitas serão zero**: registrar isso, sem criar regra nova.
- **M2 — fabricação ≥ 50% das peças.** Mesma definição de "fatia de fabricação" dos relatórios anteriores (C3 39,34%, T 21,91%); informar a definição e também a fatia por peças instaladas, por peças obtidas e por valor.
- **M3 — menos de 10% das equipes quebram.** Leitura principal: equipes em insolvência por ano < 10%. Informar também: fração de equipes que tiveram ≥ 1 insolvência em 100 anos; equipes encerradas ou substituídas; anos-equipe em insolvência.

## 4. Parâmetros adicionais vitais (monitoramento; limiares abaixo são hipóteses minhas)
- Crises anuais (D26-B) e todas as metas D26-B, sem alterar.
- D85: mediana da Bronze ≥ 22 GPs por janela (1–5, 6–20, 21–50, 51–100).
- Confiabilidade média da fabricada ≥ da nova externa em cada ano do ciclo (hipótese: é o que torna a fabricação mais atrativa); por ano do ciclo.
- Mercado de usadas: compras, preço, utilidade; se some, dizer.
- Perda por obsolescência das reservas D63; capacidade ociosa; ausências "prazo" por categoria; dívida e caixa; dispersão de peças ruins compradas a preço cheio (30–35).
- MED-02 por origem; MED-04 (terceiros, reciclagem, sucata em linhas separadas); tamanho projetado do save de 30 temporadas (meta Android ≤ 50 MB).

## 5. Aceite e limites
- D26-A obrigatório. D26-B e M1–M3: falha **volta ao criador** com diagnóstico; os executores **não ajustam parâmetros** (D26). Sem merge, sem PDF, sem alterar arquivos de fases anteriores. Ambiguidade nova: parar e reportar.
- Entrega: relatório do coordenador (semáforo D26-A, D26-B, M1–M3, D85, lado a lado com C3, T e F123), pacote reduzido publicado no PR #100 **com autorização do criador (18:33 valeu só para o pacote T; para o T2 pedir de novo ou publicar só o reduzido, conforme o criador decidir)**.
