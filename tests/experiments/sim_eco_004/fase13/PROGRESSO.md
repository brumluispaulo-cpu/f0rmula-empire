# SIM-ECO-004 · A0 V2 · continuação 16

**FEM-CDX concluído.** 530001–530096, 96 lotes unitários, 403.200 registros. Portão aprovado. Todos os manifestos, validadores anuais e saldos conferidos novamente após 530096. A série foi retomada após 530042 para aplicar a divisão e após 530068 por desconexão. Nenhum lote válido repetido além da reprodução obrigatória do piloto.

**ChatGPT pendente de recebimento.** 530097–530128, 32 mundos em 16 pares, Python 3.13.5, código 324dcb5. Faltam 134.400 registros no ZIP GPT-INT-A0. Nenhuma dessas sementes foi executada localmente. Aguardando entrega para conferir SHA256SUMS, 4.200 registros e verificadores por mundo. Só então reproduzir 530097 e 530128 com comparação byte a byte. Qualquer divergência interrompe o fluxo.

## Continuação

- O modelo permanece idêntico a 324dcb5. Não rodar novamente a série local.
- A partir do experimento, conferir a estrutura do ZIP antes de usar `python -B receber16.py caminho.zip`. O leitor espera pastas por semente, cada qual com SHA256SUMS, anual.csv.zst e eventos.csv.zst.
- Só após aprovação das duas comparações, consolidar via `python -B relatorio14.py`, redigir os relatórios da §20 e informar a procedência.
- A pasta parcial96 é uma análise intermediária de 96 mundos, reproduzível com `python -B relatorio14.py 96`. Indicadores financeiros em dólares nominais e sufixo _real em dólares do ano 1. Nas curvas, a distribuição é entre mundos por categoria e ano. Os dados por equipe nos lotes permanecem em centavos.
