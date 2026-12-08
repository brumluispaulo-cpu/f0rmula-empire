# AGENTS.md — Fórmula Empire Manager
Instruções operacionais compartilhadas para agentes. Não são fonte autônoma de regras de jogo nem autorização de tarefas.
## Antes de trabalhar
1. Confirmar repositório, branch, HEAD e tarefa expressamente atribuída; consultar PRs e dependências em andamento. Usar branch exclusiva por entrega, preservar trabalho alheio.
2. Ler docs/GDD-CONSOLIDADO.md, docs/REGISTRO-DE-DECISOES.md, docs/ARQUITETURA-TECNICA.md, docs/PLANO-DE-DESENVOLVIMENTO.md, docs/PADROES-DE-CODIGO.md, docs/PROCEDIMENTO-PROTECAO-MAIN.md e especificação pertinente em docs/entregas/. GDD-MESTRE preserva histórico; decisões expressas mais recentes prevalecem após integração. Consultar DESIGN-001 a 006 quando presentes. Se fonte divergir, registrar e solicitar decisão, não inventar regra. PR documental não integrado não constitui automaticamente linha de base de execução.
3. Claude Code deve também ler CLAUDE.md e respeitar suas restrições específicas. Não instalar frameworks externos, executar hooks de terceiros ou adicionar dependências sem autorização.
## Execução
- Escopo mínimo; não iniciar entrega seguinte, fazer merge, gerar APK ou alterar parâmetros sem autorização pertinente.
- Godot 4.7.2 conforme configuração do projeto; arquitetura em camadas, RNG determinístico, IDs estáveis, cinco setores e passo fixo conforme GDD. Preservar compatibilidade e regras de persistência.
- Aplicar checklist especializado em docs/DESIGN-006-INSTRUCOES-AGENTES.md. Dados fictícios de mock não viram parâmetros reais.
- Executar testes específicos e regressão via tools/run_tests.sh com GODOT apontando à versão do projeto. Registrar comandos, contagens, falhas, limitações, evidências, SHA e CI; nunca declarar teste não executado como aprovado.
- Não fazer push direto na main, force-push, squash/rebase de integração ou merge sem CI do último SHA, parecer e autorização operacional expressa do criador.
## Entrega
Relatório: escopo, arquivos, decisões preservadas, testes, riscos, pendências, branch, commit, PR, instrução à próxima IA. Consultar pareceres no PR antes de corrigir; responder com evidência. Correções da mesma tarefa continuam na mesma branch/sessão quando viável; novas entregas/auditorias independentes usam contexto/sessão próprios. ChatGPT coordena e audita, criador aprova. Codex e Claude Code/Chat são frentes independentes quando capazes de executar a tarefa, sem editar os mesmos arquivos simultaneamente.

## Grok Free — apoio independente
Pesquisa e auditoria independente, realismo automobilístico, balanceamento, desempenho, segurança, UI/UX e priorização de riscos. Por padrão somente leitura e recomendações; não modificar código, parâmetros, branches ou documentos sem autorização específica. Não presumir acesso ao GitHub, ambiente Godot ou testes. Informar fontes, SHA quando disponível, evidência, severidade e limitações. ChatGPT consolida pareceres e o criador autoriza decisões. Usar tarefas curtas e focadas para aproveitar o plano gratuito; nova auditoria em sessão própria, correções do parecer na mesma sessão quando possível.
