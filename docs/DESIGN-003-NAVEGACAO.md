# DESIGN-003 — Arquitetura de navegação [APROVADO]
08/12/2026. Complementa DESIGN-001 e DESIGN-002. Não autoriza implementação.
## Ambientes
Menu inicial: continuar última carreira válida, nova carreira (seis etapas), carregar (cinco espaços), configurações, tutorial, créditos. Sem carreira, continuar indisponível. Criação/carregamento válidos levam à central.
Gestão: menu lateral recolhível, cabeçalho compacto, notificações, configurações, saída segura. Oito departamentos, 31 abas:
- Início: visão geral, calendário, notificações.
- Empresa: finanças, instalações, contratos.
- Pessoas: pilotos, funcionários, academia.
- Engenharia: desenvolvimento, testes, fabricação, almoxarifado.
- Garagem: montagem, acertos, manutenção, quotas.
- Mercado: materiais, componentes, pilotos, funcionários, fornecedores.
- Competição: calendário, campeonato, circuitos, regulamento, progressão.
- Análises: esportivo, engenharia, gestão, histórico.
## Sessões
Calendário -> preparação (visão geral, carros, pneus, acerto, estratégia) -> validação -> sessão -> resultados -> continuidade do calendário/gestão/análises. Quinta preparação, sexta TL1/TL2 35 min, sábado Q1/Q2/Q3 18/15/12 min, domingo corrida. Não pular eventos por navegação. Cinco setores. Treino/classificação: mapa, tempos, dados, estratégia, acerto, sessão. Corrida acrescenta comandos. Ocultar menu gerencial na sessão ativa. Preservar seleção individual e estado esportivo ao trocar abas. Pausa não libera operações vedadas. Autosave exclusivamente após corrida; manual apenas gerenciamento/entre sessões. Sem botão de reinício.
## Atalhos
Componente desgastado -> garagem/manutenção; falta de materiais -> mercado/materiais; projeto concluído -> engenharia/desenvolvimento; contrato de piloto -> pessoas/pilotos; proposta comercial -> empresa/contratos; próximo evento -> competição/calendário; resultado -> análises/esportivo; estoque insuficiente -> engenharia/almoxarifado; promoção -> competição/progressão. Selecionar entidade por ID estável se disponível; caso contrário indicar indisponibilidade e abrir lista pertinente. Atalhos não contornam validações.
## Retorno e estados
Voltar fecha diálogo, retorna de detalhe à lista de origem, de submenu ao departamento, de configurações à origem, de criação à etapa anterior. Na central oferecer saída segura; em sessão ativa não abandonar automaticamente. Botão Android segue mesma regra. Preservar contexto e filtros quando viável. Distinguir disponível, requisitos pendentes, bloqueio regulamentar, não implementado e erro operacional; explicar motivo. Não simular funcionalidade inexistente no APK.
## Aceitação
Testar destinos, retorno, atalhos com entidade removida, módulos indisponíveis, bloqueios esportivos, paisagem, preservação de estado ao trocar abas e prevenção de saída/exclusão acidental. Protótipos não são dados reais. Adaptar à arquitetura existente.
