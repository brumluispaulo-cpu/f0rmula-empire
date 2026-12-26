# CONT-002 — Bibliotecas de nomes por nacionalidade

**Revisão 2.1 · 25/12/2026 · Claude Code (FEM-CCD) · Motorsport Empire · Fórmula Empire (en: Formula Empire)** — acrescenta `familyNamesFeminine` à Polônia e à República Tcheca (PEND-CONT002-02) e atualiza a regra de sorteio para a da DEV-021+022 rev. 1.3. Aprovada pelo criador em 25/12/2026 16:07; entra depois da DEV-019+020 (PR nº 165).

**Revisão 2.0 · 25/12/2026 · Claude Code (FEM-CCD)** — amplia as bibliotecas para 30 prenomes e 30 sobrenomes por país (J7) e acrescenta as combinações proibidas (K3).

**Revisão 1.1 · 25/12/2026 · Claude Chat (FEM-CCH)** — corrige a conta de combinações (144 por país, não ≈ 4.600) e registra a PEND-CONT002-01.

**Revisão 1.0 · 25/12/2026 · Claude Chat (FEM-CCH)**

**Conteúdo proposto, para aprovação do criador.** Entrega própria pela decisão H8 da DEV-019+020 (criador, 25/12/2026 00:03). A ampliação e as combinações proibidas vêm das decisões J7 (14:38) e K3 (15:30) de 25/12/2026, na DEV-021+022.

## 0. Fontes

| Fonte | Uso |
| --- | --- |
| GDD-MESTRE 030.07 e 030.09 | Pilotos sem reproduzir identidade real; bibliotecas de nomes por nacionalidade |
| GDD-CONSOLIDADO §1 (identidade autoral) | Pessoas fictícias, sem reproduzir pessoas reais |
| [`DEV-019-020.md`](DEV-019-020.md) §4.4 | Nome sorteado da biblioteca do país da pessoa |
| [`DEV-021-022.md`](DEV-021-022.md) rev. 1.3 §4.2 e §10 | J4, J7, K3 e a regra de sorteio |
| `data/catalogs/v2/countries.json` | 32 países |
| Wikidata e Wikipedia, consultados em 25/12/2026 | Homônimos ([lista e fontes](CONT-002-COMBINACOES-PROIBIDAS.md)) |

## 1. Formato

`catalog:person_names`: um registro por país.

| Campo | Conteúdo |
| --- | --- |
| `id`, `countryId`, `status` | Como na rev. 1.1: `person_names:<país>`, o país e `"active"` |
| `givenNames` | 30 prenomes: 15 masculinos e depois 15 femininos. A posição define a forma do sobrenome |
| `familyNames` | 30 sobrenomes |
| `familyNamesFeminine` | **Novo na 2.1, só em `country:pl` e `country:cz`.** 30 sobrenomes, alinhados um a um com `familyNames`; o que não varia se repete igual |
| `forbiddenCombinations` | Lista de `{"given", "family"}`, na ordem do anexo, com o texto idêntico ao das listas do país. Com prenome feminino em `pl` e `cz`, `family` é a forma de `familyNamesFeminine` |

Exemplo, em `person_names:es`: `"forbiddenCombinations": [{"given": "Sergio", "family": "Pérez"}, …]`.

**Forma do sobrenome.** Sorteia-se a posição do sobrenome, como hoje, sem sorteio a mais. Se o prenome sorteado é um dos 15 últimos e o país tem `familyNamesFeminine`, o texto vem dessa lista, na mesma posição; senão, vem de `familyNames`. Nos outros 30 países o campo não existe. Exemplo: Ewa + 2º sobrenome → "Ewa Kowalska"; Piotr + 2º sobrenome → "Piotr Kowalski".

**Invariantes:** 32 registros, um por país do catálogo; 30 prenomes e 30 sobrenomes, sem repetição dentro do país; `familyNamesFeminine`, quando existe, tem 30 itens sem repetição; cada combinação proibida usa um prenome do país e um sobrenome da lista que vale para esse prenome, e aparece uma vez; todo país mantém combinações permitidas; texto UTF-8 com acentos preservados.

