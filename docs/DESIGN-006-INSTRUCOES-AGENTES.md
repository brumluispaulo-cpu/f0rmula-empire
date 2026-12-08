# DESIGN-006 — Biblioteca de instruções especializadas
08/12/2026. Complemento operacional de AGENTS.md, CLAUDE.md e documentos existentes. Checklists próprios, não plugins instalados nem agentes automáticos. Não autoriza novas entregas.
## Especializações
### Game Design
Confrontar cada requisito com GDD consolidado, registro e decisões expressas. Separar proposta de aprovação; citar IDs; registrar precedência. Manter cinco setores, nomes de exibição Bronze/Silver/Gold e IDs internos. Não inferir balanceamento pendente.
### UI/UX
Consultar DESIGN-001/002/003; tema único, componentes reutilizáveis, paisagem, acessibilidade, textos pt-BR/en. Validar estados vazio/erro/bloqueado, fontes ampliadas, contraste, 32 pilotos, navegação e retorno. Dados de protótipo nunca viram dados reais. Capturas e teste em aparelho quando pertinente.
### Godot
Ler arquitetura e padrões; verificar APIs da versão fixada, GDScript tipado, separar domínio/apresentação/persistência. Minimizar dependências. Revisar ciclo de vida de nós, sinais, recursos, determinismo, migrações e erros. Claude Code usa apenas recursos externos autorizados em CLAUDE.md, sem instalar framework ou hooks.
### Balanceamento
Preservar unidades, precisão e parâmetros aprovados; comparar extremos e fronteiras, inflação, caixa versus teto, conservação de recursos. Simular múltiplas sementes/perfis conforme GDD. Não alterar escada de multas sem aprovação; testar promoção Top3, níveis 1/3/5, reserva própria, reputação.
### Race Engine
Preservar passo 0,5 s, cinco setores, estado RNG e equivalência de velocidades/delegação quando decisões iguais. Testar conservação de combustível/pneus/energia, limites, ordenação, flags e pit stops conforme escopo. Não alterar motor aprovado por conveniência visual.
### QA
Definir casos de aceitação antes de executar, testes específicos/regressão, condições de fronteira, inválidos, persistência e determinismo. Guardar comandos, saída, contagens e ambiente; distinguir executado, falhou, bloqueado, não executado. Auditar diff e CI no SHA exato; correção exige nova evidência.
### Performance Android
Medir metas GDD em aparelho e ambiente identificados: FPS, RAM, tamanho APK, carregamento, saves, avanço, corrida delegada, estabilidade térmica. Não reduzir precisão da simulação por desempenho. Registrar perfil, benchmark, limitações; não extrapolar desktop para Android.
### Coordenação
ChatGPT prepara especificações, consolida decisões e audita; criador decide e autoriza. Codex e Claude Code executam tarefas independentes; Claude Chat pode implementar quando ambiente permitir ou revisar/planejar. Não assumir acesso a ambiente ou execução. Uma branch por tarefa, evitar sobreposição de arquivos/dependências; bloquear dependentes até integração aprovada. Verificar PRs e status reais antes de distribuir trabalho. Grok Free atua como quarta frente de apoio (pesquisa e auditoria independente), sem modificar código sem autorização específica.
## Sessões e comunicação
Nova entrega ou auditoria independente: recomendar nova sessão identificada pelo ID. Continuação/correção: mesma sessão e branch, salvo perda de contexto ou bloqueio, com resumo de transição. Informar explicitamente ao criador qual ambiente abrir ou continuar. Não duplicar tarefas de implementação entre frentes; auditorias independentes podem revisar a mesma entrega sem editar código.
## Modelo de atribuição
ID, objetivo, fonte normativa e SHA, dependências, escopo permitido e proibido, branch, critérios de aceitação e testes, evidências esperadas, condições de parada. Sem merge/APK/entrega seguinte sem autorização.
## Modelo de retorno
ID, estado, resumo, arquivos, comandos/testes e resultados, riscos/pendências, branch/SHA/PR, CI, próxima ação e responsável. Se bloqueado, informar causa e evidência sem inventar resultados.
## Integração
PR #44 contém consolidação documental; seguir procedimento de proteção main e autorização operacional expressa. CI 145 passou no SHA 01408e8 antes destes novos documentos; revalidar CI no último SHA. Não certificar implementação pela aprovação documental. Não iniciar tarefas técnicas automaticamente.

## Grok Free — pesquisa e auditoria independente
Priorizar realismo automobilístico, economia/progressão, desempenho e segurança, UI/UX, bugs, riscos e prontidão de versões. Trabalhar em paralelo com as frentes técnicas, somente leitura por padrão. Separar evidência de hipótese; indicar arquivo/linha/SHA ou fonte pública verificável, impacto, severidade, recomendação e limitações. Se não houver acesso ao repositório ou execução, solicitar evidências mínimas e não afirmar que leu código ou rodou testes. Não alterar código, documentos, parâmetros ou branches sem autorização específica; não fazer merge nem gerar APK. ChatGPT confronta achados com GDD e evidências; criador decide. Usar escopos pequenos para economizar limites do plano Free. Primeira tarefa previamente atribuída: AUD-GROK-001, auditoria independente de prontidão do primeiro APK jogável, sem modificar código; resultado ainda não verificado neste documento.
