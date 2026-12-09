# V020-PLAN — Plano técnico da versão 0.2.0 (Gestão e pessoas)

Revisão 3.0 | 09/12/2026 | Tarefas V020-PLAN, Compatibilização, Revisão 2 e Consolidação das decisões, destinatário FEM-CCH (Claude Chat) | Base: `main` `1cff3aa`.

**Revisão 3.0.** Acrescenta:
- propostas concretas, com valores, fórmulas e exemplos calculados, agrupadas de A a H (§18), todas marcadas **[P] — não aprovadas**;
- separação entre o que impede o início e o que impede só o aceite de cada entrega (§19);
- matriz de decisões para o criador (§20);
- oportunidades de paralelismo antes de G0 (§21);
- alinhamento com os 49 circuitos e os setores variáveis do PR nº 61 (§22).

O Anexo A permanece como fundamentação das opções. O Anexo B é substituído pela matriz da §20.

**Revisão 2.0.** Acrescenta:
- dependências revisadas e caminho crítico (§14);
- matriz de execução simultânea entre FEM-CCD (Claude Code) e FEM-CDX (Codex) (§15);
- divergências entre o DESIGN-001 e as regras anteriores (§16);
- conferência de preservação de Q01–Q07 e GP-01–GP-06 (§17);
- propostas para todas as 14 decisões bloqueantes (Anexo A, de A.1 a A.14);
- agrupamento das decisões para aprovação (Anexo B).

Incorpora também o PR nº 61 (TEC-SETORES-VARIAVEIS, FEM-CCD), que trata os setores variáveis da 0.4.0. **Nenhuma proposta foi adotada.** Q01–Q07 e GP-01–GP-06 permanecem integralmente.

**Revisão 1.1.** Compatibiliza o plano com as diretrizes aprovadas pelo criador e transmitidas no comando de 08/12/2026, 23h21. Elas ainda **não estão registradas** no repositório (I08). O impacto está na §13. As propostas para V2-B01 a V2-B05 estão no Anexo A e **não foram adotadas**. Nenhuma funcionalidade da 0.3.0 ou da 0.4.0 entra na 0.2.0.

**Status: proposta documental de planejamento.** O plano não autoriza implementação, não altera GDD, registro, catálogos nem código, não integra laboratórios e não faz merge. As entregas DEV-011 a DEV-030 abaixo são **propostas** de numeração e recorte. Cada uma exige especificação própria em `docs/entregas/DEV-0NN.md`, auditoria e autorização antes do código (032B.07–08). Q07 permite preparar especificações agora. O código de produção continua condicionado à conclusão da 0.1.0.

**Regra de redação.** Nenhum número aparece aqui que não esteja numa fonte normativa ou numa decisão expressa do criador. Onde falta valor, o plano aponta a decisão pendente (§7) e o que fica bloqueado. Hipóteses de laboratório não são regra (§11).

## Fontes

| Fonte | Versão consultada | Situação |
| --- | --- | --- |
| `docs/GDD-CONSOLIDADO.md` | rev. 1.2.0, `main` `1cff3aa` | Normativo |
| `docs/GDD-MESTRE.md`, `docs/REGISTRO-DE-DECISOES.md` | `main` `1cff3aa` (015, 016, 017, 018F, 029A, 029B, 029D, 031A, 031B, 032B) | Normativo |
| `docs/PLANO-DE-DESENVOLVIMENTO.md` | rev. 1.0 | Normativo |
| `docs/ARQUITETURA-TECNICA.md`, `CLAUDE.md` | `main` `1cff3aa` | Normativo e operacional |
| PR nº 51, AUD-GROK-002 (dependências e plano da 0.2.0) | `db0938cc` | Aberto, consultivo |
| PR nº 52, Q01–Q07 | `ea06817f` | Aberto, decisões do criador |
| PR nº 54, AUD-GROK-003 (economia) | `92f8bcdb` | Aberto, consultivo |
| PR nº 56, AUD-GROK-004 (gestão de pessoas) | `6afb5608` | Aberto, consultivo |
| PR nº 57, GP-01–GP-06 | `043959c1` | Aberto, decisões do criador |
| PR nº 44, DESIGN-001 a 006 | `714815df` | Aberto, "apto com ressalvas" pelo DESIGN-005. Contém decisões expressas do criador que afetam a 0.2.0 (ver I01 na §8) |
| PR nº 43, DEV-009 | `6d5720e` | Aberto, aprovado tecnicamente |
| Código da `main` | `core/`, `simulation/`, `persistence/`, `data/catalogs/v1/` | Lido para mapear arquivos e estado atual |

Os PRs nº 52 e nº 57 estão abertos. Pelo `AGENTS.md` do PR nº 44, "PR documental não integrado não constitui automaticamente linha de base de execução". Este plano trata Q01–Q07 e GP-01–GP-06 como decisões aprovadas pelo criador, e pede a integração delas antes da aprovação de qualquer especificação DEV (condição C02, §9).

## 1. O que é a 0.2.0 e o que não é

**Escopo do plano** (release 0.2.0): calendário gerencial, economia e teto, contratos, infraestrutura, funcionários, mercado, pilotos, formação, reputação e evolução.

**Aceite do plano:**
- depende da 0.1.0;
- transações conservam recursos;
- capacidades e contratos funcionam;
- o tempo avança por horas e eventos;
- os cinco investidores são viáveis;
- as regras não implementadas ficam bloqueadas.

Q01 acrescenta a administração das equipes adversárias, com as mesmas regras econômicas e administrativas do jogador.

**Fora da 0.2.0:**
- **0.3.0:** centros e projetos de engenharia, materiais, fornecedores, produção, testes, estoque, peças, manutenção e acertos.
- **0.4.0:** circuitos, sessões, corrida, estratégia, IA esportiva, transições de temporada, promoção, rebaixamento e regulamentos (Q02).
- **Resultados esportivos:** pela Q03 e pela GP-06, não existem resultados fictícios. Prêmios, bônus, multas e reputação que dependem de posição ficam **dormentes**.
- **Laboratórios** (LAB-003 a LAB-010): não são integrados (§11).

**Portão G0.** A 0.1.0 precisa estar na `main` (DEV-009 integrado e DEV-010 aceito) antes de qualquer merge de código da 0.2.0 (032B.02, Q07).

## 2. Decisões aprovadas e efeito no plano

| ID | Decisão | Efeito no plano |
| --- | --- | --- |
| Q01 | Administração adversária na 0.2.0, com as mesmas regras do jogador | DEV-025. Todos os módulos expõem comandos que servem ao jogador e à IA. Não pode haver segunda economia |
| Q02 | Promoção, rebaixamento e regulamento ficam na 0.4.0; a 0.2.0 prepara as dependências | Os catálogos guardam os dados da promoção (DEV-012), mas nada os executa. A virada de ano tem pendência própria (V2-B02) |
| Q03 | Nenhum ganho de reputação por vitória, pódio ou título até existirem corridas; nenhum resultado fictício | DEV-015: eventos de reputação por resultado ficam dormentes, e o núcleo econômico tem uma porta fechada para posição (DEV-014) |
| Q04 | Catálogos versionados de todas as tabelas econômicas aprovadas antes da implementação | DEV-012 vem antes de qualquer módulo que lance dinheiro |
| Q05 + GP-02 | Rescisão: 25% do salário do tempo efetivamente restante, proporcional à duração de cada mês do calendário simulado | DEV-021, mas depende da estrutura do calendário (V2-B01) |
| GP-03 | Multa final arredondada ao centavo mais próximo, empate afastado de zero, sem arredondar valores intermediários. Vale **só** para a multa | DEV-021. Não vira política geral de arredondamento (V2-B04) |
| Q06 + GP-01 | Declínio anual de 1 a 3 pontos a partir dos 33 anos, só em reflexos e resistência física | DEV-024. A distribuição individual do declínio continua pendente (V2-B12) |
| GP-04 | Cada pessoa tem no máximo um contrato profissional ativo | Invariante de DEV-021, testado também na IA |
| GP-05 | A base da compensação de 150% são as mensalidades efetivamente pagas | DEV-023 |
| GP-06 | Prêmios, bônus e multas que dependem de resultado ficam desativados até as competições | DEV-014, DEV-015 e DEV-022. As tabelas continuam no catálogo, marcadas como inativas, sem serem apagadas |
| Q07 | As especificações da 0.2.0 podem ser preparadas, auditadas e integradas antes da 0.1.0; o código não | Onda 0 (§4) |

## 3. Estado atual da produção relevante (`main` `1cff3aa`)

| Item | Onde | Consequência para a 0.2.0 |
| --- | --- | --- |
| Data da carreira com `DAYS_IN_MONTH` = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31] | `core/domain/career/career_state.gd` | Provisório. O DEV-005 registra: "calendário definitivo 0.2.0 pode definir ano e migração". Ver V2-B01 |
| Finanças da carreira: `capitalReceivedCents`, `infrastructureCostCents`, `cashCents` e `ledger` (lançamentos `investor_capital` e `facility_purchase`) | `career_state.gd`, `career_creation.gd` | O núcleo econômico (DEV-014) **adota e migra** esse razão; não cria outro |
| Investidor e instalações da equipe no estado | `career_state.gd` (`INVESTOR_KEYS`, `FACILITY_KEYS`) | DEV-015 e DEV-018 estendem esses dados, com migração |
| Snapshot v2 e formato de save 1 | `career_snapshot.gd`, `persistence/saves/save_file_format.gd` | Toda seção nova de estado entra pela estrutura de DEV-011, com migração (DEV-026) |
| Catálogos v1 (10 arquivos, `catalogVersion` 1.0.0) | `data/catalogs/v1/`, `core/domain/catalogs/`, `persistence/catalogs/` | As tabelas econômicas do GDD não estão em catálogo (AUD-GROK-003 §3) |
| `CommandDispatcher` com registro de comandos e consultas | `core/application/command_dispatcher.gd`, `career/career_handlers.gd` | Os módulos registram handlers. O ponto de registro é o local de conflito a controlar (§4) |
| Relógio lógico em ticks de 500 ms | `simulation/logical_clock.gd` | É do motor esportivo. O calendário gerencial é outro serviço (DEV-013) |
| Localização em duas tabelas (`localization/pt_br.gd`, `en.gd`) | PR nº 43 | Arquivo único por idioma: local de conflito entre UIs paralelas (V2-N07) |
| `modules/` | Só o `README.md` | Os módulos da 0.2.0 nascem aqui (ARQUITETURA-TECNICA) |

## 4. Organização para trabalho simultâneo (Claude Code e Codex)

### 4.1 Princípios

1. **Uma entrega, uma branch, um PR** (`dev/0NN-...`), especificada antes. Nenhuma frente edita uma branch de outra.
2. **Concentrar o conflito no começo.** DEV-011 cria, num único PR, os pontos compartilhados:
   - a seção de módulos no estado;
   - o registro de módulos;
   - o barramento de eventos de domínio;
   - as seções de save e a estrutura de migração.
   Depois dele, cada módulo vive em `modules/<módulo>/` e `tests/.../<módulo>/` e só acrescenta **uma linha** de registro.
3. **Contrato antes de paralelo.** Duas entregas que dependem uma da outra só correm em paralelo se a interface (porta, DTO, comando) estiver congelada na especificação auditada da entrega anterior (AUD-GROK-002 §5).
4. **Catálogo é de um PR por vez.** `manifest.json`, `catalog_schema.gd` e `catalog_content_rules.gd` são compartilhados. DEV-012 cria o conjunto v2 inteiro. Mudança posterior de catálogo é entrega própria e sequencial.
5. **Ordem de merge = ordem de dependência.** Os conflitos de uma linha nos registros são resolvidos por quem integra depois, mantendo todas as linhas.
6. **A atribuição de frente é sugestão** (V2-N06). Pelo `AGENTS.md` do PR nº 46, o Codex faz implementação DEV só quando expressamente atribuída.
7. **Destinatário obrigatório (revisão 1.1).** Cada comando de entrega desta tabela identifica o destinatário pelo identificador oficial da frente. Uma frente que não for o destinatário não executa. Identificadores em uso nos PRs abertos: FEM-CCH (Claude Chat, este documento), FEM-CCD (Claude Code, PRs nº 58 e nº 61) e FEM-CDX (Codex, PR nº 59). Os identificadores do ChatGPT e do Grok não aparecem no repositório e não são inventados aqui; cabe à coordenação registrá-los (§13.4).

### 4.2 Mapa de arquivos por entrega

| Área | Arquivos ou pastas | Dono único |
| --- | --- | --- |
| Estado, snapshot, registro de módulos, eventos, seções de save, estrutura de migração | `core/domain/career/career_state.gd`, `career_snapshot.gd`, `core/application/` (novos: registro de módulos e barramento), `persistence/saves/` | DEV-011; depois só DEV-026 |
| Catálogos | `data/catalogs/v2/`, `core/domain/catalogs/`, `persistence/catalogs/`, `core/application/career/career_catalog_loader.gd` | DEV-012 |
| Calendário | `modules/calendar/` | DEV-013 |
| Economia | `modules/economy/` (DEV-014; DEV-016 e DEV-017 em subpastas próprias: `cashflow/`, `credit/`) | DEV-014 → 016 → 017 |
| Comercial e reputação | `modules/commercial/` | DEV-015 |
| Instalações | `modules/facilities/` | DEV-018 |
| Pessoas | `modules/people/` (base e funcionários DEV-019; `contracts/` DEV-021; `drivers/` DEV-022; `development/` DEV-024) | Por subpasta |
| Mercado | `modules/market/` | DEV-020 |
| Academia | `modules/academy/` | DEV-023 |
| Equipes adversárias | `modules/rivals/` | DEV-025 |
| Interfaces | `ui/screens/company/`, `ui/screens/people/`, `ui/screens/market/`, `ui/screens/manager_home/` | DEV-027, 028, 029, 030 |
| Navegação e composição | `ui/navigation/app_router.gd`, `ui/composition/` | DEV-027 a 030, **um por vez**, na ordem das ondas |
| Localização | Conforme V2-N07: fragmentos por módulo ou tabela única serializada | Cada UI |

### 4.3 Ondas

| Onda | FEM-CCD, Claude Code (sugestão) | FEM-CDX, Codex (sugestão) | Condição |
| --- | --- | --- | --- |
| 0 | Especificações DEV-011, 013, 018, 019 | Especificações DEV-012, 014, 015, 016, 017 | Q07. Só documentação. Especificações seguintes conforme as decisões da §7 |
| 1 | DEV-011 base modular | DEV-012 catálogos v2 | G0, V2-B03 |
| 2 | DEV-013 calendário | DEV-014 núcleo econômico | DEV-011 e DEV-012 integrados; porta de data congelada no DEV-011 |
| 3 | DEV-018 instalações | DEV-016 fluxo de caixa → DEV-017 crédito | DEV-013 e DEV-014 |
| 4 | DEV-019 base de pessoas e funcionários | DEV-015 comercial e reputação | Onda 3; V2-B06, V2-B09, V2-B10 |
| 5 | DEV-022 pilotos | DEV-021 contratos profissionais | DEV-019 com porta congelada; V2-B01 |
| 6 | DEV-020 mercado | DEV-023 academia | V2-B07, V2-B08, V2-B13 |
| 7 | DEV-024 evolução e envelhecimento | DEV-025 IA administrativa | V2-B02, V2-B11, V2-B12 |
| 8 | DEV-026 persistência e migração | DEV-027 interface Empresa (pode começar na onda 4) | V2-B14 |
| 9 | DEV-030 integração e aceite | DEV-028 Pessoas → DEV-029 Mercado (podem começar nas ondas 5–6) | Todas as anteriores |

As UIs DEV-027 a 029 leem apenas DTOs. Elas podem começar assim que o DTO do módulo estiver congelado. Dependem do merge do PR nº 44 (DESIGN-002/003) para a referência visual.

## 5. Mapa das entregas

| DEV | Título | Tema do pedido | Depende de | Bloqueada por |
| --- | --- | --- | --- | --- |
| DEV-011 | Base modular da 0.2.0 | 15, 16 | G0 | V2-B14 (desenho da migração) |
| DEV-012 | Catálogos econômicos e de pessoas v2 | 1 | G0 | V2-B03 |
| DEV-013 | Calendário gerencial | 2 | 011 | V2-B01, V2-B02 |
| DEV-014 | Núcleo econômico compartilhado | 3 | 011, 012 | — |
| DEV-015 | Investidores, patrocinadores e reputação comercial | 4 | 014, 013 | V2-B03, V2-B06, V2-B10 |
| DEV-016 | Receitas, despesas e fluxo de caixa | 5 | 013, 014 | V2-B05 |
| DEV-017 | Empréstimos e insolvência | 6 | 016 | V2-B04, V2-B05 |
| DEV-018 | Instalações e capacidades | 7 | 013, 014 | V2-B03 |
| DEV-019 | Base de pessoas, funcionários e departamentos | 8 | 011, 018 | V2-B08, V2-B09 |
| DEV-020 | Mercado de profissionais | 9 | 019, 021, 022 | V2-B07, V2-B08 |
| DEV-021 | Contratação, rescisão e transferência | 10 | 014, 016, 019 | V2-B01 (rescisão parcial) |
| DEV-022 | Gestão de pilotos | 11 | 019 | V2-B08 |
| DEV-023 | Academia de jovens pilotos | 12 | 018, 021, 022 | V2-B05, V2-B13 |
| DEV-024 | Evolução e envelhecimento | 13 | 013, 022 | V2-B02, V2-B09, V2-B12 |
| DEV-025 | Administração das equipes adversárias | 14 | 014–024 | V2-B06, V2-B07, V2-B08, V2-B10, V2-B11 |
| DEV-026 | Persistência e migração da 0.2.0 | 15 | 011–025 | V2-B14 |
| DEV-027 | Interface Empresa (finanças, instalações, contratos comerciais) | 16 | DTOs de 014–018; PR nº 44 | — |
| DEV-028 | Interface Pessoas (funcionários, pilotos, academia) | 16 | DTOs de 019, 021–024 | — |
| DEV-029 | Interface Mercado (profissionais) | 16 | DTOs de 020, 021 | — |
| DEV-030 | Início, avanço do tempo, notificações e aceite da 0.2.0 | 16 | Todas | — |

## 6. Entregas

Formato de cada entrega:
- **Objetivo:** o resultado verificável.
- **Escopo:** o que entra e o que fica fora.
- **Dependências:** entregas e decisões anteriores necessárias.
- **Aceite:** os critérios objetivos.
- **Testes:** os testes exigidos. Determinismo e falha atômica valem para todas.
- **Riscos:** os principais.
- **Paralelo:** com quem pode correr e o que compartilha.
- **Pendências:** as decisões da §7.

### DEV-011 — Base modular da 0.2.0

- **Objetivo:** criar, num só PR, os pontos compartilhados que os módulos da 0.2.0 vão usar. Depois dele, os módulos não editam mais os mesmos arquivos.
- **Escopo:**
  - **Inclui:**
    - seção `modules` no estado da carreira, com validação por módulo registrado;
    - registro de módulos (id, versão de estado, validador, handlers, codec da seção);
    - barramento de eventos de domínio com ordem estável;
    - valor de data simulada e porta de tempo (interface, sem calendário);
    - estrutura de migração encadeada do snapshot (v2 → v3) e do formato de save;
    - proposta de localização por módulo (V2-N07).
  - **Exclui:** regras de jogo, catálogos e telas. Não cria módulo vazio (ARQUITETURA: "não simular módulos inexistentes").
  - **Regra de plataforma (revisão 1.1, D-PLAT):** `core/`, `simulation/` e `modules/` não usam API de sistema operacional, Android ou JNI. A dependência de plataforma fica só em adaptadores de `ui/composition/` e `persistence/`. O DEV-011 grava essa regra num teste de arquitetura, no mesmo estilo dos testes de escopo existentes.
