# SIM-ECO-005 · repetição do Completo · 86.1

O cenário Completo86 mantém o motor de b430d4b com a correção de abertura em src/engineering.py. Ao criar a biblioteca inicial, inclusive em mudança de divisão, preserva os projetos próprios das duas asas, assoalho, sidepods, cobertura, chassi e motor. Usa os atributos já sorteados por opening_attributes, sem novo sorteio ou crédito de peças. O kit físico D09 e as lacunas de freios em S/G continuam iguais. Os projetos continuam sujeitos à adaptação regulamentar normal.

A regra de reputação 84.2 do experimento anterior, os fluxos aleatórios e as reputações iniciais são os mesmos. Vendas e reputações posteriores podem divergir. A comparação usa as tabelas originais de Base, Indústria e Completo, sem novas execuções longitudinais desses controles.

## Reprodução

Seguir as dependências no [método original](../README.md). A partir de sim_eco_004 executar `python3 -B ../sim_eco_005/src/test86.py` para conferir somente a abertura das oito sementes com e sem a correção. Esse teste não simula temporadas.

Em sim_eco_005, usar diretório de resultados novo para a repetição, preservando tabelas/ e dados/Completo/. Executar `SUITE=/caminho bash rodada86.sh`. A variável PR é opcional e habilita o envio dos quatro comentários. A execução local sem PR apenas grava os parciais. A série só avança após repetição byte a byte de 530001 e 530002 e aprovação nos 957 testes do contrato. As observações de sessões são conferidas separadamente. Executar `python3 -B consolidate.py --86` para verificar arquivos, presença, aquisições, continuidade financeira e reputação e gerar tabelas nesta pasta.

Os arquivos brutos estão em [dados/Completo86](../dados/Completo86/). O manifesto é relativo a sim_eco_005. Cada semente tem 4.200 registros anuais. Os indicadores M1 e M2 são proporções por mundo. M3 exige menos de 10% de insolvências em cada ano. A coluna de braço na exportação financeira permanece A0.
