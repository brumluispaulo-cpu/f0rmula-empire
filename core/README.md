# core/

Núcleo de domínio independente de cenas, Input, FPS, tempo de parede e armazenamento. Contratos completos em [`docs/CONTRATOS-TECNICOS.md`](../docs/CONTRATOS-TECNICOS.md).

| Pasta | Conteúdo |
| --- | --- |
| `contracts/result.gd` | Resultado uniforme e códigos estáveis (base, sem dependências) |
| `domain/catalogs/` | DEV-004: `catalog_schema.gd` (esquemas dos nove catálogos, decodificação estrutural, dinheiro em string canônica → int64), `catalog_set_validator.gd` (referências e regras do conjunto) e `catalog_content_rules.gd` (invariantes por versão de conteúdo; DEV-004-C03). Puro: sem IO nem JSON |
| `domain/values/` | `int64.gd` (aritmética verificada e texto canônico), `money.gd` (centavos e arredondamento explícito), `stable_id.gd` (IDs estáveis), `plain_data.gd` (dados simples e cópia profunda) |
| `contracts/` | `command.gd`, `query.gd`, `schema_envelope.gd` |
| `contracts/ports/` | `catalog_reader_port.gd` (DEV-004), `snapshot_store_port.gd` (DEV-008), `random_source_port.gd` |
| `application/` | `command_dispatcher.gd` (roteamento por tipo), `application_session.gd` (execução atômica de comandos e consultas sem efeitos) |

Sem regras de jogo: estado de carreira no DEV-005 e saves no DEV-008. A validação dos catálogos (DEV-004) verifica formato e coerência dos dados, sem aplicar regras econômicas.