- **Dependências:** G0. O desenho da migração depende de V2-B14.
- **Aceite:**
  - uma carreira da 0.1.0 carrega e salva sem perda, com teste de ida e volta;
  - um módulo de teste registrado em `tests/` (não em produção) grava, valida e restaura a própria seção;
  - um registro duplicado falha com `CONFLICT`;
  - comando que falha não altera estado nem eventos;
  - os testes existentes da 0.1.0 continuam passando, com a mesma contagem e sem nenhum removido.
- **Testes:**
  - unidade: registro, barramento, data simulada (porta);
  - integração: ida e volta de snapshot v2 → v3; save antigo carregado e regravado; save com seção de módulo desconhecida recusado com aviso, sem apagar;
  - replay determinístico.
- **Riscos:**
  - generalizar demais (abstração sem uso);
  - quebrar a validação estrita de chaves do `career_state.gd`;
  - migração irreversível.
- **Paralelo:** com DEV-012. Arquivos disjuntos se o loader de catálogo ficar com DEV-012.
- **Pendências:** V2-B14, V2-N07.

### DEV-012 — Catálogos econômicos e de pessoas v2

- **Objetivo:** cumprir a Q04. Todas as tabelas aprovadas da economia e das pessoas ficam em catálogos versionados, validados e carregados, sem nenhum número novo.
- **Escopo:**
  - **Inclui o conjunto `data/catalogs/v2/`**, com o manifesto e com os dez arquivos da v1 migrados sem mudar valores. A exceção são as instalações, que dependem de V2-B03. Arquivos novos:
    - referências de patrocínio e transmissão;
    - prêmios por posição e prêmio linear de construtores (dados **inativos**, GP-06);
    - operação por GP;
    - acerto do investidor (multas e bônus, **inativos**);
    - inflação de 3% e seu alcance (031A.04);
    - empréstimo (1% ao mês, 12/24/36 meses, limite de 30% da 031A.05–06, fórmula da parcela);
    - salários de referência de funcionários (três marcos por função);
    - salários de pilotos (cinco faixas, reserva de 40%) e bônus (**inativos**);
    - reputação (faixas, eventos com marca de ativo ou inativo, M = 0,75 + 0,005R, inicial 10);
    - rescisão (25%, GP-02, GP-03);
    - política de instalações (manutenção = base × nível; venda e cancelamento marcados como não executáveis, V2-N03);
    - capacidades por nível (pessoas, jovens);
    - limites etários de ganho (029D.09) e declínio (GP-01);
    - academia (15.000 por mês, 150%, máximo de quatro, 16–23 anos);
    - dados de promoção (**não executáveis**, Q02).
  - **Exclui** tudo o que não tem número aprovado: faixas intermediárias de funcionários, limiares de faixa de pilotos, probabilidades e escada intermediária de multas (V2-N01).
- **Dependências:** G0; V2-B03 para os valores de instalações, mínimos, multa máxima e elegibilidade de perfis.
- **Aceite:**
  - cada valor do catálogo tem a referência da decisão no arquivo ou no relatório;
  - a conferência automática contra as tabelas do GDD bate (custos e prazos dos níveis, mínimos, teto, capitais e metas, salários);
  - um catálogo ausente ou inválido faz o carregamento do conjunto falhar (AUD-GROK-003 T08);
  - os registros inativos são carregados e marcados, mas nenhum handler os executa;
  - os saves da v1 continuam abrindo (`catalogVersion` registrado).
- **Testes:**
  - schema e conteúdo;
  - referências cruzadas;
  - ida e volta de inteiros grandes (centavos, int64);
  - controle negativo por campo;
  - paridade com as tabelas do GDD.
- **Riscos:**
  - copiar valores do DESIGN-001 ou do 029B sem a decisão de precedência (I01);
  - gravar um modo de arredondamento "provisório";
  - conflito com qualquer PR que mexa em catálogo.
- **Paralelo:** com DEV-011. Bloqueia todos os módulos que lançam dinheiro.
- **Pendências:** V2-B03, V2-B04 (inflação), V2-N01.

### DEV-013 — Calendário gerencial

- **Objetivo:** avançar o tempo da carreira por horas simuladas. O turno de três dias é interrompido por evento obrigatório, e as atividades progridem só pelo tempo efetivamente transcorrido (031A.21–22).
- **Escopo:**
  - **Inclui:**
    - data e hora simuladas;
    - fila ordenada de eventos agendados (vencimentos, término de obra, aniversários, decisões mensais);
    - comando "avançar" com limite de três dias e parada no primeiro evento obrigatório;
    - nenhum relógio de parede;
    - eventos da 0.4.0 reservados como tipos bloqueados (sem datas de GP). Nenhum tipo de evento conhece pista, setor ou número de circuitos (revisão 1.1, §13).
  - **Exclui:** corrida, fins de semana de GP, transição de temporada (Q02) e o que a V2-B02 não liberar na virada de ano.
- **Dependências:** DEV-011, V2-B01 e V2-B02. A ordem de eventos no mesmo instante é V2-N05.
- **Aceite:**
  - avanço máximo de 72 horas;
  - parada exatamente no instante do primeiro evento obrigatório;
  - nenhum vencimento pulado ao atravessar um mês;
  - mesmos comandos e semente produzem a mesma fila (AUD-GROK-002 A04, A10);
  - avançar três dias leva no máximo 3 s no aparelho de referência (029F), medido na entrega que gerar APK.
- **Testes:**
  - fronteiras de mês e de ano conforme V2-B01;
  - evento no meio do turno;
  - vários eventos no mesmo instante;
  - restauração da fila depois de save e load;
  - desempenho headless com fila grande (42 equipes).
- **Riscos:**
  - mudar a duração dos meses depois de haver saves;
  - misturar o relógio de ticks do motor com o calendário;
  - eventos órfãos depois de load.
- **Paralelo:** com DEV-014, usando a porta de tempo congelada no DEV-011.
- **Pendências:** V2-B01, V2-B02, V2-N05.

### DEV-014 — Núcleo econômico compartilhado

- **Objetivo:** um único razão em centavos para jogador e adversários. Caixa, teto, reserva de margem e obrigações ficam num lugar só, com falha atômica.
- **Escopo:**
  - **Inclui:**
    - adoção e migração do razão do DEV-006;
    - lançamentos tipados;
    - classificação dentro ou fora do teto (015.18, 029A.26–27);
    - margem não acumulável e caixa acumulável;
    - reserva do obrigatório já assumido, sem contar duas vezes (031A.01–02);
    - recusa de gasto acima do caixa livre ou da margem;
    - registro de obrigações com vencimento;
    - **porta fechada** para lançamentos que exigem classificação oficial (GP-06), que recusa qualquer posição sintética.
  - **Exclui:** geração de receita, empréstimos (DEV-017) e telas.
- **Dependências:** DEV-011 e DEV-012.
- **Aceite:**
  - AUD-GROK-002 A02, A03 e A10;
  - AUD-GROK-003 T01, T02, T06 e T07;
  - a soma dos lançamentos é igual ao caixa em qualquer instante;
  - o razão do DEV-006 migrado preserva o caixa.
- **Testes:**
  - unidade por tipo de lançamento;
  - falha no meio de operação composta;
  - propriedades: conservação, sem overflow int64;
  - equivalência jogador e adversário (mesmo delta).
- **Riscos:**
  - duas economias (LAB-003 e LAB-004);
  - classificar um salário no lado errado do teto;
  - reserva contada duas vezes.
- **Paralelo:** com DEV-013. Pode usar data de teste fixa pela porta do DEV-011.
- **Pendências:** nenhuma bloqueante própria. Herda V2-B04 nos lançamentos que precisarem de resto.

### DEV-015 — Investidores, patrocinadores e reputação comercial

- **Objetivo:**
  - contratos comerciais com aceite ou recusa, sem contraproposta (015.26);
  - um investidor principal (capital integral, metas por construtores);
  - sete espaços de patrocínio, um contrato por espaço (029A.08), pagamento anual ou mensal conforme a oferta (029A.11);
  - transmissão integral no início da temporada (029A.17);
  - reputação 0–100 com multiplicador comercial M = 0,75 + 0,005R.
- **Escopo:**
  - **Inclui:**
    - contratos, espaços e vigência de 1 a 5 temporadas;
    - valor vigente sem reindexação (031A.04);
    - estado de reputação e eventos ativos (só os que não dependem de resultado);
    - metas, multas e bônus do investidor registrados, mas **inativos** (GP-06);
    - elegibilidade de perfil por reputação, se V2-B03 adotar o DESIGN-001.
  - **Exclui:**
    - geração de ofertas enquanto V2-B06 não for decidida (os testes injetam ofertas como dado);
    - acerto de fim de temporada;
    - promoção.
- **Dependências:** DEV-013 e DEV-014; catálogos de patrocinadores e equipes (V2-B10).
- **Aceite:**
  - os cinco perfis abrem a temporada 1 com as instalações mínimas pagas e caixa não negativo, sem empréstimo (AUD-GROK-002 A07 e AUD-GROK-003 T09, que não provam a sustentabilidade da temporada);
  - um espaço ocupado recusa um segundo contrato;
  - contrato recusado não altera estado;
  - acerto por posição recusado sem resultado oficial.
- **Testes:**
  - vigência e pagamentos ao longo do calendário;
  - inflação só em oferta nova (quando V2-B04 permitir);
  - M nos extremos 0 e 100;
  - reputação limitada a 0–100.
- **Riscos:**
  - inventar fórmula de oferta;
  - pagar multa ou bônus por posição inferida;
  - reputação parada em 10 por toda a 0.2.0 parecer defeito (I06).
- **Paralelo:** com DEV-018 e DEV-019.
- **Pendências:** V2-B03, V2-B06, V2-B10, V2-N11.

### DEV-016 — Receitas, despesas e fluxo de caixa

- **Objetivo:** processar os vencimentos recorrentes pelo calendário e mostrar o fluxo de caixa: realizado e compromissos futuros já assumidos.
- **Escopo:**
  - **Inclui:**
    - folha no dia 1, proporcional quando necessário (029B.21);
    - manutenção mensal de instalações;
    - patrocínio mensal e anual;
    - transmissão;
    - mensalidades da academia (ponto de extensão para DEV-023);
    - relatório financeiro mensal (GDD §9);
    - projeção dos compromissos contratados (sem estimar receita incerta).
  - **Exclui:** prêmios e operação por GP (exigem corrida) e empréstimo.
- **Dependências:** DEV-013, DEV-014, V2-B05.
- **Aceite:**
  - nenhum vencimento é perdido ou duplicado ao avançar ou ao fazer save e load no meio do mês;
  - o total do relatório é igual à soma do razão;
  - a projeção não inclui receita não contratada.
- **Testes:**
  - calendário completo de um ano conforme V2-B02;
  - vencimentos no mesmo instante;
  - proporcionalidade em mês de entrada;
  - replay.
- **Riscos:**
  - datas de vencimento inventadas;
  - projeção apresentada como garantia.
- **Paralelo:** com DEV-018 (arquivos disjuntos). Antes de DEV-017 na mesma frente.
- **Pendências:** V2-B05, V2-B02.

### DEV-017 — Empréstimos e insolvência

- **Objetivo:**
  - empréstimos a 1% ao mês sobre o saldo devedor;
  - prazos de 12, 24 ou 36 meses, com vários contratos simultâneos;
  - quitação antecipada sem juros futuros;
  - limite de 30% da receita contratual garantida (029A.20–24, 031A.05–06);
  - insolvência pela obrigação vencida e não paga, com 90 dias (031A.07–08).
- **Escopo:**
  - **Inclui:**
    - parcela pela fórmula aprovada;
    - filtro de reputação e de capacidade sem limiar numérico (015.17), ou seja, só o que estiver aprovado;
    - relógio de 90 dias por obrigação;
    - encerramento da carreira na categoria de entrada se não houver regularização;
    - reputação −10 por insolvência não regularizada.
  - **Exclui:**
    - juros de mora (V2-N02);
    - tratamento entre o dia 90 e a virada para categorias superiores (V2-N04);
    - recuperação supervisionada dos adversários (DEV-025).
- **Dependências:** DEV-016, V2-B04 (resto da parcela), V2-B05.
- **Aceite:**
  - AUD-GROK-003 T03 e T04;
  - a soma das parcelas fecha o principal mais juros com a regra de resto aprovada;
  - a quitação antecipada corta os juros futuros;
  - o game over é alcançável só pela regra.
- **Testes:**
  - limite nas fronteiras (igual a 30% e acima);
  - empréstimo excluído da base do limite;
  - caixa zero sem obrigação vencida;
  - carga de save com o relógio de 90 dias em curso.
- **Riscos:**
  - base de 30% inflada por receita incerta;
  - divergência no último centavo;
  - game over por caixa zero.
- **Paralelo:** com DEV-018 e DEV-019 (outra frente).
- **Pendências:** V2-B04, V2-B05, V2-N02, V2-N04.

### DEV-018 — Instalações e capacidades

- **Objetivo:** construção e melhoria pagas integralmente no início, com prazo em dias, mantendo o nível anterior operacional (029B.05, 029B.09). Inclui manutenção = base × nível, mínimos obrigatórios e capacidade de pessoas e jovens por nível.
- **Escopo:**
  - **Inclui:**
    - obras simultâneas;
    - término por evento do calendário;
    - consulta de capacidade (pessoas por instalação, jovens);
    - bloqueio da venda de instalação obrigatória ou com atividade (029B.25).
  - **Exclui:**
    - venda a 60% e cancelamento a 50%, visíveis como indisponíveis até V2-N03;
    - capacidades de projetos, fabricação, testes e almoxarifado (0.3.0).
- **Dependências:** DEV-013, DEV-014, V2-B03 (custos de nível e mínimos).
- **Aceite:**
  - AUD-GROK-002 A05: contratar ou admitir acima da capacidade é recusado;
  - o custo e o prazo de cada nível batem com o catálogo v2;
  - a obra em curso sobrevive a save e load;
  - falha atômica.
- **Testes:**
  - todos os níveis 1–10 (almoxarifado 1–5);
  - obra terminando no mesmo instante de outro evento;
  - capacidade reduzida nunca expulsa pessoas sem regra (registrar como pendência se ocorrer).
- **Riscos:**
  - adotar os custos do DESIGN-001 sem a decisão;
  - ganho de caixa por venda.
- **Paralelo:** com DEV-015, DEV-016 e DEV-017.
- **Pendências:** V2-B03, V2-N03.

### DEV-019 — Base de pessoas, funcionários e departamentos

- **Objetivo:**
  - entidade pessoa (nome, idade, nacionalidade, histórico individual, sem nota geral, sem moral; 016.18, 016.25);
  - funcionários em seis departamentos, com alocação automática por competência e disponibilidade, sem atividades incompatíveis (016.20, 031A.20);
  - quadro limitado pela capacidade das instalações.
- **Escopo:**
  - **Inclui:**
    - pessoa base compartilhada com pilotos (porta congelada para DEV-022);
    - funções e departamentos;
    - mecânico também em montagem e manutenção sem duplicar disponibilidade;
    - atributos de funcionário conforme V2-B09.
  - **Exclui:** contratos (DEV-021), mercado (DEV-020) e evolução (DEV-024).
- **Dependências:** DEV-011, DEV-018, V2-B08 (população inicial), V2-B09.
- **Aceite:**
  - AUD-GROK-004 T01;
  - nenhuma pessoa em dois setores;
  - quadro sempre dentro das vagas;
  - nenhum atributo fora de 0–100;
  - nenhum indicador geral exposto.
- **Testes:**
  - capacidade por instalação e nível;
  - alocação determinística;
  - ida e volta da pessoa no save;
  - geração determinística por semente (quando V2-B08 existir).
- **Riscos:**
  - criar atributos de funcionário sem decisão;
  - volume de dados de 42 equipes (meta de 50 MB em 30 temporadas, 029F).
- **Paralelo:** com DEV-015 e DEV-017. DEV-022 começa quando a porta da pessoa estiver congelada.
- **Pendências:** V2-B08, V2-B09.

### DEV-020 — Mercado de profissionais

- **Objetivo:** pilotos e funcionários livres e de outras equipes disponíveis para proposta. Uma pessoa escolhe entre propostas por salário, duração e reputação, sem garantia da maior (031B.17). Geração anual de profissionais fictícios (GDD §4).
- **Escopo:**
  - **Inclui:**
    - lista de disponíveis com estimativas de atributos com incerteza (029D.11), sem revelar o valor interno;
    - envio de proposta;
    - resolução por regra aprovada;
    - entrada de novos profissionais.
  - **Exclui:**
    - contraproposta;
    - probabilidades e percentuais dos laboratórios;
    - resolução de propostas enquanto V2-B07 não existir (os testes injetam o resultado como dado).
- **Dependências:** DEV-019, DEV-021, DEV-022, V2-B07, V2-B08.
- **Aceite:**
  - AUD-GROK-004 T05, T08 e T10;
  - o mesmo mercado e as mesmas regras para jogador e adversários;
  - nenhuma pessoa com dois contratos (GP-04);
  - desempate estável e determinístico.
- **Testes:**
  - várias propostas para a mesma pessoa;
  - propostas simultâneas do jogador e de adversários;
  - pessoa de rival (multa à equipe anterior);
  - replay.
- **Riscos:**
  - "maior oferta sempre ganha";
  - exploração por revelar o potencial;
  - inflação do mercado sem regra.
- **Paralelo:** com DEV-023.
- **Pendências:** V2-B07, V2-B08.

### DEV-021 — Contratação, rescisão e transferência

- **Objetivo:** contratos profissionais de 1 a 5 temporadas, sem renovação automática:
  - livre sem taxa;
  - contratação de rival paga à equipe anterior a multa aplicável (029B.23, 029D.07–08);
  - rescisão de 25% do salário do tempo restante (Q05, GP-02), com arredondamento da multa final (GP-03);
  - um contrato ativo por pessoa (GP-04).
- **Escopo:**
  - **Inclui:**
    - atos distintos: contratar, recusar, expirar, rescindir, transferir;
    - folha via DEV-016;
    - elenco de pilotos 2 + 1 (008, 017);
    - contrato preservado na mudança de categoria (dado para a 0.4.0).
  - **Exclui:** geração de oferta (DEV-020) e bônus por resultado (GP-06).
- **Dependências:** DEV-014, DEV-016, DEV-019; V2-B01 para a duração dos meses usada na proporcionalidade.
- **Aceite:**
  - AUD-GROK-002 A06;
  - AUD-GROK-004 T02, T03 e T04 (agora executável com GP-02, GP-03 e V2-B01);
  - multa arredondada só no valor final;
  - falha sem alterar estado.
- **Testes:**
  - rescisão no primeiro e no último instante de um mês;
  - mês de duração diferente;
  - empate de meio centavo;
  - transferência no mesmo instante da folha;
  - equivalência jogador e adversário.
