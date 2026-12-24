# REFAC-011 — Relatório de entrega: divisão do `career_state.gd`

Status: **aguardando auditoria (FEM-CCH)** | Alvo: v0.2.0 | Data: 24/12/2026
Branch: `dev/refac-011` | Base: `main` @ `75f3831` | Executor: FEM-CCD (Claude Code)
Autorização: criador, 24/12/2026 11:41 | Trata: PEND-DEV011-02 ([DEV-011-RELATORIO](DEV-011-RELATORIO.md))

## 1. Resultado

`career_state.gd` passa de 666 para 62 linhas e fica como entrada única do estado para o resto do projeto. As regras foram movidas para arquivos por assunto, sem mudar comportamento, contratos, erros nem formato do save.

| Verificação | Início (`75f3831`) | Fim |
| --- | --- | --- |
| Arquivos de teste | 111 | 112 |
| Testes | 671, todos aprovados | 677, todos aprovados |
| Asserções | 18.602 | 19.091 |
| Erros fora de testes / avisos | 0 / 0 | 0 / 0 |

O início é o do CI da PERF-011. Nenhum teste existente foi alterado, removido ou enfraquecido. Das 489 asserções a mais, 263 são do teste novo e 226 vêm dos testes de arquitetura, que contam por arquivo.

## 2. A divisão

| Arquivo em `core/domain/career/` | Linhas | Assunto |
| --- | --- | --- |
| `career_state.gd` | 62 | Entrada única: herda a forma e delega dez funções |
| `career_state_shape.gd` (novo) | 172 | Forma normativa, constantes, fases, responsáveis por campo, estado inicial, conferência de escalares e de formas |
| `career_draft.gd` (novo) | 95 | Escolhas do rascunho |
| `career_opening.gd` (novo) | 116 | Estado de abertura e prova da criação |
| `career_current.gd` (novo) | 150 | Estado corrente contra a prova, evolução por responsável, instalações |
| `career_ledger.gd` (novo) | 105 | Livro-caixa, integral e incremental |
| `career_state_v1.gd` (novo) | 65 | Conversão do estado v1 |
| `entity_id_allocator.gd` | +8 | Recebe `entity_number`, a leitura do ID que ele aloca |

- **API mantida.** Toda constante e toda função pública de `CareerState` continua lá, com a mesma assinatura. Por isso nenhum consumidor mudou (`career_snapshot.gd`, `career_handlers.gd`, `module_registry.gd`, `calendar_module.gd` e outros).
- **Sem ciclo.** Os arquivos novos usam uns aos outros e a forma, nunca `career_state.gd`.
- **Por que herança na entrada.** Repetir cerca de vinte constantes criaria duas listas a manter iguais.
- **Nomes.** Funções que passaram a ser chamadas de outro arquivo perderam o `_`; as do livro-caixa, do rascunho e da conversão v1 perderam o prefixo que o nome do arquivo já dá.

## 3. Provas de que nada mudou

1. **Texto.** Um script desfez os prefixos e nomes novos e comparou: as 36 funções são idênticas às originais, com os comentários.
2. **Validadores contra a cópia congelada da PERF-011** (`test_refac011_t01_state_validators`, novo). Em estados reais (vazio, rascunho, equipe criada, evoluído em todos os grupos, v1), cada campo é trocado por 23 valores errados ou removido, e cada dicionário ganha uma chave a mais. Só `phase` com tipo que não é texto fica fora (§7). Código, contexto e valor têm de ser iguais. Os defeitos também são combinados dois a dois, porque o primeiro informado depende da ordem das conferências.
3. **API pública**: constantes e assinaturas comparadas com a cópia congelada, no mesmo teste.
4. **Sessão inteira contra a cópia congelada**: `test_perf011_t01_equivalence`, sem alteração, em bytes depois de cada comando.
5. **Conferência incremental** (`proves_current`): é posterior à cópia congelada. O teste exige que ela só aprove o que a validação integral da referência aprova; `test_perf011_t02` cobre o resto.

## 4. Mutações

Em cópia descartável, só sobre o teste novo. Controle: 6 de 6. As 19 são detectadas: ordem das conferências, evidência, instalações, razão, prefixo da abertura, saldo, referência, âncoras das duas expressões regulares, defaults, reconstrução, caminho do erro da prova, dia do mês, chave a mais, ação do nome v1, número de entidade, delegação trocada, constante alterada e conferência incremental permissiva.

Nas duas primeiras rodadas a troca de ordem das conferências escapou. Daí vieram os defeitos dois a dois e o caso sem responsáveis.

## 5. Desempenho

Cenários da DEV-013 §8, headless, contêiner da sessão, um processo por vez, `main` e divisão intercaladas. Meta: 1.000 ms no pior turno.

| Cenário | Pior turno, `main` | Pior turno, divisão | Turno médio, `main` → divisão |
| --- | --- | --- | --- |
| Espalhada (3 rodadas) | 140 a 225 ms | 139 a 147 ms | 28–29 → 27–28 ms |
| Dia 1 de cada mês (4) | 54 ms | 52 a 69 ms | 7 → 7 ms |
| Itens nas seções (4) | 634 a 661 ms | 578 a 633 ms | — |

Não piora: as diferenças estão dentro da variação da máquina. O snapshot final dos três cenários tem o mesmo SHA-256 nas duas versões. Com quatro processos disputando a máquina, uma rodada da suíte chegou a 820 ms no terceiro cenário, abaixo da meta.

## 6. Revisão complementar

CCGS 1.3.0: nenhum arquivo do pacote lido, porque o zip está indisponível nesta sessão (limitação registrada). Revisão própria nos eixos do CLAUDE.md:

| Eixo | Resultado |
| --- | --- |
| `code-review` | Corrigidos antes do PR: `preload` que faltava em `career_current.gd`; teste novo cego à ordem das conferências. Achado registrado, sem correção: PEND-REFAC011-01 |
| `godot-gdscript-specialist` | Tudo estático e puro, tipos explícitos mantidos, expressões regulares junto de quem as usa |
| `engine-reference/godot` | Provado na 4.7.2: constantes herdadas valem em expressões constantes de outros arquivos (`CareerState.DATE` em `BASE_OPS`) |

## 7. Pendências

| ID | Achado | Proposta |
| --- | --- | --- |
| PEND-REFAC011-01 | **Anterior a esta entrega:** `phase` de tipo que não é texto (por exemplo `1`) causa erro de script, e `CareerSession.restore` devolve `null` em vez de recusar com `INVALID_STATE`. Reproduzido com um snapshot adulterado em memória; não testei o caminho pelo slot. Não corrigido porque muda comportamento | Conferir o tipo antes de comparar, em entrega própria com teste |

A PEND-PERF011-02 ganha um consumidor: o teste novo também usa `tests/fixtures/core_dev011/` e deve sair junto com ela.
