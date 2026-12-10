# ORG-004 — Controle automatizado

Piloto em observação. As correções A02, A03, M01 e M02 do [AUD-ORG-001](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/83) estão no [PR #81](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/81). ORG-001 a ORG-003 permanecem dependências documentais.

## Situação do piloto e da fila

O registro da base permanece vazio em `observe`. O GitHub pode mostrar um check verde com `REVIEW_REQUIRED`: o resultado textual no resumo e no log vale para o PR, a base e o HEAD informados. `STRUCTURE_OK` indica que os dados satisfazem o contrato estrutural. A autenticidade da autorização, a validação do conteúdo e o aceite continuam sujeitos à revisão humana. Saídas do workflow: 0 para resultado estrutural ou alerta em `observe`, 1 para violação em `enforce`, 2 para erro operacional ou registro inválido. A opção local `--fixture` retorna 1 em caso de violação.

A proteção de `main`, as rulesets e a exigência do check permanecem sem confirmação. Consultas anteriores retornaram HTTP 403. O [procedimento manual](../PROCEDIMENTO-PROTECAO-MAIN.md) segue como portão de merge. DEV-009 e DEV-010 podem prosseguir pelo fluxo manual vigente mediante autorização expressa do criador. O piloto não condiciona o APK, nem exige manifestos retroativos. Uma mudança para `enforce` exige evidência da eficácia do piloto e autorização específica.

## Registro confiável e ciclo da autorização

Os agentes elegíveis para autorizações ativas são ChatGPT, FEM-CCH, FEM-CCD e FEM-CDX. A proteção do documento legado `GROK.md` continua vigente.

O workflow lê `.project/authorizations.json` somente do commit da base. Um PR comum não pode autorizar alterações no registro, inclusive por renomeação ou cópia. Para incluir, corrigir, encerrar ou revogar uma entrada, usar PR administrativo separado sob o procedimento manual, com revisão e autorização expressa do criador. O registro proposto no HEAD tem valor apenas como alteração administrativa a revisar.

Exemplo sintético de entrada, mantido apenas na documentação:

```json
{
  "schema": 1,
  "mode": "observe",
  "tasks": {
    "DEV-010": {"status": "validada"},
    "DEV-011": {
      "status": "autorizada",
      "branch": "dev/011-base",
      "pr": 999,
      "author_id": 123,
      "agent": "FEM-CCD",
      "action": "implementar",
      "authorization_ref": "<referência à decisão do criador>",
      "dependencies": ["DEV-010"],
      "allow": ["core/application/"],
      "deny": ["core/application/restricted/"],
      "protected_exact": [],
      "sources": {"AGENTS.md": "<SHA Git blob real de 40 caracteres>"}
    }
  }
}
```

Antes de publicar a entrada, conferir a decisão real do criador, o destinatário, o número do PR, o repositório/branch e o ID numérico da conta que abriu o PR, retornado pela API. O ID autentica a associação à conta informada pelo GitHub. Agente e ação são rótulos declarados. As ações aceitas são `documentar`, `implementar`, `corrigir` e `auditar`. Cada branch e cada PR só podem ter uma entrada ativa. `allow` e `deny` aceitam caminho exato ou diretório com barra final. `deny` prevalece. Caminhos de governança protegidos exigem exceção por caminho exato, exceto o registro, que segue o fluxo administrativo. Incluir em `sources` os blobs das regras e especificações aplicáveis.

No aceite manual, conferir a decisão original, o destinatário, o escopo e o SHA exato a aceitar. Após o uso ou fechamento sem entrega, registrar `encerrada`. Para retirar uma autorização, registrar `revogada` e comunicar a retirada pelo procedimento manual imediatamente, inclusive enquanto a atualização do registro aguarda publicação. Preservar a referência da decisão no histórico administrativo. `publicada`, `encerrada`, `revogada`, `integrada` e `validada` são inativas para escrita. Somente `integrada` e `validada` satisfazem dependências. Uma reabertura ou substituição exige nova decisão do criador. O piloto lê o estado publicado e não atualiza o registro automaticamente.

O manifesto no HEAD deve ser adicionado ou modificado em `.project/evidence/ID.json`. Campos obrigatórios: `id`, `pr`, `agent`, `action`, `authorization_ref`, `base_sha`, `sources`, `purpose`, `result`, `tests`, `limitations`, `handoff`, `merge: false` e `apk: false`. `base_sha` identifica o commit exato consultado. `sources` reproduz os blobs autorizados. Declarar os testes efetivamente executados. Durante a observação, registrar os casos de reemissão por avanço de base com fontes idênticas para avaliar o custo dessa exigência.

## Fronteira de confiança e aceite manual

`governance.yml` usa `pull_request_target` para PRs destinados a `main`. O job verifica o checkout do SHA da base, usa token de leitura e não persiste credenciais. O checkout dos dois workflows de governança está fixado ao commit de `actions/checkout` v4.2.2. O HEAD entra exclusivamente como dados via API. O inventário paginado aceita até 3.000 arquivos, confere contagem e duplicatas e considera o caminho anterior em renomeações e cópias. Metadados e referência de `main` são verificados antes e depois da leitura. Evidência e fontes são consultadas por SHA. O selftest separado usa `pull_request`, roda o código do PR com token somente leitura e não participa da decisão de autorização.

O piloto recebe eventos de abertura, sincronização, reabertura, pronto para revisão e edição. Avançar `main` por si só não agenda execução para PRs abertos. No aceite manual, comparar os SHAs atuais de base e HEAD com o resultado textual da execução e tratar divergência como execução obsoleta. Para atualizar o sinal do piloto, usar uma nova execução acionada por evento elegível com o par atual. A conferência via API não é atômica com o merge e só cobre o fluxo de PR. Pushes diretos, builds e ações em sessões externas seguem os controles vigentes. O workflow confiável depende de integração autorizada e ainda não executa a partir deste PR.

## Testes

Executar `python3 -m unittest discover -s tools/governance -p 'test_*.py' -v` e `tools/run_tests.sh`. A suíte de governança usa registros e API simulados para testar associação e revogação, escopo, paginação, inventário, concorrência, blobs e códigos de saída. A validação live do piloto fica para depois da eventual integração autorizada em `observe`.
