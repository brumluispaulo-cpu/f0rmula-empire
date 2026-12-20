# Rev. 2.6 — especificação experimental do piso de qualidade (D104)

14/12/2026. **Especificação para futura implementação pelo Codex; nada autorizado ainda** (sem implementação, calibração, simulação ou merge). Arquivo novo; não altera `ESPECIFICACAO.md`, `REV-2-5-T2.md` nem hashes anteriores. Decisão e conferência: `docs/coordenacao/ECO-003-QUALIDADE-FABRICADAS.md`. Leituras A1–A5 de lá valem como indicadas; **a A1 depende do criador**.

## 1. Regra
Para unidade nova fabricada e para resultado de desenvolvimento:
- `confiabilidade = max(40, calculado)`, `durabilidade = max(40, calculado)`, limite 100;
- `desempenho_norm[a] = max(40, calculado)` **por atributo**, limite 100, no espaço normalizado `posição = (valor − min)/(max − min)` no sentido de desempenho (sentido "−": `(max − valor)/(max − min)`), com min/max da categoria; depois converte ao físico respeitando limite regulamentar;
- `complexidade`: sem piso, 0–100, menor é melhor;
- condição física = condição comercial = 100% na fabricação.

## 2. Pontos de aplicação (ordem)
1. Fim do desenvolvimento: fórmulas vigentes (40/25/15/10/10; D57; sem multiplicadores novos) → **piso** no valor do projeto.
2. Fabricação de cada unidade: variação individual `±3% × (1 − precisão/100)` e demais variações vigentes → **piso** na unidade.
3. Nenhum piso em: projeto adaptado (D54) e unidades fabricadas dele, **até a conclusão de um novo desenvolvimento do componente** (A4); projetos iniciais da D10 conforme a resposta à A1 (recomendação: isentos até o primeiro desenvolvimento).
4. Sem efeito retroativo: unidades e projetos existentes ao início da execução não mudam.

## 3. Função nova (sem tocar as demais)
`apply_quality_floor(attrs, *, adapted: bool, initial_d10: bool) -> attrs, flags`: aplica o piso por atributo; retorna `piso_aplicado` (atributos levantados) e `excecao` (`d54`, `d10`). Chamada nos dois pontos do §2. Jogador e IA usam a mesma função. Estimativas e testes (D55) leem valores já com piso (A3).

## 4. Testes (T-Q)
TQ1 fabricação convencional respeita os pisos; TQ2 projeto adaptado gera unidade abaixo de 40; TQ3 complexidade abaixo de 40 é permitida; TQ4 toda unidade fabricada nasce com condição física e comercial de 100%; TQ5 novo desenvolvimento após adaptação restabelece os pisos; TQ6 variações individuais respeitam os limites; TQ7 atributos físicos dentro dos limites regulamentares, inclusive ida e volta normalizado ↔ físico com sentido "−" (peso, arrasto); TQ8 nenhuma unidade ou projeto existente é modificado; TQ9 jogador e IA, mesmas regras; TQ10 pesos 40/25/15/10/10 e fórmulas não relacionadas inalterados (comparação com a versão anterior); TQ11 reprodutibilidade por semente; TQ12 idempotência (aplicar duas vezes não muda); TQ13 isenção da D10 conforme A1.

## 5. Medições
Ver §5 de `ECO-003-QUALIDADE-FABRICADAS.md`. Meta M2 permanece indicador, sem imposição à IA.

## 6. Pendências antes de autorizar
A1 (criador). Rodada nova só com autorização expressa; a decisão do criador é "acumular e analisar as correções da T2" antes de uma nova rodada.

## Atualização de 14/12/2026 12:04
D111 substitui a isenção dos projetos iniciais da D10 (§2 item 3) e o teste TQ13: ver `REV-2-7-T4.md`. Texto acima preservado.
