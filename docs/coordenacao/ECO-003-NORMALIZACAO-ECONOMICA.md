# ECO-003 — D220–D226: normalização econômica da escolha de materiais e projetos

15/12/2026. Aprovação expressa do criador: “Aprovado”, em resposta às sete propostas D220–D226. Complementa D180–D182, D194–D199 e D206–D207. Base IND32, auditoria prévia PR #100 @ 87a096625c82859424f4d008f94fbeda790e9c4a. Experimental [E]; sem promoção ao GDD, merge ou build. A autorização anterior para IND32 continua sujeita à compatibilidade, portão integrado e armazenamento seguro.

## D220 — Custo por km útil esperado
C = custo econômico da peça / quilometragem útil esperada. A expectativa de km segue D180: integrar sobrevivência até horizonte efetivamente utilizável, considerando desgaste, risco, regulamento, prazo e utilização. Não multiplicar pelo desempenho nem aplicar novamente risco de falha à física ou ao custo. Comparar alternativas que atendam à mesma necessidade, tipo, categoria, horizonte e condições. Considerar custo econômico pertinente à decisão (primeira unidade, fabricação adicional ou escolha de versão), distinguindo custo já incorrido de desembolso futuro e sem cobrança duplicada de desenvolvimento ou materiais. Não alterar preços, física ou taxas aprovadas.

## D221 — Normalização proporcional
Para alternativas viáveis com custo por km positivo, N = 100 * C_min / C, sendo C_min o menor custo/km útil dentre as alternativas viáveis comparáveis. Menor custo recebe 100; demais proporcionalmente inferiores. Escala 0–100. Aplicar filtros D196 e prioridade D198 antes da pontuação; não incluir candidato inviável no denominador de referência. A proposta aprovada não especificou custo econômico exatamente zero: como interpretação técnica conservadora a documentar, se houver alternativa viável genuinamente de custo zero e km positivo, atribuir 100 às de custo zero e 0 às de custo positivo (limite da fórmula), sem confundir estoque com custo zero. Se não houver alternativa viável, registrar bloqueio, sem gerar recurso artificial.

## D222 — Complexidade
Nota = 100 − complexidade esperada. Complexidade continua livre em 0–100, menor é preferível; não introduzir penalidades físicas novas.

## D223 — Atributos esperados
Confiabilidade, durabilidade e desempenho recebem notas correspondentes aos valores esperados normalizados de 0–100, considerando mistura de materiais, precisão efetiva e pisos físicos aplicáveis D185 (40 normal, 25 adaptado), e tetos. Usar expectativa antes da decisão, sem sortear repetidamente nem antecipar qualidade desconhecida. Fixar qualidade efetiva apenas na conclusão conforme D189–D190. Agregação de atributos de desempenho deve ser explícita, coerente com normalização física vigente, sem novos pesos arbitrários. Aplicar os cinco pesos de D195, sem recalibração. Quilometragens da demonstração do chat eram ilustrativas, não constantes da simulação.

## D224 — Valor econômico de materiais em estoque
Considerar o valor econômico dos insumos mesmo se já comprados e sem novo desembolso. Usar a regra contábil de valorização vigente e documentar a base comparativa; não duplicar pagamentos, custos de fabricação ou reservas. Diferenciar o custo econômico da alternativa de sua necessidade atual de caixa.

## D225 — Desempate
Maior pontuação final vence. Se houver empate, preferir a maior nota no atributo de maior peso do perfil; persistindo empate, menor custo econômico total; depois critério determinístico estável e documentado. Se mais de um atributo compartilhar o maior peso, documentar tratamento determinístico sem alterar pesos. Não introduzir preferência por nome de material ou ordem de iteração. Preservar liberdade do jogador D199.

## D226 — Quilometragem nula
Excluir da utilização esportiva alternativas com quilometragem útil esperada zero; não dividir por zero. Se todas forem inviáveis, registrar necessidade não atendida e causa; não criar peça, projeto ou receita fictícia. Esta regra não redefine destinação de sucata ou estoque não esportivo.

## Testes e integração
Testar melhor custo/km nota 100, proporcionalidade, custo zero genuíno, km zero, candidatos inviáveis, ausência de candidatos, mistura, estoque sem desembolso, primeira unidade, custos já incorridos, limites, expectativa após piso, complexidade, desempate, determinismo e rastreabilidade. Manter pesos D195, preços D177, física e prioridades. Registrar premissas técnicas remanescentes sem apresentá-las como decisões expressas do criador. O armazenamento continua pendente de auditoria; não excluir arquivos nem iniciar a integral por este registro.
