# SIM-ECO-007 · FEM-CDX

Comparação pareada do Completo 87.1 de 2a7c4e0 (#105) com o mesmo motor acrescido de 88.1–88.8. Oito sementes 530001–530008, 42 equipes e 100 anos por mundo. O diagnóstico conta uma ausência por sessão de equipe e detalha os quatro tipos de sessão, agregando TL1 e TL2 como treino. Fases de oito GPs, 1–8, 9–16 e 17–24.

O controle é reexecutado com observação das faltas e dos juros pagos. Os arquivos herdados devem reproduzir o #105 byte a byte. Cada dois mundos geram uma parcial provisória. O portão repete 530001 e 530002 da 88 fora da amostra. Sem alterações de produção, de GDD ou de parâmetros alheios à rodada.

## Convenções em 88

Fonte normativa [registro contínuo, 88.1–88.8](https://docs.google.com/document/d/10rY-gCtASQM5YhTPZJ6BdX3ceU5ffDZjBO2oLSPgtMA/edit). Usa o relógio de 365 dias do controle e centavos nominais. O transporte gera despesa no teto no GP e fatura no dia absoluto do GP + 30, mesmo se mudar o ano. A projeção inclui os vencimentos no horizonte e o negativo pendente. O arquivo logistica.csv.zst registra faturas, negativo, juros e distância ao limite em cada despacho.

- Para manter a conciliação original do caixa, a parte negativa é escriturada em separado. saldo_liquido88 é caixa disponível menos principal logístico negativo e juros pendentes. A soma de passivo inicial, faturas emitidas e juros incorridos tem de fechar com pagamentos, faturas futuras e saldo negativo final. O campo arrears do contrato cobre os demais vencidos. atraso_com_logistica inclui também a idade do negativo.
- Juros simples diários de 3%/30 sobre principal, a partir do dia seguinte ao vencimento, arredondamento ao centavo mais próximo com metade para cima. Sem juros sobre juros. Entrada protege salários devidos já lançados, depois abate juros e principal. Receitas e empréstimos passam pela mesma rotina. O negativo entra na projeção e reduz a folga mensal na análise preventiva em 1/12 da dívida. Não integra o principal sujeito ao limite de crédito de 30%.
- O primeiro dia negativo inicia o relógio. Pagamento parcial não o reinicia. O fluxo usa a ordem de lançamentos do motor diário herdado. Crise ao completar 90 dias e liquidação e refinanciamento compulsório aos 120. A insolvência comum também liquida o negativo. Nenhum valor é perdoado.
- O limite considera principal vencido e juros, sem antecipar faturas futuras. Usa a cotação efetiva da viagem, já corrigida pela inflação, ou E1 da categoria sem carro elegível. Atingir inclui igualdade. Acima do limite bloqueia a viagem, retomada só abaixo. Equipes no limite são identidades únicas por semente cujo pico desde o despacho anterior atingiu três vezes o custo deste GP. equipes_no_despacho usa o saldo no próprio despacho. equipes_bloqueadas requer impedimento efetivo. O pico só é avaliado até o último GP observado.
- Juros pagos são informados em centavos nas tabelas e incluem as duas origens. Nas parcelas Price, considera-se pagamento de juros antes do principal na mesma parcela. D_juros mede lançamento, não necessariamente pagamento. A comparação usa as mesmas sementes e datas nominais; os totais acumulados não são deflacionados.

## Atribuição das faltas

A sessão conta uma vez por equipe, mesmo se os dois carros faltarem. Após uma interrupção registra-se o impedimento que persistiu até cada sessão perdida. Para ausência desde o início, verifica-se piloto, carro completo em assento atendido e pagamento necessário. Falta de caixa após registro de insolvência no ano entra em insolvência. Sem esse registro entra em caixa. Limite logístico tem código próprio. Outra inclui teto com caixa suficiente. A hierarquia classifica a causa imediata observável, não toda a cadeia de financiamento.

Na falta física usa-se o primeiro assento que chegou à última sessão disputada, depois a ordem de componentes do catálogo. Indício de falha mecânica sem reposição precede ausência de projeto, fila ou fabricação em curso, custo (bloqueio por caixa ou teto na decisão) e estoque. Estoque inclui entrega tardia, reparo ou desgaste sem reserva utilizável. A cota só penaliza o grid no motor, sem vedar a participação. Os sinais de falha são por carro e os de fila por tipo, não demonstram qual pedido individual teria evitado a falta.

## Reprodução

Python 3.12 com dependências de ../sim_eco_004/requirements.txt. Manter os módulos da raiz de sim_eco_004, model/, sim_eco_005/src e sim_eco_006 com os controles 87. Executar dentro de sim_eco_007, sem -O. Em uma cópia nova dos scripts sem logs e dados, executar `python3 -B tests.py`, `bash series.sh` e `python3 -B consolidate.py`. A série só publica parciais se PR estiver definido. No checkout com dados prontos, conferir `sha256sum -c SHA256SUMS`. O controle reutiliza os CSVs de 006 após conferência byte a byte. Os logs usam o nome Completo86 e a identificação interna 87 do motor legado nos dois braços. A última linha OK de cada processo identifica o braço efetivo. Tempos não entram na comparação das repetições.
