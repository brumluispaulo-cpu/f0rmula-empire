# Navegação do aplicativo (DEV-007)

Revisão 1.0 | 07/12/2026 | Resolve R-DEV003-04 (contrato de navegação) e R-DEV003-02 (foco explícito).

**Código:**

- `ui/navigation/app_router.gd`: rotas e transições;
- `ui/composition/app_root.gd`: controlador raiz, cena principal `ui/composition/app_root.tscn`.

## 1. Rotas e transições

| Rota (ID estável) | Tela | Pode ir para |
| --- | --- | --- |
| `main_menu` | Menu inicial | `team_creation`, `manager_home`, `credits` |
| `team_creation` | Criação da equipe (DEV-006) | `main_menu`, `manager_home` |
| `manager_home` | Shell gerencial, painel Início | `main_menu` |
| `credits` | Créditos | `main_menu` |

**`AppRouter.go(destino)`** valida a transição e a reserva. O controlador monta a tela nova e chama `finish(destino, montou)`.

- **Falhas:** retornam `INVALID_STATE` e não mudam a rota. Os motivos são:
  - `unknown_route`;
  - `same_route` (navegação repetida);
  - `transition_not_allowed`;
  - `navigation_in_progress` (reentrância);
  - no controlador, também `route_unavailable` (criação ou Início sem sessão).
- **Comportamento das telas:** cada rota monta uma tela nova a partir da sessão; telas anteriores são liberadas. Navegar não envia comandos e não altera estado, sequência nem RNG.

## 2. Sessão em memória

O controlador raiz é o **único dono** da sessão de carreira, sem autoload ou serviço global, e mantém uma sessão por processo.

**Nova carreira:**

1. Gera `careerId` e seed com `CareerIdentityGenerator` sobre a fonte local `OsEntropySource` (§3).
2. Compõe a sessão por `CareerComposition`.
3. Só depois descarta a sessão anterior, se o jogador confirmou a perda. Cancelar conserva tudo.
4. Se algo falhar, a sessão e a rota anteriores são mantidas, e o motivo aparece no menu.

**Continuar:** lê o estado atual. Em rascunho abre a criação; com a equipe criada abre o Início. Nunca recria a carreira.

**Equipe criada:** a tela de criação só emite `team_created` depois de ler `team_created` da sessão (DEV-006 C03). Então o controlador abre o Início.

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
3. **Início e créditos:** vão ao menu principal.
4. **Menu:**
   - sem sessão, sai do aplicativo;
   - com sessão, pede confirmação explícita de perda ("Sair e perder a carreira").

O fechamento da janela (desktop) segue a regra do menu. O voltar do Android chega como `NOTIFICATION_WM_GO_BACK_REQUEST`; em tempo de execução, o controlador desliga `quit_on_go_back` e `auto_accept_quit` sem mudar o `project.godot`. Um encerramento forçado pelo sistema não pode ser impedido. A lógica está testada; o aparelho físico continua pendente.

## 5. Foco (R-DEV003-02)

- **Menu:** cadeia explícita (`focus_next`/`focus_previous` e vizinhos de cima e de baixo), circular, só entre opções habilitadas. O foco inicial vai para a primeira opção habilitada.
- **Opções bloqueadas:** ficam fora da ordem de foco e mostram o motivo em texto com ícone, também na descrição acessível.
- **Shell:** o foco inicial vai para "Início". Destinos bloqueados ficam fora da ordem de foco, com a descrição acessível "Indisponível nesta versão. Previsto: …".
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

- "Menu principal" é uma ação separada dos destinos.
- "Salvar (indisponível)" fica desabilitado até o DEV-008.
- Os dados do painel vêm de `career:get_overview` ([ESTADO-DA-CARREIRA.md](ESTADO-DA-CARREIRA.md) §9).
