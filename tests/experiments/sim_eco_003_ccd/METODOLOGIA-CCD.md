# SIM-ECO-003 — Metodologia, auditoria de causas e especificação (FEM-CCD)

## 1. Fontes e base
- Simulador original: `tests/experiments/sim_eco_001/simulate.py` (SHA-256 `0b17b9d9…`), `lab_data.json` (`eef613aa…`). Os arquivos **não foram alterados**; o motor (`ccd_engine.py`) confere os hashes, aplica substituições textuais exatas (cada uma ocorre exatamente uma vez) num namespace isolado e cria subclasses de `World`.
- Normas: `GDD-CONSOLIDADO.md`, `GDD-MESTRE.md`, `REGISTRO-DE-DECISOES.md`. Correção da auditoria A2: a prioridade de promoção por pontos de acesso e o “manter grid” são normativos (A2-F07 foi erro da A2).
- Código e resultados da reprodução paralela não foram consultados.

## 2. Auditoria de causas (resumo; tabela completa em `HIPOTESES-CCD.md`)
| Classe | Itens |
| --- | --- |
| Divergência normativa (corrigida em S1) | F01 fadiga ilimitada; F02 habilidade sem teto/declínio; F03 contratação soma habilidade e rejuvenesce; F04 prêmio salarial do lance sem custo; F05 pessoal sem idade/aposentadoria |
| Normativo, mantido | F07 promoção por acesso; F08 IA sem falência definitiva; F09 transições (engenheiros ×0,8); F10 reputação sem decaimento |
| Simplificação experimental | F06 habilidade agregada única por pessoa; folha por contagem do original |
| Parâmetro não aprovado | capital de abertura 20/25/30%; escada de investidores 80/70/60%; parâmetros do mercado (pool, limiar ≥3, utilidade) |

## 3. Especificação dos cenários
C0 controle indexado (#93); S1 = correções estruturais; S2 = S1 + tabelas da seção 6 (idênticas à F do #93); S3 = S2 + capital de abertura único; S4 = S3 + investidores progressivos. Inflação 3%, prêmios, teto, empréstimos e pneus inalterados. Regras idênticas para jogador e IA (sem ramo por equipe). Nenhuma punição por riqueza ou títulos, equalização ou bônus exclusivo de pequenas.

## 4. Protocolo
128 mundos × 100 temporadas, sementes 530001–530128, 537.600 registros por cenário. Testes originais (14), dirigidos (11), piloto (2 sementes), verificação bruta independente, regressão Godot. IC95%: bootstrap das diferenças por semente (2.000 reamostras, rng 530900). Horizontes 1, 2, 3, 4, 5, 10, 20, 30, 50, 100; janelas 1–25, 26–50, 51–75, 76–100, 51–100, 1–100.

## 5. Desvios de ambiente
- Python 3.12.3 do sistema (venv), numpy 2.3.5, pandas 2.2.3, matplotlib 3.10.8. O uv não instalou 3.12.14. O C0 regenerado reproduziu o SHA-256 esperado `63cac89d…1b0f`, o que confirma a equivalência numérica.
- O controle **não** foi baixado do Drive: o download binário de 64 MiB não é viável pela ferramenta, e `drive.usercontent.google.com` é bloqueado pelo proxy. Ele foi regenerado com `simulate.py receita_indexada --runs 128 --years 100 --first-seed 530001`, conferido por hash e não duplicado no Drive.
- Godot 4.7.2-stable obtido no GitHub; o SHA-512 foi conferido com o workflow do repositório.

## 6. Limitações
- O mercado de pilotos fica quase ocioso após o ano 5 (≈ 0,01 contratação/ano), por causa do limiar de ganho ≥ 3 e da qualidade do pool.
- A fadiga normativa tem efeito nulo com a carga original.
- O pareamento S1−C0 perde fidelidade de trajetória (ver RELATÓRIO §5).
- A razão sazonal tecnologia/engenharia não é informativa.

## 7. Reprodução
`ccd_reproduzir.sh` (requer Python 3.12 com numpy/pandas/matplotlib). Ele gera os brutos em `results/raw/`, verifica, analisa e confere os hashes com `MANIFESTO-SHA256.txt`.

## 8. Revisão complementar
O pacote CCGS 1.3.0 (REF-001) não estava disponível nesta sessão, por isso nenhum recurso dele foi usado e nenhuma linha foi acrescentada a `REFERENCIAS-EXTERNAS.md`. A revisão de código foi feita pelo executor e apoiada em evidência verificável: os 11 testes dirigidos, as asserções de conservação executadas a cada ano e a verificação bruta independente. Defeitos encontrados e corrigidos antes da execução completa:
- referência inexistente `eng_skill`;
- uso de propriedades antes da inicialização;
- reuso de fluxo aleatório;
- vetores de cobrança de comprimento 1 no `Book.optional`.

Nenhum código de produção foi alterado.

## 9. Falhas herdadas da regressão Godot
São 7 falhas, todas causadas pelo `preload` de 4 scripts LAB ausentes em `tests/experiments/sim_eco_001/export_labs.gd`. Já existiam antes desta entrega e nenhuma vem de `sim_eco_003_ccd`. O log está em `results/logs/falhas_herdadas.log`.
