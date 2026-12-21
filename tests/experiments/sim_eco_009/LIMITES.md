# Alcance da prova de IA-001 §9

A execução compara políticas experimentais. Os resultados medem esta implementação. A aprovação integral da §9 permanece aberta.

| Invariante | Evidência e limite |
|---|---|
| 01 | Caixa inicial + entradas − despesas = caixa final por equipe-ano. Crédito e frete conferidos no razão. A contrapartida individual de cada prêmio, venda e liquidação não foi reconstituída. |
| 02 | Em C/E, curva por data e origem em cada mundo. Na repetição da primeira semente, recálculo dos mínimos e verificação das rubricas. Teste de invariância da curva a prêmios e patrocínio condicionado. Nos demais braços a amostra registra argumentos e retorno da previsão legada, sem decompor todos os fluxos internos. |
| 03 | Na repetição, entradas com caixa, salário devido, negativo e juros antes e depois. O motor reserva o salário exigível antes de abater juros e principal, quitando a folha no acerto. Teste de empréstimo na virada com parcela pendente. |
| 04 | Prevalece D32 do #118 sobre o descarte integral da IA-001. Conferidos saldo inicial, compra de 2/2/3 secos e 4/4 molhados, uso e sobra por carro na repetição. A reserva financeira de C/E desconta a sobra por composto e vaga. O motor mantém a compra mínima por evento e não simula demanda emergencial adicional. |
| 05 | Conciliação anual e unicidade da fatura por equipe, ano e GP de origem, baixas e saldo final. Teste D+30 cruzando o ano. Não há razão único de emissão, pagamento e cancelamento para todas as espécies de obrigação. |
| 06 | Os testes variam receitas condicionadas e dado oculto na curva. A amostra registra as entradas financeiras e a escalação. Falta a prova contrafactual de todas as decisões contra projeto oculto, estratégia futura e estimativa rival. |
| 07 | Casos de limite, bloqueio, vagas, frete, caixa e teto em test_policy.py. A conciliação impede viagem acima de três GPs. A classificação por vaga guarda o motivo primário, com inferência na política legada. Não enumera todos os motivos secundários. |
| 08 | Atribuição única de piloto por GP, limite de 18 anos, indisponibilidade total e parcial, vínculo, retorno e serialização em teste. Não valida recarga de save de produção nem fadiga esportiva. As quatro vagas iniciais de A/C/D/E podem ficar desocupadas durante a temporada. |
| 09 | Escada 0 a 9 posições e bônus com centavos em teste. Conferência anual da parcela, saldo futuro e bônus por equipe nos braços novos. H mantém D24. |
| 10 | Semente 530001 repetida em processo novo por braço novo, com comparação de todos os arquivos conservados, inclusive o manifesto da telemetria descartada. Demais sementes com hashes, sem segunda execução. |

## Representação das políticas

A geração definitiva de A/C/D/E usa IDs separados para o segundo reserva. As primeiras execuções exploratórias com deslocamento de IDs foram excluídas. A folha e o mercado continuam sujeitos às regras de renovação, oferta, saída e falta de caixa do #111.

C/E mantêm o mecanismo de liquidação e capacidade de crédito do #111. As faixas A3 reduzem os orçamentos adiáveis. O corte em Atenção usa 40%. O acompanhamento de dívida em A4 registra os marcos e reavalia o crédito no limite de 2,8 GPs. Os marcos iniciais compartilham a política de abatimento automático. A7 protege operações futuras nas decisões opcionais. Não foi implementada a revalidação mensal exaustiva de todas as ordens nem um novo mecanismo geral de reparos e cancelamentos.

D/E usam cobertura por serial, janela de 2/3/4 GPs e prioridade a críticos. A alocação é gulosa, ordenada por origem e ID. Não há prova de mínimo global em todos os casos nem rastreamento de toda redestinação. A margem de dois dias ordena prioridades. Os prazos efetivos, vagas, materiais e alternativas ainda dependem do motor legado.

Em E, o risco por vaga vem dos últimos 24 eventos. A8 usa a média dessas duas frequências, pontos por GP e ganho anual de referência de um ponto por projeto. O horizonte termina na troca do regulamento. O perfil ineficiente legado recebe parâmetros neutros. A11 usa a posição corrente e o desempate por ID do motor econômico. O efeito de E combina os dois pacotes, os perfis e a reação à meta.
