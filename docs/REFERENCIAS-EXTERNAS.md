# Referências técnicas externas

Revisão 1.0 | 06/12/2026 | Decisão do criador após avaliação técnica do ChatGPT.

**Este documento não é normativo.** As fontes normativas do Fórmula 1000 continuam sendo:

- `GDD-MESTRE.md`
- `GDD-CONSOLIDADO.md`
- `REGISTRO-DE-DECISOES.md`
- `ARQUITETURA-TECNICA.md`
- `PLANO-DE-DESENVOLVIMENTO.md`
- as especificações em `docs/entregas/`

Uma referência externa nunca cria, altera ou interpreta regra de jogo, parâmetro, arquitetura ou fluxo.

## REF-001 — Claude Code Game Studios 1.3.0

**Decisão**: aprovada a **opção B, adoção seletiva como referência complementar**, com as ressalvas do parecer técnico do executor. As opções de instalação parcial (C) e total (D) foram rejeitadas.

### Identificação

| Campo | Valor |
| --- | --- |
| Projeto | Claude Code Game Studios (Donchitos) |
| Origem | https://github.com/Donchitos/Claude-Code-Game-Studios |
| Versão fixada | 1.3.0 (CHANGELOG: 2026-11-09) |
| Arquivo recebido | `Claude-Code-Game-Studios-1.3.0.zip` (3.016.372 bytes, 794 arquivos), fornecido pelo criador em 06/12/2026 |
| SHA-256 | `4e948fecedb11816dfa43b28b09730d2c9ab173c120dd510000de293faaadfd9` |
| SHA-512 | `9c051ac12c334c692dc9b32b47f40bc51a6801921129f9ab094ed8c4c79c00f3c8b54462bbaa1f33c51740ab3fdfc8330497270cc9fd15693c694a09501aa3cf` |
| Licença | MIT (Copyright (c) 2026 Donchitos) |

### Recursos autorizados

| Recurso | Caminho no pacote | Uso previsto |
| --- | --- | --- |
| `code-review` | `.claude/skills/code-review/SKILL.md` | Revisão complementar antes da auditoria |
| `tech-debt` | `.claude/skills/tech-debt/SKILL.md` | Levantamento de dívida técnica ao fim das releases |
| `perf-profile` | `.claude/skills/perf-profile/SKILL.md` | Metas do 029F (DEV-010, releases) |
| `security-audit` | `.claude/skills/security-audit/SKILL.md` | Saves e validação de entrada (DEV-008) |
| `localize` | `.claude/skills/localize/SKILL.md` | Traduções pt-BR e en (DEV-009) |
| `ux-review` | `.claude/skills/ux-review/SKILL.md` | Telas e componentes (DEV-003, DEV-007) |
| `godot-gdscript-specialist` | `.claude/agents/godot-gdscript-specialist.md` | Boas práticas de GDScript tipado |
| `engine-reference/godot` | `docs/engine-reference/godot/` | Mudanças e APIs da 4.7; subordinada à documentação oficial |

O executor pode consultar esses recursos por conta própria durante as entregas, conforme a pertinência.

### Condições obrigatórias

1. Não instalar o framework no repositório, nem completo nem parcialmente.
2. Não executar hooks, scripts auxiliares ou automações do framework sem autorização específica.
3. Preservar integralmente o GDD, a arquitetura, os parâmetros e o fluxo de desenvolvimento aprovados (032A.26).
4. Não criar fontes normativas paralelas.
5. Versão de referência fixada em 1.3.0, com origem e hash registrados acima. Usar outra versão exige novo registro.
6. Os relatórios de entrega informam os recursos usados, os achados e as recomendações aplicadas.
7. Recomendações técnicas precisam se apoiar em testes e evidências verificáveis.
8. O uso não substitui a auditoria independente do ChatGPT.
9. O uso não amplia o escopo das entregas sem autorização.
10. Em caso de divergência técnica, a documentação oficial do Godot prevalece.

### Ressalvas do parecer

- O resultado entra como "Revisão complementar" no relatório da entrega ou em comentário no PR.
- Achados fora do escopo da entrega viram pendência para decisão; o executor não os corrige por conta própria.
- A referência de motor do pacote declara corte de conhecimento em maio de 2025. Ela vale como apoio e não substitui a documentação oficial do Godot 4.7.

### Registro de uso

