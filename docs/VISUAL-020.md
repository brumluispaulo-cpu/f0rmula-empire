# VISUAL-020 — Documento visual da versão 0.2.0

**Revisão 1.0 · 26/12/2026 · FEM-CCD · documental** · Cumpre a decisão T-03 do [LEV-027-030](analises/LEV-027-030.md). Base das telas DEV-027A a DEV-030B. **Vale depois da aprovação do criador (§9).** Não altera regra de jogo nem código.

## 1. O que muda

- **Quase tudo do tema já está no código** desde a DEV-003. As cores e os tamanhos do PR nº 44 que diferem dele **não** entram: alguns têm contraste pior (§3.2).
- **O que falta criar:** abas, listas que se podem tocar, seletor de valor, comparação lado a lado e o estado "carregando" (§4).
- **O aperto está em 960 × 540.** Hoje aparecem só 4 dos 8 menus, e o conteúdo ocupa 57% a 60% da altura, antes de existirem abas. As propostas da §5 resolvem isso.

**Como este documento convive com os outros:** o [`GDD-CONSOLIDADO.md`](GDD-CONSOLIDADO.md) manda nas regras. [`SISTEMA-VISUAL.md`](SISTEMA-VISUAL.md) e [`NAVEGACAO.md`](NAVEGACAO.md) descrevem o que está no código e serão atualizados pela DEV-027A. Este documento diz o que as telas da 0.2.0 acrescentam. O PR nº 44 (`714815d`) fica como **histórico** e não deve ser citado como fonte nas especificações novas.

**Marcas:** **[código]** já existe · **[GDD]** regra vigente · **[PR 44]** aproveitado do histórico · **[proposta]** depende da §9.

## 2. Nomes e regras atualizados

| Assunto | PR nº 44 | Vale na 0.2.0 | Fonte |
| --- | --- | --- | --- |
| Jogo | Fórmula Empire Manager | **Motorsport Empire** | NOME-001 |
| Modalidade | — | **Fórmula Empire** (inglês: Formula Empire) | NOME-001 |
| Categorias | F Bronze, F Silver, F Gold | **Empire Bronze, Empire Silver, Empire Gold**, iguais nos dois idiomas | NOME-001 |
| Identificação da carreira | — | "Fórmula Empire • Empire Bronze" em Continuar e Carregar | GDD 13B.1 |
| Navegação | Oito departamentos, 31 abas | **Oito menus do GDD**; na 0.2.0, quatro abertos (§5) | GDD §9 |
| Academia | Pessoas | **Pessoas**, e não Mercado | T-05 |
| Elenco | Não detalha | 2 titulares e 2 reservas | DEV-021+022 |
| Pilotos | Sem nota geral | Sem nota geral, média ou soma; só estimativas | GDD 017; DEV-021+022 |
| Venda e cancelamento de instalação | Não detalha | Ativos, com confirmação | DEV-018 |
| Notificações | Lida e resolvida, filtros, níveis | Calculadas na hora, sem marcar como lida | T-06 |
| Salvamento automático | Só depois da corrida | Antes e depois da corrida; na 0.2.0 não há corrida, então só manual | GDD 13A.7; T-15 |
| Setores | Cinco | Três; não aparece na 0.2.0 | GDD 11.4 |

## 3. Tema

### 3.1 O que vale

- **Tema escuro único**, com as seis cores do GDD (027.03) [código]:

| Uso | Cor |
| --- | --- |
| Fundo | `#111827` |
| Painel | `#1F2937` |
| Ação e destaque | `#2563EB` |
| Texto | `#E2E8F0` |
| Positivo | `#16A34A` |
| Crítico | `#DC2626` |

- **Cores auxiliares, espaçamento, raio e foco:** os de `ui_tokens.gd`, sem mudança [código].
- **Texto:** pequeno, normal e grande (0,9 / 1,0 / 1,2). Título 30, seção 24, corpo 20, auxiliar 16, valor 28; nunca abaixo de 14 [código].
- **Fonte:** a embutida do Godot, sem arquivo externo [código].
- **Estado nunca só por cor:** sempre cor, símbolo e texto [GDD 027.26].
- **Cor da equipe é identidade**, em amostras, símbolo e pintura. Não pinta botões, textos nem estados [PR 44].
- **Movimento:** mínimo, sem efeito contínuo nem música [GDD 027.20, 027.25].

