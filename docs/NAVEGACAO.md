# Navegação do aplicativo (DEV-007)

Revisão 1.9 | 01/01/2027 (1.9: aba Academia, DEV-028C; 1.8: aba Pilotos, pilotos livres, comparação e equipes rivais, DEV-028B; 1.7: áreas Pessoas e Mercado, DEV-028A; 1.6: avanço do tempo, atalhos, região fixa e abas do Início, DEV-030A; 1.5: controlador em partes, áreas e abas, DEV-027A; 1.4: rota de configurações, DEV-009; 1.3: rota de slots, DEV-008; 1.2: resíduo C04; 1.1: correções C01–C03 da auditoria) | Resolve R-DEV003-04 (contrato de navegação) e R-DEV003-02 (foco explícito).

**Código:**

- `ui/navigation/app_router.gd`: rotas e transições;
- `ui/navigation/area_router.gd`: áreas do menu gerencial e abas dentro delas (§6);
- `ui/composition/app_root.gd`: controlador raiz, cena principal `ui/composition/app_root.tscn`.

**Partes do controlador raiz (DEV-027A),** todas em `ui/composition/`:

| Arquivo | Responsabilidade |
| --- | --- |
| `app_root.gd` | Entrada na árvore, dependências, guarda de fase, troca de tela, voltar e sair |
| `app_context.gd` | **Único dono** do estado compartilhado: sessão, `careerId`, salvamentos, preferências, rotas, posição nas áreas e travas |
| `career_flow.gd` | Menu, nova carreira, continuar, carregar |
| `slots_flow.gd` | Tela de slots, salvar, estado do salvamento |
| `settings_flow.gd` | Rascunho, aplicação e efeitos das configurações |
| `time_flow.gd` | Avanço do tempo: painel de carregamento, um passo por quadro, trava e fim (DEV-030A) |
| `confirmations.gd` | Diálogo de confirmação, o vínculo dele e o texto da saída |
| `screen_factory.gd` | Monta a tela de cada rota e liga os sinais |

- A sessão só muda por `swap_session`, `restore_session` e `end_session`, do contexto, que cuidam junto do `careerId`, do vínculo com o slot, da posição e do último avanço.
- **Trava do avanço (DEV-030A):** `advancing`, no contexto. Só `time_flow.gd` a muda. Enquanto ligada, navegar, salvar, carregar, criar, configurar e confirmar são recusados; voltar vai para o painel de carregamento, e fechar o aplicativo espera o turno terminar.
- Nenhuma parte importa o `app_root.gd`; navegar e mostrar erro chegam como chamadas.
- Confirmação nova: a parte acrescenta a ação à própria lista `ACTIONS`. Cada ação tem um só dono.

## 1. Rotas e transições

| Rota (ID estável) | Tela | Pode ir para |
| --- | --- | --- |
| `main_menu` | Menu inicial | `team_creation`, `manager_home`, `credits`, `slots`, `settings` |
| `team_creation` | Criação da equipe (DEV-006) | `main_menu`, `manager_home` |
| `manager_home` | Shell gerencial, painel Início | `main_menu` |
| `credits` | Créditos | `main_menu` |
| `slots` | Slots (DEV-008): nova carreira e carregar | `main_menu`, `team_creation`, `manager_home` |
| `settings` | Configurações (DEV-009): preferências do aplicativo | `main_menu` |

**`AppRouter.go(destino)`** valida a transição e a reserva. O controlador monta a tela nova e chama `finish(destino, montou)`.

- **Falhas:** retornam `INVALID_STATE` e não mudam a rota. Os motivos são:
  - `unknown_route`;
  - `same_route` (navegação repetida);
  - `transition_not_allowed`;
  - `navigation_in_progress` (reentrância);
  - no controlador, a **guarda de fase** (C01) roda antes do roteador, com uma consulta de leitura feita na hora:
    - `team_creation` exige `setup_pending`, e `manager_home` exige `team_created`;
    - os motivos de recusa são `no_session`, `state_unreadable` e `phase_mismatch`;
    - um sinal de tela (como `team_created`) não substitui essa leitura;
    - `main_menu` e `credits` não exigem leitura, então voltar ao menu nunca é bloqueado;
    - com a fase criada confirmada, o Início abre mesmo que a visão geral falhe, mostrando o painel de erro.
- **Comportamento das telas:** cada rota monta uma tela nova a partir da sessão; telas anteriores são liberadas. Navegar não envia comandos e não altera estado, sequência nem RNG.

## 2. Sessão em memória

