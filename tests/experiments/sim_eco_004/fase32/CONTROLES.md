# IND32 · Referências anteriores ao portão

Somente anos 1–100 completos dos mundos 530001 e 530002. Cada braço fornece 8.400 registros equipe-ano. Não houve repetição integral. A IND30 inclui mercado fechado, capacidade ampliada e D113–125. T4 não é o cenário de partida.

| Cenário | GPs Bronze | Silver | Gold | Insolvências equipe-ano |
|---|---:|---:|---:|---:|
| T3 | 22,43 | 22,87 | 22,82 | 225 |
| T4 | 18,87 | 18,52 | 17,69 | 80 |
| EXP-AB | 1,08 | 12,32 | 21,50 | 142 |
| IND30 | 18,77 | 18,88 | 19,89 | 212 |

![GPs por categoria e janela](graficos/controles.png)

A Bronze da IND30 caiu de mediana 24 nos anos 1–5 para 21 nos anos 51–100 em ambos os mundos. O corte de 22 por janela é hipótese do coordenador D85. Na IND30, M1 global ficou em 85,90% e 86,47%, abaixo dos 99%. A fabricação representa 100% das aquisições por construção do cenário. A pior incidência anual M3 de insolvências foi de 4 em 42 em cada semente, abaixo de 10%. Ao longo das 100 temporadas, 42 e 39 identidades passaram por insolvência. Esses indicadores medem horizontes distintos.

## Como ler as tabelas

- [Janelas](tabelas/janelas.csv) apresenta 843 combinações observadas de cenário, semente, categoria, perfil e janela. [Categorias](tabelas/categorias.csv) agrega as sementes. GP_media, cash, debt e materials são médias por equipe-ano. M1 é a proporção de sessões disputadas, contando 96 por equipe-ano. Os outros campos numéricos de atividade são totais. Valores monetários em centavos nominais, receita sem crédito. Promoções e rebaixamentos derivados da mudança observada no registro seguinte, portanto sem destino após o ano 100.
- sessao_0 e sessao_1 são treinos, sessao_2 classificação e sessao_3 corrida. T4 não tem essa abertura no anual. Espaços vazios não representam zeros. [Concentração](tabelas/titulos.csv) usa a soma dos quadrados das frações de títulos por identidade.
- [Saúde](tabelas/saude.csv) traz indicadores D26-B e M1–3. Correlação indefinida quando a variável é constante fica em branco. M2_obtidas considera ordens de fábrica e aquisições externas. Não mede instalações ou valor. [D85](tabelas/D85.csv) conserva as quatro janelas originais além das seis janelas da continuação 32.
- Dois mundos não permitem atribuir diferenças a uma decisão isolada. As linhas da IND30 não são resultados da IND32.
