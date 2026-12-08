# DESIGN-004 — Compatibilização funcional [EM AVALIAÇÃO]
Revisão proposta 1.3.0, 08/12/2026. GDD consolidado e registro histórico atualizados na branch documental. GDD-MESTRE preservado. Não autoriza implementação.
## Matriz de testes futuros
- REG-D01: cinco setores em circuitos, motor, mapas, telemetria e histórico; nenhuma mudança na cardinalidade ou tick.
- REG-D02: capital inicial acessível para conservador, moderado e competitivo com reputação 10; ambicioso bloqueado abaixo de 30, elite abaixo de 50; testar igualdade nos limites e ofertas IA. Não inferir limiares exatos dos demais perfis fora da criação.
- REG-D03: teto de multa 65%, bônus máximo 25%. Bloqueador: confirmar escada intermediária antes de implementar cálculo novo; teste de máximo não basta.
- REG-D04: NV1 preço inalterado, NV2–10 custo incremental anterior x1,5, manutenção/prazo inalterados; estoque máximo NV5. Quatro obrigatórias NV1 $1.400.000, NV3 $5.075.000, NV5 $10.850.000, sem inflação. Testar arredondamento monetário, inflação e cancelamentos conforme GDD.
- REG-D05: promoção P1/P2/P3, >=50 pontos, reserva livre, mínimos NV3/NV5, vaga e aceitação. P4/P10 bloqueados ainda que demais requisitos atendidos; testar 49/50 pontos, nível insuficiente individual, reserva de empréstimo, ausência de vaga, recusa e nova temporada fora Top3; IA mesma elegibilidade, desempates existentes e grids fixos.
- REG-D06: nomes visíveis das categorias em PT-BR/EN sem alterar IDs persistidos; nome comercial sem renomear repositório. Testar compatibilidade de saves.
- REG-D07: editar cores de símbolo e capacete sem mudar carro; uniformes seguem cores da equipe. Persistir opções e testar contraste.
- REG-D08: UI, navegação, localização, estados indisponíveis, saves, alertas e comandos conforme DESIGN-002/003; não confundir mock com produção.
## Pendências
Escada de multas, limiares inferiores de reputação fora da criação, detalhes de níveis opcionais iniciais e cronologia técnica conforme GDD. Auditar código, parâmetros, especificações e branches antes de atribuir correções; nenhum teste de motor executado nesta entrega documental. Não modificar implementação, merge ou APK.
