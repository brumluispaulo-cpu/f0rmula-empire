# DECISOES-VIGENTES — ORG-001
Revisão 1.2 | 10/12/2026 | Consolidação documental para auditoria e autorização de integração. Não autoriza código, build ou merge.
1.1 (ORG-CORR-001, AUD-ORG-001 #83): A01 incorpora a distribuição aprovada de setores (ORG-D02a); M04 delimita o alcance da marca posterior e registra a PD-08 como aprovada. Nenhuma decisão anterior foi removida.

1.2 (COORD-001): registra decisão expressa de retirada definitiva do Grok em 10/12/2026, preservando o histórico.

## Como utilizar
Ler este índice antes de especificar ou implementar. A base integral das regras permanece no GDD-CONSOLIDADO.md (revisão 1.2.0, blob 22e8d88d699253e205f9529595d3bc256f9e2d90, main 1cff3aa8c739a1915582a625268d15b18a5e3f9a). O GDD-MESTRE e REGISTRO-DE-DECISOES conservam o histórico e a rastreabilidade. Não duplicar suas tabelas nem inferir revogação de regras não mencionadas aqui. Decisão expressa posterior do criador prevalece quando sua fonte e escopo são confirmados. Em conflito não resolvido, bloquear apenas o módulo afetado; registrar IDs, fontes e questão precisa. Proposta, plano, exemplo, protótipo, auditoria ou autorização de documentação não é aprovação de regra ou implementação.

## Índice da base integral (todas as regras não modificadas)
| Área | GDD consolidado | Rodadas históricas |
|---|---|---|
| Carreira, universo e regulamentos | §1 | 001–014, 030, 031A |
| Economia e contratos | §2 | 015, 029A–B/D, 031A |
| Empresa e pessoas | §3 | 016, 018F, 020, 029B |
| Pilotos e formação | §4 | 017, 029D, 031B |
| Engenharia e regulamentação | §5 | 005–007, 018, 029C/E.1, 031B |
| Estoque e garagem | §6 | 019–020, 029C, 031A/B |
| Sessões e corrida | §7 | 021–024, 029E.2, 031B |
| IA e mundo | §8 | 025, 031A |
| Interface, relatórios e continuidade | §9 | 026–028, 031A |
| Arquitetura, testes e entregas | §10 | 029F, 031B/C, 032 |

## Decisões de design posteriores (PR #44, DESIGN-001, SHA 714815df257ab9f10d6ee5031429b5e80c421331)
- Identidade: símbolos/logotipos e capacetes podem usar cores independentes dos carros; uniformes seguem cores da equipe.
- Multa máxima do investidor 65%, bônus máximo 25%. A escada intermediária 5/10/20/30/40/50/60/65% é proposta não aprovada; não implementar como regra vigente.
- Reputação 0–100, inicial 10; perfil competitivo acessível a iniciante, ambicioso exige 30, elite 50. Limiares 0/10/10 dos demais perfis são proposta, não aprovação.
- Custo incremental de melhorias +50% a partir do nível 2, NV1 inalterado, manutenção e prazos inalterados; multiplicadores 1; 1,125; 1,5; 1,875; 2,25; 3; 3,75; 4,5; 6; 7,5. Quatro fundamentais acumuladas NV1 $1,4M, NV3 $5,075M, NV5 $10,85M antes da inflação.
- Mínimos das quatro fundamentais: Bronze 1, Silver 3, Gold 5 (supera 1/2/3).
- Promoção exige Top 3 de construtores na temporada recém encerrada além de >=50 pontos, reserva própria livre $5M/$15M corrigida, instalações, vaga, aceitação. Recusa preserva pontos; P4 ou pior impede promoção naquele encerramento. Mesma elegibilidade esportiva para IA. Pontos zeram na troca efetiva conforme GDD.
- 24 protótipos de UI no DESIGN-001, classificação 01 substituída por 24. Seis telas esportivas Mapa/Tempos/Dados/Estratégia/Acerto/Sessão, categoria ativa, mapa amplo, controles compactos, sem barra lateral gerencial; quadro de compostos com consumo médio, controles individuais condição restante. Tema funcional escuro #111827/#1f2937/#2563eb/#e2e8f0/#16a34a/#dc2626.
- Biblioteca 10 formatos/30 símbolos/48 cores/10 pinturas era proposta no DESIGN-001; aprovações VIS posteriores abaixo não equivalem a catálogo integrado. Nove módulos/36 lições de tutorial continuam proposta.
- Nome antigo e cinco setores fixos deste DESIGN-001 estão sujeitos à precedência abaixo.

## Diretrizes posteriores registradas e decisões desta conversa
| ID de consolidação | Diretriz | Evidência e limite |
|---|---|---|
| ORG-D01 | Android exclusivo até jogo completo funcional e testado; Windows/Linux depois; núcleo independente da plataforma. | V020-PLAN PR #60 §13 D-PLAT/D-CORE; sem antecipar produto desktop. |
| ORG-D02 | Universo 49 circuitos, incluindo Empire Speedway oval inspirado em Indianápolis; motor compatível com 3 ou 5 setores. | V020-PLAN #60 D-SECT/D-OVAL, TEC #61 e auditoria #62. Substitui 48/5 fixos. Distribuição por circuito em ORG-D02a. Integração normativa no GDD pendente. |
| ORG-D02a | Distribuição aprovada em 08/12/2026: 10 circuitos com três setores (IDs 005, 007, 008, 009, 010, 013, 014, 018, 023, 049) e 39 com cinco. Oval 049 Empire Speedway: três setores, quatro curvas, sentido anti-horário. Critério: até 4,50 km três; 4,51–5,00 km conforme complexidade; acima de 5 km cinco; Nordvik (028) é exceção de cinco. Setores não precisam ter igual extensão; todos os circuitos são autódromos permanentes. | Fonte primária: [docs/DECISAO-SETORES-3-5.md](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/f167c756a2c452f38319b563e8d7906221d874a5/docs/DECISAO-SETORES-3-5.md), branch `docs/setores-configuraveis`, commit `f167c756a2c452f38319b563e8d7906221d874a5`, blob `d0115196df8d37c9845a4b89c92cf6e3fb5f081e` (tabela por ID e km). Confirmada por #61 (`cb19bf1`) e V020-PLAN #60 §22. Substitui os cinco setores universais e a proposta intermediária de três setores apenas no oval; não altera sessões nem calendário de 24 provas. Extensões em km são referências sujeitas a validação geométrica; regras especiais do oval, artes, geometria, bandeiras, nomes e revisão jurídica pendentes. O GDD da main ainda contém a regra anterior. |
| ORG-D03 | Nome comercial visual Fórmula Empire; categorias exclusivamente Empire Bronze/Silver/Gold; preservar IDs internos e repo. | Protocolo visual #75 e aprovações VIS nesta conversa. D02/PD01/PD02 anteriores especificam nome do APK Formula Empire Manager sem acento. Alcance da marca posterior no APK (launcher e textos) é indefinido: até decisão do criador valem D02/PD-01/PD-02. Decidir antes das alterações de launcher e textos do DEV-010; não bloqueia DEV-009, a preparação do ambiente nem as demais etapas. Não alterar package nem launcher por inferência. |
| ORG-D04 | VIS-01 a VIS-05 aprovados visualmente: marca, 30 símbolos jogador, 70 rivais, composição (10 formatos/48 cores) e três conceitos de carro. | Aprovações expressas na conversa e #75; não é aceite de vetores, runtime, direitos ou 3D. |
| ORG-D05 | Carros detalhados somente em entrada/admin; sessões esportivas usam círculos da cor da equipe com número do piloto. | Diretriz expressa do criador em 09/12 e TEC-VIS-ESCOPO #76. Abrange treinos/classificação/corrida conforme registro técnico. Técnica 2D por camadas é recomendação, não aprovação específica de implementação. |
| ORG-D06 | Jogo pode ser simples como esquemas de teste, desde que tenha ótima jogabilidade. | Declaração expressa do criador de 09/12/2026. Priorizar função, não renderização sofisticada; não revoga regras funcionais nem critérios técnicos. Preservar artes existentes, não exigir novas vistas ou 3D sem necessidade comprovada. |
| ORG-D07 | VIS-06 simplificado em três pranchas: catálogo dos dez padrões, personalização, aplicação nas categorias. | Criador autorizou seguir proposta simplificada; R02 enviado ao Drive, ainda não aprovado. Substitui planejamento de cinco partes/13 pranchas do #75, não descarta máscaras técnicas existentes. |
| ORG-D08 | Instruções visuais valem para ChatGPT, Claude Chat/Code e Codex; leitura prévia, escopo, upload Drive verificado, revisão e aprovação explícita. | Solicitação expressa e PR #75. Aplicabilidade atualizada pela ORG-D10; o #47 é histórico. |
| ORG-D09 | Identificar destinatário nas atribuições de IA; agente não destinatário não executa. | V020-PLAN #60 D-DEST; conciliar com #46/#47/#75 em ORG-003. |
| ORG-D10 | Equipe ativa exclusiva: ChatGPT, Claude Chat (FEM-CCH), Claude Code (FEM-CCD) e Codex (FEM-CDX). Grok retirado definitivamente; não atribuir novas tarefas. | Decisão expressa do criador nesta conversa, 10/12/2026: “Vamos tirar o grok ele não vai voltar”. Preservar manuais e auditorias históricos. Não implica alteração de permissões. |

## Conflitos e pendências que não são novas decisões
- DEV-010: alcance da marca ORG-D03 versus nome exibido D02/PD-01 (e PD-02 nos textos internos) decidido antes de alterar launcher e textos; applicationId PD-03 depende de verificação. PD-08 está aprovada para os termos aplicáveis do SDK; registrar no host efetivo o aceite realmente executado, sem ampliá-lo. A descrição do PR #55 ainda diz PD-08 pendente; vale o arquivo versionado (I15 do #53). Exposição transitória de senha em assinatura (AUD-DEV-010-R2 #66) requer aceite; não compartilhar segredo.
- Setores e catálogo: a distribuição está decidida (ORG-D02a); não pedir nova decisão. Pendência restrita a esportes e circuitos: compatibilizar GDD e DESIGN-001/004/006 com ORG-D02/D02a antes do catálogo de circuitos ou do motor esportivo, preservando o histórico. Não refatorar LABs agora.
- Economia: preservar máximo 65% e bônus 25%; não aprovar escada intermediária, novos limiares, fórmulas de oferta ou arredondamento geral por inferência.
- Gestão de pessoas: GP-01 encerra Q06; GP-02/03 detalham Q05; GP-06 complementa Q03. Calendário, limiares salariais, atributos de funcionário, aceitação, academia, aposentadoria e distribuição do declínio ainda dependem de especificação/decisão.
- V020-PLAN #60 §18–20 contém propostas [P] expressamente não aprovadas; não convertê-las em regras. Q07 permite somente documentação antes da conclusão 0.1.0.
- Nenhuma decisão de simplificação autoriza remover profundidade funcional, criar trabalho gráfico novo, mudar código ou apagar ativos. ORG-002/003/004/005 são etapas separadas.

## Fontes operacionais e precedência
PR #44 DESIGN-001; #48/#55 DEV-010; #52/#57 V020; #60 planejamento e divergências; #61/#62 setores e decisão primária `docs/setores-configuraveis` (`f167c75`); #75 protocolo visual; #76 escopo gráfico; #65/#66 auditorias (evidências, não decisões). Todos consultáveis no repositório oficial. Os quatro registros complementares são reproduzidos integralmente abaixo, preservando seus limites. O índice não substitui o GDD integral nem suas tabelas. Nenhum novo parâmetro foi aprovado por ORG-001.

## Fonte: docs/entregas/DEV-010-DECISOES.md
Branch: docs/dev-010-approved-decisions; blob: e10a2a9695cb50ad22cdef61e12a4a3cbc42a243.

### DEV-010 — decisões aprovadas pelo criador

08/12/2026 — registro de aprovação expressa na conversa de coordenação.

| ID | Parâmetro | Decisão aprovada |
| --- | --- | --- |
| D01 | Versão do APK | 0.1.0; versionCode 1 |
| D02 | Nome exibido | Formula Empire Manager |
| D03 | Orientação | Horizontal fixa |
| D04 | Android mínimo | Android 10 / API 29 |
| D05 | Arquitetura | ARM64 (arm64-v8a) |
| D06 | Assinatura | Keystore de teste estável, fora do GitHub |
| D07 | Ícone e splash | Identidade aprovada, se os recursos estiverem disponíveis |
| D08 | Diagnóstico TEC-002.1 | Adiar integração |
| D09 | Teste físico | Obrigatório no aparelho do criador |

#### Limites e pendências

Este registro não substitui a especificação DEV-010 nem autoriza por si só compilação, implementação ou merge. Decisões não abrangidas permanecem pendentes, inclusive applicationId definitivo, aceite das licenças do SDK quando necessário e tratamento de ausência dos recursos visuais. Não versionar keystore, senhas ou outros segredos. Preservar a identidade visual já aprovada; não inventar substitutos definitivos.

Consultar o relatório de prontidão do PR #45 e a auditoria do DEV-009 (PR #43). Antes do build, concluir a aprovação e integração do DEV-009, conferir CI na main, elaborar especificação DEV-010 e obter autorização operacional. O APK v0.1.0 é a fundação, não inclui corrida jogável. Manter os LABs e TEC-002.1 fora da integração desta entrega.

O teste físico e a verificação do APK devem ter evidências no relatório da entrega. Seguir docs/PROCEDIMENTO-PROTECAO-MAIN.md.


---

## Fonte: docs/entregas/DEV-010-DECISOES-COMPLEMENTARES.md
Branch: docs/dev-010-complementary-decisions; blob: ddf7842b16ba58aadab8925a414e037ca927f81f.

### DEV-010 — decisões complementares aprovadas pelo criador

08/12/2026 — aprovação expressa na conversa de coordenação. Complementa as decisões D01–D09 (PR #48) e responde ao anexo A da especificação proposta (PR #53).

| ID | Decisão aprovada |
| --- | --- |
| PD-01 | Grafia oficial: Formula Empire Manager, sem acento. |
| PD-02 | Utilizar a nova marca tanto no launcher quanto nos textos internos. |
| PD-03 | Definir agora com.formulaempire.manager, sujeito à verificação de disponibilidade. |
| PD-04 | Versão interna 0.1.0, igual à versão do APK. |
| PD-05 | Priorizar as artes aprovadas. Caso indisponíveis, utilizar temporariamente os recursos padrão. |
| PD-06 | Keystore exclusivo de testes, estável, guardado localmente e com senha própria. Não compartilhar senhas pelo chat. |
| PD-07 | Utilizar ambiente autorizado com acesso às dependências. Como alternativa, compilar no computador do criador. |
| PD-08 | APROVADA — aceite explícito dos termos aplicáveis do Android SDK e autorização de seu aceite durante a preparação do ambiente de compilação do Formula Empire Manager. |
| PD-09 | Incrementar versionCode a cada novo APK entregue; primeiro APK mantém versionCode 1 conforme D01. |
| PD-10 | Metas de desempenho informativas na v0.1.0, registrando eventuais desvios. |
| PD-11 | Testar inicialmente no aparelho do criador. Manter os demais testes pendentes. |
| PD-12 | Executar teste de uso contínuo e migração de saves, quando viável. |
| PD-13 | Medir FPS com ferramentas do Android, sem acrescentar código de diagnóstico. |
| PD-14 | Entregar APK preferencialmente pela conversa, com Google Drive como alternativa. |
| PD-15 | Manter versões verificadas e registrar a limitação do cache Maven. |
| PD-16 | Priorizar DEV-009, decisões aprovadas e especificação DEV-010, respeitando CI, auditoria e autorização. |

#### Condições e limites

As demais decisões permanecem pendentes. PD-03 não garante reserva do identificador em loja de aplicativos; registrar a verificação possível e suas limitações, sem inventar disponibilidade. PD-06 proíbe publicação do keystore e de segredos no GitHub e compartilhamento de senhas por chat; o build deve empregar um mecanismo seguro autorizado ou ocorrer na máquina do criador. Não presumir que existe armazenamento seguro no ambiente remoto. PD-07 não permite contornar restrições de rede. PD-08: o criador declarou expressamente ter lido e aceitado os termos aplicáveis do SDK e autorizou seu aceite durante a preparação do ambiente de compilação. Registrar o aceite técnico efetivamente realizado, sem ampliar a autorização a outros termos. PD-15 não autoriza automaticamente mudanças nas ferramentas.

A especificação no PR #53 deve ser reconciliada com estas decisões, inclusive os procedimentos de assinatura, recursos visuais, versão, marca e teste físico. O diagnóstico TEC-002.1 continua adiado. Este registro não autoriza implementação, build ou merge; o aceite das licenças aplicáveis do SDK durante a preparação está expressamente autorizado pela PD-08. Cumprir as dependências do DEV-009 e o procedimento de proteção da main. Nenhuma decisão adicional é inferida deste registro.

#### Complemento de aprovação — PD-08

08/12/2026 — declaração expressa do criador: “Li e aceito os termos de licença aplicáveis do Android SDK e autorizo seu aceite durante a preparação do ambiente de compilação do Formula Empire Manager.”

O registro documental não significa que o comando de aceite foi executado ou que o ambiente está pronto. Permanecem os demais requisitos e autorizações operacionais.


---

## Fonte: docs/entregas/V020-DECISOES.md
Branch: docs/v020-approved-decisions; blob: 9736115dab241512c512c4a5df203689173d3144.

### Versão 0.2.0 — decisões aprovadas pelo criador

Data: 08/12/2026. Origem: avaliação da AUD-GROK-002 (PR #51) e aprovação expressa do criador na conversa de coordenação.

#### Decisões

- **Q01 — Administração das equipes adversárias:** incluir na versão 0.2.0. As equipes adversárias devem utilizar as mesmas regras econômicas e administrativas do jogador.
- **Q02 — Encerramento de temporada:** manter promoção, rebaixamento e mudanças de regulamento na versão 0.4.0. Preparar suas dependências na 0.2.0.
- **Q03 — Reputação esportiva:** bloquear ganhos por vitórias, pódios e títulos até a implementação das corridas. Não utilizar resultados esportivos fictícios.
- **Q04 — Catálogos econômicos:** transformar todas as tabelas econômicas aprovadas em catálogos versionados antes da implementação.
- **Q05 — Multa de rescisão:** calcular os salários restantes proporcionalmente ao período contratual restante, incluindo meses parciais, preservando a multa de 25%.
- **Q06 — Envelhecimento dos pilotos:** considerar reflexos e resistência física como atributos sujeitos ao declínio a partir dos 33 anos, após confirmar compatibilidade com o GDD.
- **Q07 — Antecipação das especificações:** permitir preparar, auditar e integrar documentação da versão 0.2.0 antes de concluir a 0.1.0. Manter a implementação de produção condicionada à conclusão da fundação.

#### Limites

As demais decisões permanecem pendentes. Q06 é condicional: verificar as fontes normativas e registrar eventual divergência antes de implementar. Q05 não define convenção de contagem de dias ou arredondamento monetário; especificá-las e obter aprovação quando necessário. A administração econômica adversária não autoriza antecipar IA esportiva, resultados sintéticos ou transições de temporada. Q07 não dispensa especificação, CI, auditoria e autorização operacional de merge conforme docs/PROCEDIMENTO-PROTECAO-MAIN.md.

O presente documento registra as decisões, mas não autoriza implementação de produção, alteração de parâmetros não aprovados, integração de LABs ou merge deste PR. A coordenação deverá reconciliar o plano, GDD e registro de decisões em documentação auditada, sem apagar histórico. Consultar também a AUD-GROK-003 quando disponível; seus achados não constituem aprovação automática.


---

## Fonte: docs/entregas/V020-GESTAO-PESSOAS-DECISOES.md
Branch: docs/v020-people-approved-decisions; blob: 59cdc815a4b2d3db65505fbe178f5fdd69da2fe5.

### V0.2.0 — Gestão de pessoas: decisões complementares aprovadas

Data: 08/12/2026. Origem: AUD-GROK-004 (PR #56) e aprovação expressa do criador. Complementa Q01–Q07 (PR #52) e a análise econômica AUD-GROK-003 (PR #54).

#### Decisões aprovadas

- **GP-01 — Envelhecimento:** definir oficialmente reflexos e resistência física como os dois atributos sujeitos ao declínio anual de 1 a 3 pontos, a partir dos 33 anos.
- **GP-02 — Rescisão proporcional:** calcular a multa de 25% considerando o tempo efetivamente restante do contrato, proporcional à duração de cada mês do calendário simulado.
- **GP-03 — Arredondamento monetário:** arredondar a multa final para o centavo mais próximo, com empate afastado de zero. Não arredondar os valores intermediários.
- **GP-04 — Exclusividade contratual:** cada piloto ou funcionário poderá possuir apenas um contrato profissional ativo simultaneamente.
- **GP-05 — Investimento na academia:** considerar as mensalidades efetivamente pagas como base de cálculo da compensação de 150% pela transferência do jovem piloto.
- **GP-06 — Receitas e bônus esportivos:** manter prêmios, bônus e multas dependentes de resultados esportivos desativados até a implementação das competições oficiais.

#### Relação com decisões anteriores

GP-01 fecha expressamente a lista de atributos elegíveis que Q06 havia deixado condicionada à confirmação normativa. Não altera os demais atributos nem estabelece a distribuição individual do declínio. GP-02 e GP-03 detalham Q05; a convenção do calendário simulado ainda precisa ser especificada, sem inventar duração dos meses. O arredondamento aprovado limita-se à multa final, não define política universal para outros lançamentos. GP-06 complementa Q03 e não revoga as tabelas esportivas aprovadas. Q01 exige aplicação das mesmas regras ao jogador e às equipes adversárias.

#### Limites e pendências

As demais decisões permanecem pendentes. Entre elas: atributos de funcionários, limiares e interpolação de faixas salariais, pesos de aceitação das propostas, produtividade e custos do treinamento, curva de aposentadoria, distribuição do declínio individual e mecanismo de prioridade contratual da academia. Nenhuma fórmula adicional é aprovada por este registro.

Documento de registro isolado. A consolidação normativa posterior deve preservar o histórico e as decisões aprovadas. Não autoriza implementação de produção antes da conclusão da v0.1.0, integração de laboratórios, alteração de código ou merge. Aplicam-se CI, auditoria e autorização expressa conforme o procedimento de proteção da main.