| Data | Entrega | Recurso | Resultado | Onde |
| --- | --- | --- | --- | --- |
| 06/12/2026 | DEV-002 (PR nº 3) | `code-review`, `godot-gdscript-specialist`, `engine-reference/godot` | C01–C05 confirmadas por reprodução; observações novas R01–R07 registradas e **não aplicadas** | Comentário da revisão complementar no PR nº 3; `DEV-002-RELATORIO.md` §13.5 |
| 06–07/12/2026 | DEV-003 (PR nº 6) | `ux-review`, `code-review`, `godot-gdscript-specialist`, `engine-reference/godot` | Diálogo sem foco preso encontrado e corrigido com teste; opacidade literal convertida em token; recomendações R-DEV003-01 a 04 registradas e **não aplicadas**; nas correções C01–C04, consulta de `ScrollContainer` confirmada no binário 4.7.2 | `DEV-003-RELATORIO.md` §6 e §14.8 |
| 07/12/2026 | DEV-004 (PR da implementação) | `code-review`, `security-audit`, `godot-gdscript-specialist`, `engine-reference/godot` | Aplicados dentro do escopo: ID malformado deixou de ser copiado para o diagnóstico (teste novo); leitura e verificação de tamanho de todos os arquivos antes de decodificar; `open_with_source` dividido em fases. APIs de `FileAccess` e `load_resource_pack` conferidas na referência oficial 4.7.2. Recomendações R-DEV004-01 a 05 registradas e **não aplicadas** | `DEV-004-RELATORIO.md` §12 |
| 07/12/2026 | DEV-004 correções C01–C04 (PR nº 9) | `code-review`, `security-audit`, `godot-gdscript-specialist`, `engine-reference/godot` | Sucesso falso da checagem do PCK por erro de execução encontrado por mutação e corrigido (marcador de conclusão, guarda `SCRIPT ERROR`, `timeout`); ausência no PCK com controle positivo; colisão String × StringName verificada no binário 4.7.2. R-DEV004-06 e 07 registradas e **não aplicadas** | `DEV-004-RELATORIO.md` §15.8 |
| 07/12/2026 | DEV-005 (PR da implementação) | `code-review`, `security-audit`, `godot-gdscript-specialist`, `engine-reference/godot`, `perf-profile` | `perf-profile` orientou o protocolo do benchmark R01. `code-review` (fase 4): três funções acima de 40 linhas refatoradas sem mudança de comportamento. Tipagem dos manipuladores. Comportamento de `Callable.call`/`bind` e da colisão String × StringName verificado no binário 4.7.2. `security-audit`: R-DEV005-01 e 02 (LOW) registradas e **não aplicadas**. SHA-256 do zip não reconferido (zip indisponível na sessão) | `DEV-005-RELATORIO.md` §8 |
| 07/12/2026 | DEV-005 correções C01–C03 (PR nº 14) | `code-review`, `security-audit`, `godot-gdscript-specialist`, `engine-reference/godot` | `run_stage.sh` dividido para respeitar o limite de 40 linhas; faixa do RNG e restauração mentirosa cobertas na fronteira; passagem do `OS.execute` com captura por um shell externo verificada no binário 4.7.2 (a referência do pacote não cobre). Sem recomendações novas aplicadas além do parecer. SHA-256 do zip não reconferido | `DEV-005-RELATORIO.md` §13.8 |
| 07/12/2026 | TEC-001 (PR da infraestrutura Android) | `security-audit`, `code-review`, `engine-reference/godot` (`godot-gdscript-specialist` não aplicável: nenhum GDScript criado ou alterado) | Aplicados dentro do escopo: conferência da distribuição do Gradle e do `gradle-wrapper.jar` contra checksums oficiais (o template não fixa `distributionSha256Sum`), verificação de páginas de 16 KB (item do 4.5+ na referência de motor), segredos e keystore só fora do repositório; propostas TEC-001-PROP-01 a 05 **não aplicadas** (fora do escopo); divergência entre a página oficial 4.7 (build-tools 35) e o template 4.7.2 (36.1.0) registrada | `docs/tech/TEC-001-RELATORIO.md` §9 e §10 |
| 07/12/2026 | TEC-001 rodada 2 (correções C01–C03 do parecer do PR nº 15) | `security-audit`, `code-review`, `engine-reference/godot` (`godot-gdscript-specialist` não aplicável) | Aplicados: conferência das cópias privadas antes da execução (TOCTOU), recusa de init scripts no `GRADLE_USER_HOME`, redação das opções da JVM nos logs, anonimização do serial, correção de `exit` em bloco `{ }` e de publicação de falha sobre saída criada durante a execução; PROP-05 implementada só no fluxo isolado; conferência do cache de dependências registrada como TEC-001-PROP-06 (não aplicada) | `docs/tech/TEC-001-RELATORIO.md` §14.7 |
| 07/12/2026 | TEC-001 rodada 3 (resíduos do segundo parecer do PR nº 15) | `code-review`, `security-audit` (`engine-reference/godot` e `godot-gdscript-specialist` não aplicáveis) | Aplicados só aos trechos alterados: Godot executado apenas como cópia conferida no diagnóstico e no verificador; redação dos logs antes de exibir, com falha fechada; invalidação da saída quando o `SHA256SUMS` não confere depois de publicar; hipóteses de ambiente confiável e de ausência de `fsync` registradas | `docs/tech/TEC-001-RELATORIO.md` §15 |
| 07/12/2026 | DEV-006 (PR da implementação) | `code-review`, `security-audit`, `ux-review`, `godot-gdscript-specialist`, `engine-reference/godot` | `ux-review`: seleção indicada só por cor nos botões de escolha; corrigido com a marca textual "✓". `code-review`: `quote` acima de 40 linhas dividida. `security-audit`: política de nome contra bidi e formatos invisíveis (R-DEV005-01) e reconstrução exata do estado criado contra falsificação. Engine: o nome de método `_set` numa fixture sobrescrevia `Object._set` (travamento); renomeado. SHA-256 do zip não reconferido | `DEV-006-RELATORIO.md` §8 |
| 07/12/2026 | DEV-006 correções C01–C03 (PR nº 19) | `security-audit`, `code-review`, `ux-review`, `godot-gdscript-specialist`, `engine-reference/godot` | `security-audit`: política de nome ampliada (ignoráveis, conteúdo visível, contexto de modificadores) com limites declarados; diagnósticos sem chave bruta. `code-review`: `.value` sem `is_ok` na tela e sucesso emitido sem leitura confirmada, corrigidos com testes de sessão instável. `ux-review`: falha de atualização com motivo textual e "Tentar novamente". Engine, verificado no binário 4.7.2: surrogates isolados não existem em `String` (viram U+FFFD); `\U` com 6 dígitos funciona em literais. SHA-256 do zip não reconferido | `DEV-006-RELATORIO.md` §12.6 |
| 07/12/2026 | DEV-006 resíduo de C03 (PR nº 19, rodada 2) | `code-review`, `ux-review` | Guardas de navegação, edição, limpeza e confirmação durante falha de atualização confirmadas por mutação (MR1–MR4); guarda redundante em `_render` removida (mutante equivalente). SHA-256 do zip não reconferido | `DEV-006-RELATORIO.md` §13 |
| 07/12/2026 | DEV-007 (PR da implementação) | Nenhum arquivo do pacote lido: o zip CCGS 1.3.0 não estava disponível nesta sessão efêmera (limitação registrada, conforme o CLAUDE.md). Revisão complementar feita pelo executor nos eixos de `code-review`, `ux-review`, `security-audit` e `godot-gdscript-specialist`; engine verificada no binário 4.7.2 (causa do TEC-002-P05 reproduzida) | Ver `DEV-007-RELATORIO.md` §9 |
| 08/12/2026 | DEV-007 correções C01–C03 (PR nº 30) | Nenhum arquivo do pacote lido (zip indisponível nesta sessão). Revisão nos eixos `code-review` e `ux-review`; guardas de fase, identidade e vínculo do diálogo confirmados por mutação (MC1–MC6) | `DEV-007-RELATORIO.md` §13 |
| 08/12/2026 | DEV-007 resíduo C04 (PR nº 30, rodada 2) | Nenhum arquivo do pacote lido (zip indisponível). Revisão nos eixos `code-review` e `ux-review`; recusa de transição tratada e retry só de navegação confirmados por mutação (MD1–MD3) | `DEV-007-RELATORIO.md` §14 |
| 08/12/2026 | TEC-003 (validador de recursos gráficos) | `code-review`, `security-audit` (`godot-gdscript-specialist` e `engine-reference/godot` não aplicáveis: Python fora do Godot) | R01 (nomes com controle ou não ASCII chegando crus ao terminal) corrigido, com teste e mutação; R02 (métodos longos) registrado e **não aplicado**; R03 (pontos de injeção públicos) mantido de propósito | `TEC-003-RELATORIO.md` §3 |
| 08/12/2026 | TEC-003 rodada 1 (C01–C03, PR nº 33) | `code-review`, `security-audit` | C01: `checar_caminho` na varredura e na abertura, `fullmatch`, raiz escapada, limite TOCTOU documentado. C02: ordem, unicidade e comprimento dos metadados PNG. C03: CSS restrito a subconjunto simples, `xml:base` e referências não `#id` recusados. 20 mutações dirigidas detectadas | `TEC-003-RELATORIO.md` §6 |
| 08/12/2026 | DEV-008 (PR da implementação) | Nenhum arquivo do pacote lido: zip CCGS indisponível nesta sessão (limitação registrada). Revisão nos eixos `security-audit` (formato, limites antes de alocar, hash, caminhos fixos, sem eco de conteúdo), `code-review` e `ux-review`; engine verificada no binário 4.7.2 (rename sobre destino, `decompress_dynamic` com limite, `store_buffer` → bool) | `DEV-008-RELATORIO.md` §8 |
| 08/12/2026 | DEV-008 (correções C01–C04) | Nenhum arquivo do pacote lido: zip CCGS indisponível nesta sessão (limitação registrada). Revisão `security-audit` (cópias incompatíveis/desconhecidas nunca sobrescritas, ordem incerta explícita, limites simétricos, retenção só de metadados) e `code-review`; `decompress_dynamic` com bytes extras reproduzido em laço infinito no 4.7.2 e substituído | `DEV-008-RELATORIO.md` §12 |
| 08/12/2026 | DEV-008 (correções C05–C06) | Nenhum arquivo do pacote lido: zip CCGS indisponível nesta sessão (limitação registrada). Revisão `security-audit` (DTO sem sessões retidas, falha entre varredura e releitura explícita, incerteza de commit persistente até prova) e `code-review`; verificador de camadas aplicado | `DEV-008-RELATORIO.md` §13 |
| 12/12/2026 | SIM-ECO-004-TESTES (FEM-CCD, branch `exp/sim-eco-004-ccd-testes`) | Nenhum arquivo do pacote lido: zip CCGS indisponível nesta sessão (ausente no container e não localizado no Drive; limitação registrada). Revisão pelo executor nos eixos de `code-review` (`godot-gdscript-specialist` e `engine-reference/godot` não aplicáveis: suíte Python, sem GDScript) | R-CCD-01 a 03 aplicados (API privada do pytest, código morto, mutação de entrada); R-CCD-04 e 05 registrados e **não aplicados**; suíte validada com 72/72 mutantes detectados num dublê fora do repositório | `tests/experiments/sim_eco_004_contract/RELATORIO.md` §4–§5 |
| 12/12/2026 | SIM-ECO-004-TESTES, atualização para a especificação rev. 1.1 (PR nº 99) | Nenhum arquivo do pacote lido: zip CCGS indisponível nesta sessão (limitação registrada). Revisão pelo executor nos eixos de `code-review`, só nos trechos alterados | Teto do túnel removido do oráculo e testes (D25); caso novo com r base errado encontrado pelo dublê e corrigido; 72/72 mutantes detectados | `tests/experiments/sim_eco_004_contract/RELATORIO.md` §7 |
| 12/12/2026 | SIM-ECO-004-TESTES, atualização para a especificação rev. 1.2 (PR nº 99) | Nenhum arquivo do pacote lido: zip CCGS indisponível nesta sessão (limitação registrada). Revisão pelo executor nos eixos de `code-review`, só nos trechos alterados | Fronteiras de L/U/B/W, saturação do §0, D17 limitada a 100% e regulamento testados; erro próprio (importação fora da lista) e conflito com a A-04 corrigidos antes do commit; 78/78 mutantes detectados; 2 achados de saturação reportados (P-CCD-08) | `tests/experiments/sim_eco_004_contract/RELATORIO.md` §8 |
| 12/12/2026 | SIM-ECO-004-TESTES, atualização para a especificação rev. 1.3 (PR nº 99) | Nenhum arquivo do pacote lido: zip CCGS indisponível nesta sessão (limitação registrada). Revisão pelo executor nos eixos de `code-review`, só nos trechos alterados | Contrato §7 da rev. 1.3 e enumerações da L15 testados; gerador de obrigações que alocava 793 MB corrigido (30 MB); 89/89 mutantes detectados; A-12 e A-13 registradas | `tests/experiments/sim_eco_004_contract/RELATORIO.md` §9 |
| 12/12/2026 | SIM-ECO-004-TESTES, atualização para a especificação rev. 1.4 (PR nº 99) | Nenhum arquivo do pacote lido: zip CCGS indisponível nesta sessão (limitação registrada). Revisão pelo executor nos eixos de `code-review`, só nos trechos alterados | 8 funções do §12 e tabela 12.1 testadas; XFAIL de D08/D14/D18/D19 convertidos; comentário falso sobre float em `market_top_up` encontrado por mutante e corrigido | `tests/experiments/sim_eco_004_contract/RELATORIO.md` §10 |
