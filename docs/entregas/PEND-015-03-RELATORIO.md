# PEND-015-03 — Relatório de entrega: Início depois do primeiro recebimento

Status: **aguardando auditoria (FEM-CCH)** | Alvo: v0.2.0 | Data: 25/12/2026
Branch: `dev/pend-015-03` | Base: `main` @ `245f485` (iniciada sobre o PR nº 150, já integrado) | Executor: FEM-CCD (Claude Code)
Autorização: criador, 25/12/2026 | Origem: [DEV-015-RELATORIO §10](DEV-015-RELATORIO.md); trata a parte do livro-caixa do TD-04

## 1. Resultado

A tela Início volta a carregar depois dos recebimentos. Nenhuma regra de jogo, valor, lançamento ou formato de save mudou.

**O defeito também atingia os slots:** o cartão do slot usa a mesma consulta e perdia nome, categoria e data. Foi corrigido junto.

## 2. Causa e correção

`career:get_overview` só conhecia referências com nome, o investidor e as instalações, e recusava o painel inteiro por causa de qualquer outra. A transmissão cita a equipe, o patrocínio cita o contrato e a parcela paga cita a obrigação.

| Arquivo | Mudança |
| --- | --- |
| `core/domain/career/career_overview.gd` | Aceita as referências que o próprio estado já aceita (`CareerState.is_ledger_reference`). Sem nome no catálogo, o nome vem `""`. As inválidas continuam em `unknown_reference` |
| `ui/screens/manager_home/manager_home_screen.gd` | Sem nome, mostra o tipo do lançamento |
| `localization/pt_br.gd`, `en.gd` | Um texto para cada um dos dez tipos da tabela da DEV-014 |

Exemplo na tela: `6. Patrocínio — US$ 1.160.000` e `7. Receita de transmissão — US$ 2.000.000`. As linhas da abertura não mudam. O nome do patrocinador não aparece: ele está na seção do `commercial`, que esta consulta não lê.

## 3. Provas

`test_pend_015_03_overview` (novo, 5 testes, 59 asserções):

1. **Módulos de produção:** aceita um patrocínio e joga o primeiro turno. Confere cada lançamento contra o estado, que a consulta não altera nada e que a visão é a mesma depois de reabrir.
2. **Parcela paga**, que cita uma obrigação já encerrada.
3. **Seis referências inválidas** continuam recusadas com o mesmo erro.
4. **Tela real** em pt-BR e en, e resumo do slot.
5. **Todo tipo de lançamento** tem texto nos dois idiomas.

Sem a correção, a consulta falha com `unknown_reference`, a tela mostra o erro e o resumo do slot vem vazio.

**Mutações**, em cópia descartável; as seis são detectadas: só nomes conhecidos; tudo aceito; equipe aceita sem os demais; tela sem o tipo; nome da equipe no lugar de vazio; mesmo texto para todo tipo.

| Verificação | `dev/015-comercial` @ `bb76855` | Entrega, sobre `ccf4877` |
| --- | --- | --- |
| Arquivos de teste | 131 | 132 |
| Testes | 775 | 780, todos aprovados |
| Asserções | 21.115 | 21.174 |
| Erros fora de testes / avisos | 0 / 0 | 0 / 0 |

Entre os dois commits da base mudaram só o nome de um patrocinador, documentos e o teste da PEND-DEV013-02. Localmente, a suíte rodou em três partes paralelas; importação, smoke, catálogos, PCK, validador de arte e ferramentas Android (357 verificações, sem `shellcheck`) também passaram. Nenhum teste existente foi alterado.

**CI suspenso por custo (OPS-CI-02, criador, 24/12/2026 22:51).** No lugar dele, a suíte completa roda localmente no último commit, com o Godot 4.7.2 oficial. O SHA e a linha RESUMO estão no PR nº 153.

## 4. Documentação

`ESTADO-DA-CARREIRA.md` §9: nome vazio, falha e limite do TD-04 atualizados.

## 5. Revisão complementar

CCGS 1.3.0: nenhum arquivo do pacote lido, porque o zip está indisponível nesta sessão (limitação registrada). Revisão própria nos eixos do CLAUDE.md:

| Eixo | Resultado |
| --- | --- |
| `code-review` | Usa a regra de referência que já existe, sem segunda lista para manter |
| `godot-gdscript-specialist` | Função pura e tipada; nenhuma API nova do motor |
| `localize` | Dez textos por idioma; os de salário seguem os nomes das classes em `catalog:cost_cap_scope` |
| `ux-review` | Nenhum ID técnico na tela |

## 6. Pendências

- **TD-04 continua aberta** só para a categoria: uma equipe fora da categoria de entrada ainda derruba o painel e o cartão do slot. Precisa vir antes da primeira promoção ou rebaixamento.

| ID | Achado | Proposta |
| --- | --- | --- |
| PEND-015-04 | A tela diz "Livro-caixa inicial", "Finanças iniciais" e "Nenhum tempo passa nesta versão", o que deixa de ser verdade quando o tempo avançar. O cartão também lista todos os lançamentos, sem limite | Rever textos e tamanho da lista na entrega da primeira tela que avance o turno |