- **Riscos:**
  - arredondar valores intermediários;
  - usar a conta de meses inteiros do LAB-006;
  - duplo vínculo por corrida de eventos.
- **Paralelo:** com DEV-022.
- **Pendências:** V2-B01.

### DEV-022 — Gestão de pilotos

- **Objetivo:**
  - pilotos com 16 atributos de 0 a 100, sem nota geral (017.01);
  - potencial individual por atributo, com incerteza de até cinco pontos (029D.10–11);
  - idade mínima de 18 anos na categoria principal (017.06);
  - elenco de dois titulares e um reserva; salário pela faixa e reserva a 40% (029D.03).
- **Escopo:**
  - **Inclui:**
    - entidade piloto sobre a pessoa base;
    - escolha de titular e reserva;
    - consulta de estimativas;
    - estados separados (experiência por circuito, adaptação, conhecimento do acerto, fadiga) **reservados** e sem fórmula na 0.2.0. A experiência por circuito é indexada pelo ID estável do circuito, sem tamanho fixo de 48 nem de 49 (revisão 1.1).
  - **Exclui:**
    - substituição em fim de semana (0.4.0);
    - bônus (GP-06);
    - classificação automática de faixa sem os limiares (V2-B07).
- **Dependências:** DEV-019, V2-B08.
- **Aceite:**
  - AUD-GROK-004 T02, T08 e T12;
  - nenhum atributo acima do potencial;
  - a estimativa mostrada fica a no máximo cinco pontos do valor interno, que nunca aparece;
  - quarto piloto do elenco recusado.
- **Testes:**
  - limites 0 e 100;
  - consulta de leitura sem vazamento do valor interno;
  - ida e volta no save;
  - geração determinística.
- **Riscos:**
  - vazar potencial;
  - somar experiência e fadiga aos atributos.
- **Paralelo:** com DEV-021.
- **Pendências:** V2-B07 (faixa), V2-B08.

### DEV-023 — Academia de jovens pilotos

- **Objetivo:**
  - financiar jovens de 16 a 23 anos, até um por nível do centro de treinamento e no máximo quatro (018F.04, 029D.19);
  - 15.000 por mês por jovem;
  - até três atributos prioritários (029D.21);
  - fim do financiamento aos 24 anos (029D.22);
  - compensação de 150% das mensalidades pagas em transferência (029D.20, GP-05);
  - prioridade de contratação (017.25).
- **Escopo:**
  - **Inclui:** vagas, mensalidade, prioridades, saída aos 24 anos e compensação.
  - **Exclui:**
    - categorias juvenis estatísticas e a conversão em atributos enquanto V2-B13 não for decidida;
    - prioridade como contratação obrigatória sem decisão.
- **Dependências:** DEV-018, DEV-021, DEV-022, V2-B05 e V2-B13.
- **Aceite:**
  - AUD-GROK-004 T09;
  - a base dos 150% é exatamente a soma das mensalidades pagas;
  - menor de 18 não assina vaga principal.
- **Testes:**
  - nível do centro de 1 a 4 e acima de 4;
  - aniversário de 24 anos no meio do turno;
  - transferência com mensalidade proporcional.
- **Riscos:** academia barata demais ou inútil sem regra de progressão (AUD-GROK-004 §9).
- **Paralelo:** com DEV-020.
- **Pendências:** V2-B05, V2-B13.

### DEV-024 — Evolução e envelhecimento

- **Objetivo:**
  - ganho anual limitado por idade (029D.09) e pelo potencial (029D.10), distribuído pelas atividades e não automático (031B.15);
  - declínio de 1 a 3 pontos por ano a partir dos 33 anos, em reflexos e resistência física (GP-01);
  - aposentadoria a partir dos 35 anos (029D.14);
  - evolução de funcionários por trabalho e estudo (016, 018F.23).
- **Escopo:**
  - **Inclui:**
    - contador anual por atributo;
    - fechamento anual;
    - declínio nos dois atributos;
    - registro da evolução (histórico anual, GDD §9).
  - **Exclui:**
    - ganho sem atividade que consuma tempo (AUD-GROK-004 §9);
    - aposentadoria sem curva aprovada (o evento não dispara);
    - engenheiros × 0,8 (0.4.0).
- **Dependências:** DEV-013, DEV-022, V2-B02 (virada de ano), V2-B09 e V2-B12.
- **Aceite:**
  - AUD-GROK-004 T06;
  - aos 33 anos só reflexos e resistência caem, entre 1 e 3 pontos;
  - nenhum ganho sem atividade;
  - nenhum valor fora de 0–100;
  - o teto anual não se acumula para o ano seguinte.
- **Testes:**
  - fronteiras de idade (20/21, 25/26, 30/31, 35/36, 32/33);
  - ganho que estoura o teto ou o potencial;
  - determinismo da variação individual por semente.
- **Riscos:**
  - progresso de graça;
  - fórmula do LAB-007 copiada.
- **Paralelo:** com DEV-025.
- **Pendências:** V2-B02, V2-B09, V2-B12.

### DEV-025 — Administração das equipes adversárias

- **Objetivo:** as 41 equipes adversárias tomam decisões administrativas mensais e executam compromissos nas datas (031A.26), pelos **mesmos comandos** do jogador (Q01):
  - orçamento, materiais e capacidade agregados, sem recursos ilimitados (031A.27);
  - recuperação supervisionada, sem falência definitiva (031A.10);
  - nenhuma decisão esportiva nem resultado sintético (limite do PR nº 52).
- **Escopo:**
  - **Inclui:**
    - estado inicial das equipes a partir do catálogo (V2-B10);
    - perfis administrativos;
    - decisões de contratação, academia, instalações, contratos comerciais e crédito dentro das regras;
    - visibilidade pública conforme GDD §8.
  - **Exclui:**
    - IA esportiva e de corrida;
    - transição;
    - probabilidades do LAB-004;
    - detalhe das categorias não jogadas além do que V2-B11 decidir.
- **Dependências:** DEV-014 a DEV-024, V2-B06, B07, B08, B10 e B11.
- **Aceite:**
  - AUD-GROK-003 T06 e AUD-GROK-004 T10 (mesmo delta);
  - nenhum adversário com caixa ou recurso fora das regras;
  - nenhum adversário falido definitivamente;
  - decisões reproduzíveis por semente;
  - nenhum dado privado do adversário exposto ao jogador.
- **Testes:**
  - um ano de decisões de 41 equipes, headless;
  - insolvência adversária;
  - mercado disputado;
  - desempenho do avanço com 42 equipes.
- **Riscos:**
  - segunda economia;
  - rubberband (proibido pelo GDD §1);
  - custo de processamento no Android.
- **Paralelo:** com DEV-024 e com as UIs.
- **Pendências:** V2-B06, V2-B07, V2-B08, V2-B10, V2-B11.

### DEV-026 — Persistência e migração da 0.2.0

- **Objetivo:** fechar o formato de save da 0.2.0 com todas as seções dos módulos. A carreira da 0.1.0 é migrada com teste ou recusada com aviso, nunca apagada (032B.13, A09).
- **Escopo:**
  - **Inclui:**
    - snapshot final da 0.2.0;
    - migração 0.1.0 → 0.2.0 conforme V2-B14;
    - verificação de integridade das seções;
    - tamanho do save e tempos de salvar e carregar (029F);
    - duas cópias e recuperação (DEV-008) com o estado maior.
  - **Exclui:** importação e exportação.
- **Dependências:** DEV-011 a DEV-025 e V2-B14.
- **Aceite:**
  - AUD-GROK-002 A09;
  - ida e volta completa do mundo;
  - save de 0.1.0 migrado ou recusado;
  - nada apagado;
  - medição de tamanho registrada contra a meta de 50 MB para 30 temporadas com cópias (estimativa por extrapolação declarada);
  - salvar em até 2 s e carregar em até 3 s, medidos onde houver APK.
- **Testes:**
  - corrupção de cada seção;
  - versão futura recusada;
  - migração encadeada v2 → v3 → final;
  - estresse de 42 equipes.
- **Riscos:**
  - save grande demais no Android;
  - migração que depende de RNG não reproduzível.
- **Paralelo:** com DEV-027 a DEV-029.
- **Pendências:** V2-B14.

### DEV-027 — Interface Empresa

- **Objetivo:** a área Empresa (finanças, instalações, contratos) conforme o GDD §9 e o DESIGN-001 item 07 (PR nº 44): resumo, movimentações, empréstimos e caixa separado do teto.
- **Escopo:**
  - **Inclui:** telas que leem DTOs e enviam comandos; estados vazio, erro e bloqueado; textos em pt-BR e en.
  - **Exclui:** regras na UI e dados de protótipo como reais (DESIGN-006).
- **Dependências:** DTOs de DEV-014 a DEV-018; merge do PR nº 44.
- **Aceite:**
  - AUD-GROK-002 A08 e A11;
  - ação recusada mostra o motivo traduzido;
  - ações indisponíveis (venda, cancelamento, receitas por resultado) aparecem bloqueadas com motivo;
  - layout nas resoluções do DEV-003 e com texto grande (DEV-009).
- **Testes:** layout, navegação e voltar, paridade de chaves, capturas.
- **Riscos:** conflito em `app_router.gd` e na localização (V2-N07).
- **Paralelo:** com DEV-028 e DEV-029 se a localização for por módulo; senão, em sequência.
- **Pendências:** V2-N07, V2-N08.

### DEV-028 — Interface Pessoas

- **Objetivo:** a área Pessoas (funcionários, pilotos, academia): atributos individuais, contratos, carreira e treinamento, sem nota geral (DESIGN-001 item 08).
- **Escopo, aceite e testes:** como DEV-027. Inclui a exibição só da estimativa de potencial.
- **Dependências:** DTOs de DEV-019 e DEV-021 a DEV-024; PR nº 44.
- **Riscos:** revelar o valor interno; 32 pilotos em lista (DESIGN-006 UI/UX).
- **Paralelo:** como DEV-027.
- **Pendências:** V2-N07.

### DEV-029 — Interface Mercado

- **Objetivo:** a área Mercado para profissionais: propostas aceitas ou recusadas, sem contraproposta (DESIGN-001 item 11). Materiais e peças continuam bloqueados (0.3.0).
- **Escopo, aceite e testes:** como DEV-027.
- **Dependências:** DTOs de DEV-020 e DEV-021; PR nº 44.
- **Riscos:** sugerir que a maior oferta sempre vence.
- **Paralelo:** como DEV-027.
- **Pendências:** V2-N07.

### DEV-030 — Início, avanço do tempo, notificações e aceite da 0.2.0

- **Objetivo:**
  - painel Início com caixa, teto, data, próximo evento e pendências;
  - avanço de três dias interrompido por evento;
  - notificações internas;
  - suíte de aceite da versão;
  - relatório da release.
- **Escopo:**
  - **Inclui:**
    - integração de todos os módulos na navegação;
    - save manual fora de sessão esportiva (031A.29);
    - suíte de aceite (§9);
    - APK da 0.2.0 e teste no aparelho Android. Pela diretriz de Android exclusivo (§13), o aceite da release passa pelo aparelho; o momento continua sujeito à autorização (V2-N09);
    - Competição e as seis telas esportivas continuam bloqueadas com motivo (0.4.0).
  - **Exclui:** corrida e transição.
- **Dependências:** todas as entregas.
- **Aceite:**
  - os critérios da §9;
  - CI verde no SHA da versão;
  - nenhum módulo incompleto apresentado como pronto (032B.12).
- **Testes:**
  - suíte de aceite headless;
  - simulação longa de gestão (meses e anos, conforme V2-B02) com várias sementes e os cinco perfis;
  - aparelho, se houver APK.
- **Riscos:**
  - integração tardia expor conflitos de premissa;
  - desempenho do avanço com 42 equipes.
- **Paralelo:** é a última.
- **Pendências:** V2-N09, V2-N10.

## 7. Decisões pendentes

### 7.1 Bloqueantes

Impedem a especificação ou o aceite das entregas indicadas. O plano não escolhe nenhuma. Propostas para todas, não adotadas: Anexo A. Grupos para aprovação: Anexo B.

| ID | Decisão | Por que não dá para inferir | Bloqueia |
| --- | --- | --- | --- |
| V2-B01 | Estrutura do calendário simulado: duração dos meses, existência de ano bissexto e dia da semana de 1º de janeiro da temporada 1 | O DEV-005 usa fevereiro com 28 dias, declarado provisório. GP-02 exige proporcionalidade pela duração de cada mês e diz para não inventá-la. 031A.23 usa dias da semana | DEV-013, 016, 021, 024 |
| V2-B02 | O que a 0.2.0 executa na virada do ano, sem classificação nem transição (Q02): envelhecimento, expiração de contratos, inflação de 3%, nova margem de teto, transmissão do início da temporada, saída da academia aos 24. Ou se o avanço para no fim da temporada 1 | A 031A.30 ordena o fechamento junto com etapas da 0.4.0. Q02 só move promoção, rebaixamento e regulamento | DEV-013, 016, 024, 030 |
| V2-B03 | Precedência para os catálogos v2 entre o 029A/029B (catálogo v1) e as decisões do DESIGN-001 (PR nº 44): custo de melhoria × 1,5 a partir do nível 2, mínimos 1/3/5, multa máxima de 65% e elegibilidade de perfil por reputação (ambicioso 30, elite 50) | O DESIGN-001 registra decisão expressa do criador, mas o PR nº 44 está aberto. As auditorias econômicas usaram os valores anteriores (I01) | DEV-012, 015, 018 |
| V2-B04 | Regra de resto e arredondamento da parcela do empréstimo e da inflação de 3%. GP-03 vale só para a multa | 029A.20 e 031A.04 não definem resto | DEV-017; inflação em DEV-012/015 se V2-B02 liberar a virada |
| V2-B05 | Datas de vencimento não fixadas: manutenção mensal, parcela de empréstimo, patrocínio mensal e mensalidade da academia. A folha no dia 1 já está aprovada | Nenhuma fonte fixa essas datas | DEV-016, 017, 023 |
| V2-B06 | Ofertas comerciais: fórmula, frequência e calendário das ofertas de investidores e patrocinadores, inclusive dos dez investidores sem perfil inicial, e a renovação | 029A registra a fórmula das ofertas como pendente; as probabilidades do LAB-003 e do LAB-004 são hipótese | DEV-015, 025 |
| V2-B07 | Mercado: geração de propostas para pessoas, salário oferecido (limiares das cinco faixas de pilotos e interpolação dos funcionários, 029B.19, 031B.16) e pesos de aceitação (031B.17) | Há âncoras salariais, mas não há limiar nem peso | DEV-020, 021 (aceitação), 022 (faixa), 025 |
| V2-B08 | Geração de pessoas: população inicial do mundo (pilotos e funcionários das 42 equipes e livres), geração anual de profissionais, distribuições de idade, atributos e potencial, e bibliotecas de nomes por nacionalidade | O GDD diz "gerar profissionais fictícios anualmente" sem quantidade nem distribuição; o conteúdo é delegado, mas precisa ser produzido e aprovado | DEV-019, 020, 022, 025, 026 |
| V2-B09 | Lista de atributos dos funcionários por função e setor, inclusive generalista e especialista | 016 pede atributos por setor; não há lista (AUD-GROK-004 H02, P-H) | DEV-019, 020, 024 |
| V2-B10 | Conteúdo: catálogo das 41 equipes adversárias (identidade, país, perfil, investidor e instalações iniciais) e dos 60 patrocinadores | O GDD §1 fixa as quantidades e delega o conteúdo; ainda não existe | DEV-015, 025 |
| V2-B11 | IA administrativa: regras da decisão mensal, comportamento dos seis perfis (inovadora, conservadora, agressiva, formadora, comercial, equilibrada), dia da decisão, recuperação supervisionada (031A.10) e nível de detalhe das categorias não jogadas | O GDD §8 diz "resultados estatísticos" para as outras categorias, e a Q01 pede as mesmas regras (I03) | DEV-025 |
| V2-B12 | Evolução: produtividade das atividades e do treino, curva perto do potencial (031B.02), distribuição individual do declínio entre reflexos e resistência (GP-01) e curva de aposentadoria (029D.14) | As equações são delegadas pela 031B.28, mas o pedido proíbe inventá-las; precisam ser propostas e aprovadas | DEV-024 |
| V2-B13 | Academia: mecanismo da prioridade de contratação e conversão do desempenho juvenil estatístico em atributos | 029D fecha custo, vaga, idade e 150%, mas não o algoritmo (AUD-GROK-004 H06) | DEV-023 |
| V2-B14 | Carreiras da 0.1.0 na 0.2.0: completar o mundo (equipes, pessoas, contratos) de forma determinística a partir do estado salvo, ou recusar com aviso | 032B.13 exige migração testada ou aviso; a carreira da 0.1.0 não tem mundo | DEV-011 (desenho), DEV-026 |

### 7.2 Não bloqueantes

Podem ser decididas durante as especificações ou depois. Enquanto isso, a regra afetada fica dormente ou bloqueada na interface.

| ID | Decisão | Tratamento até a decisão |
| --- | --- | --- |
| V2-N01 | Escada intermediária de multas do investidor (DESIGN-001: pendente) | Multas inativas na 0.2.0 (GP-06). O catálogo não grava valores intermediários não aprovados |
| V2-N02 | Juros de mora | Nenhuma mora aplicada; obrigação vencida só abre o prazo de 90 dias |
| V2-N03 | Método de correção da venda a 60% e critério de avanço físico do cancelamento a 50% (029B.10–11) | Ações visíveis como indisponíveis com motivo |
| V2-N04 | Tratamento entre o dia 90 e a virada do ano nas categorias superiores (031A.09) | O jogador fica na categoria de entrada na 0.2.0; game over pela regra aprovada |
| V2-N05 | Ordem dos eventos no mesmo instante (folha, manutenção, parcelas, término de obra, decisão mensal) | Proposta na especificação do DEV-013/014 (equação técnica delegada, 031B.28), aprovada na auditoria |
| V2-N06 | Atribuição das frentes (Claude Code ou Codex) por entrega | Sugestão da §4.3; o criador redistribui |
| V2-N07 | Localização por módulo (fragmentos registrados) ou tabela única serializada | Proposta no DEV-011. Sem ela, as UIs DEV-027 a 029 correm em sequência |
| V2-N08 | Nomes visíveis das categorias (F Bronze, F Silver e F Gold, REG-D06) e grafia da marca nas telas da 0.2.0 ("Formula Empire Manager", PD-01 do PR nº 55, contra "Fórmula Empire Manager", DESIGN-001) | Dependem do merge do PR nº 44 e do alinhamento da grafia (I18 do PR nº 53); os IDs internos não mudam |
| V2-N09 | APK da 0.2.0: momento e escopo | O plano prevê APK por grande release. Com a diretriz de Android exclusivo, o aceite da 0.2.0 inclui aparelho (R15). Só o momento da compilação continua para decisão |
| V2-N10 | Simulações longas do 029F (100 temporadas) sem corrida | Na 0.2.0, só simulações de gestão no alcance da V2-B02; o 029F completo fica na 0.4.0 e na 1.0.0 |
| V2-N11 | Limiares de reputação dos perfis conservador, moderado e competitivo (DESIGN-001 propõe 0/10/10) | Sem limiar além do aprovado; os três perfis ficam acessíveis na criação |

