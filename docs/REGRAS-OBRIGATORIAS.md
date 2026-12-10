# REGRAS-OBRIGATORIAS — ORG-003
Revisão 1.0 | 09/12/2026 | Proposta operacional para auditoria e integração autorizada.
Aplicável a ChatGPT, Claude Chat, Claude Code, Codex e Grok. Não modifica regras do jogo nem concede autorização de implementação, merge ou build.

## 1. Entrada única e precedência
Abrir AGENTS.md e este documento antes de qualquer tarefa, inclusive retomada, auditoria, imagem e resposta de status. Ler efetivamente CONTROLE-MESTRE e DECISOES-VIGENTES, confirmar main remota, PR/HEAD pertinente, última auditoria, dependências e autorização. Até integração dos documentos ORG, usar as referências explícitas em AGENTS.md, não presumir que estão na main. Consultar GDD-CONSOLIDADO, REGISTRO-DE-DECISOES, especificação do módulo e arquivos técnicos pertinentes. GDD-MESTRE conserva histórico. Decisão expressa posterior comprovada prevalece no seu escopo; propostas, exemplos, LABs e planos não são decisões. Se houver contradição não resolvida, bloquear o trecho afetado e informar fontes e pergunta objetiva. Não usar memória do chat como única fonte. Se não houver acesso, declarar e solicitar somente a informação indispensável; não simular consulta. Para auditoria de leitura, não exigir criação de branch ou execução de testes quando não autorizadas.

## 2. Destinatários e autoridade
| Identificador | Agente | Responsabilidade |
|---|---|---|
| FEM-CCH | Claude Chat | DEV funcional, interfaces e documentação atribuída |
| FEM-CCD | Claude Code | TEC, ferramentas, integração e Android; DEV quando atribuído |
| FEM-CDX | Codex | LAB, algoritmos, testes e auditorias; DEV/TEC quando atribuído |
| FEM-CHATGPT (proposto) | ChatGPT | Coordenação, especificações, design necessário, auditoria e handoff |
| FEM-GROK (proposto) | Grok | Auditoria consultiva independente, somente leitura por padrão |
Os dois novos identificadores são proposta organizacional desta entrega, não identificação de contas nem alteração de permissões. Usar nome explícito do agente enquanto não aprovados. Criador decide produto, prioridades, escopo, autorização de início, merge e aceite final. Coordenação prepara atribuições; não autoriza unilateralmente implementação, integração ou build. Só destinatário executa. Não tomar tarefa de outra frente. ChatGPT também obedece às regras de consulta, escopo, evidência e parada.

## 3. Portões de controle
P01 Consulta: registrar fontes realmente lidas, revisão ou SHA, estado da tarefa e trabalho existente; conferir se já foi entregue.
P02 Autorização: identificar ID, destinatário, ato autorizado (consulta, documentação, implementar, corrigir, auditar, integrar ou compilar), referência da autorização e restrições. Uma autorização não implica outra. Pedido de status não autoriza implementar.
P03 Escopo: finalidade e tela/módulo consumidor, versão, dependências, base/branch, arquivos permitidos e proibidos, aceite e testes. Verificar conflitos entre frentes. Escolher solução mais simples que cumpra critérios. Se faltar condição essencial, bloquear somente a ação afetada. Não abrir branch nem gerar arte só para ocupar agente.
P04 Execução: somente tarefa autorizada, branch exclusiva para escrita, testes dirigidos e regressão exigida, relatório e PR. Não alterar arquivos alheios. Auditor consultivo entrega parecer sem escrever no repo por padrão. Arte: seguir PROTOCOLO-VISUAL; verificar referências antes da geração e upload no Drive antes de declarar entregue. Se geração/transferência indisponível, registrar parcial e não repetir sem necessidade.
P05 Encerramento: verificar publicação real, SHA, CI e evidências pertinentes, atualizar registro de estado por fluxo autorizado, entregar handoff e parar. Não iniciar próximo ID. Se já concluído no mesmo SHA e escopo, informar evidência e não refazer. Se franquia interromper, preservar branch, indicar último SHA, passos faltantes e forma de retomar. Não prometer processamento em segundo plano.

