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
| 08/12/2026 | DEV-009 (PR da implementação) | Nenhum arquivo do pacote lido: zip CCGS indisponível nesta sessão (limitação registrada). Revisão nos eixos `security-audit` (validação estrita, arquivo desconhecido preservado, efeitos globais só no adaptador), `localize` (paridade, marcadores, sem motivo cru), `ux-review` (seleção em texto; motivo de Aplicar encurtado após captura) e `code-review`; verificador de camadas sem exceção nova | `DEV-009-RELATORIO.md` §8 |
| 08/12/2026 | DEV-009 (correções C01–C03) | Nenhum arquivo do pacote lido: zip CCGS indisponível nesta sessão (limitação registrada). Revisão `security-audit` (cópia conferida em vez de mover, nenhum destino sobrescrito, falha antes do commit sem janela) e `code-review` (resultado da tentativa atual separado da pendência; situação do arquivo relida) | `DEV-009-RELATORIO.md` §10 |
| 08/12/2026 | DEV-010 especificação (documental) | Nenhum arquivo do pacote lido: zip CCGS indisponível nesta sessão (limitação registrada). Mudança só documental: `code-review` não aplicável; revisão nos eixos `security-audit` (keystore fora do GitHub, sem contorno de rede, `run-as` só em build debug) e `perf-profile` (metas 029F medidas no aparelho, nenhuma afirmada) | `docs/entregas/DEV-010.md` §14 |
| 08/12/2026 | DEV-010 especificação, revisão 1.2 (documental) | Nenhum arquivo do pacote lido: zip CCGS indisponível nesta sessão (limitação registrada). Mudança só documental: `code-review` só como leitura dos testes que a implementação vai tocar; `security-audit` no fluxo da senha do keystore (script e Godot 4.7.2) e no alcance do aceite de licenças. Simulação descartável das alterações da §7 sobre o PR nº 43: 1 falha Godot e 5 falhas das ferramentas, motivando a §7 revista | `docs/entregas/DEV-010.md` §16 e §17 |
| 09/12/2026 | DEV-009 (correções A01–A02 da auditoria final, PR nº 59) | Nenhum arquivo do pacote lido: zip CCGS indisponível nesta sessão (limitação registrada). Revisão `code-review`, `ux-review`, `localize` e `security-audit`; reprodução no SHA auditado e 7 mutações dirigidas (6 detectadas, 1 equivalente justificada) | `DEV-009-RELATORIO.md` §11 |
| 10/12/2026 | DEV-009 (registro do parecer final AUD-DEV-009-R2, PR nº 43) | Nenhum arquivo do pacote lido: zip CCGS indisponível nesta sessão (limitação registrada). Mudança só documental: revisão documental (links, SHAs, CI e pendências conferidos contra #43, #59 e #65); `code-review` não aplicado por não haver alteração de código | `DEV-009-AUDITORIA.md` |
| 20/12/2026 | DEV-009 (conferência final, integração autorizada e registro da autorização) | Nenhum arquivo do pacote lido: zip CCGS indisponível nesta sessão (limitação registrada). Conferência do #43 contra a especificação e o AUD-DEV-009-R2, regressão local e CI no HEAD `bdae0d7`, merge `2ca301c` com CI da `main` 50633017343. Mudança só documental: revisão documental (SHAs, links e CI conferidos); `code-review` não aplicado por não haver alteração de código | `DEV-009-AUDITORIA.md` (Autorização) |
| 20/12/2026 | DEV-010 especificação, revisão 1.3 (documental) | Nenhum arquivo do pacote lido: zip CCGS indisponível nesta sessão (limitação registrada). Mudança só documental: `code-review` não aplicável; revisão nos eixos `security-audit` (senha fora do argv da busca, saídas 0/1/2, concordância do criador com a exposição transitória, `apksigner` v2+) e de verificação (orientação pelo `aapt2` na atividade principal, cadeia de hashes `--strict`). Alinhamento aos pareceres #64/#66 (I19–I22) e reconferência descartável da §7 sobre a `main` `ab49f8c`: 464/465 e 343/348 só com a simulação; 465/465 e 348/348 com as trocas da §7 | `docs/entregas/DEV-010.md` §16 e §17 |
| 20/12/2026 | DEV-010 especificação, revisão 1.4 (documental) | Nenhum arquivo do pacote lido: zip CCGS indisponível nesta sessão (limitação registrada). Mudança só documental: `code-review` não aplicável; revisão de verificação (levantamento de `min_sdk`, `F1000_MIN_SDK` e "API 29" no código e nos testes). Aplicação da D04-R (Android 13 / API 33), R-DEV010-GODOT-01 na §14 e C01/C02/§3 atualizados. Reconferência descartável da §7: 462/465 e 310/348 só com `min_sdk` 33; 465/465 e 348/348 com as trocas previstas | `docs/entregas/DEV-010.md` §7, §14, §16 e §17 |
| 20/12/2026 | DEV-010 implementação (F3, branch `dev/010-apk-v0.1.0`) | Nenhum arquivo do pacote lido: zip CCGS indisponível nesta sessão (limitação registrada). Revisão nos eixos `code-review`, `godot-gdscript-specialist` e `engine-reference/godot` (fonte: `export_plugin.cpp` do Godot 4.7.2-stable). Escopo conferido contra a §7; mensagens e texto passam a citar a D04-R (achado corrigido); 465/465, 348/348 e shellcheck 0.11.0 sem avisos em `tools/android/`. N2 e OBS-DEV010-01 registrados, não implementados | `docs/entregas/DEV-010-RELATORIO.md` §6 |
| 20/12/2026 | DEV-010 implementação, decisão D1-b (PR nº 110) | Nenhum arquivo do pacote lido: zip CCGS indisponível nesta sessão (limitação registrada). Revisão `code-review` da troca do `applicationId` para `com.motorsportempire.manager`: forma conferida contra `is_package_name_valid` do Godot 4.7.2 (§4 da especificação), nenhum resíduo fora de `docs/` (`git grep`), 465/465, 348/348 e shellcheck 0.11.0 sem avisos em `tools/android/` | `docs/entregas/DEV-010-RELATORIO.md` §7 |
| 20/12/2026 | DEV-010 F4, preparação do ambiente (C05, C06, C08) e PEND-DEV010-02 | Nenhum arquivo do pacote lido: zip CCGS indisponível nesta sessão (limitação registrada). Sem alteração de código: só `README.md` (uma linha), relatório e evidências. `code-review` não aplicável; revisão documental e eixo `security-audit` (aceite restrito à `android-sdk-license` sem `--accept-android-sdk-licenses`, nenhum keystore ou senha criados, logs sem segredo). Doctor com saída 0 sem aviso; 465/465; 366/366 com SDK real | `docs/entregas/DEV-010-RELATORIO.md` §8 |
| 21/12/2026 | DEV-010-M implementação (branch `dev/010-m-motorsport-empire`) | Nenhum arquivo do pacote lido: zip CCGS indisponível nesta sessão (limitação registrada). Revisão nos eixos `code-review`, `godot-gdscript-specialist`, `localize` e `ux-review`; teste novo `test_dev010m_brand` (presets, quatro chaves, telas reais, troca de idioma e reabertura em `user://_test_saves/`), mutação dirigida detectada (465/468) e revertida; 468/468, 366/366, shellcheck 0.11.0 e doctor 0 | `docs/entregas/DEV-010-M-RELATORIO.md` §6 |
| 21/12/2026 | DEV-010-M, parecer do #115 (mesma branch) | Nenhum arquivo do pacote lido: zip CCGS indisponível nesta sessão (limitação registrada). Revisão nos eixos `code-review`, `godot-gdscript-specialist` e `ux-review`: `has` trocado por contagem exata; teste novo de marca única e sem corte em paisagem (pt-BR e en; 960×540 grande e normal, 1280×720, 1920×1080), com um ajuste (o `textSize` gravado prevalece sobre o perfil do harness); mutação detectada e revertida; `user://` desktop antes e depois registrado em ambiente isolado, sem migração; 469/469 | `docs/entregas/DEV-010-M-RELATORIO.md` §3, §4 e §6 |
| 21/12/2026 | BUG-COR-01 + UX-COR-01 (0.1.1, branch `dev/0.1.1-bug-cor-01`) | Nenhum arquivo do pacote lido: zip CCGS indisponível nesta sessão (limitação registrada). Revisão nos eixos `code-review`, `godot-gdscript-specialist`, `engine-reference/godot` (fonte `GodotEditText.java` 4.7.2-stable), `ux-review` e `localize`: reprodução na `main` (4 falhas), três riscos corrigidos (texto antigo ao salvar, regravação após "Limpar", `data_ready` após gravar), mutação detectada e revertida; 478/478; PEND-COR-01-01 (teclado de senha no aparelho, C10) | `docs/entregas/BUG-COR-01-RELATORIO.md` §4 |