## 8. Inconsistências entre fontes

| ID | Divergência | Encaminhamento |
| --- | --- | --- |
| I01 | O DESIGN-001 (PR nº 44) muda valores que o catálogo v1 e as AUD-GROK-003/004 usam: melhorias × 1,5 a partir do nível 2 (o catálogo tem 75%, 100%... sobre o nível 1), mínimos 1/3/5 (o GDD tem 1/2/3), multa máxima de 65% (o GDD tem 50% para 6 ou mais posições) | V2-B03. Nenhum catálogo v2 sem a decisão |
| I02 | O DEV-005 fixou fevereiro com 28 dias "para este modelo sem ano civil"; GP-02 diz para não inventar a duração dos meses | V2-B01. Qualquer mudança exige migração (DEV-011/026) |
| I03 | GDD §8: as categorias não jogadas têm "resultados estatísticos" e estado agregado; a Q01 exige as mesmas regras econômicas | V2-B11. Agregação de representação não pode virar segunda tabela de preços (AUD-GROK-003 §7) |
| I04 | O plano (0.4.0) lista "IA"; a Q01 traz a administração adversária para a 0.2.0. O PR nº 52 pede reconciliação documental | Este plano segue a Q01 só para a parte administrativa. Falta reconciliar o plano normativo em documento auditado |
| I05 | A linha de status do plano ("DEV-001 especificado, aguardando implementação") está obsoleta (AUD-GROK-001 F08, AUD-GROK-002 G07) | Fora do escopo deste PR documental |
| I06 | Com Q03 e GP-06, os eventos de reputação por meta, título e promoção ficam dormentes. Na 0.2.0 a reputação só se move por insolvência | Não é defeito. A interface deve explicar (DEV-015, DEV-027) |
| I07 | O estado já tem um razão financeiro (DEV-006) | DEV-014 adota e migra esse razão; não cria outro |
| I08 | (Revisão 1.1) As diretrizes de 08/12/2026 só existem no comando ao FEM-CCH. Não há registro versionado no repositório | Registrar em documento de decisões auditado antes de especificações que dependam delas (§13.4) |
| I09 | (Revisão 1.1) A diretriz "motor compatível com três e cinco setores" e a "pista 49 com três setores" contrariam: 014.08 e 022.02 (cinco setores em todos os circuitos); 014.03, 030.11, 030.14 e 030.15 (48 circuitos, fixados permanentemente); 017.19; 021.27; 022.33; 026.06; 029E.2.02; 032A.16; GDD-CONSOLIDADO §1, §7, §9 e §10; ARQUITETURA ("percurso 2D vetorial 5 setores"); e, no PR nº 44, DESIGN-001 ("Nenhuma refatoração para três setores"), DESIGN-004 REG-D01, DESIGN-006 (Race Engine) e AGENTS.md | Pela regra de precedência (decisão expressa mais recente), a diretriz prevalece depois de registrada. A revisão desses documentos é listada na §13.4 e fica fora deste PR. O PR nº 44 precisa ser revisto antes do merge |
| I11 | (Revisão 2.0; **resolvida na 3.0**, §22) O PR nº 61 (DS-03) pergunta "se haverá ovais e quantos **entre os 48**". A diretriz fixa 49 circuitos, com o oval como pista 49, ou seja, um circuito a mais e não um dos 48 | O PR nº 61 deve ser ajustado: a DS-03 passa a tratar só das regras do oval (vácuo, ar sujo, inclinação), sem reduzir os 48 existentes |
| I12 | (Revisão 2.0) A criação de carreira da 0.1.0 (`career_catalog.gd`, `_initial_offers`) oferece os cinco perfis, inclusive ambicioso e elite, com reputação 10. O DESIGN-001 exige reputação 30 para o ambicioso e 50 para o elite | Se o DESIGN-001 for integrado, a criação precisa mudar. É código da 0.1.0 e não cabe no DEV-010 (APK já especificado). Proposta: correção própria antes do DEV-015, ou dentro dele com migração (decisão do grupo G2, Anexo B) |
| I10 | (Revisão 1.1) A 030.15 proíbe criar pistas **durante a carreira**. A pista 49 entra no universo inicial, o que é compatível em substância, mas o texto fixa "os 48 circuitos iniciais" | Nova decisão que substitua "48" por "49" na 030.15 e na 014.03 |

## 9. Aceite da versão 0.2.0 e condições

**Condições para começar o código (todas):**
- C01: G0, a 0.1.0 integrada;
- C02: PRs nº 52 e nº 57 integrados, e PR nº 44 integrado ou decisão V2-B03;
- C03: especificação da entrega auditada e aprovada;
- C04: decisões bloqueantes da entrega respondidas;
- C05: autorização operacional do criador.

**Aceite da release** (detalha o plano e não o substitui; números só os aprovados):

| ID | Critério | Origem |
| --- | --- | --- |
| R01 | 0.1.0 na `main` | Plano, A01 |
| R02 | Comando que falha não altera nenhum estado | A02, T01 (AUD-GROK-003), T01 (AUD-GROK-004) |
| R03 | Teto e caixa: gasto acima da margem ou do caixa livre recusado; o que fica fora do teto não debita o teto | A03, T02 |
| R04 | Avanço até 72 h, parada no evento, nenhum vencimento perdido | A04, 031A.21–22 |
| R05 | Capacidades das instalações respeitadas | A05 |
| R06 | Contratos: um ativo por pessoa, 1–5 temporadas, rescisão GP-02/GP-03, elenco 2 + 1 | A06, GP-04 |
| R07 | Os cinco perfis de investidor abrem a temporada 1 com caixa não negativo depois das instalações mínimas, sem empréstimo | Plano, A07, T09 |
| R08 | Regras não implementadas (corrida, peças, receitas e reputação por resultado, venda e cancelamento de instalação) bloqueadas com motivo visível | Plano, A08, GP-06 |
| R09 | Saves da 0.1.0 migrados ou recusados com aviso, nunca apagados | A09, 032B.13 |
| R10 | Determinismo: mesma semente e mesmos comandos produzem o mesmo razão, a mesma fila e as mesmas pessoas | A10 |
| R11 | Textos novos em pt-BR e en, sem código interno na tela | A11 |
| R12 | Jogador e adversários: mesmo delta para a mesma operação; nenhuma falência definitiva de rival | Q01, T06, T10, 031A.10 |
| R13 | Envelhecimento conforme GP-01, sem ganho sem atividade | GP-01, T06, T07 (AUD-GROK-004) |
| R14 | CI headless no SHA da versão cobrindo R02–R13 | A12 |
| R15 | (Revisão 1.1) APK da 0.2.0 testado em aparelho Android: avanço de três dias ≤ 3 s, salvar ≤ 2 s e carregar ≤ 3 s (029F), interface só por toque e paisagem. Nenhum build Windows ou Linux | Diretriz de Android exclusivo, 029F, plano ("APK por grande release") |
| R16 | (Revisão 1.1) Núcleo independente de plataforma: o teste de arquitetura do DEV-011 passa | Diretriz de independência do núcleo |

## 10. Riscos transversais

- **Começar código antes de G0 ou com decisões abertas:** gera regra inventada (032B.07, Q07).
- **Duas economias ou duas regras de mercado:** quebra a Q01 (LAB-003 e LAB-004 copiados).
- **Snapshot e localização como gargalos de conflito:** mitigados pelo DEV-011 e pela V2-N07.
- **Volume de estado de 42 equipes:** afeta as metas de save, tempo de avanço e RAM do 029F. É medido em DEV-013, DEV-025 e DEV-026.
- **Interface sem nada movendo:** com resultados dormentes, a 0.2.0 tem pouca receita variável e reputação estática. O risco é parecer defeito; a mitigação é explicar na interface (I06).
- **Decisões do PR nº 44 ainda não integradas:** podem invalidar o catálogo v2 se integradas depois (V2-B03).

## 11. Laboratórios: uso permitido

Os laboratórios só informam invariantes e cenários de teste. Nenhum código, coeficiente, probabilidade ou arredondamento deles entra em produção.

| LAB (PR) | Pode informar | Não é regra |
| --- | --- | --- |
| LAB-005 calendário (nº 18, aberto) | Turno de 72 h, fila, parada em evento, atividade só no tempo decorrido | Datas de fim de semana, corrida sintética, temporada completa |
| LAB-003 economia (nº 13, aberto) | Centavos, teto, 1% ao mês, 90 dias pela obrigação | Probabilidades de patrocínio, limite de 25%, reputação ≥ 5, arredondamento de laboratório |
| LAB-004 administração adversária (nº 16, aberto) | Decisão mensal, mercado com desempate estável | Chances 42/72/50/74%, ofertas de 100–130%, escassez de três por mês |
| LAB-006 contratos (nº 22, aberto) | Falha sem alterar estado; atos distintos; multa à equipe anterior | Meses inteiros, salário múltiplo de 4 centavos |
| LAB-007 evolução (nº 24, aberto) | Teto etário, não passar do potencial, fechamento anual | Ganho da fixture e redução sorteada da fixture (a lista dos dois atributos agora é a GP-01) |
| LAB-008 a 010 (nº 25, 26, 28) | Estados separados dos atributos | Fórmulas; são 0.3.0 e 0.4.0 |

## 12. Revisão complementar e limitações

**Revisão documental** (mudança exclusivamente documental; o `code-review` não se aplica):
- cada número citado foi conferido no GDD consolidado, no registro, nas decisões dos PRs nº 52 e nº 57 ou no DESIGN-001;
- cada arquivo de produção citado foi conferido na `main` `1cff3aa`.

**Limitações:**
- o GDD mestre e o registro não foram lidos na íntegra, só as decisões citadas;
- nenhum teste nem laboratório foi executado;
- os laboratórios foram avaliados pelos pareceres AUD-GROK-002 a 004, não pelo código;
- a numeração DEV-011 a DEV-030 e a atribuição de frentes são propostas;
- os PRs nº 44, 52 e 57 estão abertos, e uma mudança neles antes do merge pode exigir revisão deste plano;
- o zip CCGS 1.3.0 do CLAUDE.md não estava disponível nesta sessão.

**Limitações acrescentadas na revisão 1.1:**
- as diretrizes foram lidas no comando, não num registro versionado (I08);
- os laboratórios foram avaliados por busca de texto nos arquivos de cada PR (setores, 48 circuitos, oval, dias da semana), sem execução;
- as contas do Anexo A foram feitas em Python com frações exatas, fora do projeto. Elas servem de evidência para as propostas, não de implementação.

## 13. Compatibilização com as diretrizes de 08/12/2026 (revisão 1.1)

### 13.1 Diretrizes e efeito na 0.2.0

| Código | Diretriz | Efeito na 0.2.0 | Efeito nas versões seguintes |
| --- | --- | --- | --- |
| D-PLAT | Desenvolvimento **exclusivo para Android** até o jogo completo, funcional e testado; Windows e Linux só depois | Aceite da release passa pelo APK e pelo aparelho (R15, V2-N09). Interfaces DEV-027 a 030 só para toque e paisagem, sem atalho de teclado, mouse, janela redimensionável ou preset de desktop. As metas do 029F (avançar três dias, salvar, carregar, RAM e tamanho de save) são medidas no aparelho. `export_presets.cfg` continua só com os presets Android | Build de desktop vira entrega posterior ao jogo completo. Precisa de linha própria no plano (§13.4), sem data |
| D-CORE | Núcleo independente da plataforma | Regra e teste de arquitetura no DEV-011. Os testes headless continuam rodando fora do aparelho, o que comprova a independência. O binário Linux do Godot usado no CI e nas ferramentas é **ferramenta de teste**, não produto (interpretação a confirmar, §13.5, V2-N12) | Facilita os builds de desktop futuros sem refatorar o domínio |
| D-SECT | Circuitos com três ou cinco setores; motor compatível com ambos (revisão 2.0: a diretriz vale para qualquer circuito, não só o Empire Speedway) | **Nenhum.** O motor e os circuitos são da 0.4.0. A 0.2.0 não cria nenhuma estrutura com tamanho de setor fixo (DEV-013, DEV-022) | Motor, catálogo de circuitos (número de setores por circuito), telemetria por setor, mapa 2D, análises e histórico ficam genéricos para 3 ou 5. Exige decisões que substituam 014.08, 022.02, 029E.2.02 e outras (I09) |
| D-OVAL | 49 circuitos; a pista 49 é um oval inspirado em Indianápolis, "Empire Speedway", com três setores | **Nenhum.** Nenhum catálogo de circuitos entra na 0.2.0. A experiência por circuito do DEV-022 é indexada por ID, sem tamanho fixo | O catálogo de circuitos passa de 48 para 49. Decisões novas da 0.4.0: distância (o GDD admite exceções ao 305 km), clima, exigências dos três setores (029E.2.02 distribui 100 pontos por setor), uso em quais calendários (030.14), revisão quinquenal e originalidade e direitos do nome e do traçado (GDD §1) |
| D-UI6 | Interface esportiva em seis telas | **Nenhum.** A Competição continua bloqueada com motivo na 0.2.0 (DEV-030). Leitura técnica: correspondem às abas do DESIGN-001 item 24 (Mapa, Tempos, Dados, Estratégia, Acerto, Sessão), a confirmar | Especificação das telas de sessão e corrida na 0.4.0, inclusive para 3 setores no mapa e nos tempos |
| D-ID | Identidade visual Formula Empire Manager | Os textos de marca nas telas novas seguem a grafia da PD-01 (sem acento). A divergência com o DESIGN-001 (com acento) continua aberta (V2-N08). A paleta e o tema já são os do DESIGN-002 | Ícone, splash e artes seguem a PD-05 do DEV-010 até haver recursos aprovados |
| D-DEST | Identificação obrigatória do destinatário nos comandos às IAs | Regra 7 da §4.1. Cada especificação DEV e cada atribuição traz o destinatário | Vale para todas as frentes e versões. Exige registro nos documentos de coordenação (§13.4) |

### 13.2 Impacto por área

**Planejamento:**
- a ordem e o escopo das entregas DEV-011 a DEV-030 não mudam;
- muda o aceite da release: R15 (aparelho Android) e R16 (independência do núcleo);
- nenhuma entrega da 0.2.0 ganha funcionalidade de corrida, setor, circuito ou tela esportiva.

**Catálogos:**
- o DEV-012 não muda por causa das diretrizes; os catálogos de circuitos não fazem parte da 0.2.0;
- na 0.4.0, o catálogo de circuitos precisará de um campo de número de setores (3 ou 5) e de 49 registros, conforme decisões a registrar;
- o catálogo v2 não pode ter nenhuma referência a "48 circuitos".

**Arquitetura:**
- D-CORE vira regra testada no DEV-011;
- D-SECT pede, na 0.4.0, um motor que não presuma cinco setores (arrays, telemetria e chaves de histórico por setor com tamanho vindo do circuito);
- a ARQUITETURA-TECNICA precisa trocar "percurso 2D vetorial 5 setores" e registrar o Android como alvo exclusivo até o jogo completo.

**Dependências:**
- nenhuma nova dependência entre entregas da 0.2.0;
- uma nova dependência documental: as diretrizes precisam ser registradas (I08), e o PR nº 44 precisa ser revisto para D-SECT antes do merge (I09). Essa revisão também condiciona a V2-B03.

**Entregas futuras (0.3.0 e 0.4.0):**
- especificações do motor, circuitos, sessões, telemetria, análises e histórico genéricas para 3 e 5 setores;
- catálogo de 49 circuitos;
- seis telas esportivas;
- build de desktop depois do jogo completo.

Nada disso é antecipado na 0.2.0.

### 13.3 Laboratórios que precisam de revisão

Busca de texto nos arquivos de cada PR de laboratório. Nenhum laboratório foi executado.

| LAB (PR) | Ocorrências encontradas | Revisão necessária |
| --- | --- | --- |
| LAB-001 motor de corrida (nº 10) | 18 menções a setor | Verificar se a distância por setor e os pontos de controle supõem cinco setores; reexecutar com 3 e 5 quando o laboratório for revisto |
| LAB-002 criador de circuitos (nº 12) | 81 menções a setor, 8 a "cinco setores" | É o mais afetado: precisa aceitar 3 setores e um traçado oval |
| LAB-018 desempenho por setor (nº 42) | 28 menções a setor, 5 a "cinco setores" (T02 com cinco setores sintéticos) | Incluir cenário com três setores |
| LAB-005 calendário (nº 18) | 48 IDs sintéticos de pistas; semana anual que reinicia em 1º de janeiro numa segunda-feira (hipótese) | Pool de 49 pistas; a semana anual é insumo para a V2-B01 (Anexo A), não regra |
| LAB-008 experiência por circuito (nº 25) | 4 menções a 48 circuitos | Indexar por ID, sem 48 fixo |
| LAB-011 combustível, LAB-013 pneus, LAB-014 clima, LAB-016 falhas por distância (nº 29, 32, 34, 38) | Sem menção a setor ou a 48 | Revisar só quando o oval tiver distância, clima e cargas decididos, porque o oval muda distância, clima e cargas |
| LAB-003, 004, 006, 007, 009, 010, 012, 015, 017 | Sem efeito das diretrizes encontrado na busca | Nenhuma revisão por estas diretrizes |

### 13.4 Documentos que precisarão de revisão

Nenhum foi alterado neste PR.

| Documento | Trecho | Motivo |
| --- | --- | --- |
| `docs/REGISTRO-DE-DECISOES.md` e `docs/GDD-MESTRE.md` (como complemento, sem apagar o histórico) | 014.03, 014.08, 017.19, 021.27, 022.02, 022.33, 026.06, 029E.2.02, 030.11, 030.14, 030.15, 032A.16 | D-SECT, D-OVAL; registro de D-PLAT, D-CORE, D-UI6, D-ID e D-DEST (I08, I09, I10) |
| `docs/GDD-CONSOLIDADO.md` | §1 (48 circuitos, cinco setores), §7, §9 (análises), §10 (traçados, plataforma) | Idem |
| `docs/PLANO-DE-DESENVOLVIMENTO.md` | Tabela de releases e status | Android exclusivo até o jogo completo; linha posterior para Windows e Linux; status obsoleto (I05) |
| `docs/ARQUITETURA-TECNICA.md` | Organização, interface e ativos | D-CORE como regra; alvo Android; "percurso 2D vetorial 5 setores" |
| PR nº 44: `DESIGN-001`, `DESIGN-004` (REG-D01), `DESIGN-006` (Race Engine), `AGENTS.md`, complemento do registro e GDD-CONSOLIDADO 1.3.0 proposto | "Manter cinco setores", "Nenhuma refatoração para três setores", grafia da marca | D-SECT e D-ID |
| PR nº 46: `AGENTS.md`, `docs/COORDENACAO-CHATGPT.md` e o modelo de atribuição do DESIGN-006 (PR nº 44) | Modelo de comando e atribuição | D-DEST: campo de destinatário e regra de não execução |
| `CLAUDE.md` (decisão do criador) | Fluxo de trabalho | D-DEST, se a regra também valer para o Claude Code |
| PR nº 53 (DEV-010) | Nada obrigatório | O DEV-010 já é Android-only. Só confirmar a grafia (I18) |
| PR nº 61 (TEC-SETORES-VARIAVEIS) | DS-03 ("entre os 48") | Revisão 2.0, I11: o oval é a pista 49 |
| `docs/REGISTRO-DE-DECISOES.md` | 030.01 ("manter Fórmula 1000 como nome do projeto"); 029A.05, 029B.06/13, 029B (percentuais de nível) e 029D.27, quando o DESIGN-001 for integrado | Marca comercial Formula Empire Manager (D-ID, PD-01) e as divergências da §16, registradas como decisões novas sem apagar o histórico |
| Documentos de coordenação (`AGENTS.md`, `COORDENACAO-CHATGPT.md`) | Lista de identificadores | Registrar FEM-CCH, FEM-CCD e FEM-CDX, que já aparecem nos PRs nº 58, 59 e 61, e os identificadores do ChatGPT e do Grok, que faltam |

