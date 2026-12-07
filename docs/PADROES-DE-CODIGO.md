# Padrões de código

Revisão 1.0 | 06/12/2026 | Origem: DEV-002 §7. Complementa [CONTRATOS-TECNICOS.md](CONTRATOS-TECNICOS.md).

## Linguagem e motor
- Godot 4.7.2-stable, GDScript e Compatibility. Nenhum addon nem dependência externa.
- APIs públicas sempre tipadas: parâmetros e retorno. Use `Variant` só em fronteiras que validam o tipo recebido, como `from_cents(v: Variant)`.
- Não há `class_name`, a menos que seja necessário para o editor. Dependências entram por `const X := preload("res://...")`. Isso evita nomes globais e deixa as dependências explícitas e verificáveis.
- Não há autoload global mutável, service locator, barramento universal nem ECS.

## Nomes
| Elemento | Convenção | Exemplo |
| --- | --- | --- |
| Arquivos e pastas | snake_case | `logical_clock.gd` |
| Funções, variáveis, parâmetros | snake_case | `next_int`, `confirmed_sequence` |
| Classes (preload), cenas e nós | PascalCase | `const LogicalClock := preload(...)`, `StatusLabel` |
| Constantes e códigos estáveis | UPPER_SNAKE_CASE | `TICK_MS`, `INVALID_ARGUMENT` |
| Membros privados | prefixo `_` | `_state` |
| Tipos de comando/consulta | StableId com namespace | `fixture.increment` |

## Estrutura e responsabilidades
- Cada arquivo tem uma responsabilidade e funções pequenas. Composição e injeção são explícitas: o domínio recebe portas e nunca cria adaptadores.
- Núcleo e simulação são puros. Não usam `Node`/cenas, entrada, `Time`/`OS`/`Engine`, FPS, IO, rede, renderização, threads nem aleatoriedade global. Isso é verificado pelo T02.
- Erros esperados devolvem `Result` com código estável, sem crash. Erros de programação não são ocultados.
- Operações que podem falhar não alteram nada antes de validar tudo (validar, depois confirmar).
- Estado e DTOs são dados simples, copiados nas fronteiras. Nenhuma referência mutável interna vaza.

## Números e regras
- Dinheiro é int64 em centavos, com aritmética verificada. Arredondamento só com política explícita. Nunca float para dinheiro ou quantidades discretas.
- Nenhum número mágico de regra aprovada. Quando parâmetros forem implementados (029F.24), ficam centralizados em tabela configurável e identificados pela decisão do GDD (ex.: `# 029E.2.03`).
- Ajustes de regra esportiva ou econômica exigem aprovação do criador. O executor não os decide.

## Texto e tradução
- Códigos técnicos (`code`, `reason`) não são traduções. Mensagens ao jogador usarão `message_key`, com traduções separadas no DEV-009.

## Comentários
- Comentários explicam invariantes, contratos e decisões (com a referência do GDD quando houver). Não repetem o código.

## Testes
- Todo comportamento novo tem teste em `tests/unit` (unidade) ou `tests/integration` (fluxo). Fixtures e fakes ficam só em `tests/fixtures`, claramente identificados, e nunca são referenciados pelo runtime.
- Arquivo `test_*.gd` estende `RefCounted`. Métodos `test_*(t)` usam o contexto de asserções (`tests/support/test_context.gd`). Um teste sem asserções conta como falha. Um erro de execução do GDScript ou um `push_error` durante o teste também reprova: o runner captura esses erros via `Logger` (DEV-002-C04).
- Validação de texto por expressão regular usa âncoras absolutas `\A … \z`, nunca `$` (DEV-002-C03).
- Executar com `tools/run_tests.sh`. O CI executa o mesmo script. Teste não executado se registra como não executado.

## Repositório
- Uma branch por entrega e PR revisado, seguindo [PROCEDIMENTO-PROTECAO-MAIN.md](PROCEDIMENTO-PROTECAO-MAIN.md).
- Não versionar cache (`.godot/`), SDK, APK, credenciais nem saídas de teste.
- A pasta `docs/` contém `.gdignore`: o Godot não importa documentação e evidências.