**Ordem (rev. 2.0).** Os 6 + 6 prenomes e os 12 sobrenomes da rev. 1.1 continuam, no começo de cada grupo. Como os prenomes femininos passam para depois dos 15 masculinos, a posição deles muda. O tamanho das listas também muda, e com ele os sorteios e os testes golden. A rev. 2.1 não muda posições nem quantidades: com a mesma carreira, saem as mesmas pessoas, só com o sobrenome na forma feminina.

**Pessoas fictícias.** Os nomes são prenomes e sobrenomes comuns de cada país; a pessoa resulta da combinação sorteada, sem intenção de reproduzir alguém real.

## 2. Combinações proibidas (K3)

São **1.494 combinações** de 28.800 possíveis (5,2%), em [`CONT-002-COMBINACOES-PROIBIDAS.md`](CONT-002-COMBINACOES-PROIBIDAS.md), com quem é o homônimo, o critério e a fonte de cada uma. O país com mais proibições é `country:gb`, com 133, e ainda tem 767 permitidas.

A regra de sorteio é a da DEV-021+022 rev. 1.3 §4.2: o sobrenome é sorteado só entre os permitidos para o prenome sorteado, sem sorteio adicional. Vale para toda pessoa gerada, funcionários e pilotos. Em `pl` e `cz`, os permitidos para um prenome feminino se conferem com a forma feminina.

## 3. Bibliotecas