### 13.5 Pontos a confirmar (não bloqueiam a 0.2.0)

| ID | Ponto | Leitura técnica proposta |
| --- | --- | --- |
| V2-N12 | O binário Linux do Godot no CI e nas ferramentas continua permitido sob D-PLAT | Sim, como ferramenta de teste e de build, sem distribuir produto Linux |
| V2-N13 | As "seis telas" de D-UI6 são as abas do DESIGN-001 item 24 | Sim, a confirmar na especificação da 0.4.0 |
| V2-N14 | Quais circuitos, além do Empire Speedway, têm três setores | Respondido em parte na revisão 2.0: a diretriz admite 3 ou 5 em qualquer circuito. O critério por circuito é a DS-02 do PR nº 61, decisão da 0.4.0 |

## 14. Dependências revisadas (revisão 2.0)

### 14.1 Tipos de dependência

- **Dura:** precisa do código integrado (estado, razão, entidade).
- **De interface:** basta a porta, o DTO ou o comando estar congelado na especificação auditada da entrega anterior. A implementação pode correr em paralelo, com dublês de teste.
- **De decisão:** um bloqueio da §7.

| DEV | Dura | De interface | De decisão (§7, Anexo A) | Muda se a proposta do Anexo A for aprovada |
| --- | --- | --- | --- | --- |
| 011 | G0 | — | V2-B14 (desenho da migração), registro das diretrizes (I08, regra D-CORE) | A.14: migração por geração determinística define o ponto de extensão de "completar mundo" |
| 012 | G0 | — | V2-B03, V2-B04 (inflação) | A.3 C1: espera a revisão e o merge do PR nº 44 |
| 013 | 011 | — | V2-B01, V2-B02 | A.1 e A.2: sem migração de data; o avanço do jogador para em 31/12 |
| 014 | 011, 012 | Porta de tempo (011) | — | — |
| 015 | 014 | 013 (pagamentos datados), 018 (custo mínimo) | V2-B03, V2-B06, V2-B10 | A.6: só ofertas de patrocínio na temporada 1; a renovação de investidor sai da 0.2.0. I12: ajuste da criação |
| 016 | 013, 014 | — | V2-B05 | A.5: datas fixadas |
| 017 | 016 | — | V2-B04, V2-B05 | A.4 L1: utilitário de inteiro grande no núcleo (dentro do DEV-017 ou do DEV-014) |
| 018 | 014 | 013 | V2-B03 | — |
| 019 | 011 | 018 (consulta de capacidade) | V2-B08, V2-B09 | A.9 opção recomendada: atributos de funcionário adiados, o que remove o bloqueio V2-B09 da 0.2.0 |
| 020 | 019, 021 | 022 | V2-B07, V2-B08 | A.7 e A.8 |
| 021 | 014, 016, 019 | — | V2-B01 | — |
| 022 | 019 | — | V2-B08 | A.8 |
| 023 | 021, 022 | 018, 016 | V2-B05, V2-B13 | A.13: sem crescimento juvenil na 0.2.0 |
| 024 | 022 | 013 | V2-B02, V2-B09, V2-B12 | A.12: só declínio e limites. Com A.2, o declínio é testado no domínio |
| 025 | 014–023 | 024 | V2-B06, B07, B08, B10, B11 | A.10 e A.11 |
| 026 | 011–025 | — | V2-B14 | A.14 |
| 027 | — | DTOs 014–018 | PR nº 44 (visual) | — |
| 028 | — | DTOs 019, 021–024 | PR nº 44 | — |
| 029 | — | DTOs 020, 021 | PR nº 44 | — |
| 030 | Todas | — | V2-N09 | R15 (aparelho Android) |

### 14.2 Caminho crítico

G0 → DEV-011 → DEV-014 → DEV-016 → DEV-021 → DEV-020 → DEV-025 → DEV-026 → DEV-030.

DEV-012 corre em paralelo com o DEV-011, mas entra no caminho crítico se a V2-B03 esperar o PR nº 44. Os grupos de decisão que mais encurtam o caminho são G1 (calendário e datas) e G2 (dinheiro e catálogos), porque destravam as ondas 1 a 3 (Anexo B).

### 14.3 Efeito das diretrizes nas dependências

- Nenhuma dependência nova entre entregas da 0.2.0.
- Duas dependências documentais novas: o registro das diretrizes (I08) antes da especificação do DEV-011, e a revisão do PR nº 44 por D-SECT e D-ID antes do merge dele (condiciona A.3).
- O PR nº 61 é da linha 0.4.0 (sequência S0–S9 dele) e não é dependência de nenhuma entrega da 0.2.0.

## 15. Execução simultânea FEM-CCD (Claude Code) e FEM-CDX (Codex)

**Regra:**
- duas entregas correm ao mesmo tempo quando os arquivos de produção são disjuntos (§4.2) e a dependência entre elas é só de interface;
- o único arquivo compartilhado aceito é a linha de registro de módulo do DEV-011, resolvida mantendo as duas linhas;
- a atribuição abaixo é sugestão (V2-N06).

| Onda | FEM-CCD | FEM-CDX | Arquivos compartilhados | Risco de conflito | Condição para correr junto |
| --- | --- | --- | --- | --- | --- |
| 0 (agora, Q07) | Especificações 011, 013, 018, 019 | Especificações 012, 014, 015, 016, 017 | Nenhum (arquivos novos em `docs/entregas/`) | Baixo | Grupos de decisão correspondentes aprovados (Anexo B) |
| 1 | DEV-011 | DEV-012 | Nenhum, se o loader de catálogo ficar com o DEV-012 | Baixo | G0; A.3 decidida |
| 2 | DEV-013 | DEV-014 | Linha de registro | Baixo | Porta de tempo congelada no DEV-011 |
| 3 | DEV-018 | DEV-016 e depois DEV-017 | Linha de registro | Baixo | DEV-013 e DEV-014 integrados |
| 4 | DEV-019 | DEV-015 | Linha de registro | Baixo | Consulta de capacidade do DEV-018 congelada |
| 5 | DEV-022 | DEV-021 | `modules/people/` em subpastas distintas | Médio: pessoa base do DEV-019 | Porta da pessoa congelada e integrada |
| 6 | DEV-020 | DEV-023 | Linha de registro | Médio: os dois usam contratos (DEV-021) | DEV-021 integrado |
| 7 | DEV-024 | DEV-025 | Nenhum direto | Médio: a IA usa todos os comandos | DEV-015 a DEV-023 integrados |
| 8 | DEV-026 | DEV-027 (UI Empresa) | `ui/navigation/app_router.gd` só no DEV-027 | Baixo | V2-N07 (localização por módulo) |
| 9 | DEV-030 | DEV-028 e depois DEV-029 | `app_router.gd` e a composição, em sequência | Alto se em paralelo | As UIs integram uma por vez; DEV-030 por último |

**Capacidade:** o FEM-CDX também atua como auditor (PR nº 59). Se a mesma frente auditar e implementar, a auditoria independente de cada DEV deve vir de outra frente (DESIGN-006, Coordenação).

**Proibido em paralelo:**
- duas entregas no snapshot ou no codec (só o DEV-011 e, depois, o DEV-026);
- duas entregas no conjunto de catálogos;
- qualquer entrega da 0.2.0 no motor, nos circuitos ou nas telas esportivas (PR nº 61 e 0.4.0).

## 16. Divergências entre o DESIGN-001 e as regras anteriores

O DESIGN-001 registra decisões expressas do criador, mas o PR nº 44 está aberto. A coluna "Efeito na 0.2.0" diz o que muda se ele for integrado como está.

| Item do DESIGN-001 | Regra anterior | Natureza | Efeito na 0.2.0 |
| --- | --- | --- | --- |
| Nome comercial "Fórmula Empire Manager" (com acento) | 030.01: "manter Fórmula 1000 como nome do projeto". PD-01 (PR nº 55) e a diretriz D-ID: "Formula Empire Manager" (sem acento) | Divergência de grafia entre decisões do próprio criador | Telas novas usam a grafia da PD-01 e da D-ID, as mais recentes. O DESIGN-001 e o 030.01 precisam de alinhamento (V2-N08) |
| Categorias F Bronze, F Silver e F Gold, com IDs preservados | 030.02 manda criar denominações fictícias | Cumpre a 030.02; não diverge | Só nomes visíveis (V2-N08) |
| "Manter CINCO setores… Nenhuma refatoração para três setores" (também nos itens 13 e 24) | 014.08 e outros | Superado pela diretriz D-SECT (I09) | Nenhum na 0.2.0. O PR nº 44 precisa de revisão |
| Multa máxima do investidor 65%, escada intermediária pendente | 029A.05: 6 ou mais posições abaixo = 50% | Divergência numérica | Dormente na 0.2.0 (GP-06). O catálogo v2 grava 65% como máximo só se A.3 C1 for aprovada, sem a escada (V2-N01) |
| Bônus máximo 25%, reputação inicial 10 | 029A.06, 029D.24 | Igual | — |
| Elegibilidade de perfil: ambicioso 30, elite 50; demais 0/10/10 como proposta | Sem limiar no GDD; a criação da 0.1.0 oferece os cinco com reputação 10 | Regra nova | I12: muda a criação (código da 0.1.0). Só 30 e 50 são decisão; 0/10/10 é proposta (V2-N11) |
| Melhorias com custo incremental × 1,5 a partir do nível 2 (multiplicadores 1 a 7,5) | Percentuais do 029B e do catálogo v1 | Divergência numérica | V2-B03. Conferido: centavos inteiros e acumulados exatos (A.3) |
| Mínimos obrigatórios 1/3/5 por categoria | 029B.06 e 029B.13: 1/2/3 | Divergência numérica | Na 0.2.0 só vale o mínimo de entrada (1, igual nos dois). Os demais são dado de promoção (0.4.0) |
| Promoção exige P1 a P3 de construtores, cumulativo com ≥ 50 pontos, reserva, instalações, vaga e aceitação | 029D.27–29 e GDD §1: pontos ≥ 50 e requisitos, sem Top 3 | Requisito acrescentado | Só dado no catálogo (Q02) |
| Símbolos e capacetes com cores independentes do carro; uniformes com as cores da equipe | GDD §1: identidade com cores, símbolo e pintura, sem detalhar capacete e uniforme | Detalhamento novo (REG-D07) | Nenhum na 0.2.0. É personalização (0.1.0 ou entrega futura) |
| Biblioteca proposta: 10 formatos, 30 símbolos, 48 cores e 10 pinturas | Catálogo v1: 8 símbolos e 4 pinturas | Proposta, não decisão ("biblioteca proposta") | Nenhum. Não entra no catálogo v2 sem aprovação |
| Q1/Q2/Q3 de 18/15/12 min, com grids Bronze 32/22/10, Silver 28/20/10, Gold 24/18/10 | GDD §7: Q1 32/28/24, Q2 22/20/18, Q3 10 | Mesma regra, reorganizada | 0.4.0 |
| Dois treinos livres de 35 min | 021.02 | Igual | 0.4.0 |
| Tutorial: 9 módulos e 36 lições "propostas" | Tutorial opcional (GDD §9) | Proposta | 0.4.0 |
| Item 15: "Cinco espaços" na criação | — | Ambíguo (pode ser vagas de carreira ou perfis) | Pedir esclarecimento na revisão do PR nº 44; nenhum efeito na 0.2.0 |

## 17. Preservação de Q01–Q07 e GP-01–GP-06

| Decisão | Onde o plano a aplica | As propostas do Anexo A preservam? |
| --- | --- | --- |
| Q01 (mesmas regras para a IA) | DEV-025, R12 | Sim. A.10 e A.11 usam os mesmos comandos e catálogos; sem tabela própria da IA |
| Q02 (promoção, rebaixamento e regulamento na 0.4.0) | DEV-012 (dados inativos), A.2 | Sim. A.2 bloqueia o jogador em 31/12 e não executa transição |
| Q03 (sem reputação por resultado, sem resultado fictício) | DEV-014, DEV-015, R08 | Sim. A.6 omite o fator de resultado das ofertas |
| Q04 (catálogos antes do código) | DEV-012 primeiro | Sim. A.3 apenas escolhe a fonte dos números |
| Q05 + GP-02 (rescisão proporcional ao tempo restante) | DEV-021 | Sim. A.1 fornece a duração dos meses sem alterá-la |
| GP-03 (arredondamento só da multa final) | DEV-021 | Sim. A.4 usa a mesma convenção em **outros** lançamentos, por proposta própria, e não altera a regra da multa |
| Q06 + GP-01 (declínio em reflexos e resistência) | DEV-024 | Sim. A.12 só propõe como sortear 1 a 3 |
| GP-04 (um contrato ativo por pessoa) | DEV-021, DEV-020 | Sim |
| GP-05 (base dos 150% = mensalidades pagas) | DEV-023 | Sim. A.5 e A.13 não acrescentam nada à base |
| GP-06 (resultados esportivos desativados) | DEV-014, 015, 022 | Sim |
| Q07 (especificação antes da 0.1.0, código depois) | Onda 0 | Sim |

## 18. Consolidação das decisões por assunto (revisão 3.0)

**NENHUMA PROPOSTA DESTA SEÇÃO ESTÁ APROVADA.**
- Os valores marcados **[P]** são propostas do executor, para aprovação, ajuste ou rejeição do criador. Não são parâmetros oficiais.
- Valores sem marca vêm de fonte aprovada, citada.
- Todos os exemplos foram calculados com frações exatas e arredondados uma única vez no valor lançado.
- A §18 detalha o Anexo A e fixa valores concretos onde ele deixava "a decidir".
- **Regra de implementação proposta [P]:** todo valor [P] vai para catálogo (DEV-012 ou catálogo de conteúdo), nunca para código. Assim um ajuste posterior não exige reprogramação (§19).

### A — Calendário e avanço do tempo (V2-B01, V2-B02, V2-B05, V2-N05)

| ID | Proposta [P] | Exemplo | Vantagens | Desvantagens | Recomendação |
| --- | --- | --- | --- | --- | --- |
| A-01 | Ano de 365 dias, meses 31/28/31/30/31/30/31/31/30/31/30/31, sem bissexto. Dia de 24 h | Os saves da 0.1.0 continuam válidos | Nenhuma migração de data; durações reais e variáveis (GP-02) | Fevereiro nunca tem 29 dias | Aprovar |
| A-02 | Semana contínua; **1º de janeiro da temporada 1 é segunda-feira**. Como 365 = 52 × 7 + 1, o dia avança um por temporada | T1: 1/1 segunda; T2: 1/1 terça; T7: 1/1 domingo | Semana coerente com a 031A.23; segunda-feira coincide com a hipótese do LAB-005 e com o padrão ISO | As datas de GP mudam de dia do mês a cada ano (problema da 0.4.0) | Aprovar. Alternativa: "semana anual" do LAB-005 (§A.1, A2) |
| A-03 | Instante interno = milissegundos simulados em int64 desde 1/1 T1 00:00, a mesma unidade do relógio do motor (`logical_clock.simulated_ms`) | 72 h = 259.200.000 ms | Uma só unidade entre gestão e corrida; int64 cobre milhões de anos | Nenhuma relevante | Aprovar |
| A-04 | O avanço pede até 72 h e para no primeiro evento **obrigatório**. Na 0.2.0, são obrigatórios: proposta de patrocínio recebida; resposta a proposta de contratação; obrigação vencida e não paga (abre os 90 dias); 30, 60 e 80 dias de insolvência; fim da temporada 1 (31/12, 24:00). São informativos, sem parar o avanço: obra concluída, folha paga, parcela paga, contrato iniciado | Avanço em 9/3 08:00 com proposta às 15:00 de 10/3 → para em 10/3 15:00 | Para só onde há decisão do jogador | Lista nova (o GDD não a enumera) | Aprovar a lista; ajustar itens |
| A-05 | Virada de ano: o jogador para em 31/12 da T1, 24:00, com o motivo "fechamento de temporada disponível na versão 0.4.0". Os processos anuais sem resultado (declínio GP-01, expiração de contratos, inflação, nova margem de teto, academia aos 24) existem no domínio e são testados em headless | — | Nada antecipado da 0.4.0; a evolução é verificável | O jogador não vê esses processos na 0.2.0 | Aprovar |
| A-06 | Vencimentos às 00:00, na ordem: (1) receitas (patrocínio mensal; em 1/1 também patrocínio anual e transmissão); (2) folha; (3) mensalidades da academia; (4) manutenção; (5) parcelas do dia; (6) apuração de inadimplência; (7) decisão mensal da IA | Dia 1: entra o patrocínio, depois sai a folha, e só então se verifica falta de caixa | Receita do instante evita insolvência artificial; ordem fixa e determinística | Ordem nova | Aprovar |
| A-07 | Folha e academia **vencidas** (pagas no dia 1 pelo mês anterior), proporcionais aos dias no primeiro e no último mês. Ao rescindir, paga-se na hora o proporcional trabalhado | Contratado em 15/04 00:00, salário de 10.000: em 1/05 paga 10.000 × 16/30 = **5.333,33** | Rescisão e expiração ficam limpas: a multa (GP-02) incide só sobre o tempo futuro, sem pagamento antecipado a devolver | Leitura de "salários no primeiro dia" (029B.21) como pagamento vencido; a alternativa é antecipado | Aprovar com confirmação expressa da leitura |
| A-08 | Parcela do empréstimo no mesmo dia do mês da contratação, às 00:00; em mês mais curto, no último dia do mês | Contratado em 31/1: parcelas em 28/2, 31/3, 30/4, 31/5… | Período de juros sempre de um mês, sem pro rata | Datas variadas na previsão | Aprovar |
| A-09 | Manutenção no dia 1, **adiantada**, pelo nível vigente às 00:00, mês cheio | Obra da sede concluída em 2/5: em 1/5 paga o nível antigo e em 1/6 o novo | Simples | Pequena diferença de um mês na troca de nível | Aprovar; alternativa: pro rata por dia |

### B — Economia e finanças (V2-B03, V2-B04, V2-B06, V2-B10 patrocinadores)

