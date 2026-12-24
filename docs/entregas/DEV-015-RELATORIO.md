# DEV-015 — Relatório de entrega: investidores, patrocínios e reputação comercial

Status: **aguardando auditoria (FEM-CCH)** | Alvo: v0.2.0 | Data: 24/12/2026
Branch: `dev/015-comercial` | Base: `main` @ `6f31fbd` | Executor: FEM-CCD (Claude Code)
Especificação: [DEV-015](DEV-015.md) rev. 1.2 (PR #145) | Catálogo: [CONT-001](CONT-001.md) rev. 1.2 (PR #147, `6ebff1d`)

> A CONT-001 ainda está em PR aberto (#147): o link dela só funciona depois da integração, que deve vir antes da deste PR.

## 1. Resultado

O módulo `commercial` passa a ser o dono da reputação, dos patrocínios e da transmissão, e é o primeiro a pedir dinheiro ao `economy`. A carreira nova nasce com duas ofertas por espaço e a transmissão agendada. O catálogo sobe para a 2.1.0, com 12 setores e 60 patrocinadores. As telas só mudam a reputação, que ganha uma casa decimal; ainda não há tela de patrocínio.

| Verificação | Início (`6f9b0a2`, mesmo código da base) | Fim |
| --- | --- | --- |
| Arquivos de teste | 123 | 131 |
| Testes | 731, todos aprovados | 775, todos aprovados |
| Asserções | 19.929 | 21.115 |
| Erros fora de testes / avisos | 0 / 0 | 0 / 0 |
| PCK (`verify_catalog_pck.sh`) | — | aprovado nos dois presets, com os sete controles negativos |
| Ferramentas Android (parte simulada, sem `shellcheck`) | 357 de 357 | 357 de 357 |

## 2. O que mudou

| Arquivo | Conteúdo |
| --- | --- |
| `core/domain/commercial/reputation.gd` | Décimos, multiplicador, faixa, evento de reputação |
| `core/domain/commercial/sponsor_terms.gd` | Valor da oferta, proporção da temporada, divisão e cronograma |
| `core/domain/commercial/team_commercial.gd` | Regras de uma equipe, iguais para jogador e IA |
| `core/domain/commercial/commercial_section.gd`, `commercial_slice.gd` | Validação da seção; recorte do catálogo |
| `modules/commercial/commercial_module.gd` | Descritor: aplica as regras à equipe do jogador |
| `snapshot_migrations.gd`, `career_snapshot.gd` | Snapshot v4: reputação ×10 no estado e na prova |
| `career_catalog.gd`, `career_overview.gd`, `investor_access.gd`, telas e textos | Leitura e exibição em décimos, com a faixa |
| `entity_id_allocator.gd` | `sponsor_offer` e `sponsor_contract` |
| `economy_module.gd`, `calendar_module.gd`, `production_modules.gd` | Pedido `commercial.income_requested`; ordem `commercial` → `economy` → `calendar` |
| `data/catalogs/v2/`, `catalog_schema.gd`, `catalog_set_validator.gd`, `catalog_content_rules.gd` | Catálogo 2.1.0 |
| `tools/` (PCK e Android) | Versão 2.1.0, 30 catálogos, 269 registros |

Contratos: [CONTRATOS-TECNICOS §15](../CONTRATOS-TECNICOS.md), [ESTADO-DA-CARREIRA §13](../ESTADO-DA-CARREIRA.md) e [CATALOGOS §3.3 e §4.3](../CATALOGOS.md).

## 3. Desvios da especificação

| Ponto | O que foi feito | Motivo |
| --- | --- | --- |
| **`persistence/` é proibido na §3** | `catalog_manifest.gd`: duas linhas na lista de arquivos aceitos e a versão no comentário | Sem elas o leitor recusa os dois arquivos da CONT-001. Nenhuma lógica mudou. **Peço confirmação do FEM-CCH** |
| `catalog_set_validator.gd` fora da §3 | Conferência de setor, país e nome de investidor | Regras de conjunto da CONT-001 |
| `ui_locale.gd`, `app_text.gd`, `team_creation_text.gd` fora da §3 | Formatação de uma casa decimal | A §3 pede a casa decimal, e a formatação por idioma fica nesses arquivos |
| `data/README.md`, `README.md`, `tools/android/README.md` e o teste das ferramentas Android | Contagens e versão | Citavam a 2.0.0 |
| Previstos e não alterados | `career_handlers.gd`, `career_creation.gd`, `career_state_shape.gd`, `career_state_v1.gd`, `career_current.gd`, `career_opening.gd`, `career_composition.gd` | Não foi preciso |

## 4. Decisões de implementação

A especificação não fixava estes pontos. Peço conferência:

| Ponto | Escolha | Motivo |
| --- | --- | --- |
| Oferta inexistente | NOT_FOUND `unknown_offer` | A §4.5 só nomeia os motivos de INVALID_STATE |
| Aceite antes do primeiro turno | O patrocínio entra no caixa antes da transmissão | As ofertas existem desde a criação, e a transmissão só entra quando o tempo anda. A A07 vale entre os recebimentos **agendados** |
| `commercial:guaranteed_revenue` de outra temporada | INVALID_ARGUMENT `season_not_available` | As seguintes dependem da virada (Q02) |
| Conferência com o razão | Conta só recebimentos da temporada 1 do contrato | O contrato pode durar até cinco temporadas |
| `sponsorId` no save | Só a forma é conferida | Patrocinador retirado do catálogo não deve invalidar a carreira |
| Ligação evento → reputação | Tabela `REPUTATION_SOURCES`, vazia em produção | O registro recusa assinatura sem publicador; a DEV-017 acrescenta a insolvência |
| Reputação adulterada antes da migração | Recusada no passo v3 → v4, `reputation_out_of_range` | Multiplicar disfarçaria o valor ou estouraria o int64 |
| Regra da 2.0.0 em `catalog_content_rules.gd` | Substituída pela da 2.1.0 | Mesmo procedimento da DEV-012 |
| Nome de patrocinador igual ao de equipe ou fabricante | Não conferido; só investidores | Esses catálogos ainda não existem |

## 5. Testes existentes adaptados

Nenhum foi removido ou enfraquecido.

| Motivo | Arquivos |
| --- | --- |
| Reputação em décimos | `dev005_t02`, `dev005_t05`, `dev006_t04`, `dev006_t05`, `dev007_t05`, `dev011_t09`, `dev011_t13`, `dev011_t16`, `dev012_t04`, `perf011_t02`, `ux_011_inv_ui`; fixture `sample_modules.gd` |
| Snapshot v4 | `dev005_t07`, `dev006_t06`, `dev008_c01_c04`, `dev011_t07`, `dev011_t15`, `refac011_t02`; fixtures `legacy_snapshots.gd` (novo `as_v3`) e `core_dev011/career_snapshot.gd` |
| Catálogo 2.1.0, 30 arquivos, 269 registros | `dev004_c03`, `dev004_c04`, `dev004_t02`, `dev004_t04`, `dev004_t08`, `dev004_t09`, `dev006_t08`, `dev012_t01_t02`, `dev012_t03`, `dev012_t08`, `dev012_t11` |
| Módulo `commercial` registrado | `dev007_t04_t06` (IDs das ofertas deslocam o contador), `dev011_t02`, `dev011_t17`, `dev013_t02`, `dev013_turns`, `dev014_t09`, `t11_scope_regression`; fixture `economy_lab.gd` |

Mudanças que vão além de trocar um valor:

- **`dev011_t17`:** o caso "campo mudou sem responsável" usava a reputação, que agora tem dono. Passou a usar o nível de instalação, ainda sem dono.
- **`dev004_c03`:** retirar um país agora quebra também a referência dos patrocinadores. O caso antigo troca essas sedes antes, e um caso novo confere `reference_not_found`.
- **`refac011_t02`:** a equipe em v2 agora vem de uma sessão sem módulos, como na 0.1.x; com o `commercial`, a carreira já nasce com ofertas, que uma v2 nunca teve.
- **`tools/verify_catalog_pck.sh`:** o controle negativo de contagem retira um país. Troca antes a sede dos patrocinadores dele, para continuar falhando só pela contagem.
- **`tools/android/tests/test_android_tools.sh`:** versão e contagens (29 → 31 arquivos).
- **`dev012_t11`:** `paymentSplitBp` saiu da lista de dormentes, porque ficou ativo.
- **`dev011_t07` e `dev011_t15`:** cobrem também a v3; três funções foram renomeadas para não citar a versão antiga, como em `dev004_t02`.
- **`economy_lab.gd`:** acrescenta um `commercial` vazio quando o teste não traz um, porque o `economy` passou a depender dele.

`test_perf011_t01`, `test_perf014_t01` e `test_refac011_t01`, citados na §3, passam sem alteração própria.

## 6. Aceite

| ID | Evidência |
| --- | --- |
| A01 | §1 e §5 |
| A02, A03 | T05 |
| A04, A05 | T01, T02 (Bronze, Silver e Gold; todos os meses de assinatura) |
| A06, A07 | T06: ano inteiro com vários contratos, salvando e reabrindo, folha sintética no mesmo instante |
| A08 | T03, T09 |
| A09, A13 | T07, pela API de slots; 37 adulterações da seção e duas da reputação |
| A10, A14 | T08, T10 |
| A11, A15 | T04 |
| A12 | T05, T07; nenhum comando aplica acerto, multa, bônus ou parte final |

CONT-001: `test_cont001_sponsors.gd` e uma comparação por script dos 12 setores e 60 patrocinadores com as tabelas do documento, sem divergência.

## 7. Mutações

Em cópias descartáveis, sobre os testes novos sem o T11. Controle: 41 de 41. **M1 a M19 detectadas**, e mais 17, entre elas marca e espaço repetidos no save, ofertas da marca que ficam, parcela atrasada no save, dormente entre os candidatos e receita garantida com a parte final.

Na primeira rodada, duas das adicionais sobreviveram, e cada uma ganhou um teste:

- recebimento de outra temporada contado na conferência com o razão;
- consulta mostrando oferta vencida entre as fases `income` e `notice` do dia 1.

## 8. Desempenho

Headless, contêiner da sessão, com a suíte rodando em paralelo; sem meta própria (§4.10). Isolado, o último turno levou 14,3 ms:

| Medida | Tempo |
| --- | --- |
| Aceite | 6,9 ms |
| Turno de 1/1, com transmissão | 6,1 ms |
| Turno de 1/2, com 7 contratos | 22,6 ms |

A meta da DEV-014 (1.000 ms) continua conferida pelo teste dela.

## 9. Revisão complementar

CCGS 1.3.0: nenhum arquivo do pacote lido, porque o zip está indisponível nesta sessão (limitação registrada). Revisão própria nos eixos do CLAUDE.md:

| Eixo | Resultado |
| --- | --- |
| `code-review` | Tela importava `core/domain` para formatar a reputação: a conta foi para `ui_locale.gd`. Dois testes acrescentados pelas mutações (§7). A rodada final achou quatro contagens ou preparos antigos em testes e ferramentas, corrigidos (§5) |
| `security-audit` | Save adulterado: tipos exatos, ordem dos IDs, soma com o razão ao centavo, int64 nas somas, reputação conferida antes da conversão |
| `localize`, `ux-review` | Uma casa decimal com o separador do idioma e nome da faixa em pt-BR e en; só os textos já existentes mudaram |
| `godot-gdscript-specialist` | Regras estáticas e puras; o recorte do catálogo é somente leitura |
| `engine-reference/godot` | Nenhuma API nova do motor |

## 10. Limites e pendências

- **PEND-015-03 (nova): a tela Início falha depois do primeiro recebimento.** `career:get_overview` só entende lançamentos de investidor e de instalação. Depois do primeiro turno, a transmissão referencia a equipe, e a consulta devolve INVALID_STATE `unknown_reference` em `state.finance.ledger` (reproduzido com os módulos de produção). Hoje o jogador não chega lá, porque nenhuma tela avança o tempo nem aceita oferta. A correção fica fora da §3 e **precisa vir antes da primeira tela que avance o turno ou aceite patrocínio**.
- **PEND-CONT001-01 (com o criador):** o catálogo segue a rev. 1.2, com 15 nomes e IDs trocados em relação à 1.0. A busca desses 15 (#147) não achou empresa conhecida; Zentrova Telecom teve coincidência fraca, no mesmo setor, e a decisão de trocá-la é do criador. Trocas posteriores mudam **só o nome**: o ID fica, para não afetar saves nem a ordem dos sorteios.
- **PEND-015-01** (temporadas 2 a 5) e **PEND-015-02** (suspensão da §12.2B no GDD) seguem como na especificação.
- O validador da seção só conhece a data, não a hora: mesmo limite aceito na DEV-014.
