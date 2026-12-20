# ECO-003 — D200–D205: biblioteca tecnológica e ordens na transição

15/12/2026. Aprovação expressa do criador: “Aprovado vamos seguir”, em resposta às seis propostas D200–D205. Base IND32, auditoria prévia PR #100 @ 87a096625c82859424f4d008f94fbeda790e9c4a; complementa D137, D168–D176, D185–D193. Experimental [E], sem promoção ao GDD, merge ou build. A autorização anterior da IND32 permanece condicionada às demais pendências e ao portão.

## D200 — Capacidade da biblioteca
Até cinco projetos válidos salvos por equipe, tipo de componente e regulamento, para jogador e IA. Confirma interpretação de D187. Bronze 13 tipos: até 65 por ciclo; Silver/Gold 15 tipos: até 75 por ciclo. Não é obrigação preencher vagas. Histórico não conta como projeto produtivo.

## D201 — Coexistência regulamentar
Após anúncio do próximo regulamento (D169), liberar biblioteca futura independente da atual. Até cinco vagas por tipo em cada ciclo; máximo temporário 130 Bronze e 150 Silver/Gold se tipos aplicáveis permanecem os mesmos. Compartilhar recursos físicos, pessoal, capacidade e orçamento, não duplicá-los. Não liberar uso competitivo prematuro de componentes futuros incompatíveis. Aplicar salvar/sobrescrever/descartar dentro da biblioteca correspondente. Mudança de categoria segue regras vigentes de compatibilidade.

## D202 — Virada regulamentar
Arquivar projetos antigos incompatíveis. Preservar todos os projetos válidos salvos para o novo ciclo, até cinco por tipo. D193 prevalece: se existir pelo menos um projeto novo válido daquele tipo, nenhuma adaptação; caso contrário selecionar aleatoriamente uma única versão antiga elegível, se existir. O adaptado ocupa uma vaga. Nenhum candidato implica lacuna de projeto essencial; nenhuma peça física gratuita. Biblioteca anterior deixa de ser produtiva; conservar histórico e vínculos.

## D203 — Peças físicas
Preservar primeira unidade e demais peças físicas já produzidas, com ID, atributos, condição e compatibilidade, mesmo quando projeto novo é descartado ou projeto anterior é sobrescrito/retirado. Não restituir custo ou materiais; não recriar projeto, peça ou direito de fabricar. Peças incompatíveis na virada seguem regras vigentes de obsolescência, não são convertidas automaticamente. D143 continua aplicável.

## D204 — Ordens em andamento
Permitir conclusão de ordens de fabricação efetivamente iniciadas de uma versão posteriormente retirada da biblioteca, desde que continuem compatíveis com regulamento aplicável. Preservar referência imutável à versão e compromissos reais, materiais, prazo, capacidade, custos e identidade. Não permitir que essa exceção seja usada para criar ordens novas ou antecipar uso competitivo incompatível. Ordens incompatíveis na mudança regulamentar devem seguir regras vigentes de cancelamento/obsolescência; não presumir restituição nova. Distinguir encomenda planejada de ordem efetivamente iniciada; se a base não definir estado de início, especificar transição antes de integrar.

## D205 — Novas ordens
Proibir novas ordens de fabricação a partir de projetos descartados, sobrescritos, arquivados ou inválidos. Somente versões válidas salvas do ciclo alvo são selecionáveis, respeitando D172–D173; primeira unidade D137 é parte da conclusão de desenvolvimento, não nova ordem posterior a descarte. Histórico continua consultável e auditável.

## Testes
Cobrir 0/1/5/6 versões por tipo e por ciclo, limites por categoria, coexistência antes/depois do anúncio, troca de ciclo, D193 com/sem novo projeto, biblioteca cheia, sobrescrita/descarte, primeira peça preservada, vínculo de ordens iniciadas, proibição de novas ordens, incompatibilidade, ausência de restituição/duplicação, conservação, determinismo. Não alterar capacidades, custos, física ou limites de categoria. Interpretar “ordem iniciada” de forma conservadora e documentar estado na especificação técnica. Restam critérios quantitativos de desenvolvimento/contratação/expansão, patrimônio mínimo, armazenamento e normalização econômica D197.