| ID | Proposta [P] | Exemplo | Vantagens | Desvantagens | Recomendação |
| --- | --- | --- | --- | --- | --- |
| B-01 | Catálogos v2 com os valores do DESIGN-001 (C1), depois da revisão e do merge do PR nº 44. Multa máxima de 65% gravada como dado inativo (GP-06), sem a escada intermediária | Acumulados das obrigatórias: NV1 1.400.000; NV3 5.075.000; NV5 10.850.000 (conferidos em centavos inteiros) | Um só catálogo; decisão mais recente | Depende do PR nº 44 | Aprovar |
| B-02 | Arredondamento padrão de lançamentos [P]: ao centavo, meio afastado de zero, uma vez por lançamento, nunca em intermediários (mesma convenção da GP-03, sem alterar a GP-03) | 15.000 × 22/31 = 10.645,1612… → **10.645,16** | Uma convenção só no jogo | Generaliza uma regra que a GP-03 limitou à multa (por isso precisa de aprovação própria) | Aprovar |
| B-03 | Parcela exata (racional com inteiro grande no núcleo) e arredondada; juros do mês = arredondar(saldo × 1%); a última parcela fecha o saldo | P = 1.000.000,00, n = 12: parcela 88.848,79. Mês 1: juros 10.000,00, amortização 78.848,79, saldo 921.151,21. Mês 2: juros 9.211,51. Última parcela: 88.848,76; saldo final 0 | Conservação exata, sem parâmetro novo | Exige um utilitário de inteiro grande | Aprovar |
| B-04 | Inflação encadeada por temporada: v(k+1) = arredondar(v(k) × 103/100), só em ofertas novas, preços, salários de referência e teto | Teto F3000: 25.000.000 → 25.750.000 → 26.522.500 → 27.318.175 | Cabe em int64; desvio máximo de 3 centavos em 30 anos | Diferença mínima do valor exato | Aprovar |
| B-05 | Ofertas de patrocínio na 0.2.0: em 1/1 da T1, duas ofertas por espaço vago; depois, uma por mês no dia 1 enquanto o espaço estiver vago, com no máximo três ofertas abertas por espaço. Validade até o último dia do mês da emissão | 7 espaços vagos em 1/1 → 14 ofertas | Fluxo previsível; só usa espaços aprovados | Quantidades novas | Aprovar ou ajustar as quantidades |
| B-06 | Valor da oferta = referência do espaço na categoria × M(R), com M = 0,75 + 0,005R (029D.26). Sem fator de resultado (GP-06) e sem fator de meta ou de duração (sem número aprovado) | R = 10 → M = 0,80. Principal F3000: 3.000.000 × 0,80 = **2.400.000** por ano. Secundário: 600.000 × 0,80 = **480.000** | Só números aprovados | Variação comercial menor que a prevista no GDD §2 | Aprovar |
| B-07 | Duração oferecida de 1 a 3 temporadas, equiprovável. O contrato começa no dia 1 do mês seguinte ao aceite. **Principal pago anualmente; secundários mensalmente** (valor anual ÷ 12). Na temporada corrente, o anual é proporcional aos meses restantes | Aceite em 20/1 → início em 1/2 → principal paga 2.400.000 × 11/12 = **2.200.000** em 1/2; o secundário paga 40.000 por mês | Simples e coerente com a 029A.11 | Faixa de 1 a 3 é escolha nova (o GDD admite de 1 a 5) | Aprovar; alternativa: 1 a 5 |
| B-08 | Patrocinador de cada oferta sorteado entre os 60 do catálogo de conteúdo, sem repetir patrocinador já contratado pela mesma equipe | — | Variedade | Depende do catálogo de conteúdo (B-09) | Aprovar |
| B-09 | Catálogo de conteúdo de 60 patrocinadores, produzido pelo responsável da 030.04 e aprovado, com id, nome fictício, país, setor econômico e cores | — | Cumpre a 030.03–030.05 | Trabalho de conteúdo | Aprovar o responsável e o prazo |
| B-10 | Investidor: o da criação, sem troca nem renovação na 0.2.0 | — | A renovação é de fim de temporada | — | Aprovar |

### C — Instalações e capacidades (V2-B03 na parte de instalações, V2-N03)

| ID | Proposta [P] | Exemplo | Vantagens | Desvantagens | Recomendação |
| --- | --- | --- | --- | --- | --- |
| C-01 | Custos e mínimos conforme B-01 (DESIGN-001). Prazos de obra e manutenção = base × nível sem mudança | Sede NV1→NV2: 250.000 × 1,125 = **281.250**, 20 dias; a manutenção passa de 5.000 para 10.000 por mês | Mesmos números do design aprovado | Depende do PR nº 44 | Aprovar |
| C-02 | A obra termina em início + prazo, na mesma hora; o nível novo vale a partir daí (o anterior segue operando até lá, 029B) | Início 3/3 10:00, 20 dias → 23/3 10:00 | Determinístico | — | Aprovar |
| C-03 | Venda (60%) e cancelamento (50%) ficam visíveis e **bloqueados** com motivo na 0.2.0 | — | Evita gerar caixa sem o método aprovado | O jogador não desfaz uma obra | Aprovar |
| C-04 | Capacidade de pessoas e jovens consultada sempre no nível vigente; como na 0.2.0 não há venda, ela nunca diminui | — | Elimina o caso de expulsão por redução | — | Aprovar |

### D — Funcionários e salários (V2-B07 na parte de faixas, V2-B08 na parte de funcionários, V2-B09)

| ID | Proposta [P] | Exemplo | Vantagens | Desvantagens | Recomendação |
| --- | --- | --- | --- | --- | --- |
| D-01 | Atributos de funcionário **adiados** para a especificação da 0.3.0 (T1); seção reservada e bloqueada na 0.2.0 | Tela: "atributos disponíveis na versão 0.3.0" | Não inventa atributos sem uso | GDD previsto de forma incompleta na 0.2.0 | Aprovar |
| D-02 | Cinco faixas F1–F5 por função, com as intermediárias no ponto médio linear (029B.19) | Ver tabela abaixo | Leitura direta de "interpolar" | Interpretação a aprovar | Aprovar |
| D-03 | Faixa do funcionário gerado, sorteada por categoria: Bronze F1 40%, F2 30%, F3 20%, F4 8%, F5 2%; Silver F1 15%, F2 30%, F3 30%, F4 18%, F5 7%; Gold F1 5%, F2 15%, F3 35%, F4 30%, F5 15% | — | Categorias superiores com profissionais melhores | Distribuição nova | Ajustar se necessário |
| D-04 | Quadro inicial dos adversários: 50% das vagas das instalações obrigatórias de nível mínimo, arredondado para cima, distribuído entre as funções do departamento de cada instalação. Os centros de pesquisa só a partir do nível que a equipe tiver | Bronze (NV1): sede 4 vagas → 2; fábrica 3 → 2; garagem 6 → 3 | Custo inicial moderado, sem preencher tudo | Percentual novo | Ajustar se necessário |
| D-05 | O jogador começa **sem** funcionários e sem pilotos e contrata na pré-temporada | — | Coerente com "contratar por setor" e com o DEV-006 | O primeiro uso exige mercado funcional (DEV-020 no caminho crítico do jogador) | Aprovar |

**Salário mensal de referência [P nas colunas F2 e F4]** (dólares da temporada 1; F1, F3 e F5 = 029B):

| Função | F1 | F2 [P] | F3 | F4 [P] | F5 |
| --- | ---: | ---: | ---: | ---: | ---: |
| Engenheiro | 4.000 | 7.000 | 10.000 | 17.500 | 25.000 |
| Técnico de fabricação | 2.500 | 4.250 | 6.000 | 9.000 | 12.000 |
| Mecânico | 2.500 | 4.250 | 6.000 | 9.000 | 12.000 |
| Engenheiro de corrida | 5.000 | 8.500 | 12.000 | 21.000 | 30.000 |
| Administrativo | 2.000 | 3.000 | 4.000 | 6.000 | 8.000 |
| Comercial | 3.000 | 5.000 | 7.000 | 11.000 | 15.000 |
| Desenvolvimento de pilotos | 3.000 | 5.500 | 8.000 | 13.000 | 18.000 |

### E — Mercado e contratos (V2-B07 na parte de aceitação, V2-B08 na parte de mercado)

| ID | Proposta [P] | Exemplo | Vantagens | Desvantagens | Recomendação |
| --- | --- | --- | --- | --- | --- |
| E-01 | Salário pedido = referência da faixa da pessoa (D-02 para funcionários; 029D para pilotos, reserva a 40%), com a inflação B-04 | Piloto "promessa" titular: pede 25.000 | Só tabelas | Mercado pouco elástico | Aprovar |
| E-02 | Proposta: salário S, duração d de 1 a 5, papel (titular ou reserva para pilotos). Abaixo de 90% do pedido, recusa imediata | Pedido 25.000; oferta de 22.000 (88%) → recusada | Evita leilão para baixo | Limiar novo | Aprovar ou ajustar |
| E-03 | Escore = 0,60 × min(S/pedido; 1,5) + 0,20 × (1 − \|d − d\*\|/4) + 0,20 × (R/100) + ε, com d\* = duração preferida da pessoa (de 1 a 5, sorteada na geração), R = reputação da equipe e ε uniforme em [−0,05; +0,05] por RNG determinístico. Aceita a proposta de maior escore se ele for ≥ 0,80 | S = pedido, d = d\*, R = 10 → 0,82 + ε: aceita em 70% dos sorteios. S = 1,1 × pedido → 0,88 + ε (aceita sempre). Duas propostas iguais de equipes com R = 10 e R = 50 → vence a de R = 50 (+0,08) | Cumpre a 031B.17 (a maior oferta não é garantida) e é determinístico por semente | Pesos e limiar novos | Aprovar ou ajustar os pesos |
| E-04 | Resolução: 72 h depois da **primeira** proposta recebida pela pessoa, considerando todas as recebidas até ali. Evento obrigatório para o proponente (A-04) | Proposta do jogador em 5/1 09:00 → resposta em 8/1 09:00 | Cabe num turno; dá chance às concorrentes | Prazo novo | Aprovar |
| E-05 | Pessoa de outra equipe: além da aceitação, o proponente paga à equipe atual a multa GP-02/GP-03 no ato | Salário de 10.000, contrato até 31/12, transferência em 16/10 12:00 → restam 2,5 meses → multa 25% × 25.000 = **6.250,00** | Mesma regra da rescisão | — | Aprovar (decorre de aprovadas) |
| E-06 | O contrato começa no instante do aceite e termina em 31/12 da última temporada às 24:00. GP-04 é verificada no aceite, de forma atômica | — | Simples | — | Aprovar |
| E-07 | Livres iniciais por categoria: pilotos = número de equipes da categoria (16/14/12); funcionários = 3 por função (21). Na virada de ano (só no domínio, A-05), a geração repõe os livres até esse tamanho | Bronze: 16 pilotos e 21 funcionários livres | Mercado vivo desde a pré-temporada | Quantidades novas | Ajustar se necessário |
| E-08 | Exemplo de multa com fração (GP-02/GP-03): salário de 25.000, contrato até 31/12, rescisão em 10/2 00:00. Restam 19/28 de fevereiro + 10 meses = 10,6786 meses → base 266.964,2857… → multa 25% = 66.741,0714… → **66.741,07** | — | Mostra que A-01 basta para a GP-02 | — | Referência para o teste do DEV-021 |

### F — Pilotos, academia e evolução (V2-B08 na parte de pilotos, V2-B12, V2-B13)

| ID | Proposta [P] | Exemplo | Vantagens | Desvantagens | Recomendação |
| --- | --- | --- | --- | --- | --- |
| F-01 | Faixa do piloto como atributo de geração. Titulares por categoria: Bronze iniciante 40%, promessa 40%, experiente 20%; Silver promessa 30%, experiente 50%, elite 20%; Gold experiente 40%, elite 45%, excepcional 15%. Reserva: uma faixa abaixo da distribuição do titular | — | Evita limiares sobre os 16 atributos | Distribuição nova | Ajustar se necessário |
| F-02 | Atributos gerados: centro da faixa (iniciante 45, promessa 55, experiente 65, elite 75, excepcional 85) + uniforme inteiro em [−10; +10] por atributo, limitado a 0–100 | Experiente: atributos entre 55 e 75 | Perfil variado por atributo, sem nota geral | Números novos | Ajustar se necessário |
| F-03 | Idade: titular uniforme de 19 a 35; reserva de 18 a 30; jovem da academia, 16 ou 17 na geração | — | Faixa realista | Números novos | Aprovar |
| F-04 | Potencial por atributo = mínimo(100; atual + uniforme inteiro em [0; G]), com G = 20 até 25 anos, 10 de 26 a 30, 3 acima de 30. A estimativa mostrada = potencial + uniforme em [−5; +5], limitada a 0–100 (029D.11) | Atual 60, idade 22 → potencial de 60 a 80; mostrado ±5 | Coerente com os tetos etários decrescentes (029D.09) | Números novos | Aprovar ou ajustar |
| F-05 | Ganhos: nenhum na 0.2.0 (não há atividade de piloto); estrutura de tetos implementada e testada | — | Sem progresso de graça (AUD-GROK-004) | Pilotos estáticos na 0.2.0 | Aprovar |
| F-06 | Declínio: a partir de 33 anos, no fechamento anual (domínio, A-05), sorteio independente equiprovável de 1, 2 ou 3 pontos em reflexos e em resistência física (GP-01), limitado a 0 | Piloto de 34 anos: reflexos −2, resistência −3 | Leitura mínima de "variação individual" | Distribuição nova | Aprovar |
| F-07 | Aposentadoria desativada na 0.2.0 | — | Sem curva aprovada | — | Aprovar |
| F-08 | Academia: 12 jovens disponíveis por ano, de 16 ou 17 anos, com atributos centrados em 30 ± 10 e G = 30. Mensalidade de 15.000 proporcional por dia (A-07). Preferência: enquanto financiado, só a equipe financiadora contrata; ao completar 24 anos, 30 dias de exclusividade para ela; transferência durante o financiamento só pagando 150% das mensalidades pagas (GP-05) | Entrada em 10/3: março = 15.000 × 22/31 = **10.645,16**. Com 5 meses pagos de 15.000, a compensação é 1,5 × 75.000 = **112.500** | Cumpre a 017.25 sem contratação obrigatória | Quantidades e janela novas; o crescimento juvenil fica para depois | Aprovar ou ajustar |

### G — Inteligência artificial administrativa (V2-B10 na parte das equipes, V2-B11)

| ID | Proposta [P] | Exemplo | Vantagens | Desvantagens | Recomendação |
| --- | --- | --- | --- | --- | --- |
| G-01 | "Estatístico" no GDD §8 vale só para resultados esportivos (0.4.0). As 41 equipes administram por decisão mensal nas três categorias, pelos mesmos comandos do jogador (Q01) | — | Uma só economia; custo baixo | Leitura do GDD a confirmar | Aprovar |
| G-02 | Catálogo de conteúdo das 41 equipes (15 Bronze, 14 Silver e 12 Gold) produzido pelo responsável da 030.04 e aprovado: id, nome, país, cores, símbolo, perfil de IA e perfil de investidor | — | Cumpre a 030.03–030.10 | Trabalho de conteúdo | Aprovar o responsável |
| G-03 | Perfis de investidor dos adversários: Bronze 3 de cada perfil; Silver conservador 2 e os demais 3; Gold 2/2/3/3/2 (conservador, moderado, competitivo, ambicioso, elite). Capital e meta da 029B.24. Os 15 investidores podem apoiar até 3 equipes cada, nunca duas na mesma categoria | 42 equipes / 15 investidores = 2,8 | Responde à pergunta dos "15 investidores" | Leitura nova | Aprovar ou ajustar |
| G-04 | Perfis de IA, Bronze 15: formadora 3, comercial 3, equilibrada 3, inovadora 2, conservadora 2, agressiva 2. Silver e Gold com a mesma proporção, arredondada | — | Variedade de comportamento | Distribuição nova | Ajustar se necessário |
| G-05 | Política mensal por prioridade: (1) cumprir obrigações e o mínimo de elenco 2 + 1; (2) manter uma reserva de caixa de N meses de custos fixos (folha + manutenção + parcelas), com N = conservadora 6, equilibrada, comercial e formadora 4, inovadora 3, agressiva 2; (3) com o excedente, a prioridade do perfil: formadora → academia (todas as vagas); comercial → espaços de patrocínio; inovadora → melhorias de centros e túnel; agressiva → pilotos de faixa maior; conservadora → nada; equilibrada → alterna. Funcionários até X% das vagas: agressiva 100, inovadora 80, equilibrada, comercial e formadora 70, conservadora 50 | Equipe conservadora com custos fixos de 200.000/mês e caixa de 1.000.000 (5 meses) → não gasta | Comportamentos distintos, todos dentro das regras | Muitos números novos | Aprovar a estrutura; ajustar números |
| G-06 | Imperfeição: avaliação de valor com fator uniforme em [0,90; 1,10] por decisão (RNG próprio). Sem *rubberband* | — | Decisões não ótimas | Número novo | Aprovar |
| G-07 | Recuperação: com um relógio de insolvência aberto, sem gastos opcionais, crédito só dentro dos 30%, rescisões permitidas. Sai quando não houver obrigação vencida e o caixa cobrir 1 mês de custos fixos. Sem capital gratuito (031A.10) | — | Nunca fale e nunca ganha dinheiro do nada | Critério de saída novo | Aprovar |
| G-08 | Dia da decisão: dia 1, depois dos vencimentos (A-06, passo 7) | — | Decide com o caixa atualizado | — | Aprovar |

### H — Persistência e migração (V2-B14)

| ID | Proposta [P] | Exemplo | Vantagens | Desvantagens | Recomendação |
| --- | --- | --- | --- | --- | --- |
| H-01 | Migração M1 das carreiras da 0.1.0: preservar equipe, investidor, instalações, razão e data. Gerar o mundo de forma determinística | Carreira da 0.1.0 em 1/1 T1 → igual a uma carreira nova da 0.2.0 criada com o mesmo estado | Nada se perde (032B.13) | Exige geração como função pura | Aprovar |
| H-02 | Fluxos de RNG separados: `world`, `market`, `ai`, `aging`, `academy`, `commercial`, cada um `pm48271-v1` semeado do RNG principal em ordem fixa, uma única vez na criação ou na migração. Estados salvos no snapshot | — | Reproduzível; um módulo não perturba o outro | Seis estados a mais no save | Aprovar |
| H-03 | Orçamento de tamanho: a meta do 029F (≤ 50 MB para 30 temporadas, com 3 arquivos) dá cerca de 0,56 MB por arquivo por temporada. Proposta para a 0.2.0: arquivo principal ≤ 2 MB com as 42 equipes e as pessoas, medido no DEV-026 | — | Alvo verificável antes da 0.4.0 | O mundo inicial pesa mais que uma temporada média | Aprovar como meta provisória |
| H-04 | Snapshot v3 com seções por módulo (DEV-011) e versão de formato incrementada. Save de versão futura recusado sem apagar (DEV-008) | — | Extensível | — | Aprovar |

## 19. O que realmente impede cada entrega (revisão 3.0)

Com a regra "valores [P] em catálogo" da §18, muitas decisões deixam de impedir o **início** da implementação: impedem só o **aceite**, porque o balanceamento é ajustável no catálogo. A tabela separa os dois casos.

