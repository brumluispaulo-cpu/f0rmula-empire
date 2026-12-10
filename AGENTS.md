# AGENTS.md — Fórmula 1000 / Fórmula Empire Manager

## Entrada obrigatória compartilhada — ORG-003
Antes de qualquer tarefa, ler [AGENTS.md](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/docs/org-003-instrucoes-unificadas/AGENTS.md) e [REGRAS-OBRIGATORIAS.md](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/docs/org-003-instrucoes-unificadas/docs/REGRAS-OBRIGATORIAS.md). Conferir [decisões vigentes ORG-001](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/78) e [controle mestre ORG-002](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/79), diretamente nos arquivos das respectivas branches enquanto não integrados. Verificar main/HEAD e autorização real. Estas instruções estão em revisão, não autorizam nova tarefa ou merge. Preservar restrições específicas abaixo. Em divergência, aplicar decisão expressa comprovada ou bloquear ponto afetado.
Fontes centrais: [CONTROLE-MESTRE.md](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/docs/org-002-controle-mestre/docs/CONTROLE-MESTRE.md), [DECISOES-VIGENTES.md](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/docs/org-001-decisoes-vigentes/docs/DECISOES-VIGENTES.md). Depois da integração, consultar versões vigentes na main; não fixar leitura em snapshot antigo. Grok: ler GROK.md integral, somente leitura por padrão. Claude Chat/Code: ler CLAUDE.md. ChatGPT: ler docs/COORDENACAO-CHATGPT.md. Tarefa visual: ler docs/PROTOCOLO-VISUAL.md. Registrar cabeçalho e encerramento conforme regras comuns.

Revisão 1.0 | 08/12/2026 | Instruções operacionais para Codex e agentes de execução.
Repositório oficial: `brumluispaulo-cpu/F-rmula-1000-manager`.
Este arquivo complementa, não substitui, `CLAUDE.md` e os documentos normativos. Não cria regras de jogo nem aprova mudança de identidade, escopo ou parâmetros.

## 1. Antes de executar qualquer tarefa

1. Confirmar repositório, branch, worktree, HEAD e estado local; consultar a main remota, PRs abertos e o último parecer de auditoria da entrega. Não apagar alterações ou branches existentes para obter um ambiente limpo.
2. Ler os documentos pertinentes: [GDD consolidado](docs/GDD-CONSOLIDADO.md), [registro de decisões](docs/REGISTRO-DE-DECISOES.md), [arquitetura](docs/ARQUITETURA-TECNICA.md), [padrões](docs/PADROES-DE-CODIGO.md), [contratos](docs/CONTRATOS-TECNICOS.md), [plano](docs/PLANO-DE-DESENVOLVIMENTO.md) e [proteção da main](docs/PROCEDIMENTO-PROTECAO-MAIN.md). O GDD mestre conserva o histórico; a decisão expressa mais recente e registrada prevalece. Divergências devem ser explicitadas ao criador.
3. Identificar o ID da tarefa, a especificação exata (inclusive branch/SHA quando não integrada), dependências, arquivos permitidos, aceite e autorização. Especificações ficam em docs/entregas/, docs/labs/ ou docs/tech/, conforme a frente. A conversa não substitui a especificação e os pareceres do PR.
4. Consultar branches e PRs de outras frentes para evitar conflito. Criar ou retomar branch exclusiva a partir da base autorizada; não alterar branch de outro agente.
5. Se faltar autorização, base, dependência crítica, acesso ou especificação, registrar o bloqueio preciso e solicitar apenas a informação indispensável. Não adivinhar regra de negócio.

## 2. Responsabilidades e autonomia

- Codex: prioritariamente LABs e protótipos de sistemas, cálculos determinísticos, simulação, oráculos, testes de fronteira e investigação técnica delimitada. Implementação DEV/TEC somente quando expressamente atribuída.
- Claude Chat: entregas DEV de produção e interfaces funcionais.
- Claude Code: TEC, ferramentas, integração autorizada, exportação Android e diagnóstico.
- ChatGPT: coordenação, especificações, design, auditorias e comunicação com o criador (ver [manual](docs/COORDENACAO-CHATGPT.md)).
- Criador: decisões de produto, mudança de escopo/regra, autorização de início/merge e aceite final.

Uma tarefa autorizada como **implementar** deve resultar em implementação, testes, relatório e publicação do PR, quando os acessos permitirem. Não encerrar como mera verificação de status. Uma solicitação exclusivamente de verificação não autoriza implementar. Se a condição “publique se já concluído e testado” não for satisfeita, informar que não foi implementado e pedir autorização de implementação; não inventar commit ou repetir buscas sem necessidade. Correções dirigidas de parecer são parte da mesma entrega quando autorizadas; não iniciar o próximo ID automaticamente.

## 3. Isolamento e proteção

