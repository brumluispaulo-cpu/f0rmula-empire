# CONT-002 — Bibliotecas de nomes por nacionalidade

**Revisão 1.1 · 25/12/2026 · Claude Chat (FEM-CCH) — corrige a conta de combinações (144 por país, não ≈ 4.600) e registra a PEND-CONT002-01.**

**Revisão 1.0 · 25/12/2026 · Claude Chat (FEM-CCH) · Motorsport Empire · Fórmula Empire (en: Formula Empire)**

**Conteúdo proposto, para aprovação do criador.** Entrega própria pela decisão H8 da DEV-019+020 (criador, 25/12/2026 00:03). Incorporação ao catálogo pelo FEM-CCD na implementação da DEV-019+020.

## 0. Fontes

| Fonte | Uso |
| --- | --- |
| GDD-MESTRE 030.09 | Bibliotecas de nomes por nacionalidade |
| GDD-CONSOLIDADO §1 (identidade autoral) | Pessoas fictícias, sem reproduzir pessoas reais |
| [`DEV-019-020.md`](DEV-019-020.md) §4.4 | Nome sorteado da biblioteca do país da pessoa |
| `data/catalogs/v2/countries.json` | 32 países |

## 1. Formato

`catalog:person_names`: um registro por país — `id` (`person_names:<país>`), `countryId`, `givenNames` (12: 6 masculinos e 6 femininos, sem marcar gênero no dado), `familyNames` (12), `status: "active"`. Sorteio uniforme e independente do prenome e do sobrenome no fluxo de RNG do mercado (DEV-019+020 O-01).

Invariantes: 32 registros, um por país do catálogo; 12 prenomes e 12 sobrenomes, sem repetição dentro do país; texto UTF-8 com acentos preservados.

**Pessoas fictícias.** Os nomes são prenomes e sobrenomes comuns de cada país; a pessoa resulta da combinação sorteada, sem intenção de reproduzir alguém real. Nomes de pilotos iniciais parecidos com os reais (030.07) ficam para a DEV-021+022, fora desta biblioteca.

## 2. Bibliotecas