### 3.2 O que não entra do PR nº 44

Contraste calculado pela fórmula WCAG do `SISTEMA-VISUAL.md`, sobre fundo / painel. Mínimo: 4,5 para texto e 3 para bordas.

| Item | PR nº 44 | Código | Decisão deste documento |
| --- | --- | --- | --- |
| Borda | `#435166`: 2,20 / 1,82 | `#64748B`: 3,73 / 3,08 | Fica a do código; a outra **reprova** |
| Atenção | `#D6B75B`: 9,11 / 7,54 | `#FBBF24`: 10,63 / 8,79 | Fica a do código. A do PR é **igual à cor da Gold** e confundiria categoria com alerta |
| Texto secundário | `#A8B3C5`: 8,38 / 6,93 | `#94A3B8`: 6,92 / 5,72 | Fica a do código; as duas passam, e trocar não traz ganho |
| Tamanhos de texto | 26/22/18/16/14/**12** | 30/24/20/16, mínimo 14 | Ficam os do código; 12 é pequeno demais para o aparelho |

### 3.3 Cores das categorias [proposta]

| Categoria | Cor | Contraste fundo / painel |
| --- | --- | --- |
| Empire Bronze | `#B68A5F` | 5,74 / 4,75 |
| Empire Silver | `#B8C5D8` | 10,15 / 8,40 |
| Empire Gold | `#D6B75B` | 9,11 / 7,54 |

Só no selo da categoria, sempre com o nome escrito. Nunca em botão, alerta ou gráfico. Na 0.2.0 a carreira fica na Empire Bronze; Silver e Gold aparecem só quando se cita uma equipe rival.

### 3.4 Dinheiro, datas e números

- **Dinheiro:** `US$ 1.160.000` em português e o equivalente em inglês, por extenso, sem "mi". Negativo com sinal **e** palavra ("Despesa"), não só cor.
- **Caixa e teto nunca se somam** nem dividem a mesma barra. Sempre dois blocos com títulos próprios.
- **Data:** dia, mês e temporada. Prazo mostra a data e os dias que faltam.
- **Estimativa:** identificada como tal ("Estimativa: 72 · potencial: 80").
- **Tabela:** números à direita.

## 4. Componentes

### 4.1 Já existem e continuam

Botão (principal, secundário, crítico, bloqueado com motivo), cartão, selo de estado, barra de valor e limite, campo de texto, tabela, diálogo de confirmação, estrutura com menu lateral, painel de estado, gráfico de uma série e grade de cartões. Regras de uso: `SISTEMA-VISUAL.md` §6.

### 4.2 Faltam criar na DEV-027A

| Componente | Para quê | Regras |
| --- | --- | --- |
| **Abas** | Áreas de cada menu | Uma linha, acima do conteúdo e sempre visível. Altura mínima de 48. Aba bloqueada continua na linha e, ao toque, mostra o motivo |
| **Lista tocável** | Funcionários, pilotos, jovens, instalações, ofertas, pendências | Linha inteira tocável, mínimo de 64: nome, até dois dados e um estado. Abre o detalhe |
| **Seletor de seção** | Resumo/movimentações/empréstimos; funcionários/pilotos; filtros | Dentro do conteúdo, rola com ele. Nunca duas linhas fixas de abas |
| **Seletor de valor** | Empréstimo e salário | Botões − e + de 64, e digitação opcional. Mostra mínimo e máximo. O valor em centavos não aparece |
| **Painel de carregamento** | Avançar, salvar, carregar | §6 |

### 4.3 Faltam criar na tela que usa

| Componente | Entrega | Regras |
| --- | --- | --- |
| **Resumo do turno** | DEV-030A | O que entrou, o que saiu, respostas, ofertas e obras. Agrupado por assunto, com o motivo da parada em primeiro lugar |
| **Lista de pendências** | DEV-030A | Três níveis: crítica, importante, informação. Cada linha leva à tela que resolve |
| **Comparação lado a lado** | DEV-028B | Dois pilotos ou dois jovens. Sem vencedor, soma, média, cor de "melhor" ou sugestão (T-12) |
| **Atributos** | DEV-028B | Os 16 em lista, com estimativa e potencial. Sem gráfico de radar, que sugere nota geral |

### 4.4 Confirmação

O diálogo mostra **o que acontece, quanto custa ou devolve e se dá para desfazer**. Cancelar é o foco inicial, e o botão de confirmar repete a ação ("Vender por US$ 210.000").

| Sempre confirma | Fonte |
| --- | --- |
| Vender nível de instalação, cancelar obra, rescindir contrato, excluir carreira | GDD 028.25 |
| Encerrar financiamento de jovem | Cancelamento (028.25) |
| Obra, proposta ou financiamento que passa de 31/12 | T-08 |
| Sair com alterações não salvas | [código] |
| Contratar empréstimo e assinar patrocínio | [proposta] V-06: obrigam a equipe por meses ou temporadas |

As demais ações acontecem direto, num painel que já mostra custo e efeito.

## 5. Navegação

### 5.1 Menus e abas

| Menu | 0.2.0 | Abas abertas | Bloqueado, com motivo |
| --- | --- | --- | --- |
| **Início** | Aberto | Painel, Notificações | Calendário (0.4.0) |
| **Empresa** | Aberto | Finanças, Instalações, Contratos | — |
| **Pessoas** | Aberto | Funcionários, Pilotos, **Academia** | — |
| **Mercado** | Aberto | Contratações, com seletor funcionários/pilotos | Materiais, Componentes (0.3.0) |
| Engenharia | Bloqueado | — | 0.3.0 |
| Garagem | Bloqueado | — | 0.3.0 |
| Competição | Bloqueado | — | 0.4.0 |
| Análises | Bloqueado | — | 0.4.0; o relatório financeiro mensal fica em Empresa |

- **Quem está no elenco ou na academia** fica em Pessoas; **quem está livre para contratar**, em Mercado. O jovem de 18 anos ou mais recebe a proposta pela Academia.
- Cada aba só abre com a entrega dela. Até lá, aparece bloqueada.
- **Tocar num menu bloqueado** mostra o motivo e a versão prevista. Hoje o menu só fica apagado, sem explicação visível [proposta] V-04.

### 5.2 Tela em 960 × 540

Medido no aplicativo atual, com margens seguras zeradas:

| | Texto normal | Texto grande |
| --- | ---: | ---: |
| Altura do cabeçalho | 96 | 112 |
| Altura do conteúdo | 324 (60%) | 308 (57%) |
| Largura do conteúdo com barra de rolagem | 772 | 772 |
| Menus visíveis sem rolar | 4 inteiros | 4 inteiros |
| Os quatro botões do rodapé, em português | 681 de 928 | 804 de 928 |
| Abas mais largas (Mercado) | 481 | 569 |

**Desenho proposto** [proposta] V-02, V-03, V-05:

```
┌────────────────────────────────────────────────────────────┐
│ Equipe Aurora   [Empire Bronze]                            │  cabeçalho em
│ 13 jan · Temporada 1   Caixa US$ 13.250.000   Salvo 10 jan │  duas linhas
├────────┬───────────────────────────────────────────────────┤
│ Início │ [Finanças] [Instalações] [Contratos]              │  abas fixas
│ Empr.  ├───────────────────────────────────────────────────┤
│ Pess.  │ Caixa            │ Teto da temporada              │
│ Merc.  │ US$ 13.250.000   │ US$ 0 de US$ 25.000.000        │  conteúdo
│ ─────  │──────────────────┴────────────────────────────────│  que rola
│ Eng. ✕ │ Próximos vencimentos                              │
│   ⋮    │   ⋮                                               │
├────────┴───────────────────────────────────────────────────┤
│   Menu principal   Salvar   Até o fim do mês   Avançar 3 d.│  rodapé fixo
└────────────────────────────────────────────────────────────┘
```

- **Cabeçalho compacto:** nome da equipe em tamanho de seção, e data, caixa e situação do save na segunda linha. Libera de 35 a 40 de altura. Com as abas, o conteúdo fica com cerca de 299 (normal) e 288 (grande), pela minha conta; a DEV-027A mede. Se um nome longo não couber, a linha quebra; nunca se corta.
- **Menus abertos primeiro:** Início, Empresa, Pessoas e Mercado, e depois os bloqueados. Na ordem do GDD, o Mercado é o 6º e ficaria escondido, atrás de dois menus bloqueados. A ordem do GDD volta quando os outros abrirem.
- **Rodapé igual nos quatro menus:** "Avançar 3 dias" é o botão principal; "Até o fim do mês" (T-07), secundário. Na 0.2.0 eles não mudam de lugar.
- **Em tela larga** (a partir de 1440), o menu mostra o nome completo e os cartões usam até três colunas [código].

**Regras de encaixe, para texto normal e grande, nos dois idiomas:**
1. Nada se corta nem rola na horizontal, exceto dentro de tabela.
2. Primeira dobra: o dado principal da aba aparece sem rolar (UX-01).
3. Tabela com até cinco colunas; acima disso, lista tocável com detalhe.
4. Toque: 64 para ação e linha de lista, 48 para o resto.
5. Rodapé em uma linha; motivo de bloqueio longo vai para o conteúdo.

### 5.3 Voltar

O botão, o gesto do Android e Escape fazem o mesmo, nesta ordem:

1. fecha o diálogo, sem confirmar nada;
2. do detalhe, volta à lista, na mesma posição e com os mesmos filtros;
3. de Empresa, Pessoas ou Mercado, volta ao Início;
4. da aba Notificações, volta ao Painel;
5. do Painel, vai ao menu principal, sem perder a carreira [código].

Trocar de aba não cria passos para voltar. Durante um avanço "até o fim do mês", voltar **interrompe** ao fim do turno em curso; durante salvar ou carregar, não faz nada.

### 5.4 Atalhos das pendências

| Pendência | Leva a |
| --- | --- |
| Conta vencida, crise, teto perto do limite | Empresa / Finanças |
| Obra concluída | Empresa / Instalações |
| Oferta de patrocínio | Empresa / Contratos |
| Contrato de pessoa vencendo (90 e 30 dias) | Pessoas, na pessoa |
| Resposta a proposta | Mercado / Contratações |
| Vaga ou mensalidade de jovem | Pessoas / Academia |

Se o item não existe mais, abre a lista com o aviso "Este item não está mais disponível". O atalho nunca pula uma conferência.

## 6. Estados

Toda área que lê dados tem estes estados. Os textos são exemplos; os finais ficam na localização, em português e inglês.

| Estado | Quando | O que mostra | Exemplo |
| --- | --- | --- | --- |
| **Vazio** | A leitura deu certo e não há itens | Ícone, frase e o caminho para resolver, se houver | "Você ainda não tem funcionários." [Ir ao Mercado] |
| **Carregando** | Uma operação real está em curso | O que está sendo feito. Bloqueia os botões, **sem** porcentagem inventada | "Avançando… 13 jan" [Parar] |
| **Erro** | A leitura ou o comando falhou | O que falhou, que nada mudou, e tentar de novo. Limpa os dados antigos | "Não foi possível ler as finanças." [Tentar novamente] |
| **Bloqueado: falta algo** | O jogador pode resolver | Botão desabilitado com o motivo visível abaixo | "Caixa livre insuficiente: faltam US$ 40.000." |
| **Bloqueado: a regra impede** | Crise, limite, nível mínimo | Igual, com a regra | "Em crise financeira, obras voluntárias ficam suspensas." |
| **Bloqueado: não existe ainda** | Função de outra versão | Traço, texto e versão prevista | "Peças chegam na versão 0.3.0." |
| **Encerrado** | 31/12 ou fim de carreira | Aviso fixo no topo; avançar bloqueado; consultar e salvar continuam | "Esta versão termina em 31 de dezembro." |

- **Carregando** entra só em avançar, salvar e carregar. Consultas são imediatas e não o usam. O painel precisa aparecer **antes** de a operação começar. "Parar" existe só no avanço até o fim do mês.
- **Zero não é vazio:** "US$ 0" é um dado.
- **Recusa depois do toque:** quando só o comando sabe dizer não (por exemplo, vender um nível com vagas ocupadas), a tela mostra o motivo no mesmo lugar e informa que nada foi cobrado.
- **Nenhum código interno na tela:** motivo sem tradução é defeito, e um teste deve acusá-lo.

## 7. Fora da 0.2.0

| Item do PR nº 44 | Quando |
| --- | --- |
| Engenharia, Garagem, almoxarifado, fornecedores, materiais, componentes, montagem, peças e cotas | 0.3.0 |
| Carro e componentes em 2D com vistas fixas (D05 do LEV-030X) | 0.3.0 |
| Sessões, corrida, classificação, mapas, estratégia, acerto e telemetria | 0.4.0 |
| Cores dos pneus, combustível, energia e fadiga | 0.4.0 |
| Campeonato, circuitos, regulamento, progressão, pontos de acesso e calendário de GPs | 0.4.0 |
| Análises, encerramento de temporada, promoção e tutorial | 0.4.0 |
| Bônus, multa e acerto do investidor | 0.4.0; na 0.2.0 aparecem como "dormentes" |
| Notificação lida, filtros e histórico | Depois da 0.2.0 (T-06) |
| Relatório trimestral da academia e destaque de jovem | 0.4.0 (T-14) |
| Biblioteca ampliada de logotipos, pinturas, capacetes e uniformes; retratos | Entrega de arte própria |
| Ícones desenhados dos oito menus | §9, V-07 |

**Não vieram porque são regra, e não visual:** multa de investidor, reputação mínima, custo de melhoria, níveis mínimos, promoção e setores. Valem o GDD, o registro e os catálogos.

## 8. Como conferir cada tela

- **Tamanhos:** 960 × 540 e 1280 × 720 com texto normal e grande; 1600 × 720 com texto normal. Português e inglês.
- **Margens seguras** desiguais, como num aparelho com recorte na tela.
- **Dados extremos:** nome de equipe longo, valores de nove dígitos, 105 livres, 30 pilotos, nenhum item.
- **Estados da §6**, cada um com captura.
- **Voltar** por toda a §5.3, e toque nos bloqueados.
- **Nenhum valor interno** de piloto ou jovem na tela.

Os 960 × 540 são unidades lógicas de layout, o caso mais apertado, e não um aparelho específico. O conforto do toque só se confirma no APK do fim da versão (T-18).

## 9. O que o criador precisa aprovar

Nomes, oito menus, academia em Pessoas, notificações calculadas, botão até o fim do mês e aviso de 31/12 já estão decididos. Falta:

| ID | Pergunta | Recomendação |
| --- | --- | --- |
| **V-01** | Manter as cores e os tamanhos que já estão no jogo, e não os do PR nº 44? | **Sim.** A borda do PR reprova no contraste, o amarelo se confunde com a Gold e o texto menor é pequeno demais (§3.2) |
| **V-02** | Cabeçalho em duas linhas, com data, caixa e situação do save? | **Sim.** Abre espaço para as abas e deixa o essencial sempre visível |
| **V-03** | Mostrar primeiro os quatro menus abertos? | **Sim, só enquanto houver menus bloqueados.** Senão, o Mercado fica escondido em 960 × 540 |
| **V-04** | Tocar num menu ou aba bloqueada mostra o motivo e a versão prevista? | **Sim.** Hoje aparece apagado, sem dizer por quê |
| **V-05** | Botões de avançar no rodapé dos quatro menus, e não só no Início? | **Sim.** Cabem com texto grande e atendem à UX-04 |
| **V-06** | Pedir confirmação também para empréstimo e patrocínio? | **Sim.** São compromissos longos. Proposta a pessoa e obra ficam sem diálogo, porque o painel já mostra custo e efeito |
| **V-07** | Criar ícones próprios para os oito menus? | **Sim, simples e desenhados em código,** na DEV-027A. Hoje todos usam ✓ ou ✕. Sem arquivo externo nem licença. Só o ✕ de bloqueado continua, ao lado |
| **V-08** | Usar as cores Bronze, Silver e Gold do PR nº 44 no selo da categoria? | **Sim,** sempre com o nome escrito (§3.3) |
| **V-09** | Início com duas abas, Painel e Notificações, e Calendário bloqueado? | **Sim.** Sem GPs, o calendário seria uma lista de vencimentos, e ela já cabe no Painel |

Aprovado este documento, o PR nº 44 pode ser fechado sem merge, por sua decisão. **Não o alterei.**

## 10. Revisão complementar e limites

- **Revisão documental:** `code-review` não aplicado e suíte não executada, por não haver alteração de código.
- **Medidas:** telas renderizadas numa cópia descartável da `main` (`235c8bf`), Godot 4.7.2-stable, em contêiner. A altura com abas é conta, não medida, porque elas ainda não existem.
- **CCGS 1.3.0:** nenhum arquivo do pacote lido, porque o zip está indisponível nesta sessão (limitação registrada). O eixo `ux-review` foi coberto por leitura própria.
- **Fontes do PR nº 44:** DESIGN-001 a 006, lidos por inteiro. Os protótipos gráficos citados neles não estão no repositório e não foram vistos.
