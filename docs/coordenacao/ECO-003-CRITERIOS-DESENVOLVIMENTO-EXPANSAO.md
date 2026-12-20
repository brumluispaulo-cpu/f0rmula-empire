# ECO-003 — D206–D213: critérios quantitativos de desenvolvimento, contratação e expansão

15/12/2026. Aprovação expressa do criador: “Aprovado vamos seguir”, em resposta às oito propostas D206–D213. Base IND32, auditoria prévia PR #100 @ 87a096625c82859424f4d008f94fbeda790e9c4a; complementa D132–D136, D152–D159 e D194–D205. Experimental [E]; não promove ao GDD, não autoriza merge/build. A autorização anterior da IND32 permanece condicionada às pendências e ao portão.

## D206 — Referências tecnológicas por categoria
| Atributo | Bronze | Silver | Gold |
|---|---:|---:|---:|
| Confiabilidade | 65 | 75 | 85 |
| Durabilidade | 60 | 70 | 80 |
| Desempenho normalizado | 60 | 70 | 80 |
| Complexidade desejável (máximo de referência) | 50 | 45 | 40 |
Referências para planejamento, não tetos ou pisos físicos, não bônus. Preservar D185 e fórmulas de ganho. Ausência de projeto e substituição de adaptado continuam prioritárias. Melhorias acima das referências são permitidas conforme perfil, competição e viabilidade. Não bloquear complexidade indefinidamente pela existência de desempenho inferior a 100; considerar referências para distinguir necessidades e melhorias opcionais, preservando hierarquia D132. A agregação de desempenho por atributo normalizado e escolha de referência de projeto/peça devem ser explícitas e coerentes com D194–D197.

## D207 — Viabilidade de desenvolvimento opcional
Exigir ganho esperado positivo, possibilidade real de utilizar primeira unidade, horizonte de validade, comparação com versões existentes, custo total, recursos e capacidade. Avaliar melhoria no atributo objetivo e utilidade estratégica da nova versão conforme D194–D199, sem modificar física, conceder benefício fictício ou impor limite anual. Falta de unidade física por si só não justifica novo projeto válido (D133/D143). Projetos essenciais inexistentes não ficam bloqueados por exigência de ganho relativo a versão inexistente; adaptação permanece prioridade D132, sob viabilidade. Registrar decisão, objetivo, referência, ganho previsto, custo e uso. Limiar adicional de ganho não foi aprovado.

## D208 — Utilização de referência
Usar ponto médio das faixas D154: agressiva 82,5%; inovadora 75%; equilibrada 77,5%; formadora 70%; comercial 87,5%; conservadora 90%. Não alterar as faixas aprovadas; são parâmetros de planejamento, não multiplicadores de produtividade.

## D209 — Dimensionamento de 90 dias
N = teto(T/(90*U)), onde T é engenheiro-dias de trabalho previsto nos próximos 90 dias e U a utilização D208 em fração. Por área, limitar contratação à capacidade atual, registrar demanda não atendida separadamente, considerando profissionais atuais, disponibilidade e contratos. Não contar projetos artificiais, não computar tempo posterior à janela como carga dentro dela. Não contratar automaticamente pelo número calculado sem D210/D156.

## D210 — Restrições de contratação
Considerar especialidades, simultaneidade, prazos, disponibilidade, capacidade, competência, mercado, salário e contratos antes de contratar. Preservar D152–D158 e reserva financeira. Simular agenda para verificar picos e atrasos; uma média não garante atendimento de prazos. Contratação para competência exige justificativa; excesso não implica demissão automática.

## D211 — Horizonte de ampliação
Avaliar retorno ao longo de três temporadas, com utilização de vagas de projeto >80% nos últimos 90 dias, demanda futura comprovada, recursos após essenciais e benefício demonstrável. Preservar exceções D159 por redução de prazo ou necessidade regulamentar comprovada; exigências regulamentares avaliadas separadamente. Comparar alternativa de manter estrutura com ampliação, respeitando prazo de obra e capacidade utilizada após conclusão.

## D212 — Custos e benefícios
Considerar construção, manutenção adicional e contratações necessárias, comparados às reduções de despesas e benefícios econômicos demonstráveis de menor atraso/capacidade efetivamente usada. Evitar dupla contagem e ganhos tecnológicos convertidos arbitrariamente em receitas fictícias. Interpretação técnica a validar: usar fluxo incremental real ou estimado por regras vigentes em horizonte de três temporadas, com premissas registradas, sem criar taxa de desconto ou valor residual não aprovados. Benefício tecnológico não monetizado pode ser registrado separadamente; não substituir por receita inventada.

## D213 — Restrições de expansão
Proibir ampliações opcionais sem demanda ou benefício demonstrável superior ao custo, ainda que haja caixa. Preservar análise separada de necessidade regulamentar e exceções D159, sem dispensar disponibilidade financeira nem criar recursos. Não alterar capacidades, salários, custos ou prazos vigentes.

## Testes e evidências
Verificar referências por categoria, evolução acima das referências, prioridade correta e atributo objetivo, ganho positivo, comparação de versões, primeira unidade útil e horizonte de ciclo; pontos médios, carga recortada, especialidades, capacidade e simultaneidade, picos, contratos e excesso; ocupação histórica, demanda, prazo de obra, retorno incremental, custos reais, exceção regulamentar e ausência de ganhos fictícios. Registrar resultados e critérios quantitativos reproduzíveis. Permanecem pendentes definição patrimonial, armazenamento e normalização econômica D197; não retomar integração sem solução material. 
