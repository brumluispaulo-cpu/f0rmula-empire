# Decisão — Setores configuráveis 3 e 5
08/12/2026 — Criador autorizou modificar o motor para aceitar 3 e 5 setores de cronometragem (denominados sessões na mensagem, conforme contexto imediatamente anterior). Substitui a regra anterior de cinco setores obrigatórios para todos os circuitos. Catálogo conceitual: 48 circuitos convencionais de cinco setores e circuito 049 Empire Speedway, oval permanente de três setores. Não altera quantidade de sessões esportivas nem calendário. Regras especiais de oval pendentes.

## Requisitos
Motor único, configuração por circuito, aceitar exclusivamente 3 ou 5 setores, validação de dados, cronometragem, classificação, interface, IA e persistência compatíveis. Preservar determinismo, tick vigente, equivalência 1x/2x/4x/8x e comportamento dos circuitos de cinco setores. Avaliar migração de saves anteriores com cinco setores. Testar limites, passagem de setores, volta, pit lane, restauração e regressão.

## Execução
Auditar código e PRs concorrentes antes de implementar; identificar dependências, elaborar especificação e plano de testes. Não presumir ausência de constantes fixas. Branch exclusiva, sem merge sem autorização operacional. Esta entrega registra decisão, não implementa código. Compatibilização do GDD e catálogo de circuitos pendente.
