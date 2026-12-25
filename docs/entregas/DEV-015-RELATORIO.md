# DEV-015 — Relatório de entrega: patrocínio, transmissão e reputação

Status: **aguardando auditoria (FEM-CCH)** | Alvo: v0.2.0 | Data: 24/12/2026
Branch: `dev/015-investidores-patrocinios-reputacao` | Base: `main` @ `369754b` | Executor: FEM-CCD (Claude Code)
Especificação: [DEV-015](DEV-015.md) rev. 1.2 | Catálogo: CONT-001 **rev. 1.3** (PR #147, `2b12386`, **ainda não integrado**)

## 1. Resultado

A carreira nova recebe ofertas de patrocínio, assina contratos e recebe a transmissão e as parcelas pelo `economy`. A reputação passa a décimos (snapshot v4) e o catálogo vai à 2.1.0, com os 60 patrocinadores da CONT-001. Nenhuma tela avança o tempo nem mostra as ofertas ainda.

| Verificação | Início (`main`) | Fim |
| --- | --- | --- |
| Arquivos de teste | 123 | 134 |
| Testes | 731, todos aprovados | 779, todos aprovados |
| Asserções | 19.929 | 21.251 |
| Erros fora de testes / avisos | 0 / 0 | 0 / 0 |
| Catálogo | 2.0.0: 28 catálogos, 197 registros | 2.1.0: 30 catálogos, 269 registros |

**Antes do merge:**
- **CONT-001:** integrar o #147. Esta entrega usa a tabela da rev. 1.3, então nova troca de nome exige atualizar `sponsors.json` e o golden.
- **PEND-CONT001-01:** a rev. 1.3 a encerra "com a busca de Varnelo Telecom". Não encontrei essa busca publicada no #147 e não a fiz aqui.

## 2. O que mudou

| Arquivo | Conteúdo |
| --- | --- |
| `core/domain/commercial/reputation.gd` | Décimos, faixas e aplicação de evento |
| `core/domain/commercial/commercial_slice.gd` | Recorte do catálogo, somente leitura |
| `core/domain/commercial/commercial_terms.gd` | Multiplicador, valor da oferta, proporção da temporada e cronograma |
| `core/domain/commercial/commercial_section.gd` | Forma, próximo vencimento e validação da seção |
| `core/domain/commercial/team_commercial.gd` | Regras de uma equipe, iguais para jogador e IA |
| `modules/commercial/commercial_module.gd` | Descritor: aplica as regras à equipe do jogador |
| `snapshot_migrations.gd`, `career_snapshot.gd`, `investor_access.gd`, `career_catalog.gd`, `career_overview.gd` | Reputação em décimos e migração v3 → v4 |
| `entity_id_allocator.gd`, `economy_module.gd`, `calendar_module.gd`, `production_modules.gd` | Namespaces, `REQUESTS`, `dependsOn` e ordem `commercial` → `economy` → `calendar` |
| `data/catalogs/v2/`, `catalog_schema.gd`, `catalog_content_rules.gd` | Catálogo 2.1.0 |
| Telas Início e Criar equipe, `localization/` | Reputação com uma casa e nome da faixa |

Contratos: [CONTRATOS-TECNICOS §15](../CONTRATOS-TECNICOS.md), [ESTADO-DA-CARREIRA §13](../ESTADO-DA-CARREIRA.md) e [CATALOGOS §4.3](../CATALOGOS.md).

### Arquivos fora da lista da §3

| Arquivo | Motivo |
| --- | --- |
| **`persistence/catalogs/catalog_manifest.gd`** (pasta proibida na §3) | A lista fixa de arquivos permitidos precisa conter os dois catálogos da CONT-001. Só duas entradas e o comentário. **Peço aceite expresso** |
| `sponsors.json`, `sponsor_sectors.json`, `catalog_set_validator.gd` | CONT-001: dados e referências a setor e país |
| `catalog_reader_port.gd` | Só o comentário com a contagem |
| `ui_locale.gd`, `app_text.gd`, `team_creation_text.gd` | Um formatador de décimos |
| `tools/android/tests/test_android_tools.sh` | Versão e total do catálogo |
| `tools/verify_catalog_pck.sh` (na §3, só pela versão) | O controle negativo "total" tira um patrocinador, e não um país: sem o país, a referência das marcas falhava antes da contagem |
| `README.md` e os de `core/`, `data/`, `tools/` e `tools/android/` | Contagens e pastas |

## 3. Testes existentes adaptados

Nenhum foi removido. Quatro causas, todas consequência do contrato novo.

**Versão, contagem e esquema do catálogo (2.0.0 → 2.1.0, 197 → 269, 28 → 30):** `test_dev004_t02_reading` (dois catálogos na tabela), `_c04`, `_t04`, `_t08` e `_t09`; `test_dev005_t02_init`, `_t05` e `_t07`; `test_dev006_t08`; `test_dev012_t01_t02_schema`, `_t03`, `_t08` e `_t11`; `test_dev011_t16` (origem `2.1.1` como desconhecida); `test_t11_scope_regression` (listas exatas).

**Reputação em décimos (×10):** `test_dev005_t02_init`, `_t07`; `test_dev006_t04_quote`, `_t05_confirm`; `test_dev007_t05_overview` (chave `reputationBand` e texto); `test_dev011_t09_replay`, `_t13`, `_t16`; `test_dev012_t04_golden`; `test_perf011_t02`; `test_ux_011_inv_ui`; fixture `legacy_snapshots.gd`.

**Snapshot v4 (versão futura passa a ser a 5):** `test_dev005_t07`, `test_dev006_t06`, `test_dev008_c01_c04`, `test_dev011_t15`, `_t17`; `test_refac011_t02`; cópia `core_dev011/career_snapshot.gd`.

**Terceiro módulo em produção:** `test_dev011_t02_registry`, `test_dev013_t02_section`, `test_dev013_turns`, `test_dev014_t09_saves`, `test_dev007_t04_t06` (próximo ID 21, e não 7: 14 ofertas na abertura); fixture `economy_lab.gd` (dublê silencioso do `commercial`).

Merecem conferência, porque mudaram mais do que um valor:

| Teste | Adaptação |
| --- | --- |
| `test_dev004_c03` (contagem por catálogo) | Tirar um país agora quebra antes a referência das marcas. O teste muda as marcas de país para chegar à contagem |
| `test_dev011_t17::test_sections_before_base` | Usava `commercial` como módulo desconhecido e a reputação como evolução. Passou a usar `facilities`, que continua sem módulo |
| `test_dev012_t11` | `paymentSplitBp` saiu da lista de dados dormentes. O teste agora exige que ele não esteja lá |
| `test_dev012_t04_golden` | Sem `paymentModes`; divisão ativa com a parte final dormente |
| `test_dev014_t05::test_income_before_payroll` | O cliente fictício chamava-se `commercial`; virou `sponsor` |
| `test_refac011_t02` | A equipe em v2 é criada sem módulos, como na 0.1.x: a captura atual já nasce com 14 IDs a mais |

`test_perf011_t01`, `test_perf014_t01` e `test_refac011_t01` (N2) passam sem mudança.

## 4. Decisões de implementação

A especificação não fixava estes pontos. Peço conferência:

| Ponto | Escolha | Motivo |
| --- | --- | --- |
| Numeração das parcelas | Começa em 0, a do mês da assinatura | Como nas obrigações da DEV-014 |
| Cotação da criação (`reputation`, `investorRequirements`) | Continua inteira, em décimos; a tela formata | Um só formato no domínio |
| `guaranteed_revenue` de temporada futura | Recusada, `season_out_of_range` | A virada é da Q02; zero seria um valor inventado |
| Recusar oferta já vencida | Aceito: só tira a oferta | Não tem efeito econômico |
| Marca repetida entre ofertas do save | Não recusada | A §4.1 não a lista; o aceite continua conferindo |
| `sources` das referências comerciais | Mantidos, inclusive o 029A.11 | A §4.5 não pede mudança |
| Parte final ativada no catálogo sem regra no código | Recusada na composição, `payment_split_unsupported` | Sem isso o valor seria ignorado em silêncio |
| `sponsor_name_is_investor` | Compara com os investidores, sem caixa | Equipes e fabricantes, também citados na CONT-001 §1, ainda não têm catálogo |

## 5. Aceite

| ID | Evidência |
| --- | --- |
| A01 | §1 e §3 |
| A02, A03, A06 | T05, T06 |
| A04, A05 | T01, T02 (oráculo próprio nas três categorias e nos 12 meses), T04 |
| A07 | T06: transmissão antes da folha, uma vez no ano |
| A08 | T03, T09 |
| A09, A13 | T07, com saves reais: os quatro da 0.1.x e dois gravados pelo código da DEV-014. 33 adulterações da seção, cada uma com o seu motivo |
| A09, aplicativo anterior | Um save v4 aberto pelo código real da DEV-014 (`6f9b0a2`): `snapshot_unsupported_schema_version`, escrita sobre o slot recusada, arquivo idêntico em bytes. Conferência única, fora da suíte |
| A10 | T08: bytes iguais, também salvando e reabrindo no meio; ordem dos sorteios refeita por oráculo |
| A11, A15 | T04 |
| A12 | T05 (`test_investor`), T09 |
| A14 | T10: três sequências de 60 ações |
| CONT-001 | `test_cont001_sponsors`: golden das duas tabelas e sete recusas |

## 6. Mutações

Em cópias descartáveis, sobre os testes novos. **M1 a M19 detectadas**, e mais duas variantes: M em pontos inteiros (M1) e ofertas da mesma marca não removidas (M14). A M3, a M10 e a M18 são pegas por um único teste cada.

## 7. Desempenho

Headless, contêiner da sessão, duas execuções isoladas:

| Medida | Tempo |
| --- | --- |
| Cenário da DEV-014 §4.8 com `commercial` real e sete contratos (meta 1.000 ms) | **328 e 394 ms** |
| Aceite de uma oferta | 7 e 9 ms |
| Turno de 72 h de 1/1, com a transmissão | 6 e 8 ms |

## 8. Revisão complementar

CCGS 1.3.0: nenhum arquivo do pacote lido, porque o zip está indisponível nesta sessão (limitação registrada). Revisão própria nos eixos do CLAUDE.md:

| Eixo | Resultado |
| --- | --- |
| `code-review` | Tratados antes do PR: o controle negativo "total" do PCK, que falhava por outro motivo, e os testes da cotação, que passariam a exercitar 10,0 no lugar de 100,0 pontos, com dois investidores bloqueados. Achado fora do escopo: PEND-015-03 |
| `security-audit` | Reputação adulterada num save antigo podia dar a volta no `int64` ao multiplicar por dez e virar 100. A faixa é conferida antes da conta, com teste do valor exato. Datas, tipos, IDs e totais da seção conferidos no T07 |
| `godot-gdscript-specialist` | Regras estáticas e puras; somas de dinheiro com `Int64`; `sort_custom` não é estável, então a ordem da receita prevista tem desempate explícito |
| `engine-reference/godot` | Comportamento provado na 4.7.2-stable pelos testes; nenhuma API nova do motor |
| `localize`, `ux-review` | Vírgula em português e ponto em inglês. Capturas locais do Início e do passo Investidor em 960×1300 sem corte de texto; não versionadas |

## 9. Limites e pendências

- **PEND-015-03 (nova, para decisão): a visão geral falha depois da transmissão.** `career:get_overview` só entende lançamentos da criação (TD-04). Depois do primeiro turno de uma carreira nova ela devolve `unknown_reference` em `state.finance.ledger`, e o Início não abriria. Hoje nenhuma tela avança o tempo, então o jogador não chega lá. Precisa ser resolvida antes ou junto da entrega que puser o turno na tela.
- **PEND-015-01** (temporadas 2 a 5 e renovação) e **PEND-015-02** (suspensão da §12.2B no GDD) seguem abertas, como na especificação.
- **Hora adulterada no mesmo dia:** o validador só conhece a data. Uma agenda de hoje com a hora já passada abre, e o turno recusa com `due_in_past`. É o limite aceito no N1.
- **Reputação parada em 10,0:** nenhum módulo de produção publica evento de reputação ainda.