O controlador raiz, no seu contexto, é o **único dono** da sessão de carreira, sem autoload ou serviço global, e mantém uma sessão por processo.

**Nova carreira:**

1. Gera `careerId` e seed com `CareerIdentityGenerator` sobre a fonte local `OsEntropySource` (§3).
2. Compõe a sessão por `CareerComposition`.
3. Só depois descarta a sessão anterior, se o jogador confirmou a perda. Cancelar conserva tudo.
   - O controlador guarda o `careerId` que ele mesmo gerou para a sessão viva (C02). A colisão é verificada contra esse valor, nunca contra uma leitura que pode falhar. Sem identidade registrada, a nova carreira é recusada.
   - A confirmação de descarte ou de saída fica vinculada à tela montada e à sessão em que foi aberta (C03). Trocar de tela fecha o diálogo, e cancelar invalida a confirmação. Uma confirmação atrasada, mesmo depois de uma ida e volta à mesma rota, é ignorada.
4. Se algo falhar, a sessão e a rota anteriores são mantidas, e o motivo aparece no menu.

**Leitura falha no menu (C03):** "Continuar" fica bloqueado com o motivo, e aparece "Tentar ler novamente". Esse botão relê a disponibilidade na mesma rota, sem recriar a sessão e sem enviar comandos.

**Continuar:** lê o estado atual. Em rascunho abre a criação; com a equipe criada abre o Início. Nunca recria a carreira.

**Equipe criada:** a tela de criação só emite `team_created` depois de ler `team_created` da sessão (DEV-006 C03). Então o controlador abre o Início.

Se a guarda recusar a navegação, por exemplo porque a releitura falhou (C04):

- a tela de criação mostra o motivo e "Tentar novamente";
- "Tentar novamente" só pede a navegação de novo (`home_requested`), e a confirmação nunca é reenviada.

Da mesma forma, se "Continuar" falha com o menu antes legível, o menu relê a disponibilidade na própria rota e oferece "Tentar ler novamente".

Nada é salvo. O menu avisa de forma permanente que o progresso se perde ao fechar o aplicativo.

## 3. Identidade de carreira nova

| Item | Regra |
| --- | --- |
| `careerId` | `"career:"` + 16 bytes em hexadecimal (32 caracteres), StableId válido. Se coincidir com a carreira viva, há nova tentativa (até 4) e depois a falha `career_id_collision` |
| seed | Uniforme em [1, 2147483646]: 4 bytes viram inteiro de 32 bits, que vira os 31 bits baixos; 0 e 2³¹−1 são rejeitados (amostragem com rejeição, sem viés). Até 16 tentativas; depois, `seed_rejection_limit` |
| Fonte com tamanho errado | `entropy_unavailable` |
| Proibido | Relógio, `randi`/`randf` globais, seed fixa silenciosa, fallback |

**Autorização restrita de entropia:** somente `ui/composition/os_entropy_source.gd` lê entropia (`Crypto.generate_random_bytes`), e só o controlador raiz o usa. Núcleo, simulação e telas não usam entropia; o teste DEV-007 T09 verifica.

A unicidade entre slots físicos fica para o DEV-008.

## 4. Voltar do sistema e Escape

A ordem de prioridade é:

1. **Diálogo aberto:** fecha o diálogo. Nada é confirmado.
2. **Criação:** volta um passo e conserva o rascunho. No primeiro passo, ou com a tela bloqueada por falha de leitura, vai ao menu principal e preserva a sessão.
3. **Menu gerencial:** primeiro o painel (do detalhe à lista); depois, de outra área ao Início; de outra aba do Início à primeira; dali, ao menu principal. Trocar de aba não cria passo. **Créditos** vão ao menu principal.
4. **Menu:**
   - sem sessão, sai do aplicativo;
   - com progresso não salvo, pede confirmação ("Sair sem salvar"), com a data atual do jogo e a do último save.

**Durante um avanço do tempo,** o painel de carregamento trata o voltar antes de todos: até o fim do mês, vale como "Parar"; num turno só, não faz nada.

O fechamento da janela (desktop) segue a regra do menu. O voltar do Android chega como `NOTIFICATION_WM_GO_BACK_REQUEST`; em tempo de execução, o controlador desliga `quit_on_go_back` e `auto_accept_quit` sem mudar o `project.godot`. Um encerramento forçado pelo sistema não pode ser impedido. A lógica está testada; o aparelho físico continua pendente.

## 5. Foco (R-DEV003-02)

