# DESIGN-002 — Sistema visual e componentes reutilizáveis [APROVADO]
08/12/2026 — Fórmula Empire Manager. Complementa DESIGN-001. Especificação visual, não autorização de implementação. Preservar arquitetura, regras, fluxo e testes existentes.
## Tema
Fundo #111827; painel #1F2937; ação #2563EB; texto #E2E8F0; secundário #A8B3C5; borda #435166; positivo #16A34A; atenção #D6B75B; crítico #DC2626. Categorias Bronze #B68A5F, Silver #B8C5D8, Gold #D6B75B. Cores de equipe independentes dos estados semânticos. Texto e ícone complementam cor.
## Tipografia e layout
Referências relativas à resolução de projeto: títulos principal 26, módulo 22, painel 18, texto 16, auxiliar 14, identificação 12. Ajustar escala à tela e preferência pequeno/normal/grande, sem truncar informações críticas; números tabulares para tempos e finanças. Família tipográfica final e licenças a validar. Android paisagem prioritário; áreas de toque e legibilidade em aparelhos reais a testar. Sem fixar dimensões físicas pelos valores conceituais.
## Componentes
Botões primário, secundário, positivo, atenção, destrutivo e bloqueado; foco, pressionado, desabilitado e motivo do bloqueio. Cartões financeiros/técnicos/esportivos; tabelas com cabeçalho, ordenação e destaque; gráficos, barras, navegação, diálogos, mapas vetoriais, pneus e comandos. Reutilizar tema Godot e cenas Control, adaptar ao layout existente; não impor reorganização de diretórios sem auditoria.
Ícones consistentes para os oito departamentos e abas esportivas; validar origem/licença antes de incorporar arquivos. Sem depender de cor isolada. Confirmações com consequência, custo, cancelar e confirmar. Exclusão de carreira com confirmação reforçada.
Pneus S vermelho, M amarelo, H branco, I verde, W azul, sempre com letra/nome. Condição restante individual e consumo médio por composto distintos. Limiares de condição, energia e fadiga conforme GDD; combustível em litros e projeção, não alerta por percentual arbitrário. F Bronze sem indicador ERS. Não calcular regras de negócio na apresentação.
## Composição
Tema global -> componentes compartilhados -> telas. Cabeçalho compacto, menu gerencial recolhível, navegação inferior esportiva, mapa amplo com cinco setores. Painéis adaptáveis e rolagem localizada. Textos pt-BR/en, estados vazio/carregando/erro/bloqueado/normal; ações indisponíveis explicitamente identificadas, nunca simular função inexistente.
## Validação
Testar resoluções paisagem, fontes ampliadas, traduções, navegação por toque, contraste, dados extremos, tabelas de até 32 pilotos e desempenho em aparelho real. Sem alterar motor ou regras. Não gerar APK nesta entrega documental.
