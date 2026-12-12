# ECO-003 — Regras de jogo decididas na coordenação (sem efeito na SIM-ECO-004)

Natureza: registro operacional e não normativo. Reúne decisões do criador sobre regras de jogo que **não alteram a simulação em curso**, para não mudar os arquivos congelados da SIM-ECO-004 (ECO-003-DECISOES.md e ESPECIFICACAO.md, cujos SHA-256 constam dos comandos aos agentes). A numeração continua a de ECO-003-DECISOES.md. Promoção ao GDD só com aprovação expressa do criador.

| ID | Data | Decisão | Fonte |
|---|---|---|---|
| **ECO-003-D44** | **12/12/2026** | **Pit stop e mecânicos (resolve P-LOG-01, com ressalvas do criador):** Silver e Gold mantêm o efetivo fixo de pit stop de 16 e 20 mecânicos (a garagem mínima S3/G5 dá 18 e 30). **A Bronze é a única que muda:** o efetivo do pit stop é o número de mecânicos disponíveis, de **6 a 12** (garagem nível 1 = 6, nível 2 = 12), e **isso impacta o tempo de troca** (leitura do coordenador: tempo do pit stop; a curva exata do tempo em função do efetivo fica para a especificação do pit stop, sem fórmula inventada). A garagem mínima da Bronze permanece no nível 1. A capacidade de mecânicos das transportadoras (D39) continua valendo. Sem efeito na SIM-ECO-004 (o simulador não modela o tempo do pit stop). | Criador, 12/12/2026 14:39: "Vamos aprovar com ressalvas, bronze a única que vai mudar podendo ter de 6 a 12 mecânicos, isso impacta o tempo de troca" (resposta à opção A do coordenador, que ele alterou) |
| **ECO-003-D45** | **12/12/2026** | **Treinos:** manter **2 treinos de 35 minutos** (regra vigente do GDD). Os 3 treinos de 60 minutos do inventário histórico (INV-014, resumo sem mensagem original) ficam registrados como versão antiga. Sem efeito na SIM-ECO-004. | Criador, 12/12/2026 14:41: "Manter 2 treinos de 35 minutos" |

## Pendências ligadas
- Curva do tempo do pit stop em função do efetivo (Bronze 6–12) e papel de "conhecimento 5% e trabalho em equipe 25%" (INV-040): a definir na especificação da corrida.
- Se "tempo de troca" deve também afetar a substituição de componentes (4 horas por componente, D40), o criador deve esclarecer; hoje a D40 usa o prazo fixo da especificação.
- **Acidentes em treino e classificação (INV-051):** sem nova decisão; já decidido pelo criador na **D33** (falhas mecânicas possíveis em treinos e classificação; sem acidentes em treinos, classificação e testes de pré-temporada, GDD 021.23). O item do inventário é um resumo antigo e fica superado.
