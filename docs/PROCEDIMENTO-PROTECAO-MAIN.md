# Procedimento manual de proteção da `main`

Revisão 1.0 | 06/12/2026 | Origem: auditoria DEV-001 (pendência DEV-001-P02) | Requisito: 032A.22

## Situação verificada

Em 06/12/2026 o repositório é privado e está no plano gratuito do GitHub. Nesse plano:

- a API de regras (rulesets) responde *"Upgrade to GitHub Pro or make this repository public to enable this feature"* (HTTP 403);
- a consulta à proteção de branch também é negada à integração do executor (HTTP 403). O executor não tem permissão de administrador.

Por isso, a proteção automática da `main` está indisponível. Até isso mudar, o procedimento abaixo é obrigatório.

## Regras

1. Ninguém faz commit nem push direto na `main`, nem o executor nem os auditores. Toda mudança entra por uma branch própria (`dev/NNN-...` para entregas, `docs/...` para documentação) e por um Pull Request.
2. O merge na `main` só acontece quando três condições estão cumpridas, nesta ordem:
   1. **CI do GitHub (`tests`) aprovado no último commit do PR** (OPS-CI-03, criador, 30/12/2026 17:58): o executor dispara o workflow manual (`workflow_dispatch`) na branch do PR e registra no PR o link da execução e o SHA. Testes, simulações e medições que dependem da suíte são feitos pelo GitHub. A suíte local continua permitida para trabalho em andamento, mas não substitui o CI. O auditor (FEM-CCH) confere a execução do CI no SHA auditado e faz mutação e testes da entrega; não repete a suíte completa localmente. *(Substitui a OPS-CI-02, de 24/12/2026.)*
   2. parecer de auditoria técnica registrado em `docs/entregas/DEV-NNN-AUDITORIA.md`, com o SHA auditado;
   3. autorização operacional expressa do criador na conversa ou no PR.
3. Se houver commit novo depois do SHA auditado, ele precisa ser apenas documental ou ser auditado de novo. O relatório de merge informa isso.
4. O merge é feito pelo botão do PR, com *merge commit*, sem squash e sem rebase, para preservar o histórico auditado. Não se usa force-push na `main`, e ela nunca é apagada.
5. Depois do merge, o executor confere que a `main` aponta para o SHA do merge e informa SHA, suíte local, documentos e pendências. Antes de APK, o CI do GitHub roda também na `main` (OPS-CI-03).
6. Se acontecer um push direto ou um merge indevido, ele é registrado no PR ou numa issue e corrigido com um *revert* em nova branch e PR. A história não é reescrita.
7. Ninguém altera as permissões nem o acesso do criador ao repositório.

## Ativação futura da proteção automática

Se o repositório passar para um plano que permita proteção de branch ou rulesets, o criador (como administrador) deve ativar na `main`:

- PR obrigatório;
- status check `smoke` obrigatório;
- bloqueio de force-push e de exclusão.

Feito isso, este documento passa a ser complementar.