| DEV | Impede o início (estrutura) | Impede só o aceite (valores em catálogo) | Registro necessário (G0) |
| --- | --- | --- | --- |
| 011 | H-01, H-02, H-04 | — | D-CORE (I08) |
| 012 | B-01 (fonte dos valores) | Todos os [P] que forem para o catálogo | PR nº 44 revisado |
| 013 | A-01, A-03, A-04, A-05 | — | — |
| 014 | B-02 | — | — |
| 015 | B-05 a B-08, B-10 (estrutura das ofertas) | Quantidades de B-05 e B-07; B-09 (conteúdo) | I12 (criação) |
| 016 | A-06, A-07, A-09 | — | — |
| 017 | B-03, A-08 | — | — |
| 018 | C-02, C-03 | C-01 (valores) | — |
| 019 | D-01, D-05 | D-03, D-04 | — |
| 020 | E-01, E-02, E-04, E-06 | E-03 (pesos), E-07 | — |
| 021 | A-01, A-07, E-05 | — | — |
| 022 | F-01, F-04 (estrutura) | Números de F-01 a F-04 | — |
| 023 | F-08 (preferência) | Quantidades de F-08 | — |
| 024 | F-05, F-06, F-07, A-05 | — | — |
| 025 | G-01, G-05 (estrutura), G-07, G-08 | G-03, G-04, números de G-05, G-06; G-02 (conteúdo) | — |
| 026 | H-01 a H-04 | H-03 (meta) | — |
| 027–029 | Nada da §18 | Textos | PR nº 44 (visual), V2-N07 |
| 030 | A-04, A-05 | — | R15 |

## 20. Matriz de decisões para aprovação do criador

Marque uma opção por linha. "Bloqueia" indica o primeiro ponto do caminho que fica parado sem a decisão.

| # | Grupo | ID | Decisão (resumo da proposta [P]) | Bloqueia | Recomendação | Decisão do criador |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | — | G0 | Registrar as diretrizes de 08/12 (Android, núcleo, 49 circuitos, 3 ou 5 setores, seis telas, identidade, protocolo FEM) e os identificadores FEM-CCH, FEM-CCD, FEM-CDX, além dos do ChatGPT e do Grok | Especificação do DEV-011 | Registrar | ☐ Aprovar ☐ Ajustar ☐ Rejeitar |
| 2 | A | A-01/A-02 | 365 dias sem bissexto; 1/1 T1 segunda-feira; semana contínua | DEV-013 | Aprovar | ☐ ☐ ☐ |
| 3 | A | A-03 | Instante em ms int64 | DEV-013 | Aprovar | ☐ ☐ ☐ |
| 4 | A | A-04 | Lista de eventos obrigatórios e informativos | DEV-013, 030 | Aprovar | ☐ ☐ ☐ |
| 5 | A | A-05 | Jogador para em 31/12 T1; processos anuais só no domínio | DEV-013, 024 | Aprovar | ☐ ☐ ☐ |
| 6 | A | A-06 | Ordem dos vencimentos às 00:00 | DEV-016 | Aprovar | ☐ ☐ ☐ |
| 7 | A | A-07 | Folha e academia vencidas, proporcionais por dia | DEV-016, 021, 023 | Aprovar (confirma a leitura da 029B.21) | ☐ ☐ ☐ |
| 8 | A | A-08/A-09 | Parcela no dia da contratação; manutenção no dia 1 pelo nível vigente | DEV-016, 017 | Aprovar | ☐ ☐ ☐ |
| 9 | B | B-01 | Catálogo v2 com os valores do DESIGN-001, depois do PR nº 44 | DEV-012 | Aprovar | ☐ ☐ ☐ |
| 10 | B | B-02 | Arredondamento padrão de lançamentos | DEV-014 | Aprovar | ☐ ☐ ☐ |
| 11 | B | B-03 | Parcela exata; juros mensais arredondados; última fecha o saldo | DEV-017 | Aprovar | ☐ ☐ ☐ |
| 12 | B | B-04 | Inflação encadeada | DEV-012 (dado), domínio | Aprovar | ☐ ☐ ☐ |
| 13 | B | B-05 a B-08, B-10 | Ofertas de patrocínio: quantidades, valor = referência × M, duração 1–3, formas de pagamento, sorteio de patrocinador, investidor fixo | DEV-015 | Aprovar; ajustar quantidades | ☐ ☐ ☐ |
| 14 | B | B-09 | Catálogo dos 60 patrocinadores (responsável da 030.04) | Aceite do DEV-015 | Aprovar | ☐ ☐ ☐ |
| 15 | B | I12 | Ajustar a criação da 0.1.0 à elegibilidade do DESIGN-001: em correção própria ou no DEV-015 | DEV-015 | Correção própria antes do DEV-015 | ☐ ☐ ☐ |
| 16 | C | C-01 a C-04 | Valores do DESIGN-001; término da obra; venda e cancelamento bloqueados; capacidade pelo nível vigente | DEV-018 | Aprovar | ☐ ☐ ☐ |
| 17 | D | D-01 | Atributos de funcionário adiados para a 0.3.0 | DEV-019 | Aprovar | ☐ ☐ ☐ |
| 18 | D | D-02 | Faixas F2 e F4 no ponto médio | DEV-019, 020 | Aprovar | ☐ ☐ ☐ |
| 19 | D | D-03/D-04 | Distribuição de faixas; quadro inicial de 50% | Aceite do DEV-019 e do DEV-025 | Ajustar se necessário | ☐ ☐ ☐ |
| 20 | D | D-05 | Jogador começa sem pessoas | DEV-019 | Aprovar | ☐ ☐ ☐ |
| 21 | E | E-01/E-02 | Salário pedido = referência; recusa abaixo de 90% | DEV-020 | Aprovar | ☐ ☐ ☐ |
| 22 | E | E-03 | Escore de aceitação (0,60/0,20/0,20; ruído ±0,05; limiar 0,80) | Aceite do DEV-020 | Aprovar; ajustar pesos | ☐ ☐ ☐ |
| 23 | E | E-04 | Resposta em 72 h a partir da primeira proposta | DEV-020 | Aprovar | ☐ ☐ ☐ |
| 24 | E | E-05/E-06 | Transferência paga a multa; início no aceite e fim em 31/12 | DEV-021 | Aprovar | ☐ ☐ ☐ |
| 25 | E | E-07 | Livres iniciais: pilotos = equipes da categoria; 3 funcionários por função | Aceite do DEV-020 | Ajustar se necessário | ☐ ☐ ☐ |
| 26 | F | F-01 a F-04 | Geração de pilotos: faixas, atributos, idades, potencial e estimativa | Aceite do DEV-022 | Aprovar; ajustar números | ☐ ☐ ☐ |
| 27 | F | F-05 a F-07 | Sem ganhos; declínio 1–3 equiprovável; sem aposentadoria | DEV-024 | Aprovar | ☐ ☐ ☐ |
| 28 | F | F-08 | Academia: 12 jovens por ano, preferência e janela de 30 dias | DEV-023 | Aprovar; ajustar quantidades | ☐ ☐ ☐ |
| 29 | G | G-01, G-07, G-08 | IA mensal nas três categorias; recuperação; dia 1 | DEV-025 | Aprovar | ☐ ☐ ☐ |
| 30 | G | G-02 | Catálogo das 41 equipes (responsável da 030.04) | Aceite do DEV-025 | Aprovar | ☐ ☐ ☐ |
| 31 | G | G-03 a G-06 | Perfis de investidor e de IA; política por prioridade; imperfeição ±10% | Aceite do DEV-025 | Aprovar a estrutura; ajustar números | ☐ ☐ ☐ |
| 32 | H | H-01 a H-04 | Migração M1; fluxos de RNG; meta de 2 MB; snapshot v3 | DEV-011, 026 | Aprovar | ☐ ☐ ☐ |

**Ordem sugerida de aprovação:** linha 1 → linhas 2 a 12 e 32 (destravam as ondas 1 a 3) → linhas 13 a 25 → linhas 26 a 31. As linhas 19, 22, 25, 26 e 31 podem ser aprovadas "em estrutura" e ajustadas depois no catálogo, sem bloquear o código.

## 21. Programação paralela: oportunidades (revisão 3.0)

Complementa a §15 com o que pode começar **antes** de G0, só como especificação e testes de referência, sem código de produção:

| Frente | Agora (Q07, documental) | Arquivos | Conflito |
| --- | --- | --- | --- |
| FEM-CCD | Especificações DEV-011 (estado, módulos, migração H-01/H-02) e DEV-013 (A-01 a A-05) | `docs/entregas/DEV-011.md`, `DEV-013.md` | Nenhum |
| FEM-CDX | Especificações DEV-012 (catálogo v2), DEV-014 e DEV-017 (B-02, B-03), com **tabelas de oráculo** em documento: amortização, multa GP-02/03, inflação encadeada, conferidas por cálculo exato | `docs/entregas/DEV-012.md`, `DEV-014.md`, `DEV-017.md` | Nenhum |
| Responsável da 030.04 (ChatGPT, por decisão existente) | Conteúdo: 41 equipes, 60 patrocinadores, bibliotecas de nomes (B-09, G-02) | Novo catálogo de conteúdo, em PR próprio | Nenhum com código |
| FEM-CCD (linha 0.4.0, PR nº 61) | TEC-SETORES-VARIAVEIS segue em paralelo e não toca nenhum arquivo da 0.2.0 | `docs/tech/` | Nenhum |

**Depois de G0**, as ondas da §15 continuam válidas. Duas oportunidades novas:
- o DEV-015 (FEM-CDX) e o DEV-019 (FEM-CCD) podem começar juntos, porque D-05 (jogador sem pessoas) elimina a dependência entre criação e quadro;
- o DEV-022 pode começar assim que a porta da pessoa do DEV-019 estiver congelada, sem esperar a implementação dele.

## 22. 49 circuitos e setores variáveis (revisão 3.0)

- O PR nº 61 (rev. 1.1, `cb19bf1`) registra a decisão do criador da branch `docs/setores-configuraveis` (`f167c75`, sem PR):
  - 49 circuitos;
  - **10 com três setores** (IDs 005, 007, 008, 009, 010, 013, 014, 018, 023, 049) e 39 com cinco;
  - oval 049 Empire Speedway, 4,02 km, anti-horário, quatro curvas.
- Isso resolve a I11 desta revisão: o PR nº 61 já trata o oval como 49º circuito.
- A V2-N14 fica respondida pela mesma decisão, como dado da 0.4.0.
- **Na 0.2.0, nada muda:**
  - nenhum catálogo de circuitos;
  - nenhum campo de setor;
  - nenhuma tela esportiva;
  - os eventos do calendário não conhecem pista (DEV-013);
  - a experiência por circuito é indexada por ID (DEV-022);
  - os saves não guardam circuito nem setor (o PR nº 61, TSV-D07, confirma que não há migração).
- O registro normativo (DS-01 e DS-08 do PR nº 61) continua pendente e entra na linha 1 da matriz (G0).

## Anexo A — Propostas para V2-B01 a V2-B14

**Nenhuma proposta abaixo foi adotada.** Cada uma traz opções, evidência e uma recomendação do executor para decisão do criador. Os números citados já são aprovados ou saem de conta verificável. Os únicos valores novos são os que a própria decisão precisa fixar, marcados como "a decidir".

### A.1 V2-B01 — Estrutura do calendário

**Fatos:**
- o DEV-005 implementou 12 meses com fevereiro de 28 dias (365 dias), declarado provisório;
- o LAB-005 usou o mesmo ano de 365 dias, com a hipótese de uma "semana anual" que reinicia toda temporada em 1º de janeiro numa segunda-feira;
- a 031A.23 usa quinta a domingo nos fins de semana de GP (0.4.0);
- a GP-02 pede proporcionalidade pela duração de cada mês, sem inventá-la.

| Opção | Descrição | Prós | Contras |
| --- | --- | --- | --- |
| A1 (recomendada) | Ano fixo de 365 dias, com os meses atuais (31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31) e **sem ano bissexto**. Dia de 24 horas. A semana é contínua entre temporadas (365 = 52 × 7 + 1, então o dia da semana de 1º de janeiro avança um dia por temporada) | Preserva todas as datas já salvas pela 0.1.0, sem migração de data. A duração dos meses é real e variável, coerente com a GP-02. O turno de 72 h cabe no dia de 24 h. Aritmética inteira simples | Fevereiro nunca tem 29 dias. Exige fixar o dia da semana de 1º de janeiro da temporada 1 (**a decidir**) |
| A2 | Como A1, mas com a semana anual do LAB-005: cada temporada começa no mesmo dia da semana | Os fins de semana de GP caem nas mesmas datas todo ano, o que facilita o calendário quinquenal da 0.4.0 | 31 de dezembro e 1º de janeiro caem no mesmo dia da semana (a conta 364 mod 7 = 0 dá dois dias seguidos iguais). É uma descontinuidade artificial e precisa de decisão expressa |
| A3 | Calendário gregoriano com bissexto | Realismo | Exige um ano civil inicial (**a decidir**) que o jogo não tem ("modelo sem ano civil", DEV-005). Fevereiro varia, o que afeta a proporcionalidade. Mais casos de teste |
| A4 | Meses uniformes de 30 dias (360 dias) | Proporcionalidade trivial | Muda as datas da 0.1.0 (exige migração) e contraria a leitura da GP-02 de duração própria de cada mês. Não recomendada |

**Recomendação:** A1. O criador fixa o dia da semana de 1º de janeiro da temporada 1. A2 fica como alternativa se a estabilidade das datas de GP pesar mais que a continuidade da semana.

### A.2 V2-B02 — Virada de ano na 0.2.0

**Fatos:**
- a 031A.30 fecha a temporada nesta ordem: classificação, premiações, multas, bônus, envelhecimento, transições, novos contratos e abertura;
- a Q02 leva transição, promoção e regulamento para a 0.4.0;
- a Q03 e a GP-06 proíbem resultado fictício e desativam prêmios, bônus e multas por resultado;
- o plano coloca "evolução" na 0.2.0.

| Opção | Descrição | Prós | Contras |
| --- | --- | --- | --- |
| B1 | O avanço do jogador para em 31 de dezembro da temporada 1, com o motivo exibido | Nada antecipado. Nenhuma temporada "vazia" | Envelhecimento, inflação, expiração de contratos e a academia aos 24 anos ficam sem ocorrer no jogo da 0.2.0 |
| B2 (recomendada) | Mesmo bloqueio para o jogador. Os processos anuais que **não** dependem de resultado (envelhecimento GP-01, expiração de contratos, inflação em ofertas novas, preços, salários de referência e teto, nova margem de teto, saída da academia aos 24) são implementados e testados no domínio, em testes headless que avançam o calendário. A interface não os alcança na 0.2.0 | Cumpre "evolução" do plano com teste verificável, sem temporada fictícia para o jogador. Na 0.4.0, o fechamento só encaixa as etapas esportivas antes e depois | O jogador não vê o envelhecimento na 0.2.0 |
| B3 | O jogador atravessa o ano: o fechamento executa só as etapas sem resultado e marca as demais como "não apuradas" | Mostra todos os processos no jogo | Cria uma temporada sem campeonato, com metas do investidor não apuradas por regra nova. Fica perto de antecipar a 0.4.0 e de contrariar a Q03 no espírito. Não recomendada |

**Recomendação:** B2. Ela pede uma frase expressa do criador sobre o bloqueio do jogador em 31 de dezembro e sobre a lista exata dos processos anuais testados no domínio.

### A.3 V2-B03 — Precedência dos catálogos v2

**Fatos:**
- o DESIGN-001 registra como decisão expressa do criador:
  - custo incremental das melhorias × 1,5 a partir do nível 2;
  - mínimos obrigatórios 1/3/5;
  - multa máxima de 65%, com a escada intermediária pendente;
  - elegibilidade dos perfis por reputação (ambicioso 30, elite 50);
- o PR nº 44 está aberto ("apto com ressalvas") e agora também precisa de revisão por D-SECT;
- o CLAUDE.md manda prevalecer a decisão expressa mais recente.

**Verificação feita nesta revisão** (catálogo v1 × multiplicadores do DESIGN-001, frações exatas):
- os multiplicadores 1; 1,125; 1,5; 1,875; 2,25; 3; 3,75; 4,5; 6; 7,5 são exatamente os percentuais da v1 (100, 75, 100, 125, 150, 200, 250, 300, 400, 500%) × 1,5 a partir do nível 2;
- todos os 14 preços-base × multiplicador dão **centavos inteiros**, sem arredondamento;
- os acumulados das quatro obrigatórias conferem com o DESIGN-001: nível 1 US$ 1.400.000; nível 3 US$ 5.075.000; nível 5 US$ 10.850.000. A v1 dá US$ 1.400.000, 3.850.000 e 7.700.000; os US$ 2.450.000 e 3.850.000 do 029B são os acumulados dos níveis 2 e 3 da v1.

| Opção | Descrição | Prós | Contras |
| --- | --- | --- | --- |
| C1 (recomendada) | O catálogo v2 adota os valores do DESIGN-001, depois da revisão do PR nº 44 (D-SECT) e do merge dele. A escada intermediária de multas fica fora (V2-N01). A elegibilidade entra só como 30 e 50, sem os limiares propostos 0/10/10 (V2-N11) | Um só conjunto v2, sem catálogo v3 nem migração de preço depois. Segue a precedência do CLAUDE.md. Conta verificada sem arredondamento | O DEV-012 espera o PR nº 44 |
| C2 | O catálogo v2 usa o 029B (valores da v1); o DESIGN-001 entra num v3 | O DEV-012 não espera o PR nº 44 | Dois conjuntos em sequência, migração de catálogo e risco de carreira criada com preço superado |

**Recomendação:** C1, condicionada à revisão e ao merge do PR nº 44.

### A.4 V2-B04 — Resto da parcela e arredondamento da inflação

**Fatos:**
- parcela = P × i / (1 − (1 + i)^(−n)), com i = 1% ao mês e n de 12, 24 ou 36 meses;
- a GP-03 vale só para a multa;
- a ARQUITETURA exige dinheiro inteiro em centavos e arredondamentos definidos;
- a 031B.01 pede precisão decimal interna.

**Evidência** (frações exatas):
- a parcela exata dá fração de centavo em todos os casos testados (por exemplo, P = 100.000.000 centavos e n = 12 dão 8.884.878,8678 centavos);
- 101^n passa do int64 a partir de n = 10. A fórmula exata não cabe em inteiros de 64 bits nos prazos de 12, 24 e 36 meses.

**Parcela, opções:**

| Opção | Descrição | Prós | Contras |
| --- | --- | --- | --- |
| L1 (recomendada) | Parcela calculada com aritmética racional exata (inteiros de precisão arbitrária implementados no núcleo, sem dependência externa) e arredondada uma vez ao centavo, meio afastado de zero (mesma convenção da GP-03). Juros de cada mês = saldo × 1% arredondado do mesmo modo e lançado como entrada própria do razão. A última parcela fecha o saldo exatamente | Nenhum número novo. Conservação exata: nas simulações de prova, a soma dá principal + juros com saldo final zero (última parcela 8.884.876 contra 8.884.879, por exemplo) | Exige um pequeno utilitário de inteiro grande no núcleo |
| L2 | Fator de parcela por prazo guardado no catálogo com N casas decimais | Implementação simples | N é parâmetro novo (**a decidir**); o erro depende de N |
| L3 | Truncar em vez de arredondar | Nunca cobra mais que o exato | Diverge da convenção da GP-03 sem motivo |

**Inflação de 3% ao ano, opções:**