| País | Prenomes (masculinos) | Prenomes (femininos) | Sobrenomes | Proibidas |
| --- | --- | --- | --- | ---: |
| `country:br` | Lucas, Gabriel, Rafael, Thiago, Bruno, Felipe, Gustavo, Leonardo, Matheus, Rodrigo, Vinícius, Henrique, Caio, Murilo, Renan | Ana, Juliana, Camila, Larissa, Beatriz, Fernanda, Patrícia, Mariana, Letícia, Bruna, Carolina, Isabela, Natália, Vanessa, Renata | Silva, Santos, Oliveira, Souza, Pereira, Costa, Carvalho, Almeida, Ribeiro, Gomes, Martins, Rocha, Barbosa, Cardoso, Teixeira, Moreira, Correia, Nogueira, Batista, Freitas, Campos, Duarte, Monteiro, Vieira, Machado, Azevedo, Farias, Pinheiro, Rezende, Siqueira | 106 |
| `country:ar` | Martín, Santiago, Facundo, Nicolás, Joaquín, Agustín, Ignacio, Tomás, Lautaro, Ezequiel, Gonzalo, Bautista, Leandro, Ramiro, Emiliano | Valentina, Camila, Lucía, Florencia, Agustina, Sofía, Micaela, Rocío, Julieta, Milagros, Carolina, Victoria, Abril, Paula, Belén | González, Rodríguez, Fernández, López, Martínez, Pérez, Romero, Sosa, Álvarez, Benítez, Acosta, Medina, Herrera, Suárez, Aguirre, Giménez, Gutiérrez, Molina, Castro, Ortiz, Silva, Núñez, Luna, Cabrera, Ferreyra, Godoy, Domínguez, Peralta, Vega, Quiroga | 33 |
| `country:cl` | Benjamín, Matías, Vicente, Cristóbal, Diego, Sebastián, Tomás, Joaquín, Ignacio, Felipe, Rodrigo, Gonzalo, Camilo, Maximiliano, Bastián | Isidora, Antonella, Catalina, Javiera, Constanza, Fernanda, Francisca, Camila, Daniela, Valentina, Carolina, Macarena, Pía, Sofía, Paz | Muñoz, Rojas, Díaz, Soto, Contreras, Silva, Sepúlveda, Morales, Fuentes, Valenzuela, Araya, Espinoza, Tapia, Reyes, Gutiérrez, Castillo, Vásquez, Riquelme, Figueroa, Miranda, Bravo, Vergara, Carrasco, Cortés, Sandoval, Garrido, Núñez, Jara, Vera, Aravena | 14 |
| `country:co` | Andrés, Camilo, Julián, Esteban, Santiago, Felipe, Juan, Mateo, Nicolás, Sebastián, Daniel, Óscar, Jhon, Fabián, Mauricio | Valentina, Daniela, Natalia, Paula, Mariana, Laura, Catalina, Alejandra, Carolina, Juliana, Manuela, Ángela, Diana, Luisa, Sara | García, Rodríguez, Martínez, Hernández, Ramírez, Torres, Vargas, Castro, Moreno, Jiménez, Rojas, Ospina, López, González, Pérez, Sánchez, Díaz, Gómez, Muñoz, Ortiz, Cárdenas, Restrepo, Giraldo, Mejía, Osorio, Zapata, Valencia, Quintero, Salazar, Rincón | 44 |
| `country:mx` | Diego, Emiliano, Alejandro, Ricardo, Eduardo, Arturo, Luis, Jorge, Santiago, Rodrigo, Iván, Héctor, Gerardo, Raúl, Leonardo | Ximena, Regina, Fernanda, Andrea, Daniela, Mariana, Paulina, Valeria, Alejandra, Renata, Itzel, Karla, Verónica, Mónica, Abigail | Hernández, García, Martínez, López, González, Rodríguez, Sánchez, Ramírez, Flores, Cruz, Reyes, Morales, Pérez, Gómez, Díaz, Torres, Rivera, Ortiz, Gutiérrez, Chávez, Ramos, Mendoza, Aguilar, Castillo, Vázquez, Guerrero, Medina, Rojas, Salazar, Delgado | 61 |
| `country:us` | Michael, Daniel, Ryan, Tyler, Brandon, Kevin, Christopher, Matthew, Joshua, Andrew, Justin, Kyle, Cody, Derek, Travis | Emily, Ashley, Megan, Lauren, Rachel, Jessica, Sarah, Amanda, Nicole, Lindsey, Brittany, Kayla, Hannah, Erin, Kelsey | Johnson, Miller, Davis, Wilson, Anderson, Taylor, Thomas, Moore, Jackson, White, Harris, Clark, Martin, Thompson, Lewis, Walker, Hall, Allen, Young, King, Wright, Hill, Green, Adams, Baker, Nelson, Carter, Mitchell, Roberts, Turner | 109 |
| `country:ca` | Liam, Ethan, Owen, Logan, Nathan, Connor, Noah, Lucas, Jacob, Benjamin, Mathieu, Gabriel, Tristan, Carter, Evan | Olivia, Chloe, Hannah, Avery, Brooke, Sophie, Emma, Madison, Claire, Audrey, Maude, Leah, Jenna, Gabrielle, Megan | Tremblay, Gagnon, Roy, Côté, Bouchard, Gauthier, Morin, Lavoie, Fortin, MacDonald, Campbell, Stewart, Smith, Brown, Martin, Wilson, Taylor, Bélanger, Pelletier, Gagné, Lévesque, Bergeron, Leblanc, Girard, Fraser, MacLeod, Reid, Murray, Ross, Simard | 18 |
| `country:gb` | Oliver, Harry, George, James, William, Thomas, Jack, Charlie, Samuel, Joseph, Daniel, Matthew, Lewis, Callum, Jacob | Amelia, Isla, Emily, Poppy, Charlotte, Grace, Sophie, Olivia, Jessica, Lucy, Alice, Megan, Hannah, Eleanor, Rebecca | Smith, Jones, Williams, Brown, Evans, Wright, Walker, Robinson, Thompson, Hughes, Edwards, Green, Taylor, Davies, Wilson, Johnson, Roberts, White, Hall, Clarke, Jackson, Wood, Turner, Hill, Cooper, Morris, Ward, Baker, Harrison, Bennett | 133 |
| `country:ie` | Seán, Cian, Conor, Darragh, Oisín, Ciarán, Patrick, Michael, Eoin, Cathal, Fionn, Liam, Declan, Rory, Pádraig | Aoife, Niamh, Saoirse, Ciara, Róisín, Siobhán, Orla, Gráinne, Sinéad, Caoimhe, Clodagh, Emer, Aisling, Deirdre, Maeve | Murphy, Kelly, O'Sullivan, Walsh, Byrne, Ryan, O'Brien, Doyle, McCarthy, Gallagher, Kennedy, Lynch, O'Connor, O'Neill, O'Reilly, Dunne, Murray, Quinn, Moore, McLoughlin, Carroll, Connolly, Daly, Wilson, Nolan, Brennan, Burke, Collins, Campbell, Clarke | 32 |
| `country:fr` | Lucas, Hugo, Louis, Arthur, Théo, Maxime, Antoine, Nicolas, Julien, Clément, Baptiste, Romain, Alexandre, Paul, Quentin | Camille, Léa, Manon, Chloé, Inès, Juliette, Pauline, Marion, Élise, Clara, Mathilde, Lucie, Anaïs, Margaux, Charlotte | Martin, Bernard, Dubois, Thomas, Robert, Richard, Petit, Durand, Leroy, Moreau, Laurent, Lefebvre, Simon, Michel, Garcia, David, Bertrand, Roux, Vincent, Fournier, Morel, Girard, André, Mercier, Dupont, Lambert, Bonnet, François, Martinez, Legrand | 23 |
| `country:es` | Alejandro, Pablo, Daniel, Javier, Sergio, Adrián, Carlos, Álvaro, Diego, Jorge, Rubén, Iván, Marcos, Hugo, Víctor | Lucía, María, Paula, Laura, Marta, Alba, Carmen, Cristina, Irene, Sara, Elena, Andrea, Claudia, Raquel, Patricia | García, Fernández, González, Rodríguez, López, Martínez, Sánchez, Pérez, Gómez, Ruiz, Díaz, Moreno, Álvarez, Muñoz, Romero, Alonso, Gutiérrez, Navarro, Torres, Domínguez, Vázquez, Ramos, Gil, Ramírez, Serrano, Blanco, Molina, Morales, Suárez, Ortega | 109 |
| `country:pt` | João, Rodrigo, Tiago, Diogo, Miguel, Duarte, Francisco, Martim, Afonso, Gonçalo, Pedro, Ricardo, Nuno, Bernardo, Rui | Inês, Beatriz, Mariana, Leonor, Matilde, Carolina, Ana, Maria, Marta, Joana, Rita, Sofia, Catarina, Francisca, Filipa | Silva, Santos, Ferreira, Pereira, Oliveira, Costa, Rodrigues, Martins, Sousa, Fernandes, Gonçalves, Lopes, Marques, Gomes, Ribeiro, Carvalho, Almeida, Pinto, Alves, Dias, Teixeira, Monteiro, Mendes, Soares, Moreira, Vieira, Nunes, Correia, Cardoso, Rocha | 93 |
| `country:it` | Marco, Luca, Matteo, Andrea, Lorenzo, Davide, Alessandro, Francesco, Riccardo, Simone, Federico, Gabriele, Stefano, Nicola, Tommaso | Giulia, Chiara, Francesca, Martina, Sara, Alessia, Elisa, Valentina, Silvia, Federica, Ilaria, Beatrice, Anna, Giorgia, Eleonora | Rossi, Russo, Ferrari, Esposito, Bianchi, Romano, Colombo, Ricci, Marino, Greco, Bruno, Gallo, Conti, De Luca, Mancini, Costa, Giordano, Rizzo, Lombardi, Moretti, Barbieri, Fontana, Santoro, Mariani, Rinaldi, Caruso, Ferrara, Galli, Martini, Leone | 31 |
| `country:de` | Lukas, Jonas, Felix, Leon, Maximilian, Tobias, Niklas, Paul, Jan, Moritz, Philipp, Florian, Simon, Stefan, Matthias | Anna, Lena, Laura, Lea, Hannah, Julia, Sophie, Marie, Katharina, Johanna, Clara, Franziska, Nele, Paula, Melanie | Müller, Schmidt, Schneider, Fischer, Weber, Meyer, Wagner, Becker, Schulz, Hoffmann, Koch, Richter, Bauer, Klein, Wolf, Schröder, Neumann, Schwarz, Zimmermann, Braun, Krüger, Hofmann, Hartmann, Lange, Werner, Krause, Lehmann, Köhler, Maier, Vogel | 49 |
| `country:nl` | Daan, Sem, Lars, Bram, Thijs, Ruben, Jeroen, Pieter, Sven, Koen, Jasper, Stijn, Tim, Maarten, Niels | Emma, Sanne, Lotte, Fleur, Anouk, Iris, Eva, Femke, Roos, Marieke, Ilse, Noor, Maaike, Esther, Tess | de Jong, van den Berg, de Vries, de Boer, Jansen, Bakker, Visser, Smit, Meijer, Mulder, Bos, Vos, van Dijk, de Groot, Dekker, Brouwer, de Wit, Dijkstra, Smits, de Graaf, van der Meer, Kok, Jacobs, Vermeulen, van Leeuwen, Hendriks, van der Linden, Kuipers, Peeters, Schouten | 8 |
| `country:be` | Arthur, Louis, Jules, Noah, Victor, Lucas, Thomas, Maxime, Simon, Wout, Robbe, Dries, Pieter, Mathias, Nicolas | Olivia, Marie, Elise, Louise, Lotte, Charlotte, Emma, Camille, Julie, Manon, Hanne, Lien, Eline, Sarah, Fien | Peeters, Janssens, Maes, Jacobs, Mertens, Willems, Claes, Goossens, Wouters, Dubois, Lambert, Dupont, De Smet, Van Damme, Martin, Leclercq, Lemmens, Michiels, Hermans, Declercq, Vermeulen, Aerts, Pauwels, Bogaert, Cools, Verhoeven, Denis, Laurent, Renard, Lenaerts | 12 |
| `country:ch` | Noah, Luca, Jan, Nico, Levin, Fabian, David, Simon, Marco, Yannick, Reto, Beat, Lukas, Matthias, Loïc | Mia, Lara, Elena, Nina, Alina, Laura, Sophie, Chloé, Lea, Sarina, Céline, Anja, Martina, Fabienne, Carla | Müller, Meier, Schmid, Keller, Weber, Huber, Schneider, Meyer, Steiner, Fischer, Gerber, Brunner, Baumann, Frei, Moser, Zimmermann, Graf, Wyss, Roth, Suter, Bachmann, Bühler, Kunz, Hofmann, Lüthi, Studer, Marti, Favre, Rochat, Bernasconi | 14 |
| `country:at` | Lukas, Florian, David, Simon, Elias, Fabian, Maximilian, Jakob, Tobias, Stefan, Markus, Michael, Matthias, Johannes, Philipp | Anna, Sophie, Katharina, Lena, Magdalena, Valentina, Julia, Laura, Theresa, Elisabeth, Verena, Eva, Barbara, Nina, Carina | Gruber, Huber, Bauer, Wagner, Pichler, Steiner, Moser, Mayer, Hofer, Leitner, Berger, Fuchs, Eder, Fischer, Schmid, Winkler, Weber, Schwarz, Maier, Schneider, Reiter, Mayr, Schmidt, Wimmer, Egger, Brunner, Lang, Baumgartner, Auer, Binder | 38 |
| `country:se` | Erik, Oscar, William, Axel, Filip, Viktor, Lucas, Gustav, Hugo, Johan, Anton, Emil, Mattias, Jonas, Linus | Elsa, Maja, Ebba, Wilma, Alva, Saga, Alice, Astrid, Linnea, Klara, Hanna, Sara, Malin, Elin, Frida | Andersson, Johansson, Karlsson, Nilsson, Eriksson, Larsson, Olsson, Persson, Svensson, Gustafsson, Lindberg, Lindström, Pettersson, Jonsson, Jansson, Hansson, Bengtsson, Nyström, Lindgren, Axelsson, Bergström, Lundberg, Lundgren, Berglund, Mattsson, Fredriksson, Sandberg, Henriksson, Forsberg, Sjöberg | 46 |
| `country:fi` | Mikko, Juho, Eetu, Aleksi, Lauri, Ville, Antti, Janne, Olli, Tuomas, Matti, Jere, Otto, Teemu, Sami | Aino, Emma, Siiri, Venla, Ella, Iida, Hanna, Laura, Emilia, Sanni, Heidi, Katri, Anni, Saara, Noora | Korhonen, Virtanen, Mäkinen, Nieminen, Mäkelä, Hämäläinen, Laine, Heikkinen, Koskinen, Järvinen, Lehtonen, Saarinen, Heikkilä, Tuominen, Salminen, Salonen, Turunen, Niemi, Laitinen, Salo, Rantanen, Karjalainen, Jokinen, Mattila, Savolainen, Lahtinen, Ahonen, Leppänen, Kallio, Hiltunen | 20 |
| `country:no` | Jakob, Emil, Henrik, Magnus, Sander, Sindre, Lars, Kristian, Jonas, Andreas, Mathias, Martin, Håkon, Eirik, Ole | Nora, Ingrid, Sofie, Thea, Ida, Maja, Emma, Hanna, Marte, Silje, Kristine, Astrid, Julie, Marit, Camilla | Hansen, Johansen, Olsen, Larsen, Andersen, Pedersen, Nilsen, Kristiansen, Jensen, Karlsen, Berg, Haugen, Johannessen, Halvorsen, Jacobsen, Moen, Iversen, Strand, Solberg, Eide, Bakken, Lund, Dahl, Lie, Hauge, Knutsen, Amundsen, Sandvik, Myhre, Ødegård | 18 |
| `country:dk` | Mads, Frederik, Rasmus, Mikkel, Anders, Søren, Christian, Mathias, Jonas, Kasper, Emil, Nikolaj, Simon, Lasse, Jeppe | Freja, Ida, Mathilde, Sofie, Caroline, Line, Emma, Julie, Anne, Cecilie, Camilla, Maria, Signe, Louise, Astrid | Jensen, Nielsen, Hansen, Pedersen, Andersen, Christensen, Larsen, Sørensen, Rasmussen, Jørgensen, Madsen, Kristensen, Olsen, Thomsen, Christiansen, Poulsen, Johansen, Møller, Mortensen, Knudsen, Jakobsen, Olesen, Lind, Holm, Schmidt, Lund, Kjær, Bach, Friis, Mikkelsen | 52 |
| `country:pl` | Jakub, Kacper, Mateusz, Szymon, Piotr, Tomasz, Michał, Marcin, Paweł, Bartosz, Krzysztof, Adam, Wojciech, Filip, Dawid | Zuzanna, Julia, Maja, Katarzyna, Agnieszka, Magdalena, Anna, Aleksandra, Natalia, Joanna, Karolina, Małgorzata, Monika, Oliwia, Ewa | Nowak, Kowalski, Wiśniewski, Wójcik, Kowalczyk, Kamiński, Lewandowski, Zieliński, Szymański, Woźniak, Dąbrowski, Kozłowski, Mazur, Krawczyk, Kaczmarek, Zając, Król, Wieczorek, Wróbel, Stępień, Pawlak, Dudek, Walczak, Sikora, Baran, Duda, Szewczyk, Pietrzak, Marciniak, Bąk | 24 |
| `country:cz` | Jakub, Jan, Tomáš, Matěj, Ondřej, Lukáš, Martin, Petr, Filip, Vojtěch, Adam, Marek, Michal, David, Daniel | Tereza, Eliška, Anna, Karolína, Kateřina, Lucie, Barbora, Veronika, Nikola, Adéla, Markéta, Petra, Hana, Lenka, Zuzana | Novák, Svoboda, Novotný, Dvořák, Černý, Procházka, Kučera, Veselý, Horák, Němec, Marek, Pospíšil, Krejčí, Hájek, Král, Jelínek, Růžička, Beneš, Fiala, Sedláček, Doležal, Zeman, Kolář, Navrátil, Čermák, Vaněk, Urban, Blažek, Kříž, Kovář | 33 |
| `country:jp` | Haruto, Ren, Sota, Yuto, Kenta, Takumi, Daiki, Kaito, Ryota, Shota, Yuki, Naoki, Hiroto, Kazuki, Tatsuya | Yui, Hina, Sakura, Aoi, Mei, Yuna, Misaki, Haruka, Nanami, Ayaka, Rina, Kana, Mio, Asuka, Chihiro | Sato, Suzuki, Takahashi, Tanaka, Watanabe, Ito, Yamamoto, Nakamura, Kobayashi, Kato, Yoshida, Yamada, Sasaki, Matsumoto, Inoue, Kimura, Hayashi, Saito, Shimizu, Yamaguchi, Mori, Ikeda, Hashimoto, Ishikawa, Ogawa, Maeda, Okada, Hasegawa, Fujita, Goto | 95 |
| `country:kr` | Min-jun, Seo-jun, Ji-ho, Do-yun, Hyun-woo, Jae-won, Ji-hoon, Seung-ho, Dong-hyun, Sang-woo, Joon-ho, Tae-yang, Sung-min, Ye-jun, Jin-woo | Seo-yeon, Ji-woo, Ha-eun, Min-seo, Su-bin, Ye-jin, Ji-eun, Yoo-jin, Hye-jin, Eun-ji, So-yeon, Da-eun, Chae-won, Mi-rae, Soo-ah | Kim, Lee, Park, Choi, Jung, Kang, Cho, Yoon, Jang, Lim, Han, Shin, Oh, Seo, Kwon, Hwang, Ahn, Song, Ryu, Jeon, Hong, Ko, Moon, Yang, Son, Bae, Baek, Heo, Nam, Yoo | 42 |
| `country:cn` | Wei, Hao, Jun, Lei, Ming, Yang, Tao, Qiang, Bo, Peng, Chao, Gang, Kai, Rui, Long | Fang, Jing, Li, Na, Xin, Yan, Mei, Hui, Yue, Ting, Lan, Qian, Xue, Dan, Ying | Wang, Li, Zhang, Liu, Chen, Yang, Zhao, Huang, Zhou, Wu, Xu, Sun, Ma, Zhu, Hu, Guo, He, Lin, Gao, Luo, Zheng, Liang, Xie, Song, Tang, Deng, Feng, Han, Cao, Peng | 113 |
| `country:in` | Arjun, Rohan, Vikram, Aditya, Karan, Siddharth, Rahul, Nikhil, Varun, Ishaan, Manish, Rajesh, Sanjay, Kunal, Dev | Priya, Ananya, Kavya, Neha, Pooja, Shreya, Aditi, Divya, Isha, Meera, Nisha, Riya, Sneha, Tanvi, Lakshmi | Sharma, Patel, Singh, Kumar, Gupta, Reddy, Iyer, Nair, Mehta, Joshi, Rao, Kapoor, Verma, Shah, Desai, Kulkarni, Menon, Pillai, Chopra, Malhotra, Bhatt, Mishra, Pandey, Agarwal, Chauhan, Naidu, Banerjee, Das, Ghosh, Saxena | 28 |
| `country:au` | Jack, Cooper, Riley, Lachlan, Mitchell, Hayden, Joshua, Thomas, Angus, Hamish, Blake, Nathan, Bailey, Darcy, Lucas | Chloe, Matilda, Zoe, Isabella, Ruby, Jasmine, Emily, Georgia, Sienna, Tahlia, Lauren, Amelia, Imogen, Holly, Bronte | Smith, Jones, Williams, Brown, Wilson, Taylor, Johnson, White, Martin, Anderson, Thompson, Kelly, Walker, Harris, Lee, Ryan, Robinson, Murphy, Campbell, Evans, Edwards, Mitchell, Cooper, Hughes, Fraser, Ross, Bennett, Marshall, Gibson, Palmer | 39 |
| `country:nz` | Liam, Mason, Jack, Hunter, Nikau, Tama, Oliver, James, Samuel, Blair, Caleb, Wiremu, Finn, Cameron, Rawiri | Charlotte, Isla, Aroha, Mia, Harper, Ruby, Olivia, Sophie, Emma, Hana, Anahera, Kiri, Georgia, Bella, Paige | Smith, Wilson, Williams, Brown, Taylor, Jones, Walker, Ngata, Parata, Thompson, Campbell, Clarke, Anderson, Scott, Robinson, Stewart, Young, Mitchell, Martin, Morgan, Harris, King, Edwards, Henare, Tipene, Rangi, McKenzie, Fraser, Baker, Marshall | 45 |
| `country:za` | Thabo, Sipho, Ruan, Johan, Kagiso, Lwazi, Pieter, Hendrik, Bongani, Themba, Tshepo, Jaco, Mandla, Lungelo, Dylan | Naledi, Lerato, Anika, Zanele, Thandi, Lindiwe, Nomvula, Palesa, Annelie, Chantelle, Nokuthula, Refilwe, Elmarie, Ayanda, Megan | van der Merwe, Nkosi, Dlamini, Mokoena, Botha, Naidoo, Khumalo, Ndlovu, Pretorius, Mahlangu, Steyn, Molefe, Mthembu, Mabena, Mahlaba, Sithole, Zulu, Maseko, Motaung, Radebe, Coetzee, Fourie, Venter, du Plessis, Jacobs, Smith, Govender, Pillay, Zwane, van Wyk | 4 |
| `country:ae` | Mohammed, Ahmed, Khalid, Saeed, Omar, Rashid, Hamad, Sultan, Majid, Abdullah, Faisal, Salem, Yousef, Mansour, Hassan | Fatima, Mariam, Aisha, Noura, Shamma, Hessa, Maryam, Alia, Latifa, Salama, Moza, Amna, Reem, Hind, Sheikha | Al Mansoori, Al Nuaimi, Al Hammadi, Al Ketbi, Al Suwaidi, Al Mazrouei, Al Shamsi, Al Dhaheri, Al Mheiri, Al Falasi, Al Kaabi, Al Marzooqi, Al Blooshi, Al Zaabi, Al Ali, Al Muhairi, Al Qubaisi, Al Romaithi, Al Ameri, Al Junaibi, Al Tunaiji, Al Shehhi, Al Naqbi, Al Hajri, Al Nahdi, Al Hosani, Al Darmaki, Al Kendi, Al Awadhi, Al Qemzi | 8 |

