# CONT-001 — Catálogo dos 60 patrocinadores

> **Revisão 1.4 · 24/12/2026 · FEM-CCD — PEND-DEV012-03, aprovada pelo criador: nome em inglês de dois setores. Soft drinks → Non-alcoholic beverages; Logistics and transport → Logistics and transportation. IDs e nomes em português não mudam.**
>
**Revisão 1.3 · 24/12/2026 · Claude Chat (FEM-CCH) — Zentrova Telecom → Varnelo Telecom (coincidência fraca no mesmo setor, busca do FEM-CCD; criador 24/12/2026 20:49). Só o nome muda; o ID continua `sponsor:zentrova`.**

**Revisão 1.2 · 24/12/2026 · Claude Chat (FEM-CCH) — decisão C3 do criador (24/12/2026 20:38): troca de 11 nomes: Novacite Labs → Quirvel Labs; Nexoria Telecom → Zentrova Telecom; Citrino Fresh → Limbrisa Fresh; Freightora → Carvessa Freight; Horavell → Valtinoir; Kinetra Wear → Drovanta Wear; Atleza → Sprintelo; Cumulo Viagens → Ventorama Viagens; Nutrillo → Farelli; Protessa Seguros → Amparel Seguros; Assurel → Custodra.**

**Revisão 1.1 · 24/12/2026 · Claude Chat (FEM-CCH) — troca os 4 nomes que coincidem com empresa real (busca do FEM-CCD no #147): Quanterra Systems → Thessiq Systems; Signalis Mobile → Ondrevo Mobile; Rotamar Logística → Travessul Logística; Altivo Air → Nubrelle Air.**

**Revisão 1.0 · 24/12/2026 · Claude Chat (FEM-CCH) · Motorsport Empire · Fórmula Empire (en: Formula Empire)**

**Conteúdo proposto, para aprovação do criador.** Entrega própria pela decisão D7 da DEV-015 (criador, 24/12/2026 16:58). Incorporação aos catálogos pelo FEM-CCD junto com a DEV-015 (catálogo 2.1.0), depois da aprovação.

## 0. Fontes

| Fonte | Uso |
| --- | --- |
| GDD-MESTRE 030.17 | 60 patrocinadores fictícios de setores diversos |
| GDD-CONSOLIDADO §1 (identidade autoral) | Nomes originais, sem reproduzir identidade real |
| [`DEV-015.md`](DEV-015.md) §4.4 | Sorteio uniforme entre os patrocinadores ativos; uma marca por equipe |
| `data/catalogs/v2/countries.json` | 32 países do catálogo |

## 1. Formato

Dois catálogos novos, no padrão do `catalog:investors`:

- `catalog:sponsor_sectors` (12 registros): `id`, `order`, `namePtBr`, `nameEn`, `status`.
- `catalog:sponsors` (60 registros): `id`, `order`, `name` (marca, igual nos dois idiomas), `sectorId`, `countryId`, `status` (`active`).

Invariantes (`catalog_content_rules.gd`): exatamente 60 patrocinadores e 12 setores; 5 por setor; IDs e nomes únicos, sem coincidir com investidores, equipes ou fabricantes; `sectorId` e `countryId` existentes.

Fora deste catálogo: logotipos (entrega visual autorizada à parte), valor por marca (a DEV-015 usa só a referência do espaço × M, D1), preferência por categoria ou setor (sem regra aprovada).

## 2. Setores

| ID | Ordem | pt-BR | en |
| --- | ---: | --- | --- |
| `sponsor_sector:technology` | 1 | Tecnologia | Technology |
| `sponsor_sector:energy` | 2 | Energia | Energy |
| `sponsor_sector:telecom` | 3 | Telecomunicações | Telecommunications |
| `sponsor_sector:finance` | 4 | Finanças e pagamentos | Finance and payments |
| `sponsor_sector:beverages` | 5 | Bebidas não alcoólicas | Non-alcoholic beverages |
| `sponsor_sector:lubricants` | 6 | Lubrificantes e combustíveis | Lubricants and fuels |
| `sponsor_sector:logistics` | 7 | Logística e transporte | Logistics and transportation |
| `sponsor_sector:watches` | 8 | Relógios e acessórios | Watches and accessories |
| `sponsor_sector:sportswear` | 9 | Moda esportiva | Sportswear |
| `sponsor_sector:aviation` | 10 | Aviação e viagens | Aviation and travel |
| `sponsor_sector:food` | 11 | Alimentos | Food |
| `sponsor_sector:insurance` | 12 | Seguros | Insurance |

## 3. Patrocinadores

| Ordem | ID | Nome | Setor | País |
| ---: | --- | --- | --- | --- |
| 1 | `sponsor:thessiq` | Thessiq Systems | `sponsor_sector:technology` | `country:br` |
| 2 | `sponsor:vexalon` | Vexalon Digital | `sponsor_sector:technology` | `country:ar` |
| 3 | `sponsor:quirvel` | Quirvel Labs | `sponsor_sector:technology` | `country:cl` |
| 4 | `sponsor:orbitrex` | Orbitrex Software | `sponsor_sector:technology` | `country:co` |
| 5 | `sponsor:lumivane` | Lumivane Tech | `sponsor_sector:technology` | `country:mx` |
| 6 | `sponsor:solvarra` | Solvarra Energia | `sponsor_sector:energy` | `country:br` |
| 7 | `sponsor:helionex` | Helionex Power | `sponsor_sector:energy` | `country:us` |
| 8 | `sponsor:ventaris` | Ventaris Renováveis | `sponsor_sector:energy` | `country:pt` |
| 9 | `sponsor:kordelia` | Kordelia Energy | `sponsor_sector:energy` | `country:ca` |
| 10 | `sponsor:ampervale` | Ampervale | `sponsor_sector:energy` | `country:gb` |
| 11 | `sponsor:telvora` | Telvora | `sponsor_sector:telecom` | `country:ie` |
| 12 | `sponsor:ondrevo` | Ondrevo Mobile | `sponsor_sector:telecom` | `country:fr` |
| 13 | `sponsor:zentrova` | Varnelo Telecom | `sponsor_sector:telecom` | `country:es` |
| 14 | `sponsor:cirrona` | Cirrona Net | `sponsor_sector:telecom` | `country:pt` |
| 15 | `sponsor:fibrallis` | Fibrallis | `sponsor_sector:telecom` | `country:it` |
| 16 | `sponsor:bancorvia` | Bancorvia | `sponsor_sector:finance` | `country:de` |
| 17 | `sponsor:pagalis` | Pagalis | `sponsor_sector:finance` | `country:nl` |
| 18 | `sponsor:crestfold` | Crestfold Bank | `sponsor_sector:finance` | `country:be` |
| 19 | `sponsor:numerar` | Numerar Pay | `sponsor_sector:finance` | `country:ch` |
| 20 | `sponsor:valtessa` | Valtessa Finance | `sponsor_sector:finance` | `country:at` |
| 21 | `sponsor:aquavelle` | Aquavelle | `sponsor_sector:beverages` | `country:se` |
| 22 | `sponsor:zestorra` | Zestorra | `sponsor_sector:beverages` | `country:fi` |
| 23 | `sponsor:brisalto` | Brisalto | `sponsor_sector:beverages` | `country:no` |
| 24 | `sponsor:limbrisa` | Limbrisa Fresh | `sponsor_sector:beverages` | `country:dk` |
| 25 | `sponsor:voltaj` | Voltaj Energy | `sponsor_sector:beverages` | `country:pl` |
| 26 | `sponsor:torkane` | Torkane Oil | `sponsor_sector:lubricants` | `country:cz` |
| 27 | `sponsor:viscorra` | Viscorra Lubrificantes | `sponsor_sector:lubricants` | `country:br` |
| 28 | `sponsor:petravel` | Petravel Fuels | `sponsor_sector:lubricants` | `country:jp` |
| 29 | `sponsor:kinetol` | Kinetol | `sponsor_sector:lubricants` | `country:kr` |
| 30 | `sponsor:graxion` | Graxion | `sponsor_sector:lubricants` | `country:cn` |
| 31 | `sponsor:cargavia` | Cargavia | `sponsor_sector:logistics` | `country:in` |
| 32 | `sponsor:transvelo` | Transvelo | `sponsor_sector:logistics` | `country:au` |
| 33 | `sponsor:travessul` | Travessul Logística | `sponsor_sector:logistics` | `country:pt` |
| 34 | `sponsor:carvessa` | Carvessa Freight | `sponsor_sector:logistics` | `country:nz` |
| 35 | `sponsor:velantra` | Velantra Freight | `sponsor_sector:logistics` | `country:za` |
| 36 | `sponsor:valtinoir` | Valtinoir | `sponsor_sector:watches` | `country:ch` |
| 37 | `sponsor:chronesse` | Chronesse | `sponsor_sector:watches` | `country:ch` |
| 38 | `sponsor:tempivaro` | Tempivaro | `sponsor_sector:watches` | `country:it` |
| 39 | `sponsor:minuteria` | Minuteria Lux | `sponsor_sector:watches` | `country:fr` |
| 40 | `sponsor:orlevant` | Orlevant | `sponsor_sector:watches` | `country:de` |
| 41 | `sponsor:strivane` | Strivane | `sponsor_sector:sportswear` | `country:ae` |
| 42 | `sponsor:pacelyn` | Pacelyn | `sponsor_sector:sportswear` | `country:br` |
| 43 | `sponsor:drovanta` | Drovanta Wear | `sponsor_sector:sportswear` | `country:ar` |
| 44 | `sponsor:sprintelo` | Sprintelo | `sponsor_sector:sportswear` | `country:cl` |
| 45 | `sponsor:vortiva` | Vortiva Sport | `sponsor_sector:sportswear` | `country:co` |
| 46 | `sponsor:aerolis` | Aerolis Airways | `sponsor_sector:aviation` | `country:mx` |
| 47 | `sponsor:skyvara` | Skyvara | `sponsor_sector:aviation` | `country:us` |
| 48 | `sponsor:nubrelle` | Nubrelle Air | `sponsor_sector:aviation` | `country:ca` |
| 49 | `sponsor:jetmora` | Jetmora Travel | `sponsor_sector:aviation` | `country:gb` |
| 50 | `sponsor:ventorama` | Ventorama Viagens | `sponsor_sector:aviation` | `country:br` |
| 51 | `sponsor:doravita` | Doravita Foods | `sponsor_sector:food` | `country:us` |
| 52 | `sponsor:crocantti` | Crocantti | `sponsor_sector:food` | `country:it` |
| 53 | `sponsor:farelli` | Farelli | `sponsor_sector:food` | `country:ie` |
| 54 | `sponsor:pastavera` | Pastavera | `sponsor_sector:food` | `country:it` |
| 55 | `sponsor:granovia` | Granovia | `sponsor_sector:food` | `country:fr` |
| 56 | `sponsor:segurana` | Segurana | `sponsor_sector:insurance` | `country:es` |
| 57 | `sponsor:amparel` | Amparel Seguros | `sponsor_sector:insurance` | `country:br` |
| 58 | `sponsor:guardivo` | Guardivo | `sponsor_sector:insurance` | `country:pt` |
| 59 | `sponsor:custodra` | Custodra | `sponsor_sector:insurance` | `country:it` |
| 60 | `sponsor:fianzia` | Fianzia | `sponsor_sector:insurance` | `country:de` |

Os países foram distribuídos para cobrir o catálogo, com os nomes em português ligados a países lusófonos ou ao Brasil.

## 4. Verificação de identidade

Nomes criados por FEM-CCH. **Busca na web pelo FEM-CCD (#147, 24/12/2026)** sobre a rev. 1.0: 4 coincidências (trocadas na rev. 1.1), 5 coincidências fracas, 12 só parecidos, 39 sem resultado; sem consulta a bases de marcas (INPI, EUIPO, USPTO, WIPO). **PEND-CONT001-01** continua aberta Busca dos 15 nomes da rev. 1.2 (#147): 14 sem resultado e Zentrova com coincidência fraca, trocado na rev. 1.3. **PEND-CONT001-01 encerrada** com a busca de Varnelo Telecom.

## 5. Decisões do criador

| ID | Ponto | Recomendação |
| --- | --- | --- |
| C1 | Aprovar os 12 setores e os 60 nomes, sujeitos à PEND-CONT001-01 | Aprovar |
| C2 | Sem bebidas alcoólicas, apostas e tabaco entre os setores | Aprovar |
| C3 | Trocar também as 5 coincidências fracas (Novacite Labs, Nexoria Telecom, Citrino Fresh, Kinetra Wear, Cumulo Viagens) e os 6 parecidos do mesmo setor (Atleza ~ Athleta, Nutrillo ~ Nutrilon, Horavell ~ Horvelle, Freightora ~ Freightera, Protessa ~ Protesa, Assurel ~ Assuréa) | **Aprovada** pelo criador em 24/12/2026 20:38 (rev. 1.2) |

## 6. Revisão

Revisão documental por FEM-CCH. Sem alteração de código. Pacote CCGS 1.3.0 não lido (documental, indisponível nesta sessão).