- Branches: lab/NNN-descricao, dev/NNN-descricao, tech/NNN-descricao, docs/..., art/... conforme tarefa. Um PR por entrega; retomar o existente em correções. Nunca commit/push direto na main, force-push, reset destrutivo, alteração de permissões, exclusão de branch alheia ou merge sem autorização.
- Seguir o procedimento de proteção da main: CI verde no SHA final, auditoria registrada e autorização expressa do criador. Merge commit, sem squash/rebase; após integrar, verificar main e CI. Novo código após auditoria exige nova auditoria. Alterações somente documentais posteriores devem ser identificadas e conferidas conforme procedimento.
- LABs permanecem experimentais, não são produção nem integrados por padrão. Usar tests/experiments/<modulo>/ e docs/labs/LAB-NNN-RELATORIO.md, além da especificação já autorizada. Não alterar runtime, GDD, catálogos, CI, export presets ou outros LABs para fazer um teste passar.
- Não gerar APK intermediário por conta própria. Para a fundação v0.1.0, compilar somente no DEV-010 autorizado; PCK de verificação não equivale a APK. Não publicar release, segredos ou credenciais.
- Não instalar frameworks, dependências ou skills externas sem autorização. REF-001 só como referência complementar nas condições de docs/REFERENCIAS-EXTERNAS.md; não executar hooks. Consultar documentação oficial da versão fixada quando necessário.

## 4. Regras técnicas

- Godot 4.7.2-stable, GDScript, Compatibility e arquitetura aprovada. Não atualizar toolchain sem decisão.
- Domínio puro, sem IO, FPS, relógio real, UI, rede ou RNG global. Simulação com tick de 500 ms; resultados iguais para mesmas entradas/seed/ordem, independentemente da velocidade de reprodução. Circuitos com 3 ou 5 setores conforme diretriz posterior registrada no ORG-001; implementação esportiva condicionada à compatibilização normativa e autorização. Não refatorar LABs por esta instrução.
- Tipagem e validação estritas em fronteiras, Result para falhas esperadas, entradas não modificadas em erros, DTOs defensivos. Dinheiro em centavos int64; limites, overflow e arredondamento documentados. Nenhuma fórmula experimental se torna parâmetro oficial automaticamente.
- LAB: separar entradas sintéticas, regra normativa, hipóteses e integração futura. Não criar funcionalidades falsas; módulos futuros continuam bloqueados. Evitar acoplar dois LABs sem especificação.
- Aplicativo offline, sem conta, rede, telemetria externa ou dados pessoais em diagnóstico. Saves privados, preservação de incompatíveis, migração/recuperação testadas. Preferências separadas. Respeitar localization pt-BR/en e tokens de UI existentes.

## 5. Testes, economia de franquia e evidências

1. Ler apenas arquivos e diferenças relevantes; reaproveitar contexto verificável do GitHub. Conferir primeiro se a tarefa já está implementada/publicada. Não repetir trabalho de outra frente.
2. Implementar o menor escopo que atende todos os critérios. Não refatorar por estética nem executar benchmarks ou capturas grandes sem necessidade.
3. Executar testes dirigidos conforme especificação, com oráculo independente (não copiar a fórmula do código como única expectativa), limites, erros, mutação de entradas, replay/partições e rollback quando pertinentes.
4. Rodar regressão oficial `GODOT=/caminho/godot tools/run_tests.sh` (usar binário 4.7.2 verificado). Executar smoke e verificações PCK/arquitetura quando exigidas. Mutações dirigidas quando previstas; registrar quais foram detectadas e por quê. Não enfraquecer testes, silenciar erro, forjar saída ou aprovar teste não executado.
5. Priorizar testes específicos durante iteração; executar a regressão final conforme aceite, evitando repeti-la sem mudança relevante. Se franquia ou ambiente impedir teste, relatar o último SHA e os critérios faltantes, sem declarar aceite. A economia de franquia nunca dispensa teste obrigatório.
6. Publicar branch/PR e confirmar status do CI para o HEAD efetivo; CI em outro SHA não valida o atual. Teste local, CI e teste físico são evidências diferentes. Não alegar acesso ao celular ou execução independente inexistente.

## 6. Relatório e entrega

Ao finalizar, informar em mensagem e no PR/relatório:
- ID, objetivo, especificação/versão, branch, base, SHA final e URL do PR.
- Implementação e arquivos alterados; quais regras aprovadas foram preservadas, hipóteses adotadas e itens fora de escopo.
- Comandos, quantidade de testes e asserções, falhas, resultados, logs/fixtures/evidências relevantes, CI (run/URL e SHA).
- Pendências, bloqueios, riscos, limites de desempenho e testes físicos não executados; recursos externos consultados.
- Handoff: o que o auditor deve conferir, dependências e próximos passos sugeridos (sem os executar).
- Declarar expressamente se houve ou não merge/APK e publicação; se não conseguiu publicar, informar erro real, branch/SHA local, ação tentada e forma de retomar.

Encerrar na entrega atribuída. Se o criador pausar uma frente, não iniciar outra tarefa nela. Mudanças de instruções permanentes passam pelo mesmo fluxo de revisão e autorização.
