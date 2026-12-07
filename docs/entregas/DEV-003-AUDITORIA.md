# DEV-003 — Parecer de auditoria técnica

Resultado final: **APROVADO TECNICAMENTE** | Auditor: ChatGPT | Data: 07/12/2026
PR: [#6](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/6) | Branch: `dev/003-ui-theme` | Base: `main` @ `24cc98f5bb7510424fb9a9e001b7646c446cc930`
**Commit auditado (final): `1c079ae`** (`1c079aef3599d57e81ad521cd1804e36075ff32c`, DEV-003: correções C01–C04 da auditoria técnica)

O commit de providências documentais posterior ao auditado altera apenas documentação (`docs/`). Não muda código, testes, cenas, configuração, GDD, paleta nem arquitetura.

## Histórico das auditorias

| Rodada | Commit | Resultado | Registro |
| --- | --- | --- | --- |
| 1ª | `61411a8` | **Correções solicitadas, merge não autorizado.** CI aprovado (run 47736965161: 127/127 testes, 1.705 asserções, smoke 12/12). Paleta e direção visual aprovadas; sem reformulação visual ou arquitetural. A revisão estática e visual apontou C01–C04 | [Comentário 7477166066](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/6#issuecomment-7477166066) |
| 2ª | `1c079ae` | **Aprovado tecnicamente.** Runs 47788894097 (PR) e 47788885389 (push) verdes: smoke 12/12, 138/138 testes, 1.901 asserções, 0 erros fora de testes, 0 avisos; 11 testes novos com 196 asserções. Capturas 03, 05, 05b e 08 atualizadas e visualizadas | [Comentário 7477570412](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/6#issuecomment-7477570412) |

## Correções obrigatórias da 1ª rodada (aceitas na 2ª)

| ID | Correção | Situação | Observação do auditor |
| --- | --- | --- | --- |
| DEV-003-C01 | Segurança numérica do gráfico e do progresso | Aceita | Faixa e normalização em double, amplitude não finita protegida, comparação exata int × int e preservação textual de inteiros. A representação gráfica e o arredondamento textual de floats extremos continuam aproximados: refinar a formatação conforme a necessidade dos relatórios reais, sem bloquear a fundação |
| DEV-003-C02 | Espaço reservado para o indicador de ordenação da tabela | Aceita | 3 perfis e 2 sentidos; captura 05 confirma a seta visível |
| DEV-003-C03 | Diálogo dentro da área segura | Aceita | Texto rolável e ações acessíveis nos cenários testados; foco e cancelamento preservados; captura 08 confirma o cenário |
| DEV-003-C04 | Navegação responsiva sem reconstrução | Aceita | Estrutura fixa; identidade, foco e seleção testados; a reserva da barra evita quebra indevida de palavras |

Também foram aceitos: as alterações dos contratos de T06 e T07, a inclusão da captura 08 no T10 (justificativas no relatório §14.5), a preservação da suíte anterior e o defeito adicional de rolagem corrigido dentro do escopo (relatório §14.3).

Detalhes, evidências e testes: [DEV-003-RELATORIO.md](DEV-003-RELATORIO.md) §14.

## Recomendações (não implementar agora)

Mantidas conforme o parecer da 1ª rodada:

| ID | Recomendação | Prazo |
| --- | --- | --- |
| R-DEV003-01 | Medir o desempenho da tabela (sem virtualização) antes de relatórios grandes | Antes de relatórios grandes |
| R-DEV003-02 | Ordem explícita de foco nas telas reais | DEV-007 |
| R-DEV003-03 | Slider, dropdown, abas e toast quando forem necessários | Quando uma entrega precisar |
| R-DEV003-04 | Avaliar a formalização do contrato de navegação | DEV-007 |

## Android

- Validação física de toque, densidade, legibilidade e área segura, e o APK oficial com Gradle e minSdk 29, são **obrigatórios até o DEV-010**.
- O APK interno da vitrine (minSdk 24, exclusivamente interno) foi gerado sobre `61411a8` e **não representa automaticamente o código corrigido**. Não se declara teste físico atualizado sem novo build e novo teste.

## Pendências preservadas

- DEV-001: P01–P06 ([DEV-001-AUDITORIA.md](DEV-001-AUDITORIA.md)), com P05/P06 no DEV-010 e a recomendação de definir o applicationId antes do DEV-008.
- DEV-002: R01–R07, com os prazos de [DEV-002-AUDITORIA.md](DEV-002-AUDITORIA.md).
- DEV-003: R-DEV003-01 a 04 (acima).

## Limitações declaradas pelo auditor

Análise estática, logs e quatro capturas atualizadas. O auditor não reexecutou Godot, APK nem mutações e não fez merge nem alteração de código.

## Autorização

Providências definidas no parecer da 2ª rodada e autorizadas pelo criador em 07/12/2026:

1. Registrar este parecer.
2. Atualizar o relatório e a descrição do PR nº 6, preservando as pendências anteriores e o SHA auditado.
3. Executar o CI após o commit exclusivamente documental.
4. Com o CI aprovado, integrar o PR nº 6 por *merge commit*.
5. Verificar o CI na `main` e informar o SHA do merge e os resultados.

O DEV-004 não será iniciado antes da especificação técnica do ChatGPT. Não há alteração de GDD, arquitetura ou escopo.
