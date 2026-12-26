# Plano de desenvolvimento — Motorsport Empire
Revisão 1.0 | 06/12/2026 | F1000-032B
Referências: GDD-CONSOLIDADO.md, GDD-MESTRE.md, REGISTRO-DE-DECISOES.md.
Agrupamento de cinco releases escolhido pelo ChatGPT para atender à redução solicitada. Escopo integral preservado. Versões abaixo são do aplicativo, não do GDD.
| Release | Escopo | Dependências e aceite |
| --- | --- | --- |
| 0.1.0 Fundação | DEV-001–010: Godot, arquitetura, UI, dados necessários, criação de carreira, saves, preferências e idiomas | APK Android 10+, navegação, criação/carregamento/exclusão confirmada, cinco vagas, duas cópias e recuperação, offline, pt-BR/en, preferências persistentes, módulos futuros bloqueados, testes aplicáveis |
| 0.2.0 Gestão e pessoas | Calendário gerencial, economia/teto, contratos, infraestrutura, funcionários, mercado, pilotos, formação, reputação/evolução | 0.1.0; transações conservam recursos, capacidades/contratos, avanço por horas/eventos, cinco investidores viáveis; regras não implementadas bloqueadas |
| 0.3.0 Engenharia e garagem | Centros, projetos, materiais, fornecedores, produção, testes, estoque, componentes externos, manutenção, acertos e modelos 3D modulares | 0.2.0; quotas/limites, estoque reservado, versionamento, reparações, custos e prazos, montagem/manual e testes de extremos |
| 0.4.0 Beta | Circuitos, sessões, corrida, estratégia, IA, temporadas, transições, regulamentos, telemetria, relatórios, histórico, tutorial, áudio e integração | 0.3.0; temporada completa jogável, regras esportivas, determinismo, IA competitiva, offline, histórico e saves migrados; todo escopo funcional antes de 1.0 |
| 1.0.0 Oficial | Calibração aprovada, validação integrada, otimização, correções e direitos | 0.4.0; cumprir 029F, auditoria de ativos, testes Android, nenhuma falha crítica, aprovação criador |

## Fundação
| ID | Escopo | Dependência | Aceite mínimo |
| --- | --- | --- | --- |
| DEV-001 | Inicializar projeto Godot e teste de abertura | documentos base e especificação DEV-001 | projeto abre/importa, smoke headless, configuração Compatibility e Android documentada |
| DEV-002 | Arquitetura modular e padrões | 001 | dependências separadas, contratos, testes básicos |
| DEV-003 | Tema e componentes reutilizáveis | 002 | paleta, layouts paisagem, responsividade, texto legível |
| DEV-004 | Catálogos mínimos e validação | 002 | schemas/IDs, dados versionados, rejeitar inválidos |
| DEV-005 | Estado central da carreira | 004 | estado válido, RNG, IDs e dinheiro inteiro |
| DEV-006 | Criação da equipe | 003/004/005 | nome/país/cores/símbolo, entrada correta, sem falsa conclusão de finanças/carros |
| DEV-007 | Menu principal/navegação | 003/006 | seis opções, oito áreas, módulos futuros bloqueados |
| DEV-008 | Persistência | 005/006/007 | cinco slots, integridade, transação, duas cópias, recuperação e exclusão confirmada |
| DEV-009 | Preferências/idiomas | 003/007/008 | pt-BR/en, texto e FPS, controles de áudio persistidos mesmo se áudio futuro indisponível |
| DEV-010 | Integração/APK | 001–009 | testes da fundação, APK de teste e relatório; aprovação criador |
Detalhar cada entrega em arquivo próprio antes de encaminhar. Dados mínimos DEV-004 precisam de especificação específica; não gerar todos os 48 circuitos antes de DEV-001. Protótipo antecipado do motor autorizado em branch/ambiente interno, sem expor como corrida final nem divergir das regras.

## Entregas operacionais da 0.2.0
| ID | Escopo | Dependência | Aceite mínimo |
| --- | --- | --- | --- |
| OPS-APK-01 | Build de release sem assinatura: preset, roteiro e conferências ([PROC-APK-01 §9](PROC-APK-01.md)). Registrada em 26/12/2026, a pedido do criador; não especificada nem autorizada para código | TEC-001; PROC-APK-01 | APK de release não depurável, compilado sem chave nem senha; conferência da impressão do APK assinado. **Bloqueia o APK da 0.2.0** |

## Portões de qualidade
1. Especificação registrada; listar regras, dependências, casos normais/erro/extremos, arquivos e critérios.
2. Branch por entrega, sem alterar main diretamente na programação; verificar proteção/configuração real. Commit/PR com diff, testes, limitações.
3. Teste unitário/integração/headless aplicável, auditoria, corrigir críticas antes de dependentes. Testes não executados = não verificado; nunca inventar resultado.
4. APK por grande release ou quando necessário; não promover build sem teste e aprovação. Mudanças de escopo/parâmetros exigem aprovação expressa.
5. Preservar migrações e avisos; não apagar saves incompatíveis. Identificar módulos incompletos.
6. Testes finais 029F: mínimo 100 temporadas simuladas, carreiras 1/5/10/30/100, cinco investidores/perfis, 3 faixas Android, bateria/aquecimento, integridade e equivalência de motor, metas de RAM/tempo/tamanho. Plano detalhado de testes por módulo.
Status: DEV-001 especificado, aguardando implementação; demais especificações ainda a produzir. Nenhum APK ou teste executado.