### 3.1 Sobrenomes na forma feminina (`familyNamesFeminine`)

Mesma ordem da coluna "Sobrenomes" da tabela anterior.

| País | Sobrenomes femininos |
| --- | --- |
| `country:pl` | Nowak, Kowalska, Wiśniewska, Wójcik, Kowalczyk, Kamińska, Lewandowska, Zielińska, Szymańska, Woźniak, Dąbrowska, Kozłowska, Mazur, Krawczyk, Kaczmarek, Zając, Król, Wieczorek, Wróbel, Stępień, Pawlak, Dudek, Walczak, Sikora, Baran, Duda, Szewczyk, Pietrzak, Marciniak, Bąk |
| `country:cz` | Nováková, Svobodová, Novotná, Dvořáková, Černá, Procházková, Kučerová, Veselá, Horáková, Němcová, Marková, Pospíšilová, Krejčí, Hájková, Králová, Jelínková, Růžičková, Benešová, Fialová, Sedláčková, Doležalová, Zemanová, Kolářová, Navrátilová, Čermáková, Vaňková, Urbanová, Blažková, Křížová, Kovářová |

- **Polonês:** só variam os terminados em *-ski*, que passam a *-ska* (8 dos 30). Os demais, como Nowak e Wójcik, servem aos dois gêneros.
- **Tcheco:** varia tudo, menos Krejčí. Os adjetivos em *-ý* passam a *-á* (Novotná, Černá, Veselá); os demais recebem *-ová*, com as mudanças usuais do radical (Marek → Marková, Němec → Němcová, Vaněk → Vaňková).