| Opção | Descrição | Evidência |
| --- | --- | --- |
| F1 (recomendada) | Encadeada por temporada: valor(k+1) = arredondar(valor(k) × 103 / 100), meio afastado de zero, sobre o valor de referência do catálogo. Só em ofertas novas, preços, salários de referência e teto; contratos vigentes não mudam (031A.04) | Cabe em int64 com folga. Depois de 30 temporadas, difere do cálculo exato em no máximo 3 centavos nos valores testados |
| F2 | A partir da base: arredondar(base × 1,03^k) | 103^k passa do int64 a partir de k = 10, então precisa de inteiro grande. Mais fiel, porém mais caro |

**Recomendação:** L1 e F1, com a mesma convenção de arredondamento da GP-03, aplicada a cada valor lançado e nunca a intermediários dentro de um mesmo cálculo. O prêmio linear de construtores fica dormente (GP-06) e não precisa de decisão agora.

### A.5 V2-B05 — Datas de vencimento

**Fatos:**
- a folha vence no dia 1 (029B.21);
- a transmissão é integral no início da temporada (029A.17);
- a pré-temporada começa em 1º de janeiro (GDD §1);
- o pagamento do patrocínio é anual ou mensal, conforme a oferta (029A.11);
- nenhuma fonte fixa a data da manutenção, da parcela nem da academia.

| Item | Opção recomendada | Fundamento | Alternativa |
| --- | --- | --- | --- |
| Manutenção mensal das instalações | Dia 1, junto com a folha | Uma data mensal única de despesas fixas facilita a reserva de caixa (031A.01–02) e a previsão do DEV-016. A manutenção é "mensal" (029B), como a folha | No dia do mês em que a obra terminou |
| Parcela do empréstimo | No mesmo dia do mês da contratação; em mês mais curto, no último dia do mês (com A1 só acontece nos dias 29, 30 e 31) | Cada período de juros dura um mês inteiro, então não é preciso proporcionalizar juros (o 029A não prevê pro rata) | Dia 1 do mês seguinte, o que exige regra de juros proporcional para o primeiro período (parâmetro novo) |
| Patrocínio mensal | Dia 1 | Mesmo dia da folha; a receita entra antes de despesas do mesmo dia (ver ordem abaixo) | Aniversário do contrato |
| Patrocínio anual e transmissão | 1º de janeiro de cada temporada coberta (início da pré-temporada) | A 029A.17 diz "início da temporada", e o GDD §1 a abre em 1º de janeiro | Na data de assinatura, para o patrocínio anual assinado no meio da temporada (pede regra de proporcionalidade, parâmetro novo) |
| Academia (mensalidade por jovem) | Dia 1, proporcional no mês de entrada e de saída, como a folha (029B.21) | Mesma natureza de pagamento mensal por pessoa. A base dos 150% são as mensalidades efetivamente pagas (GP-05) | Mês cheio sempre (mais simples, porém cobra período não financiado) |

**Ordem no mesmo instante** (liga-se à V2-N05): proposta de **receitas antes de despesas**. A obrigação só "vence sem pagamento" (031A.07) depois de todas as receitas do instante terem entrado. Alternativa: ordem fixa por tipo de lançamento, independente de sinal.

**Recomendação:** a tabela acima. Ela não cria nenhum valor monetário; só fixa datas e ordem, que precisam de aprovação expressa.

### A.6 V2-B06 — Ofertas comerciais

**Fatos:**
- as ofertas são anuais ou mensais e variam com reputação, metas, duração e resultados (GDD §2, 029A.11);
- multiplicador comercial M = 0,75 + 0,005R (029D.26);
- valores de referência do principal e dos secundários por categoria (029A);
- sete espaços, um contrato por espaço; 15 investidores (5 com perfil inicial); 60 patrocinadores;
- inflação só em oferta nova;
- GP-06 desativa o que depende de resultado;
- com A.2 (B2), o jogador não chega à renovação na 0.2.0.

| Opção | Descrição | Prós | Contras |
| --- | --- | --- | --- |
| O1 (recomendada) | Na 0.2.0, só ofertas de **patrocínio** para espaços vagos na temporada 1. Valor da oferta = referência do espaço na categoria × M(reputação), arredondado pela regra de A.4. O fator de resultado fica omitido (GP-06). O fator de meta e de duração, sem número aprovado, também fica omitido até decisão. Patrocinador sorteado do catálogo por fluxo próprio do RNG. Investidor: o da criação, sem troca nem renovação na 0.2.0 | Só usa números aprovados. A renovação e a troca de investidor saem da 0.2.0, porque ocorrem na virada de temporada | Restam **a decidir**: quantas ofertas por espaço vago, em que momentos (por exemplo, em 1º de janeiro e quando o espaço fica vago), duração oferecida (1 a 5) e se pagamento é anual ou mensal (sorteado ou pela regra do patrocinador) |
| O2 | Fórmula completa com reputação, meta, duração e resultados | Cumpre o GDD inteiro | Exige 3 a 4 coeficientes novos; o fator de resultado contraria a GP-06 na 0.2.0 |
| O3 | Ofertas fixas de catálogo (lista roteirizada) | Previsível | Conteúdo novo grande e pouco variável |

**Recomendação:** O1. Os itens "a decidir" vão para a especificação do DEV-015, como parâmetros a aprovar.

### A.7 V2-B07 — Mercado: salário pedido e aceitação

**Fatos:**
- três marcos salariais de funcionário por função e ordem de interpolar duas faixas intermediárias (029B.19);
- cinco faixas de piloto, reserva a 40% (029D.03);
- interpolar conforme os atributos e variar as ofertas (031B.16);
- a pessoa escolhe por salário, duração e reputação, sem garantia da maior oferta (031B.17);
- GP-04: um contrato ativo por pessoa.

| Parte | Proposta recomendada | Fundamento | Alternativa |
| --- | --- | --- | --- |
| Faixa de piloto | A faixa (iniciante a excepcional) é **atributo de geração** da pessoa (A.8), não calculada dos 16 atributos | Não há limiares aprovados (AUD-GROK-004 P-C); evita criar fórmula sobre os atributos | Limiares sobre atributos, que precisam de números novos |
| Faixas intermediárias de funcionário | Ponto médio linear entre marcos vizinhos (por exemplo, engenheiro: 4.000, 7.000, 10.000, 17.500 e 25.000 dólares) | É a leitura linear mais direta de "interpolar" do 029B.19. Mesmo assim, é **interpretação a aprovar** | Interpolação por atributo, que depende de V2-B09 |
| Salário pedido | Referência da faixa da pessoa, com inflação conforme A.4 (F1) | Usa só tabela aprovada | Variação por mercado (031B.16), com coeficiente **a decidir** |
| Aceitação | Escore com três pesos (salário em relação ao pedido, duração, reputação da equipe), mais um ruído determinístico limitado, para não garantir a maior. Decisão no dia de resolução das propostas | Atende literalmente a 031B.17 | Pesos, amplitude do ruído e dia de resolução **a decidir**. Alternativa sem ruído: escolha lexicográfica, que pode garantir a maior e contrariar a 031B.17 |

**Recomendação:** as quatro partes acima. Os números marcados "a decidir" ficam como parâmetros da especificação do DEV-020, para aprovação.

### A.8 V2-B08 — Geração de pessoas e mundo inicial

**Fatos:**
- 42 equipes, com 2 titulares e 1 reserva cada (126 pilotos sob contrato);
- quadro de funcionários limitado pelas vagas;
- idade mínima de 18 anos na categoria principal; academia de 16 a 23;
- 16 atributos e potencial por atributo;
- nomes de pilotos iniciais parecidos com os reais, mas fictícios (030.07);
- bibliotecas de nomes por nacionalidade (030.09), com 32 países no catálogo v1;
- histórico inicial resumido (030.10);
- conteúdo delegado ao ChatGPT (030.04).

| Parte | Proposta recomendada | A decidir |
| --- | --- | --- |
| Estrutura | Geração determinística por fluxo próprio do RNG a partir de modelos de geração em catálogo (DEV-012 ou um catálogo de conteúdo), sem números no código | Distribuições de idade, de atributo e de potencial, e a mistura de faixas por categoria |
| Pilotos iniciais | As 41 equipes adversárias nascem com 2 + 1 contratados. O mercado inicial tem um conjunto de livres | Tamanho do conjunto de livres |
| Equipe do jogador | Começa **sem** pilotos e funcionários e contrata no mercado na pré-temporada (janeiro e fevereiro, sem corridas). Coerente com "contratar por setor" e com nenhuma falsa conclusão na criação (DEV-006) | Confirmação do criador. Alternativa: elenco inicial gerado |
| Funcionários iniciais dos adversários | Quadro inicial por perfil, dentro das vagas das instalações mínimas | Número por função e perfil |
| Geração anual | Novos profissionais por ano | Quantidade anual. Na 0.2.0, com A.2, só exercida em teste de domínio |
| Nomes | Bibliotecas por nacionalidade como conteúdo (030.09) produzidas pelo responsável da 030.04 e aprovadas | Conteúdo |

### A.9 V2-B09 — Atributos dos funcionários

**Fatos:**
- o GDD §3 dá atributos de 0 a 100 a funcionários, por setor, com engenheiros generalistas ou especialistas;
- a evolução vai para atributos ligados à atividade (018F.23);
- **na 0.2.0 nenhum funcionário executa atividade**: engenharia é da 0.3.0 e operação esportiva da 0.4.0.

| Opção | Descrição | Prós | Contras |
| --- | --- | --- | --- |
| T1 (recomendada) | A 0.2.0 guarda função, departamento, faixa (A.7) e uma seção de atributos **reservada e bloqueada**, definida na especificação de engenharia da 0.3.0, com migração. A interface mostra "atributos disponíveis na 0.3.0" | Nenhum atributo inventado sem uso. Salário e mercado funcionam pela faixa | O GDD prevê atributos; a 0.2.0 os mostra como bloqueados (regra não implementada bloqueada, plano) |
| T2 | Lista definida agora, por exemplo uma competência por área das sete áreas de desenvolvimento aprovadas e uma por setor operacional | Pessoa completa já na 0.2.0 | Nomes e número de atributos novos, sem consumidor; alto risco de retrabalho na 0.3.0 |

**Recomendação:** T1. Com ela, a V2-B09 deixa de bloquear o DEV-019 e o DEV-024 e passa a bloquear a 0.3.0.

### A.10 V2-B10 — Conteúdo: 41 equipes e 60 patrocinadores

**Fatos:**
- quantidades fixadas no GDD §1;
- nomes inspirados nos reais, com diferenciação suficiente (030.03), e países reais diversificados (030.05);
- catálogo de nomes delegado ao ChatGPT (030.04);
- **15 investidores para 42 equipes:** o GDD não diz se um investidor apoia várias equipes;
- capital inicial por perfil e categoria aprovado (029B.24).

| Parte | Proposta recomendada | A decidir |
| --- | --- | --- |
| Responsável | Entrega de conteúdo própria (catálogo de equipes e patrocinadores), feita pelo responsável da 030.04 e aprovada pelo criador, antes do DEV-015 e do DEV-025 | Destinatário da tarefa |
| Investidor dos adversários | Cada equipe adversária recebe um dos **cinco perfis** aprovados. Capital e meta saem da tabela 029B.24 da sua categoria. A entidade investidora pode repetir entre equipes | Se um investidor pode apoiar várias equipes (leitura necessária de "15 investidores") e a distribuição de perfis por categoria |
| Instalações iniciais | Exatamente os mínimos obrigatórios da categoria (conforme A.3). Opcionais por perfil | Opcionais por perfil |
| Caixa inicial | Capital do perfil menos as instalações, pelo catálogo, sem número novo | — |
| Perfil de IA | Um dos seis perfis do GDD §8 por equipe | Distribuição |

### A.11 V2-B11 — IA administrativa

**Fatos:**
- decisão mensal e compromissos nas datas (031A.26);
- recursos agregados e sem infinito (031A.27);
- mesmas regras (Q01);
- seis perfis (GDD §8);
- recuperação supervisionada, sem falência (031A.10);
- sem *rubberband* (GDD §1);
- reação só a dados observáveis; decisões imperfeitas por competência (GDD §8);
- o GDD §8 trata como estatísticos os resultados das categorias não jogadas.

| Parte | Proposta recomendada | A decidir |
| --- | --- | --- |
| Categorias não jogadas (I03) | "Estatístico" vale para **resultados esportivos** (0.4.0). A administração econômica das 41 equipes usa os mesmos comandos mensais em todas as categorias, com estado agregado (031A.27). Custo baixo, porque é mensal | Confirmação desta leitura |
| Política | Regras por prioridade, uma tabela por perfil, executadas pelos comandos públicos dos módulos (por exemplo: a formadora prioriza academia; a comercial, espaços de patrocínio; a conservadora, reserva de caixa) | Ordem de prioridade e limiares de cada perfil |
| Dia da decisão | Dia 1, depois dos lançamentos do dia (ordem de A.5) | Confirmação |
| Imperfeição | Ruído determinístico limitado por competência | Amplitude |
| Recuperação | Com relógio de insolvência aberto, a equipe entra em modo de recuperação: suspende gastos opcionais e usa só ações permitidas pelas regras (crédito dentro dos 30%, rescisões com multa). Sem capital gratuito | Critério de saída do modo |

### A.12 V2-B12 — Evolução, declínio e aposentadoria

**Fatos:**
- ganho por atividade, até o teto por idade e o potencial (029D.09–10, 031B.15), menor perto do potencial (031B.02);
- declínio de 1 a 3 a partir dos 33 anos em reflexos e resistência física (GP-01);
- aposentadoria com probabilidade crescente desde os 35 (029D.14);
- **na 0.2.0 não existe atividade de piloto** (sessões e testes são 0.4.0; treino de jovens, A.13).

| Parte | Proposta recomendada | Alternativa |
| --- | --- | --- |
| Ganhos | Não há ganho na 0.2.0, por falta de atividade. A estrutura de limites anuais e de potencial é implementada e testada | Atividade genérica de treino, que pede parâmetros novos |
| Declínio | Sorteio independente de 1, 2 ou 3 pontos, equiprováveis, por atributo elegível, por piloto com 33 anos ou mais, no fechamento anual, por fluxo próprio do RNG. Limitado a 0. **É proposta de distribuição a aprovar** | Um único sorteio por piloto aplicado aos dois atributos |
| Aposentadoria | Desativada na 0.2.0, sem curva; nenhum piloto se aposenta. Com A.2 não há virada de ano no jogo | Curva **a decidir** na especificação da 0.4.0 |
| Funcionários | Adiado com A.9 (T1) | — |

### A.13 V2-B13 — Academia

**Fatos:**
- 16 a 23 anos, até um por nível do centro e no máximo quatro, 15.000 por mês, até três atributos prioritários;
- fim do financiamento aos 24 anos; 150% das mensalidades pagas (GP-05);
- prioridade de contratação (017.25);
- categorias juvenis estatísticas.

| Parte | Proposta recomendada | Alternativa |
| --- | --- | --- |
| Prioridade de contratação | Direito de preferência: enquanto financiado, e ao completar 18 anos ou chegar aos 24, o jovem só considera propostas da equipe financiadora durante uma janela; outra equipe só o contrata pagando os 150% | Contratação automática pela financiadora (pode contrariar a 031B.17); tamanho da janela **a decidir** |
| Evolução juvenil | Sem crescimento de atributos na 0.2.0 (resultados juvenis estatísticos, como em A.12). As prioridades são guardadas | Fórmula juvenil, que pede parâmetros novos |
| Mensalidade | Conforme A.5 (dia 1, proporcional na entrada e na saída) | — |

### A.14 V2-B14 — Carreiras da 0.1.0

**Fatos:**
- a 032B.13 exige migração testada ou aviso, sem apagar;
- as carreiras da 0.1.0 estão em `setup_pending` ou em `team_created`, em 1º de janeiro da temporada 1, sem tempo transcorrido (não há avanço na 0.1.0);
- o RNG está salvo no snapshot.

| Opção | Descrição | Prós | Contras |
| --- | --- | --- | --- |
| M1 (recomendada) | Migrar: preservar equipe, investidor, instalações, razão e data (com A.1 não há mudança de data). Gerar o mundo (A.8, A.10) por fluxo de RNG derivado de forma determinística do estado salvo, de modo que o resultado seja idêntico ao de uma carreira nova da 0.2.0 no mesmo ponto | Nada se perde; carreira equivalente a uma nova. Testável por comparação com a geração de carreira nova | Exige que a geração do mundo seja função pura do estado e do fluxo de RNG (exigência do DEV-011) |
| M2 | Recusar com aviso, sem apagar | Simples | O jogador perde a carreira na prática; vai contra a preferência por migração da 032B.13 |

**Recomendação:** M1.

## Anexo B — Grupos de decisão para aprovação (substituído pela §20 na revisão 3.0)

**Nada aqui é decisão aprovada.** Cada grupo pode ser aprovado como está, com ajuste ou rejeitado. A ordem sugerida segue o caminho crítico (§14.2).

| Grupo | Decisões | Recomendações do executor | O que destrava | Ordem sugerida |
| --- | --- | --- | --- | --- |
| G0, registro (sem escolha de produto) | I08 (registrar as diretrizes de 08/12), I09–I11 (setores e 49 circuitos nos documentos normativos e nos PRs nº 44 e 61), identificadores das IAs | Registrar | Especificação do DEV-011 (regra D-CORE); merge do PR nº 44 | 1º |
| G1, tempo | V2-B01, V2-B02, V2-B05 e V2-N05 (ordem no instante) | A1 com o dia da semana de 1º/1 **a decidir**; B2; tabela A.5 com "receitas antes de despesas" | DEV-013, 016, 021, 023 e 024 | 2º |
| G2, dinheiro e catálogos | V2-B03, V2-B04, I12 | C1 (depois do PR nº 44); L1 e F1; ajuste da criação numa correção própria ou no DEV-015 | DEV-012, 014, 017 e 018 | 2º, junto com G1 |
| G3, comercial | V2-B06 e V2-B10 (patrocinadores) | O1; entrega de conteúdo pela 030.04 | DEV-015 | 3º |
| G4, pessoas e mercado | V2-B07, V2-B08, V2-B09 | A.7; A.8, inclusive o jogador começando sem pessoas; T1 | DEV-019 a 022 | 3º |
| G5, evolução e academia | V2-B12, V2-B13 | A.12 (só declínio, sorteio 1–3 equiprovável); A.13 | DEV-023 e 024 | 4º |
| G6, mundo e IA | V2-B10 (equipes), V2-B11 | A.10; A.11 | DEV-025 | 4º |
| G7, persistência | V2-B14 | M1 | DEV-011 (desenho) e DEV-026 | Junto com G1, porque o DEV-011 vem primeiro |
| G8, não bloqueantes | V2-N01 a V2-N14 | Conforme a §7.2 e a §13.5 | Refinamentos | A qualquer tempo |

**Parâmetros "a decidir"** que as propostas deixam abertos, consolidados para não serem inventados:
- dia da semana de 1º de janeiro da temporada 1 (A.1);
- ofertas por espaço vago, momentos, duração e forma de pagamento (A.6);
- pesos, ruído e dia de resolução das propostas (A.7);
- distribuições de geração, tamanho do conjunto de livres, quadro inicial e geração anual (A.8);
- distribuição de perfis, regra dos 15 investidores e opcionais por perfil (A.10);
- prioridades, limiares, ruído e critério de saída da recuperação da IA (A.11);
- janela de preferência da academia (A.13).
