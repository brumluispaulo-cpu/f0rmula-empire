# CONT-003 — Catálogo das 41 equipes rivais

**Revisão 1.1 · 25/12/2026 · Claude Chat (FEM-CCH)** — troca 12 nomes, aprovada pelo criador em 25/12/2026 22:14: dez com coincidência forte na busca do FEM-CCD (#176) — Orquídea → Cerravento Racing; Pampero → Ventochal Racing; Laurentide → Saguelac Motorsport; Hanbit → Baramsan Racing; Andesur → Cordalmar Racing; Norrsken → Fjällmyra Racing; Sakuragawa → Kirigasawa Racing; Ironwood → Flintmesa Racing; Serra Dourada → Buritizal Motorsport; Southerly → Warrabrine Racing — e duas da FEM-CCH: Kererū → Tarnmere Racing (cervejaria homônima na Nova Zelândia) e Tejo Azul → Alcantil Motorsport (regra sem cores). Só o nome muda; demais campos iguais.

**Revisão 1.0 · 25/12/2026 · Claude Chat (FEM-CCH) · Motorsport Empire · Fórmula Empire (en: Formula Empire)**

**Aprovado pelo criador em 25/12/2026 22:34.** Entrega própria pela D08 e pela D14 do LEV-025 (criador, 25/12/2026 21:14 e 21:18). Incorporação ao catálogo pelo FEM-CCD na DEV-025A, depois da aprovação e da busca de coincidências com equipes e marcas reais.

## 0. Fontes

| Fonte | Uso |
| --- | --- |
| LEV-025 §10, D09, D10, D12, D14 (PR nº 174) | Perfis por categoria, investidores, reputação inicial, sem bônus de equipe nova, autoria |
| GDD-MESTRE 030.05, 030.06, 030.10 | Países reais e diversificados; símbolos próprios; histórico inicial resumido |
| GDD-MESTRE 030.03 e 030.04 | **Substituídas pela D14** (25/12/2026): nomes sem semelhança reconhecível com equipes reais, produzidos pela FEM-CCH (mesmo caminho da J4 para pilotos × 030.07) |
| `data/catalogs/v2/` `investors.json`, `investor_profiles.json`, `investor_profile_eligibility.json`, `countries.json`, `identity_symbols.json`, `livery_templates.json`, `categories.json` | IDs existentes; mínimos de reputação 30 (Ambicioso) e 50 (Elite) |
| IA-001 §A10 | Os seis perfis de gestão |

## 1. Formato

Catálogo novo `catalog:rival_teams` (41 registros): `id` (`rival_team:<slug>`), `order`, `name` (igual nos dois idiomas), `categoryId`, `countryId`, `foundedYear`, `managementProfileId`, `investorId`, `investorProfileId`, `initialReputation` (em pontos; a DEV-025A converte para décimos, snapshot v4), `primaryColor`, `secondaryColor`, `symbolId`, `liveryId`, `historyPtBr`, `historyEn`, `status` (`active`).

Catálogo novo `catalog:management_profiles` (6): `management_profile:conservative`, `balanced`, `commercial`, `developer`, `innovative`, `aggressive`, com `namePtBr`/`nameEn` (Conservadora/Conservative, Equilibrada/Balanced, Comercial/Commercial, Formadora/Developer, Inovadora/Innovative, Agressiva/Aggressive). Os parâmetros da IA-001 §A10 entram na DEV-025B.

**Invariantes** (`catalog_content_rules.gd`):
- 41 equipes: 15 na Bronze, 14 na Silver, 12 na Gold; com a equipe do jogador, 16 na Bronze e 42 no mundo.
- Perfis por categoria pela D09; perfis de investidor pela D10.
- Cada investidor em no máximo 3 equipes; na mesma categoria, investidor repetido só uma vez e só na Bronze (esta proposta não usa a repetição).
- `initialReputation` = máx(10/40/60 da categoria, mínimo do perfil de investidor).
- IDs e nomes únicos, sem coincidir com investidores, patrocinadores, fabricantes ou circuitos; `countryId`, `symbolId`, `liveryId`, `investorId` e perfis existentes; cores `#RRGGBB`, primária diferente da secundária.
- Nenhuma equipe recebe o bônus de equipe nova (D12).

## 2. Critérios usados

- **Nomes:** palavra inventada ou nome geográfico/natural comum + Racing, Motorsport, Sport, Speed ou Speedworks. Sem "Scuderia", sem cores, bebidas ou nomes de fabricantes, sem sobrenome de dono famoso.
- **Países:** 32 do catálogo; nenhum país repetido dentro da mesma categoria; nenhum país com mais de 2 equipes no mundo.
- **Fundação:** Gold 1958–1986, Silver 1985–2003, Bronze 1992–2012 (dá peso histórico à Gold sem criar títulos inventados).
- **Histórico:** uma frase por idioma, só com o ano e o perfil. Sem títulos, campeões ou pilotos famosos inventados; o histórico esportivo passa a nascer da simulação.
- **Investidores:** os 15 em sequência, um por equipe em cada categoria (Bronze 1–15, Silver a partir do 6º, Gold a partir do 11º); cada investidor fica com até 3 equipes, uma por categoria. O perfil de investidor é **da equipe**, não do investidor; o `initialOfferProfileId` dos cinco primeiros só vale para a oferta ao jogador.
- **Visual:** 41 pares de cores distintos; os 8 símbolos e as 4 pinturas existentes em rodízio, sem desenho novo (030.06).

## 3. Equipes

### Empire Bronze (15 equipes)

| # | Nome | País | Fundação | Perfil | Investidor (perfil) | Rep. | Cores | Símbolo | Pintura | Histórico (pt-BR / en) |
| ---: | --- | --- | ---: | --- | --- | ---: | --- | --- | --- | --- |
| 1 | Arrecife Racing | Espanha | 1998 | Formadora | Arvenor Capital (Competitivo) | 10 | `#C8102E/#F2F2F2` | chevron | solid | Fundada em 1998; revela e lapida pilotos jovens. / Founded in 1998; develops young drivers. |
| 2 | Kolvanen Motorsport | Finlândia | 2004 | Comercial | Velmora Participações (Ambicioso) | 30 | `#0B3D91/#F5B700` | diamond | solid | Fundada em 2004; vive de uma rede forte de patrocinadores. / Founded in 2004; thrives on a strong sponsor network. |
| 3 | Tamborine Racing | Austrália | 2001 | Equilibrada | Torvian Ventures (Elite) | 50 | `#1E7B4F/#FFFFFF` | hexagon | stripe | Fundada em 2001; é regular, sem grandes altos e baixos. / Founded in 2001; is steady, without big highs or lows. |
| 4 | Velaroux Sport | França | 1995 | Inovadora | Naverix Investimentos (Conservador) | 10 | `#5B2A86/#E0C060` | orbit | stripe | Fundada em 1995; aposta em soluções técnicas próprias. / Founded in 1995; bets on its own technical solutions. |
| 5 | Cerravento Racing | Brasil | 2007 | Conservadora | Orvantis Capital (Moderado) | 10 | `#F28C28/#1A1A1A` | wing | diagonal | Fundada em 2007; tem gestão prudente e caixa folgado. / Founded in 2007; is run prudently with a cash cushion. |
| 6 | Skarnvik Speedworks | Noruega | 2010 | Agressiva | Selvarin Capital (Competitivo) | 10 | `#00897B/#ECEFF1` | bolt | diagonal | Fundada em 2010; gasta pesado atrás de resultado rápido. / Founded in 2010; spends hard chasing quick results. |
| 7 | Ventochal Racing | Argentina | 1992 | Formadora | Merovex Partners (Ambicioso) | 30 | `#2B2D42/#EF233C` | shield | split | Fundada em 1992; revela e lapida pilotos jovens. / Founded in 1992; develops young drivers. |
| 8 | Maplecrest Motorsport | Canadá | 2003 | Comercial | Caldorin Investimentos (Elite) | 50 | `#8D6E63/#FFF3E0` | apex | split | Fundada em 2003; vive de uma rede forte de patrocinadores. / Founded in 2003; thrives on a strong sponsor network. |
| 9 | Kawasemi Racing | Japão | 2006 | Equilibrada | Bravelyn Holdings (Conservador) | 10 | `#1565C0/#90CAF9` | chevron | solid | Fundada em 2006; é regular, sem grandes altos e baixos. / Founded in 2006; is steady, without big highs or lows. |
| 10 | Sorrelstone Racing | Estados Unidos | 2009 | Inovadora | Alveriq Ventures (Moderado) | 10 | `#AD1457/#F8BBD0` | diamond | solid | Fundada em 2009; aposta em soluções técnicas próprias. / Founded in 2009; bets on its own technical solutions. |
| 11 | Brnovka Motorsport | República Tcheca | 2002 | Conservadora | Novarven Partners (Competitivo) | 10 | `#33691E/#C5E1A5` | hexagon | stripe | Fundada em 2002; tem gestão prudente e caixa folgado. / Founded in 2002; is run prudently with a cash cushion. |
| 12 | Kalinda Racing | Índia | 2012 | Agressiva | Quintorel Capital (Ambicioso) | 30 | `#FF6F00/#263238` | orbit | stripe | Fundada em 2012; gasta pesado atrás de resultado rápido. / Founded in 2012; spends hard chasing quick results. |
| 13 | Zuidwind Racing | Países Baixos | 1999 | Formadora | Dravessa Participações (Elite) | 50 | `#00838F/#FFD54F` | wing | diagonal | Fundada em 1999; revela e lapida pilotos jovens. / Founded in 1999; develops young drivers. |
| 14 | Cardenal Motorsport | México | 2005 | Comercial | Veridorn Investments (Conservador) | 10 | `#6A1B9A/#FFFFFF` | bolt | diagonal | Fundada em 2005; vive de uma rede forte de patrocinadores. / Founded in 2005; thrives on a strong sponsor network. |
| 15 | Karoo Speed | África do Sul | 2011 | Equilibrada | Lorvatek Holdings (Moderado) | 10 | `#4E342E/#FFCA28` | shield | split | Fundada em 2011; é regular, sem grandes altos e baixos. / Founded in 2011; is steady, without big highs or lows. |

### Empire Silver (14 equipes)

| # | Nome | País | Fundação | Perfil | Investidor (perfil) | Rep. | Cores | Símbolo | Pintura | Histórico (pt-BR / en) |
| ---: | --- | --- | ---: | --- | --- | ---: | --- | --- | --- | --- |
| 16 | Grauwacke Racing | Alemanha | 1988 | Formadora | Selvarin Capital (Competitivo) | 40 | `#37474F/#FF7043` | apex | split | Fundada em 1988; revela e lapida pilotos jovens. / Founded in 1988; develops young drivers. |
| 17 | Alcantil Motorsport | Portugal | 1993 | Comercial | Merovex Partners (Ambicioso) | 40 | `#004D40/#B2DFDB` | chevron | solid | Fundada em 1993; vive de uma rede forte de patrocinadores. / Founded in 1993; thrives on a strong sponsor network. |
| 18 | Valdorne Racing | Itália | 1985 | Equilibrada | Caldorin Investimentos (Elite) | 50 | `#B71C1C/#212121` | diamond | solid | Fundada em 1985; é regular, sem grandes altos e baixos. / Founded in 1985; is steady, without big highs or lows. |
| 19 | Hollystone Racing | Irlanda | 1997 | Inovadora | Bravelyn Holdings (Conservador) | 40 | `#1A237E/#E8EAF6` | hexagon | stripe | Fundada em 1997; aposta em soluções técnicas próprias. / Founded in 1997; bets on its own technical solutions. |
| 20 | Saguelac Motorsport | Canadá | 1990 | Conservadora | Alveriq Ventures (Moderado) | 40 | `#F9A825/#0D47A1` | orbit | stripe | Fundada em 1990; tem gestão prudente e caixa folgado. / Founded in 1990; is run prudently with a cash cushion. |
| 21 | Baramsan Racing | Coreia do Sul | 2000 | Agressiva | Novarven Partners (Competitivo) | 40 | `#880E4F/#FFC1E3` | wing | diagonal | Fundada em 2000; gasta pesado atrás de resultado rápido. / Founded in 2000; spends hard chasing quick results. |
| 22 | Cordalmar Racing | Chile | 1996 | Formadora | Quintorel Capital (Ambicioso) | 40 | `#2E7D32/#FDD835` | bolt | diagonal | Fundada em 1996; revela e lapida pilotos jovens. / Founded in 1996; develops young drivers. |
| 23 | Fjällmyra Racing | Suécia | 1991 | Comercial | Dravessa Participações (Elite) | 50 | `#283593/#FF8A65` | shield | split | Fundada em 1991; vive de uma rede forte de patrocinadores. / Founded in 1991; thrives on a strong sponsor network. |
| 24 | Alpenwerk Racing | Áustria | 1987 | Equilibrada | Veridorn Investments (Conservador) | 40 | `#5D4037/#D7CCC8` | apex | split | Fundada em 1987; é regular, sem grandes altos e baixos. / Founded in 1987; is steady, without big highs or lows. |
| 25 | Scheldeport Racing | Bélgica | 1994 | Inovadora | Lorvatek Holdings (Moderado) | 40 | `#006064/#FFFFFF` | chevron | solid | Fundada em 1994; aposta em soluções técnicas próprias. / Founded in 1994; bets on its own technical solutions. |
| 26 | Helvara Motorsport | Suíça | 1989 | Conservadora | Arvenor Capital (Competitivo) | 40 | `#E65100/#FFFFFF` | diamond | solid | Fundada em 1989; tem gestão prudente e caixa folgado. / Founded in 1989; is run prudently with a cash cushion. |
| 27 | Tarnmere Racing | Nova Zelândia | 1998 | Agressiva | Velmora Participações (Ambicioso) | 40 | `#212121/#76FF03` | hexagon | stripe | Fundada em 1998; gasta pesado atrás de resultado rápido. / Founded in 1998; spends hard chasing quick results. |
| 28 | Rimal Motorsport | Emirados Árabes Unidos | 2003 | Formadora | Torvian Ventures (Elite) | 50 | `#C62828/#FFD600` | orbit | stripe | Fundada em 2003; revela e lapida pilotos jovens. / Founded in 2003; develops young drivers. |
| 29 | Jadeharbor Racing | China | 2001 | Comercial | Naverix Investimentos (Moderado) | 40 | `#0277BD/#FFFFFF` | wing | diagonal | Fundada em 2001; vive de uma rede forte de patrocinadores. / Founded in 2001; thrives on a strong sponsor network. |

### Empire Gold (12 equipes)

| # | Nome | País | Fundação | Perfil | Investidor (perfil) | Rep. | Cores | Símbolo | Pintura | Histórico (pt-BR / en) |
| ---: | --- | --- | ---: | --- | --- | ---: | --- | --- | --- | --- |
| 30 | Montebriso Racing | Itália | 1962 | Formadora | Novarven Partners (Competitivo) | 60 | `#7B1FA2/#FFD740` | bolt | diagonal | Fundada em 1962; revela e lapida pilotos jovens. / Founded in 1962; develops young drivers. |
| 31 | Ashcombe Motorsport | Reino Unido | 1958 | Comercial | Quintorel Capital (Ambicioso) | 60 | `#1B5E20/#FFFFFF` | shield | split | Fundada em 1958; vive de uma rede forte de patrocinadores. / Founded in 1958; thrives on a strong sponsor network. |
| 32 | Valmirande Racing | França | 1967 | Equilibrada | Dravessa Participações (Elite) | 60 | `#0D47A1/#FFFFFF` | apex | split | Fundada em 1967; é regular, sem grandes altos e baixos. / Founded in 1967; is steady, without big highs or lows. |
| 33 | Kronfeld Motorsport | Alemanha | 1971 | Inovadora | Veridorn Investments (Conservador) | 60 | `#212121/#FFC400` | chevron | solid | Fundada em 1971; aposta em soluções técnicas próprias. / Founded in 1971; bets on its own technical solutions. |
| 34 | Kirigasawa Racing | Japão | 1976 | Conservadora | Lorvatek Holdings (Moderado) | 60 | `#B0003A/#000000` | diamond | solid | Fundada em 1976; tem gestão prudente e caixa folgado. / Founded in 1976; is run prudently with a cash cushion. |
| 35 | Flintmesa Racing | Estados Unidos | 1969 | Agressiva | Arvenor Capital (Competitivo) | 60 | `#455A64/#FF5252` | hexagon | stripe | Fundada em 1969; gasta pesado atrás de resultado rápido. / Founded in 1969; spends hard chasing quick results. |
| 36 | Guadarra Racing | Espanha | 1974 | Formadora | Velmora Participações (Ambicioso) | 60 | `#BF360C/#FFF8E1` | orbit | stripe | Fundada em 1974; revela e lapida pilotos jovens. / Founded in 1974; develops young drivers. |
| 37 | Buritizal Motorsport | Brasil | 1979 | Comercial | Torvian Ventures (Elite) | 60 | `#00695C/#FFEB3B` | wing | diagonal | Fundada em 1979; vive de uma rede forte de patrocinadores. / Founded in 1979; thrives on a strong sponsor network. |
| 38 | Warrabrine Racing | Austrália | 1981 | Equilibrada | Naverix Investimentos (Conservador) | 60 | `#01579B/#4FC3F7` | bolt | diagonal | Fundada em 1981; é regular, sem grandes altos e baixos. / Founded in 1981; is steady, without big highs or lows. |
| 39 | Vardholm Motorsport | Dinamarca | 1984 | Inovadora | Orvantis Capital (Moderado) | 60 | `#3E2723/#FFAB40` | shield | split | Fundada em 1984; aposta em soluções técnicas próprias. / Founded in 1984; bets on its own technical solutions. |
| 40 | Sokolnik Racing | Polônia | 1986 | Conservadora | Selvarin Capital (Competitivo) | 60 | `#4A148C/#E1BEE7` | apex | split | Fundada em 1986; tem gestão prudente e caixa folgado. / Founded in 1986; is run prudently with a cash cushion. |
| 41 | Torreblanca Racing | México | 1983 | Agressiva | Merovex Partners (Ambicioso) | 60 | `#827717/#212121` | chevron | solid | Fundada em 1983; gasta pesado atrás de resultado rápido. / Founded in 1983; spends hard chasing quick results. |

## 4. Verificação de identidade

Antes da aprovação final, o FEM-CCD (Code 2) busca coincidência dos 41 nomes com equipes de automobilismo, marcas registradas e empresas conhecidas, como no PR nº 147 da CONT-001. Nome com coincidência forte é trocado em revisão.

## 5. Pendências

- **PEND-CONT003-01:** símbolos e pinturas são combinações das peças existentes; arte própria por equipe fica para entrega visual autorizada (030.06).
- **PEND-LEV025-01:** bônus de US$ 5 milhões de equipe nova da Bronze ainda não implementado para o jogador.

## 6. Decisões do criador

**25/12/2026 22:14:** aprovadas as 12 trocas de nome da rev. 1.1. Tarnmere e Alcantil passaram na busca curta do FEM-CCD (sem coincidência).

**25/12/2026 22:34:** catálogo inteiro aprovado pelo criador; incorporação pelo FEM-CCD na DEV-025A.

## 7. Revisão

Revisão documental por FEM-CCH. Sem alteração de código. Pacote CCGS 1.3.0 não lido (documental, indisponível nesta sessão). Contagens e invariantes conferidas por script sobre os catálogos da `main`.
