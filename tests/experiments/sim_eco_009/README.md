# SIM-ECO-009 · pré-registro FEM-CDX

Referências: IA-001 §§9 e 12 (adba8b9), #118 6bacf73 §12 e #111 2513a21. Sem mudança de produção.
8 sementes 530001–530008, 42 equipes, 100 temporadas, Bronze +50% em TV e patrocínio.
H histórico inalterado (+50 do #111, sem inferir vagas ou estágios). A0 com multa limitada e um reserva. A com dois reservas. C financeiro, D industrial, E combinado com A8/A10/A11. Multa limitada a 50% de A0 a E.

## Valores iniciais [E] anteriores à execução

- IA-P04. Valor de correr informativo em centavos por GP. Receita esperada de patrocínio por vaga menos pneus líquidos, combustível incremental e frete evitável (uma vez no primeiro carro). Prêmio anual e bônus com peso zero. Segundo carro sem novo frete comum. Nenhum efeito na viagem nem na liquidez garantida.
- IA-P05. Unidade de A8 em pontos esperados de construtores. Presença 1 ponto por vaga × probabilidade de presença, resultado 1 × pontos esperados, desenvolvimento 1 × ganho anual em pontos pelos anos restantes do regulamento vigente, empate pelo presente. Risco por vaga pela fração de faltas nos últimos 24 GPs observados (zero sem histórico), equipe pela frequência de ausência conjunta. A3 desloca apenas limites positivos em +5/0/+3/−2/−3/−5 p.p. na ordem da tabela A10, fora de E zero. A11 multiplica resultado por 1,25 quando posição ≥ meta + 2 até a atualização seguinte.
- IA-P15. Manter a vida do #111 em todos os braços para comparabilidade. Sobre base × (0,5 + durabilidade/100) do GDD, aplicar Bronze 1,074 (+7,4%), Silver 0,835 (−16,5%), Gold 0,612 (−38,8%). Com base 1000 km e durabilidade 50, são 1074/835/612 km contra 1000 km. Sem alterar produção.

## Controle de interpretação

D32 mantém a sobra física. No #111 a compra é o pacote mínimo inteiro por evento, mesmo com sobra. A reserva financeira A1 de C/E desconta o saldo utilizável, sem compra na reserva. A0/A/D conservam D43 conforme §9. Se houver mudança comum adicional frente a H, identificar o efeito combinado, sem atribuí-lo só à multa. Patrocínio por categoria, marketing fora do teto e bônus único de fundação conforme #118. Nenhum resultado novo nesta etapa.

## Reprodução

Use duas árvores independentes. Aqui ENGINE designa o diretório raiz do #111 em 2513a21cacce3b372f6f0550dd9e6c56c3a1d97d. Basta materializar os arquivos Python de tests/experiments, sim_eco_004/model e sim_eco_008/tabelas, além de anual.csv.zst, presenca.bin e SHA256SUMS de cada semente em sim_eco_008/dados/50. As alterações de código do motor são feitas em diretório temporário, com verificação de ocorrência única por substituição. A referência H lê os oito mundos 50 do histórico. A coluna de vaga fica vazia em H.

Ambiente da rodada em Linux com Python 3.12.14, NumPy 2.3.5, pandas 2.2.3 e zstandard 0.25.0. No diretório deste arquivo, com ENGINE exportada e Python no PATH, em árvore limpa:

```bash
python3 -B test_policy.py
python3 -B test_engine.py
bash batch.sh 1 A0 A C D E
bash batch.sh 2 A0 A C D E
bash replay.sh A0 A C D E
python3 -B report.py "$ENGINE"
python3 -B verify.py
python3 -B audit_trace.py
python3 -B consolidate.py
```

Cada processo usa uma semente. Os lotes ímpar e par podem rodar simultaneamente. O diretório final de cada mundo só aparece após a conclusão do processo. A repetição de 530001 compara todos os arquivos preservados da respectiva execução. Dados brutos ficam locais em dados/, inclusive a curva dos braços financeiros. A telemetria de unidades removida pelo protocolo do #111 permanece representada por hash. As tabelas e os hashes dos arquivos preservados são os artefatos de revisão.

## Leitura das tabelas

- M1 por equipe usa 403.200 sessões por mundo, máximo das vagas por equipe/GP. M1 por vaga usa 806.400, incluindo zeros. As faltas contam sessões perdidas, inclusive as posteriores a uma interrupção.
- M2 usa unidades fabricadas sobre unidades obtidas pelos cinco canais do #111. M3 mede a fração insolvente nas 42 equipes a cada ano. Cinco insolvências já reprovam aquele mundo.
- Multa é o total nominal gerado no encerramento, antes do parcelamento, dividido pelas entradas nominais de caixa (income, inclui empréstimos). A abertura não é receita. Competitividade usa campeões distintos e média do desvio padrão amostral dos pontos por categoria e ano.
