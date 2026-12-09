# DEV-009 — Auditoria técnica final independente

**Parecer FEM-CDX: requer ajuste antes do merge.** A regressão e o CI aprovam o SHA auditado. A execução independente reproduziu uma pendência média de C03 na apresentação do estado das preferências após falha de leitura. Os bytes do arquivo incompatível foram preservados no caso reproduzido.

| Identificação | Valor |
| --- | --- |
| Entrega | DEV-009, configurações, preferências e localização |
| PR auditado | [#43](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/43) |
| SHA auditado | `6d5720e252d9b39d4d3107761aa92b059c59e7fd` |
| Base | `1cff3aa8c739a1915582a625268d15b18a5e3f9a` (DEV-008 e especificação DEV-009) |
| Ambiente | Linux headless, Godot 4.7.2 estável `ed1daf0bf`, dados de teste em diretórios XDG isolados |
| CI no SHA publicado | [Pull request aprovado](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/actions/runs/48158824095) e [push aprovado](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/actions/runs/48158811615) |

Foram consultados `CLAUDE.md`, o procedimento de proteção da main, os padrões e as fontes normativas da especificação. A busca no GitHub encontrou os pareceres prévios e a resposta do executor no PR #43, sem branch ou PR documental de auditoria final sob o identificador solicitado. A rodada anterior foi estática e aprovou tecnicamente o SHA. Este relatório acrescenta execução independente e o caso de erro combinado descrito abaixo. [Especificação](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/6d5720e252d9b39d4d3107761aa92b059c59e7fd/docs/entregas/DEV-009.md) · [Parecer C01–C03](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/43#issuecomment-7530399496) · [Parecer da rodada 2](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/43#issuecomment-7532400953)

## Verificações executadas

| Verificação | Resultado |
| --- | --- |
| `tools/run_tests.sh` no checkout do SHA | **461/461 testes, 10.044 asserções**, 78 arquivos, zero erros fora dos testes, zero avisos |
| Testes específicos T02–T07 | **37/37 testes, 1.282 asserções**, executados separadamente com o runner do projeto sobre `tests/integration/test_dev009_*.gd`. São um subconjunto da regressão. |
| Importação e smoke | Sucesso |
| Catálogos e empacotamento | 9 catálogos, 92 registros. Dois presets somente em PCK, com releitura e controle negativo detectado pelo motivo esperado. |
| Verificação adicional de C03 | O passo de preservação dos bytes passou. A apresentação do estado falhou em manter a versão desconhecida já observada. |
| Diferença contra a base | `git diff --check` limpo. Sem mudanças no domínio, na aplicação de carreira, na simulação, nos catálogos, em `persistence/saves/`, no projeto, nos presets ou no workflow. |

A regressão confirmou o total anteriormente reportado. As suítes DEV-001 a DEV-008 cobriram bootstrap, contratos e determinismo, layout e navegação, catálogos, carreira, criação, fluxo do menu e persistência. A cobertura de DEV-008 inclui validação de cópias, recuperação, falhas de IO e integridade dos slots. Os testes específicos conferiram que aplicar, trocar idioma e usar o modo temporário preservam bytes dos cinco slots e, nos cenários de sessão viva, snapshot, sequência, RNG e vínculo.

## Correções C01–C03

- **C01 verificada.** A gravação confere o temporário e mantém o atual no lugar até o rename. O anterior de versão desconhecida é preservado. A substituição autorizada guarda bytes em até três nomes de rejeitados e recusa uma quarta cópia distinta quando todos estão ocupados. Os testes confirmaram falhas de preservação, falha no commit, reinício e recuperação. Um anterior incompatível preservado pode deixar a operação sem cópia anterior válida, conforme o contrato.
- **C02 verificada.** A UI usa o resultado da tentativa atual. O cenário A indeterminada → B com falha pré-commit mantém o rascunho B e o erro, com reconciliação da incerteza apenas quando a releitura confirma. A correção de DEV-008 foi exercitada separadamente. A incerteza de um save exige confirmação de saída mesmo com snapshots iguais.
- **C03 parcialmente verificada.** A rota real oferece aplicação temporária explicitamente quando há erro de acesso, preserva bytes nos cinco slots e mantém a confirmação no caso em que a versão desconhecida ainda pode ser relida. A combinação de versão previamente conhecida com falha na releitura expõe o achado A01.
- **Localização e efeitos.** Paridade e placeholders pt-BR/en, nomes de catálogo, moeda, data e motivos técnicos foram verificados com as tabelas e as telas exercitadas. A matriz de layout cobriu os perfis de texto e as resoluções da suíte. A composição aplica limites de FPS e volumes nos barramentos independentes. A simulação e o armazenamento de carreira ficaram fora desses efeitos.

## Achados

### A01 — Média — C03 perde o aviso de versão desconhecida sob falha de leitura

**Esperado:** a aplicação só na sessão mantém o aviso de versão desconhecida já identificado, além de informar que os novos valores não foram gravados.

**Reprodução no SHA auditado.** Em diretório isolado, escrever `settings.json` com preferências padrão canônicas e `schemaVersion: 4`. Montar `AppRoot` pela fixture de aplicação, com `PreferencesStore` e `FaultyFs`, e entrar em Configurações. Escolher 60 FPS, pressionar Aplicar e aguardar o modal de substituição. Antes de confirmar, ativar `FaultyFs.deny = ["read"]`. Confirmar a substituição e depois confirmar “Aplicar só nesta sessão”. O teste existente usa `deny = ["write"]` nesse ponto, o que permite reler a versão e deixa de cobrir esta combinação.

**Observado:** o estado inicial foi `unknown_version`. Após a confirmação temporária, os únicos status foram `settings.state_temporary` e `settings.file_io_error`, com 60 FPS como preferência efetiva. O texto de IO afirma que valem os padrões, embora o padrão seja 30 FPS. Restabelecida a leitura, o arquivo continuava byte a byte igual e ainda foi classificado como `unknown_version`. A gravação continua protegida pelo store. O problema é a perda de informação na UI e o aviso incorreto de valores padrão. [Releitura e status no coordenador](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/6d5720e252d9b39d4d3107761aa92b059c59e7fd/ui/composition/preferences_coordinator.gd#L110-L155) · [Textos pt-BR](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/6d5720e252d9b39d4d3107761aa92b059c59e7fd/localization/pt_br.gd#L200-L206)

**Condição de aceite proposta:** preservar a última classificação comprovada enquanto a releitura estiver inconclusiva, sinalizar a falha de acesso de forma separada e vincular o texto à preferência efetiva. Cobrir pela rota real os dois tipos de falha e verificar bytes, confirmação e estado dos cinco slots.

### A02 — Baixa — Gravar os mesmos valores após aplicação temporária exige nova edição

Na mesma reprodução, restabelecer a leitura deixa “Aplicar” desativado. O valor temporário já é a preferência efetiva, então o rascunho é igual a ela. A reativação considera somente gravação indeterminada. O efeito é de usabilidade. Após recuperar o acesso, falta uma ação direta para tentar gravar exatamente os valores já aceitos em memória. [Composição da tela](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/6d5720e252d9b39d4d3107761aa92b059c59e7fd/ui/composition/app_root.gd#L310-L315) · [Ativação do botão](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/6d5720e252d9b39d4d3107761aa92b059c59e7fd/ui/screens/settings/settings_screen.gd#L145-L151)

Nenhum achado crítico ou alto confirmado. A01 contraria critério explícito de C03 e impede parecer favorável neste SHA. A02 fica como encaminhamento de baixo impacto. A integração deve ser reavaliada após corrigir A01 e confirmar os testes dirigidos e o CI do novo SHA.

## Limites e procedimento

A auditoria foi headless, com falhas de mídia injetadas. As mutações reportadas pelo executor foram consultadas e não foram reexecutadas. Sem verificação física de Android, IME ou desempenho, sem ensaio de perda de energia e sem garantia de fsync, concorrência ou múltiplos escritores. O REF-001 v1.3.0 não estava disponível no ambiente. Nenhum recurso ou hook do pacote foi executado. A revisão usou as fontes do projeto e o binário oficial. O PR deste relatório é documental por solicitação do criador. O código auditado e a main não foram modificados, nenhum APK foi gerado e o DEV-010 não foi iniciado.
