1. FEM-CDX · SIM-ECO-004 · continuação 13 · rev. 2.1 · parada no portão C3
2. Branch `exp/sim-eco-004-cdx`
3. SHA do modelo `e82e16691078422e3dc230274d85028a227ab7cb`
4. [PR #100 em rascunho](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/100)
5. Testes próprios 107/107. Suíte #99 956/957, uma falha nova e zero esperadas por contrato.
6. [CI do PR](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/100/checks) separada do portão local
7. D26-A reprovado no determinismo do diretório. D26-B falhou em crises anuais e idade.
8. Três problemas principais foram a inclusão da telemetria nos dados, os atrasos e a persistência da vantagem por idade em módulo.
9. Apenas duas sementes. Sem inferência para 128 mundos ou PDF integral.
10. Próxima ação proposta ao coordenador é separar os logs de recursos dos dados comparados e revalidar o portão sem mudar o oráculo.

## Evidência da parada

Fonte PR #98 em `3d6522f28226f1abe797ac8caff7cd1313656bef`. Os cinco SHA-256 em fontes.sha256 conferiram antes da implementação. C3 executou A0 V2 por 100 anos, 42 equipes e dois mundos. Os 8.400 registros passaram nas verificações locais de conservação, limites, igualdade de decisão e cadeia produtiva. O teste de igualdade usa o jogador e uma cópia IA nas mesmas condições. O teste técnico compara as unidades instaladas antes e depois de testar. Os testes locais incluem D01–D25.

O verificador interno compara os fluxos anuais, eventos e caixa. A mensagem de sucesso em piloto.log se limita a esses arquivos. O teste externo `test_dados_determinismo_byte_a_byte` compara também os demais arquivos, exceto logs com extensão .log. Incluí os tempos e o pico de memória em recursos.txt dentro de cada lote. Só esses dois arquivos variaram. A comparação completa está em contrato.log e piloto/pares.sha256, primeiro a execução original e depois a repetição, em ordem de caminho. Os arquivos de telemetria foram preservados. Não houve alteração do teste nem nova tentativa após a falha.

| Mundo | Execução | Tempo s | CPU s | Pico KiB |
|---|---|---:|---:|---:|
|530001|Original|276,55|271,71|223876|
|530001|Repetição|270,26|267,61|229292|
|530002|Original|276,87|272,13|223960|
|530002|Repetição|268,24|265,65|231632|

## C2 publicado e C3

| Mundo | GPs Bronze C2 → C3 | Anos acima de 10% de crise C2 → C3 | Bronze chegou à Gold C2 → C3 | HHI Gold C2 → C3 |
|---|---|---|---|---|
|530001|24 → 23|27 → 12|37,5% → 37,5%|0,0896 → 0,0672|
|530002|24 → 22|26 → 9|62,5% → 37,5%|0,0736 → 0,0656|

C3 atingiu o mínimo de participação nos dois mundos. O pico de crise foi 14,29% em ambos. Só a Bronze de 530001 reduziu à metade o módulo da correlação idade × pontos. Passaram nos dois mundos as metas de insolvência inicial, pequenas da Bronze, mercado nos três anos, acesso, HHI, número de campeãs e concentração por perfil. Ver piloto/saude.csv, metas.csv, idade.csv, titulos.csv e perfis.csv, comparáveis a fase12/C2. Os resultados são descritivos. A falha em B não causou a parada.

## Implementação e D55

D53 mantém uma versão por componente, com exceção inicial dos ausentes D09. D54 adapta o projeto, sem reaproveitar unidades incompatíveis. As hipóteses são desempenho normalizado pela metade, confiabilidade ×0,6, durabilidade e complexidade constantes e estimativa exata. D56 retém o melhor resultado estimado pelas prioridades no mesmo projeto, até duas revisões a 20% do custo e 25% do prazo.

Antes, a IA agendava somente supercomputador próprio por projeto. Hoje o supercomputador pode testar um projeto ou todos no modo integrado quando há projetos simultâneos. O túnel atua nos projetos aerodinâmicos do carro, hipótese da coordenação. A cobrança ocorre uma vez por teste, sem multiplicação pelas unidades. O algoritmo prioriza túnel em aerodinâmica e recorre ao serviço externo após a cota interna. Em pista a fórmula usa fator 1,2 e há tratamento de confiabilidade, mas a IA continua sem agendar pista. Não houve teste de pista no C3.

| Teste | Bronze próprio US$ | Bronze externo US$ | Unidade |
|---|---:|---:|---|
|Supercomputador|10.000|25.000|projeto ou carro|
|Túnel|20.000|50.000|carro|
|Pista|40.000|40.000|carro|

Valores do ano 1. Silver ×3 e Gold ×8, corrigidos pela inflação. Os registros em eventos.csv.zst usam centavos nominais e identificam os testes pelo componente que motivou a decisão. O escopo e a propriedade estão em motivo. A tabela anual contém contagens por componente alcançado. A única execução interrompida antes de produzir lotes foi para corrigir o rótulo de fabricação adaptada na instrumentação.

## Reprodução do diagnóstico

No diretório do experimento com Python 3.12.14 e requirements.txt, use `python -B -m unittest -v`. Para reproduzir a execução dupla em uma cópia limpa sem dados pré-existentes, o comando é `python -B fase13_run.py piloto`. Diretórios numéricos já verificados são reutilizados. Os lotes unitários permitem retomar por semente. A suíte intacta de a2f28f5 usou pytest 9.2.0 com os argumentos abaixo, a partir do experimento. A verificação preliminar com dados antigos C2 passou 957/957 e não substitui C3.

```
python -B -m pytest /tmp/s10/tests/experiments/sim_eco_004_contract --model-path "$PWD" --rootdir=/tmp/s10 --data-path fase13/lotes --data-path-rerun /tmp/c3-replay
```

O manifesto SHA256SUMS na raiz do experimento cobre código, logs e dados. Não foi emitido PORTAO. A execução integral permanece bloqueada.