- **Menu:** cadeia explícita (`focus_next`/`focus_previous` e vizinhos de cima e de baixo), circular, só entre opções habilitadas. O foco inicial vai para a primeira opção habilitada.
- **Opções bloqueadas:** ficam fora da ordem de foco e mostram o motivo em texto com ícone, também na descrição acessível.
- **Shell:** o foco inicial vai para "Início". Se a leitura do painel falha, "Início" fica desabilitado e o foco vai para "Tentar novamente", na faixa (C03). Destinos bloqueados recebem foco e respondem com o motivo na faixa, sem serem selecionados (DEV-030A).
- **Diálogos:** prendem o foco (DEV-003).

## 6. Shell gerencial

| Destino | Situação | Subáreas previstas |
| --- | --- | --- |
| Início | Painel e Notificações; Calendário na 0.4.0 | painel, notificações, calendário |
| Empresa | Finanças, Instalações e Contratos (DEV-027B) | finanças, instalações, contratos |
| Pessoas | Funcionários, Pilotos e Academia | funcionários, pilotos, academia |
| Mercado | Contratações; Materiais e Componentes bloqueados até a 0.3.0 | contratações, materiais, componentes |
| Engenharia | Bloqueado até a 0.3.0 | desenvolvimento, testes, fabricação, almoxarifado |
| Garagem | Bloqueado até a 0.3.0 | montagem, acertos, manutenção |
| Competição | Bloqueado até a 0.4.0 | sessões, campeonato |
| Análises | Bloqueado até a 0.4.0 | relatórios, histórico |

A ordem é a do registro: as áreas da 0.2.0 primeiro (V-03). A do GDD volta quando as quatro últimas abrirem.

**Áreas e abas (DEV-027A).** Ficam dentro da rota `manager_home`: trocar de área não remonta o menu lateral nem o estado do salvamento.

- `area_router.gd` decide a posição (`area`, `tab`) e recusa com `unknown_area`, `area_blocked`, `unknown_tab`, `tab_blocked`, `same_place` ou `navigation_in_progress`.
- A última aba de cada área volta ao reabri-la, só na memória.
- **A posição sobrevive ao menu principal:** Continuar, com a sessão viva, volta à mesma área e aba. Ela recomeça no Início quando a sessão troca (carreira nova, carregada ou slot ativo excluído). Se a troca falha e a sessão anterior volta, a posição volta junto.
- A moldura (`manager_home_screen.gd`) tem cabeçalho (`manager_header.gd`), menu lateral, abas, faixas e rodapé. O conteúdo é o painel da área; o do Início é `start_panel.gd`.

**Para ligar uma área:** escrever o painel e preencher a linha dela em `ui/composition/area_panels.gd`, que descreve o contrato. O controlador não muda. A barra de abas é desenhada pela moldura, a partir da linha: `id`, `label` (chave do texto) e, se bloqueada, `blockedReason` e `version`.

**Região fixa (DEV-030A).** Fica acima do conteúdo e não rola: as abas e, embaixo, **uma faixa** por vez. Da mais forte para a mais fraca: erro de leitura com "Tentar novamente"; motivo do menu ou da aba bloqueada; situação do save que pede atenção. A mais fraca volta quando a mais forte sai.

**Rodapé,** igual em todas as áreas: Menu principal, Salvar, Até o fim do mês e Avançar 3 dias. Com falha de leitura, só o primeiro responde. Em 31/12 às 23h e com a carreira encerrada, os dois de avançar ficam bloqueados.

**Atalho entre áreas (DEV-030A §4.5):** sinal `open_area_requested(area, tab, item_id)`. A moldura chama `open_tab` e, sempre, `open_item(item_id)`, também com `""`; menu e aba só chamam `open_tab`. `item_id` é código de entidade (`person:12`) ou destino reservado do painel (`offers`). `open_item` devolve `false` só se o item não existe mais, e o painel é quem avisa.

| Área | Abas usadas pelos atalhos |
| --- | --- |
| `company` | `finances`, `contracts`, `facilities` |
| `people` | `staff`, `drivers` |
| `market` | `hiring` |

As entregas que abrirem essas áreas usam estes códigos de aba.

**Empresa (DEV-027B §4.7).** `ui/screens/company/company_panel.gd`, com uma vista por aba. Só o painel executa comandos.

| Aba | `item_id` aceito |
| --- | --- |
| `finances` | só `""`: abre sempre o Resumo, seja qual for a última seção |
| `facilities` | código da instalação (`facility:garage`), nunca o da obra |
| `contracts` | espaço (`sponsor_slot:main`) ou contrato (`sponsor_contract:3`), que abre no espaço dele |

