# core/

Núcleo de domínio independente de cenas, Input, FPS, tempo de parede e armazenamento. Contratos completos em [`docs/CONTRATOS-TECNICOS.md`](../docs/CONTRATOS-TECNICOS.md).

| Pasta | Conteúdo |
| --- | --- |
| `contracts/result.gd` | Resultado uniforme e códigos estáveis (base, sem dependências) |
| `domain/catalogs/` | DEV-004 e DEV-012: `catalog_schema.gd` (esquemas dos 28 catálogos, com versão de esquema por catálogo, decodificação estrutural, dinheiro em string canônica → int64), `catalog_set_validator.gd` (referências e regras do conjunto), `catalog_content_rules.gd` (invariantes por versão de conteúdo, versões compatíveis e origens reconhecidas; DEV-004-C03) e `catalog_rebind.gd` (reassociação de saves de versão anterior de catálogo). Puro: sem IO nem JSON |
| `domain/values/` | `exact_compare.gd` (igualdade com tipos exatos, DEV-006), `int64.gd` (aritmética verificada e texto canônico), `money.gd` (centavos e arredondamento explícito), `stable_id.gd` (IDs estáveis), `plain_data.gd` (dados simples e cópia profunda) |
| `contracts/` | `command.gd`, `query.gd`, `schema_envelope.gd`, `module_descriptor.gd` e `domain_event.gd` (DEV-011) |
| `contracts/ports/` | `catalog_reader_port.gd` (DEV-004), `snapshot_store_port.gd` (implementada no DEV-008 por `persistence/saves/local_slot_store.gd`), `random_source_port.gd`, `time_port.gd` (DEV-011) |
| `application/` | `command_dispatcher.gd` (roteamento por tipo), `application_session.gd` (execução atômica de comandos e consultas sem efeitos; validador injetado, reentrância e snapshot verificado no DEV-005), `draw_scope.gd` (sorteio com escopo, R04), `module_registry.gd` (registro imutável de módulos) e `module_transaction.gd` (comandos, eventos e consultas de módulos; DEV-011) |
| `domain/time/` | DEV-011: `sim_date.gd` (data simulada: validação, comparação e tabela de dias por mês) |
| `domain/career/` | DEV-005/006: `career_state.gd` (entrada única do estado v2 para o resto do projeto; REFAC-011), dividido em `career_state_shape.gd` (forma, fases, responsáveis), `career_draft.gd` (rascunho), `career_opening.gd` (abertura e prova da criação), `career_current.gd` (estado corrente), `career_ledger.gd` (livro-caixa) e `career_state_v1.gd` (conversão v1); `career_catalog.gd` (índice do catálogo e custos de nível 1), `career_creation.gd` (cotação e criação), `career_overview.gd` (visão geral somente leitura da equipe criada, DEV-007), `team_name_policy.gd` (nome), `color_advice.gd` (avisos de cor), `entity_id_allocator.gd` (alocação e leitura de IDs de entidades), `career_snapshot.gd` (snapshot lógico v3, aceita v1 e v2; DEV-011), `snapshot_migrations.gd` (passos v1 → v2 → v3). Puro |
| `domain/economy/` | DEV-014: `ledger_kinds.gd` (tabela fechada de tipos), `cost_cap.gd` (recorte do catálogo e margem do teto), `obligations.gd` (forma, ordem, caixa livre e validação da seção), `economy_requests.gd` (forma dos pedidos) e `team_economy.gd` (regras de uma equipe: cobrar, receber, comprometer, vencer e quitar). Puro |
| `application/career/` | DEV-005: `career_session.gd` (fachada), `career_handlers.gd` (comandos e consultas), `career_catalog_loader.gd` (leitura pela porta), `save_policy.gd` (momento seguro para salvar, DEV-008), `career_state_time_source.gd` (porta de tempo sobre o estado, DEV-011) |

O estado de carreira (DEV-005) está documentado em [`docs/ESTADO-DA-CARREIRA.md`](../docs/ESTADO-DA-CARREIRA.md). Saves ficam no DEV-008. A validação dos catálogos (DEV-004) verifica formato e coerência dos dados, sem aplicar regras econômicas.
