# P1-2 — Falta de espaço em disco na CI: diagnóstico e correção

Revisão 1.0 | 20/12/2026 | Executor: Claude Code (FEM-CCD) | Origem: recomendação P1-2 do Codex no PR nº 107 ([parecer](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/107#issuecomment-7893171589)), aprovada pelo criador em 20/12/2026 ([registro](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/107#issuecomment-7895928815)). Autorização de execução: criador, 20/12/2026 (FEM-CCD).

Não altera testes, regras, scripts de ferramenta, presets nem código do jogo. Muda só `.github/workflows/smoke.yml`.

## 1. Sintoma

O job `smoke` falha nas branches de experimento #102, #105 e #107. Na `main` e nos PRs de produto, o mesmo job passa. Nas três branches, a falha é igual:

| PR | Execução (job) | Anotação do GitHub |
| --- | --- | --- |
| #102 (SIM-ECO-005, `807ca3a`) | job 156298773605 | `System.IO.IOException: No space left on device : '/home/runner/actions-runner/cached/2.338.2/_diag/Worker_…log'` |
| #105 (SIM-ECO-006, `2a7c4e0`) | job 156319272632 | idem |
| #107 (SIM-ECO-007, `8c131c7` e anteriores, 7 execuções) | p. ex. [50668512520](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/actions/runs/50668512520), job 156346990702 | idem |

Nas três, os passos `checkout` e `Baixar e verificar Godot` terminam com sucesso. O passo `tools/run_tests.sh` fica `in_progress` até o runner morrer. Os logs do passo não foram gravados (a API devolve `BlobNotFound`), porque o próprio runner já não conseguia escrever no disco. Por isso os pareceres anteriores registraram "logs indisponíveis".

O HEAD atual do #107 (`3fadeb8`) não tem execução de CI: a mensagem do commit traz `[skip ci]`.

## 2. Causa

As branches de experimento versionam os dados brutos em `tests/experiments/`. A `main` não tem essa pasta.

| Árvore | Tamanho dos blobs (`git ls-tree -r -l`) | Arquivos |
| --- | --- | --- |
| `main` | 7,4 MB | 592 |
| #102 `807ca3a` | 4,05 GB | — |
| #105 `2a7c4e0` | 4,51 GB | — |
| #107 `3fadeb8` | 4,99 GB (`sim_eco_004` 3,0 GB, `sim_eco_005` 1,04 GB, `sim_eco_007` 0,48 GB, `sim_eco_006` 0,46 GB) | 3.109 |

O gasto de disco no runner se acumula em três etapas:
1. **Checkout** (`actions/checkout@v4`, `fetch-depth: 1`): o pack do commit e a árvore de trabalho. Os `.csv.zst` já são comprimidos, então cada um ocupa perto do tamanho da árvore, cerca de 5 GB. Total: ~10 GB.
2. **`tools/verify_catalog_pck.sh`** (etapa 5 do `run_tests.sh`): a função `prepare()` copia o projeto inteiro com `tar`, excluindo só `.git`, `.godot` e `build`. Faz isso duas vezes, uma para os presets e outra para o controle negativo, e as duas cópias ficam no disco até o fim do script.
3. **Pico medido localmente** no HEAD do #107 com checkout completo: **+9.530 MB só durante o `run_tests.sh`**, somados aos ~10 GB do checkout ([reprodução](evidencias/P1-2/reproducao-107.log)).

O total passa de 19 GB. **O espaço livre medido no runner `ubuntu-24.04` é de 16 GB**: `/dev/mapper/cow-root 72G 57G 16G 79% /`, pelo passo de diagnóstico deste PR na execução [50692764845](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/actions/runs/50692764845), com o checkout esparso ocupando 15 MB. Com ~10 GB de checkout, a primeira cópia do `prepare()` já deixa menos de 1 GB livre, e a segunda esgota o disco. Isso explica a falha dentro do `run_tests.sh`, depois do checkout bem-sucedido.

**Os dados não contribuem para nenhum resultado da CI:**
- cada pasta `tests/experiments/sim_eco_*` tem `.gdignore`, então o Godot não as importa;
- `tests/run_tests.gd` só descobre testes em `res://tests/unit` e `res://tests/integration` (`SUITE_DIRS`);
- os presets excluem `tests/*` do PCK (`exclude_filter`).

## 3. Correção (este PR)

Em `.github/workflows/smoke.yml`:
- **Checkout esparso** sem cone, com `/*` e `!/tests/experiments/`. O `actions/checkout@v4` aplica `filter: blob:none` sempre que há `sparse-checkout` (`src/git-source-provider.ts`, linhas 166–170), então os blobs dos experimentos não são baixados nem entram na árvore. Por consequência, também não entram nas cópias do `verify_catalog_pck.sh`.
- **Passo de diagnóstico** `df -h / "$RUNNER_TEMP"` e `du -sh "$GITHUB_WORKSPACE"`, para registrar o espaço do runner em cada execução. É a medição pedida pela P1-2.

Não muda nada no conteúdo testado: a `main` não tem `tests/experiments/`, e nas branches de experimento a suíte não lê essa pasta.

Os workflows de `pull_request` rodam o arquivo do merge do PR com a `main`. Depois deste merge, uma nova execução de #102, #105 e #107 (novo commit sem `[skip ci]`, ou re-run) já usa o checkout esparso, sem mudança nessas branches.

## 4. Prova (A/B no HEAD do #107)

Reprodução local, com o Godot 4.7.2-stable oficial, no mesmo SHA `3fadeb8` ([log](evidencias/P1-2/reproducao-107.log)):

| | A · esparso (como o novo `smoke.yml`) | B · completo (como hoje) |
| --- | --- | --- |
| Disco do checkout | `.git` 4,9 MB + árvore 7,7 MB | blobs de 4,99 GB + árvore de 4,7 GB |
| Pico adicional no `run_tests.sh` | desprezível | +9.530 MB |
| `run_tests.sh` | saída 0; smoke OK; **424/424**, 8.551 asserções; catálogos; PCK e controle negativo | saída 0; smoke OK; **424/424**, 8.551 asserções; catálogos; PCK e controle negativo |
| Comparação | Linhas `[tests] PASS/FAIL` e resultados de smoke, catálogos e PCK **idênticos** (diff vazio) | |

A branch do #107 é anterior à DEV-009 final, por isso tem 424 testes e não 465.

A CI deste PR prova a mudança no runner real com a `main`: 465/465, 10.132 asserções, checkout esparso aplicado (`fetch --filter=blob:none --depth=1`, árvore de 15 MB), disco livre de 16 GB. A prova no runner sobre uma branch de experimento só sai na próxima execução de #102, #105 ou #107 depois do merge.

## 5. Propostas não aplicadas (decisão do criador)

| ID | Proposta | Por que não entrou aqui |
| --- | --- | --- |
| P1-2-a | No `verify_catalog_pck.sh`, excluir `./tests/experiments` (ou toda pasta com `.gdignore`) da cópia do `prepare()`. Assim a execução **local** do `run_tests.sh` numa branch de experimento não pede +9,5 GB | Muda script de ferramenta da suíte. A instrução foi não alterar testes, e a CI já fica resolvida pela §3 |
| P1-2-b | Tirar os dados brutos (GB) do Git: artefato de release, armazenamento externo com hash registrado, ou Git LFS. Manter no repositório só código, hashes (`SHA256SUMS`) e resumos | Muda a política de experimentos (Codex, #102/#105/#107). O Git guarda esses blobs para sempre, mesmo sem merge: cada clone completo do repositório já pesa vários GB |
| P1-2-c | Não usar `[skip ci]` em commits cujo HEAD seja citado como evidência | Prática de coordenação; não é mudança de CI |

## 6. Limites

- O espaço livre do runner (16 GB) foi medido numa única execução, sobre a `main`. Pode variar com a imagem, e o passo novo continua registrando a cada execução.
- A reprodução foi local (ext4, 56 GB livres), não no runner. Ela mede o consumo, não o limite.
- Não foi aberta nenhuma execução nas branches de experimento: os commits são de outro agente e sem autorização.