A última seção e o mês escolhido em Finanças ficam na memória enquanto a carreira estiver aberta: valem para o menu, a aba e a troca de idioma. Não vão para o save.

**Pessoas e Mercado (DEV-028A).** Outras abas no registro: `materials` e `components`, em `market`.

| `open_item` | Pessoas / `staff` | Pessoas / `drivers` (DEV-028B) | Mercado / `hiring` |
| --- | --- | --- | --- |
| `""` | Quadro | Elenco | Funções |
| `staff` | não se aplica | não se aplica | Funções |
| `drivers` | não se aplica | não se aplica | Pilotos livres, com o filtro em Todas |
| `offers` | não se aplica | não se aplica | Propostas |
| `person:N` | Funcionário da equipe | Piloto do elenco | Quem está livre, com a proposta, na opção dele |
| Não encontrado | `false`: quadro, com aviso | `false`: elenco, com aviso | `false`: a lista da opção que estava aberta, com aviso |

- **Voltar** fica no painel: detalhe, lista (na mesma posição), funções e, dali, o Início. Trocar de seção não cria passo.
- A última seção volta ao reabrir a área, só na memória, enquanto a sessão for a mesma. Em Pessoas, cada aba lembra a sua.
- **Comparação de pilotos (DEV-028B §4.6):** fica dentro do painel de onde partiu, em Pessoas ou Mercado, e "Ver" não sai dele. Voltar: do detalhe visto à comparação, dela à escolha, e daí ao detalhe inicial. Desistir de uma troca volta à comparação.
- **Academia (DEV-028C):** `""` e `youths` abrem Jovens; `funded`, Financiados; `person:N`, o detalhe do jovem. Não encontrado: `false` e Jovens, com aviso. Cada seção lembra a posição.
- **Voltar na Academia:** escolha de prioritários, filtro, detalhe e comparação voltam ao passo anterior; da lista, ao Início. "Ver", na comparação, abre o jovem só para leitura.
- **Equipes rivais:** última linha das funções, em Mercado. Voltar: do piloto à equipe, dela à lista e daí às funções.

**Confirmação pedida por painel:** sinal `confirm_requested(textos, ao_confirmar)`. O diálogo é o do controlador e vale só enquanto o jogador não trocar de tela, sessão, área ou aba, mesmo que volte ao mesmo lugar.

- "Menu principal" é uma ação separada dos destinos.
- Os dados do Painel vêm de `career:get_overview` ([ESTADO-DA-CARREIRA.md](ESTADO-DA-CARREIRA.md) §9), `economy:balance`, `economy:obligations` e das pendências ([CONTRATOS-TECNICOS.md](CONTRATOS-TECNICOS.md)).
- **Último avanço:** fica no contexto, só na memória, e segue a sessão: dura até outro avanço ou até a carreira trocar.

## 7. Salvamentos (DEV-008)

Detalhes em [SALVAMENTOS.md](SALVAMENTOS.md).

- **Nova carreira:** com armazenamento disponível, abre a rota `slots` no modo "nova". O jogador escolhe um slot vazio, que fica reservado só em memória. Com os cinco slots ocupados, a tela avisa e oferece só a exclusão explícita.
- **Carregar partida:** abre `slots` no modo "carregar", com as ações Carregar, Recuperar cópia nº G, Carregar cópia anterior e Excluir. A candidata é validada antes de substituir a sessão; qualquer falha mantém a sessão e a rota.
- **Continuar:** sem sessão viva, usa o slot do commit mais recente quando ele é válido. Se não for, o menu explica e a escolha fica em Carregar partida.
- **Descarte e saída:** criar, carregar e sair pedem confirmação só quando há progresso não salvo.
- **Sem armazenamento acessível:** Carregar partida fica indisponível com motivo, e a nova carreira segue o fluxo do DEV-007, só em memória.

## 8. Configurações (DEV-009)

- "Configurações" fica ativa no menu, inclusive com carreira em memória. Só o Tutorial segue bloqueado.
- Entrar e sair não toca a sessão, o slot, o rascunho, a sequência nem o RNG. Na volta, Continuar retoma a carreira.
- Voltar do sistema ou Escape na rota `settings` faz o mesmo que o botão Voltar: com alterações não aplicadas, pede confirmação para descartar.
- Aplicar idioma ou tamanho do texto reconstrói só a apresentação da rota atual, com foco e rolagem preservados; modais abertos são invalidados. Contrato completo em [PREFERENCIAS-E-LOCALIZACAO.md](PREFERENCIAS-E-LOCALIZACAO.md).
