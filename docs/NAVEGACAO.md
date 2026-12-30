# Navegação do aplicativo (DEV-007)

Revisão 1.5 | 27/12/2026 (1.5: controlador em partes, áreas e abas, DEV-027A; 1.4: rota de configurações, DEV-009; 1.3: rota de slots, DEV-008; 1.2: resíduo C04; 1.1: correções C01–C03 da auditoria) | Resolve R-DEV003-04 (contrato de navegação) e R-DEV003-02 (foco explícito).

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
| `confirmations.gd` | Diálogo de confirmação e o vínculo dele |
| `screen_factory.gd` | Monta a tela de cada rota e liga os sinais |

- A sessão só muda por `swap_session`, `restore_session` e `end_session`, do contexto, que cuidam junto do `careerId`, do vínculo com o slot e da posição.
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
   - com sessão, pede confirmação explícita de perda ("Sair e perder a carreira").

O fechamento da janela (desktop) segue a regra do menu. O voltar do Android chega como `NOTIFICATION_WM_GO_BACK_REQUEST`; em tempo de execução, o controlador desliga `quit_on_go_back` e `auto_accept_quit` sem mudar o `project.godot`. Um encerramento forçado pelo sistema não pode ser impedido. A lógica está testada; o aparelho físico continua pendente.

## 5. Foco (R-DEV003-02)

- **Menu:** cadeia explícita (`focus_next`/`focus_previous` e vizinhos de cima e de baixo), circular, só entre opções habilitadas. O foco inicial vai para a primeira opção habilitada.
- **Opções bloqueadas:** ficam fora da ordem de foco e mostram o motivo em texto com ícone, também na descrição acessível.
- **Shell:** o foco inicial vai para "Início". Se a leitura do painel falha, "Início" fica desabilitado e o foco vai para "Tentar novamente" (C03). Destinos bloqueados ficam fora da ordem de foco, com a descrição acessível "Indisponível nesta versão. Previsto: …".
- **Diálogos:** prendem o foco (DEV-003).

## 6. Shell gerencial

| Destino | Situação | Subáreas previstas |
| --- | --- | --- |
| Início | Funcional (painel) | painel, calendário, notificações |
| Empresa | Bloqueado | finanças, instalações, contratos |
| Pessoas | Bloqueado | funcionários, pilotos, jovens pilotos |
| Engenharia | Bloqueado | desenvolvimento, testes, fabricação, almoxarifado |
| Garagem | Bloqueado | montagem, acertos, manutenção |
| Mercado | Bloqueado | materiais, componentes, contratações |
| Competição | Bloqueado | sessões, campeonato |
| Análises | Bloqueado | relatórios, histórico |

**Áreas e abas (DEV-027A).** Ficam dentro da rota `manager_home`: trocar de área não remonta o menu lateral nem o estado do salvamento.

- `area_router.gd` decide a posição (`area`, `tab`) e recusa com `unknown_area`, `area_blocked`, `unknown_tab`, `tab_blocked`, `same_place` ou `navigation_in_progress`.
- A última aba de cada área volta ao reabri-la, só na memória.
- **A posição sobrevive ao menu principal:** Continuar, com a sessão viva, volta à mesma área e aba. Ela recomeça no Início quando a sessão troca (carreira nova, carregada ou slot ativo excluído). Se a troca falha e a sessão anterior volta, a posição volta junto.
- A moldura (`manager_home_screen.gd`) tem cabeçalho, menu lateral, estado do salvamento, rodapé e erro de leitura. O conteúdo é o painel da área; o do Início é `start_panel.gd`.

**Para ligar uma área:** escrever o painel e preencher a linha dela em `ui/composition/area_panels.gd`, que descreve o contrato. O controlador não muda. A barra de abas é do painel. Hoje só o Início tem painel, sem abas.

**Confirmação pedida por painel:** sinal `confirm_requested(textos, ao_confirmar)`. O diálogo é o do controlador e vale só enquanto o jogador não trocar de tela, sessão, área ou aba, mesmo que volte ao mesmo lugar.

- "Menu principal" é uma ação separada dos destinos.
- "Salvar (indisponível)" fica desabilitado até o DEV-008.
- Os dados do painel vêm de `career:get_overview` ([ESTADO-DA-CARREIRA.md](ESTADO-DA-CARREIRA.md) §9).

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