## 4. Decisões do criador

| ID | Ponto | Situação |
| --- | --- | --- |
| N1 | 32 bibliotecas da rev. 1.0 | Mantidas nesta revisão |
| N2 | 12 + 12 por país na 0.2.0 | Aprovada em 25/12/2026 00:12; substituída pela J7 (30 + 30) |
| N3 | 18 prenomes e 18 sobrenomes novos de cada país | Integrados à `main` pelo PR nº 166 em 25/12/2026 |
| N4 | Combinações proibidas e critérios do anexo §1 | Integrados à `main` pelo PR nº 166 em 25/12/2026 |
| N5 | Aplicar a proibição também aos funcionários da DEV-019+020 | Coberto pela DEV-021+022 rev. 1.3 (R3) |
| N6 | Formas femininas da §3.1 e regra de uso da §1, sem sorteio a mais | Aprovada em 25/12/2026 16:07. Entra depois do PR nº 165 |

## 5. Pendências

- **PEND-CONT002-01:** atendida pela rev. 2.0 (30 + 30, 900 combinações por país).
- **PEND-CONT002-02:** conteúdo atendido pela rev. 2.1 (§3.1).
- **PEND-CONT002-03:** a lista reflete as fontes de 25/12/2026. Convém refazer a consulta antes de cada release com nomes novos, porque surgem pilotos e atletas todo ano.
- **PEND-CONT002-04 (atendida pela DEV-021+022, catálogo 2.5.0):** levar a rev. 2.1 ao catálogo. O PR nº 165 usa a rev. 2.0, sem as formas femininas. Depois dele, falta acrescentar `familyNamesFeminine` ao `person_names`, ao esquema e ao validador, trocar os 9 pares proibidos que mudam de grafia e aplicar a regra da §1 na geração. A entrega e a versão do catálogo ficam a definir pelo criador.

## 6. Revisão

Revisão documental por FEM-CCD. Conferidos por script: 32 países, 15 + 15 + 30 nomes sem repetição (inclusive sem acento), nomes da rev. 1.1 preservados, cada combinação proibida formada por nomes das listas do país e sem repetição. Na rev. 2.1: 30 formas femininas por país, alinhadas; combinações proibidas nas mesmas posições da rev. 2.0; os outros 30 países sem mudança. Sem alteração de código: `code-review` não aplicado. Pacote CCGS 1.3.0 não lido (indisponível nesta sessão).