| País | Prenomes (masculinos) | Prenomes (femininos) | Sobrenomes |
| --- | --- | --- | --- |
| `country:br` | Lucas, Gabriel, Rafael, Thiago, Bruno, Felipe | Ana, Juliana, Camila, Larissa, Beatriz, Fernanda | Silva, Santos, Oliveira, Souza, Pereira, Costa, Carvalho, Almeida, Ribeiro, Gomes, Martins, Rocha |
| `country:ar` | Martín, Santiago, Facundo, Nicolás, Joaquín, Agustín | Valentina, Camila, Lucía, Florencia, Agustina, Sofía | González, Rodríguez, Fernández, López, Martínez, Pérez, Romero, Sosa, Álvarez, Benítez, Acosta, Medina |
| `country:cl` | Benjamín, Matías, Vicente, Cristóbal, Diego, Sebastián | Isidora, Antonella, Catalina, Javiera, Constanza, Fernanda | Muñoz, Rojas, Díaz, Soto, Contreras, Silva, Sepúlveda, Morales, Fuentes, Valenzuela, Araya, Espinoza |
| `country:co` | Andrés, Camilo, Julián, Esteban, Santiago, Felipe | Valentina, Daniela, Natalia, Paula, Mariana, Laura | García, Rodríguez, Martínez, Hernández, Ramírez, Torres, Vargas, Castro, Moreno, Jiménez, Rojas, Ospina |
| `country:mx` | Diego, Emiliano, Alejandro, Ricardo, Eduardo, Arturo | Ximena, Regina, Fernanda, Andrea, Daniela, Mariana | Hernández, García, Martínez, López, González, Rodríguez, Sánchez, Ramírez, Flores, Cruz, Reyes, Morales |
| `country:us` | Michael, Daniel, Ryan, Tyler, Brandon, Kevin | Emily, Ashley, Megan, Lauren, Rachel, Jessica | Johnson, Miller, Davis, Wilson, Anderson, Taylor, Thomas, Moore, Jackson, White, Harris, Clark |
| `country:ca` | Liam, Ethan, Owen, Logan, Nathan, Connor | Olivia, Chloe, Hannah, Avery, Brooke, Sophie | Tremblay, Gagnon, Roy, Côté, Bouchard, Gauthier, Morin, Lavoie, Fortin, MacDonald, Campbell, Stewart |
| `country:gb` | Oliver, Harry, George, James, William, Thomas | Amelia, Isla, Emily, Poppy, Charlotte, Grace | Smith, Jones, Williams, Brown, Evans, Wright, Walker, Robinson, Thompson, Hughes, Edwards, Green |
| `country:ie` | Seán, Cian, Conor, Darragh, Oisín, Ciarán | Aoife, Niamh, Saoirse, Ciara, Róisín, Siobhán | Murphy, Kelly, O'Sullivan, Walsh, Byrne, Ryan, O'Brien, Doyle, McCarthy, Gallagher, Kennedy, Lynch |
| `country:fr` | Lucas, Hugo, Louis, Arthur, Théo, Maxime | Camille, Léa, Manon, Chloé, Inès, Juliette | Martin, Bernard, Dubois, Thomas, Robert, Richard, Petit, Durand, Leroy, Moreau, Laurent, Lefebvre |
| `country:es` | Alejandro, Pablo, Daniel, Javier, Sergio, Adrián | Lucía, María, Paula, Laura, Marta, Alba | García, Fernández, González, Rodríguez, López, Martínez, Sánchez, Pérez, Gómez, Ruiz, Díaz, Moreno |
| `country:pt` | João, Rodrigo, Tiago, Diogo, Miguel, Duarte | Inês, Beatriz, Mariana, Leonor, Matilde, Carolina | Silva, Santos, Ferreira, Pereira, Oliveira, Costa, Rodrigues, Martins, Sousa, Fernandes, Gonçalves, Lopes |
| `country:it` | Marco, Luca, Matteo, Andrea, Lorenzo, Davide | Giulia, Chiara, Francesca, Martina, Sara, Alessia | Rossi, Russo, Ferrari, Esposito, Bianchi, Romano, Colombo, Ricci, Marino, Greco, Bruno, Gallo |
| `country:de` | Lukas, Jonas, Felix, Leon, Maximilian, Tobias | Anna, Lena, Laura, Lea, Hannah, Julia | Müller, Schmidt, Schneider, Fischer, Weber, Meyer, Wagner, Becker, Schulz, Hoffmann, Koch, Richter |
| `country:nl` | Daan, Sem, Lars, Bram, Thijs, Ruben | Emma, Sanne, Lotte, Fleur, Anouk, Iris | de Jong, van den Berg, de Vries, de Boer, Jansen, Bakker, Visser, Smit, Meijer, Mulder, Bos, Vos |
| `country:be` | Arthur, Louis, Jules, Noah, Victor, Lucas | Olivia, Marie, Elise, Louise, Lotte, Charlotte | Peeters, Janssens, Maes, Jacobs, Mertens, Willems, Claes, Goossens, Wouters, Dubois, Lambert, Dupont |
| `country:ch` | Noah, Luca, Jan, Nico, Levin, Fabian | Mia, Lara, Elena, Nina, Alina, Laura | Müller, Meier, Schmid, Keller, Weber, Huber, Schneider, Meyer, Steiner, Fischer, Gerber, Brunner |
| `country:at` | Lukas, Florian, David, Simon, Elias, Fabian | Anna, Sophie, Katharina, Lena, Magdalena, Valentina | Gruber, Huber, Bauer, Wagner, Pichler, Steiner, Moser, Mayer, Hofer, Leitner, Berger, Fuchs |
| `country:se` | Erik, Oscar, William, Axel, Filip, Viktor | Elsa, Maja, Ebba, Wilma, Alva, Saga | Andersson, Johansson, Karlsson, Nilsson, Eriksson, Larsson, Olsson, Persson, Svensson, Gustafsson, Lindberg, Lindström |
| `country:fi` | Mikko, Juho, Eetu, Aleksi, Lauri, Ville | Aino, Emma, Siiri, Venla, Ella, Iida | Korhonen, Virtanen, Mäkinen, Nieminen, Mäkelä, Hämäläinen, Laine, Heikkinen, Koskinen, Järvinen, Lehtonen, Saarinen |
| `country:no` | Jakob, Emil, Henrik, Magnus, Sander, Sindre | Nora, Ingrid, Sofie, Thea, Ida, Maja | Hansen, Johansen, Olsen, Larsen, Andersen, Pedersen, Nilsen, Kristiansen, Jensen, Karlsen, Berg, Haugen |
| `country:dk` | Mads, Frederik, Rasmus, Mikkel, Anders, Søren | Freja, Ida, Mathilde, Sofie, Caroline, Line | Jensen, Nielsen, Hansen, Pedersen, Andersen, Christensen, Larsen, Sørensen, Rasmussen, Jørgensen, Madsen, Kristensen |
| `country:pl` | Jakub, Kacper, Mateusz, Szymon, Piotr, Tomasz | Zuzanna, Julia, Maja, Katarzyna, Agnieszka, Magdalena | Nowak, Kowalski, Wiśniewski, Wójcik, Kowalczyk, Kamiński, Lewandowski, Zieliński, Szymański, Woźniak, Dąbrowski, Kozłowski |
| `country:cz` | Jakub, Jan, Tomáš, Matěj, Ondřej, Lukáš | Tereza, Eliška, Anna, Karolína, Kateřina, Lucie | Novák, Svoboda, Novotný, Dvořák, Černý, Procházka, Kučera, Veselý, Horák, Němec, Marek, Pospíšil |
| `country:jp` | Haruto, Ren, Sota, Yuto, Kenta, Takumi | Yui, Hina, Sakura, Aoi, Mei, Yuna | Sato, Suzuki, Takahashi, Tanaka, Watanabe, Ito, Yamamoto, Nakamura, Kobayashi, Kato, Yoshida, Yamada |
| `country:kr` | Min-jun, Seo-jun, Ji-ho, Do-yun, Hyun-woo, Jae-won | Seo-yeon, Ji-woo, Ha-eun, Min-seo, Su-bin, Ye-jin | Kim, Lee, Park, Choi, Jung, Kang, Cho, Yoon, Jang, Lim, Han, Shin |
| `country:cn` | Wei, Hao, Jun, Lei, Ming, Yang | Fang, Jing, Li, Na, Xin, Yan | Wang, Li, Zhang, Liu, Chen, Yang, Zhao, Huang, Zhou, Wu, Xu, Sun |
| `country:in` | Arjun, Rohan, Vikram, Aditya, Karan, Siddharth | Priya, Ananya, Kavya, Neha, Pooja, Shreya | Sharma, Patel, Singh, Kumar, Gupta, Reddy, Iyer, Nair, Mehta, Joshi, Rao, Kapoor |
| `country:au` | Jack, Cooper, Riley, Lachlan, Mitchell, Hayden | Chloe, Matilda, Zoe, Isabella, Ruby, Jasmine | Smith, Jones, Williams, Brown, Wilson, Taylor, Johnson, White, Martin, Anderson, Thompson, Kelly |
| `country:nz` | Liam, Mason, Jack, Hunter, Nikau, Tama | Charlotte, Isla, Aroha, Mia, Harper, Ruby | Smith, Wilson, Williams, Brown, Taylor, Jones, Walker, Ngata, Parata, Thompson, Campbell, Clarke |
| `country:za` | Thabo, Sipho, Ruan, Johan, Kagiso, Lwazi | Naledi, Lerato, Anika, Zanele, Thandi, Lindiwe | van der Merwe, Nkosi, Dlamini, Mokoena, Botha, Naidoo, Khumalo, Ndlovu, Pretorius, Mahlangu, Steyn, Molefe |
| `country:ae` | Mohammed, Ahmed, Khalid, Saeed, Omar, Rashid | Fatima, Mariam, Aisha, Noura, Shamma, Hessa | Al Mansoori, Al Nuaimi, Al Hammadi, Al Ketbi, Al Suwaidi, Al Mazrouei, Al Shamsi, Al Dhaheri, Al Mheiri, Al Falasi, Al Kaabi, Al Marzooqi |

## 3. Decisões do criador

| ID | Ponto | Recomendação |
| --- | --- | --- |
| N1 | Aprovar as 32 bibliotecas | Aprovar |
| N2 | 12 + 12 por país na 0.2.0: **144 combinações por país** (≈ 4.600 no total dos 32; a rev. 1.0 dizia por engano ≈ 4.600 por país, apontado pelo FEM-CCD no #158). Suficiente para o mercado de 105; **insuficiente para as 41 equipes rivais** (DEV-025), que exigem ampliar antes (PEND-CONT002-01) | Aprovada em 25/12/2026 00:12 para a 0.2.0 |

## 4. Pendências

- **PEND-CONT002-01:** ampliar as bibliotecas (por exemplo, 30 prenomes e 30 sobrenomes por país, 900 combinações) antes da DEV-025, que gera os funcionários e pilotos das 41 equipes. Decisão do criador.

## 5. Revisão

Revisão documental por FEM-CCH. Sem alteração de código. Pacote CCGS 1.3.0 não lido (documental, indisponível nesta sessão).