## 4. Regras R01–R20
R01 Não iniciar tarefa não atribuída.
R02 Não modificar regra aprovada unilateralmente.
R03 Não implementar fora do escopo; achado vira pendência.
R04 Não repetir trabalho sem justificativa verificável.
R05 Não iniciar sem consulta real às fontes vigentes.
R06 Não inventar testes, CI, arquivos, capturas ou resultados.
R07 Não declarar entrega sem evidência de publicação exigida (GitHub/Drive ou parecer de leitura conforme tarefa).
R08 Não avançar automaticamente para próximo ID.
R09 Não confundir protótipo, aprovação visual, implementação, integração e validação física.
R10 Não sobrescrever ou apagar material aprovado sem autorização.
R11 Não produzir ativo sem finalidade e consumidor definidos.
R12 Não introduzir complexidade desnecessária; jogabilidade antes de gráficos.
R13 Não fazer merge sem autorização expressa, auditoria e CI final.
R14 Não atribuir tarefa apenas para ocupar IA.
R15 Não solicitar novamente decisão comprovadamente aprovada.
R16 Não alterar planejamento sem registrar e obter autorização aplicável.
R17 Não usar memória de conversa como única fonte normativa.
R18 Não ocultar falha, limitação, risco ou pendência.
R19 Não duplicar tarefa de outra frente.
R20 Encerrar após registrar resultado e próxima ação sugerida, sem executá-la.

## 5. Registro mínimo de entrada (antes de executar)
ID; destinatário; versão; tipo de ação; autorização (referência, não inventar); main SHA consultado; branch/HEAD existente ou base autorizada; fontes realmente lidas (caminho e ref/SHA); dependências e estado; trabalho existente e risco de duplicação; finalidade; arquivos permitidos/proibidos; aceite; decisão LIBERADA ou BLOQUEADA com motivo. Para tarefas de leitura, branch de escrita e testes podem ser não aplicáveis, com justificativa. Para ChatGPT sem worktree, informar consulta remota em vez de simular checkout.

## 6. Registro mínimo de saída
ID/destinatário; ação efetivamente realizada; arquivos e diff; branch/base/SHA/PR e links; testes, comandos, resultados e CI no SHA correto; separar relato de executor, revisão estática, execução independente e teste físico; limitações; pendências; estado comprovado; entrega visual inclui manifesto, link e listagem verificada; declaração de merge/APK (sim/não/não aplicável); handoff e parada. Não afirmar mudança de estado oficial sem registro autorizado. Não registrar segredos. Ações de leitura podem encerrar sem PR se escopo não exige publicação; encaminhar evidência ao coordenador.

## 7. Continuidade e proteção
Novo chat/sessão para entrega independente ou auditoria; mesma sessão/branch para correção, salvo indisponibilidade, retomando SHA e especificação. Em cada comando indicar NOVO CHAT ou CONTINUAR. Conferir main e PRs novamente após interrupção. Proteção manual conforme PROCEDIMENTO-PROTECAO-MAIN: CI verde no último SHA, parecer registrado, autorização expressa, merge commit e CI pós-merge. Não alterar permissões, force-push ou publicar credenciais. Não presumir proteção automática; documento histórico registra restrição do plano privado gratuito. ORG-004 avaliará mecanismos disponíveis, sem promessa de bloqueio técnico neste ORG.

## 8. Prioridade de produto e limites
Android exclusivo até jogo completo testado; núcleo independente de plataforma. Godot 4.7.2/GDScript/Compatibility. Jogabilidade, gestão, IA, saves, balanceamento, desempenho e usabilidade antes da estética. Carros detalhados somente na entrada/admin, mapa 2D e círculos numerados nas sessões. Não exigir 3D, novas vistas, renderizações ou LABs sem consumidor. Preservar precisão, regras, testes e direitos. Divergências de nome APK e parâmetros seguem ORG-001; não resolver por inferência. Fundação v0.1.0 antes de produção v0.2.0, Q07 permite documentação antecipada. Nenhum APK intermediário não autorizado. Respeitar REF-001 e restrições do CLAUDE.md; não instalar framework/hook.

## 9. Encaminhamento
ORG-003 unifica instruções documentais, não cria automação, altera permissões, encerra PRs anteriores ou libera novas tarefas. ORG-004 e ORG-005 exigem autorização própria. As regras aqui são propostas de operacionalização da reorganização solicitada; revisão e integração seguem proteção da main.
