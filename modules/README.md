# modules/

Módulos de jogo (empresa, pessoas, engenharia, garagem, mercado, competição, análises) sobre o núcleo.

| Módulo | Conteúdo |
| --- | --- |
| `calendar/` (DEV-013) | hora e fase atuais; avanço de vencimento em vencimento |

Os identificadores e as fronteiras de cada módulo administrativo estão na [DEV-011 §3](../docs/entregas/DEV-011.md); os contratos, em [CONTRATOS-TECNICOS.md §12](../docs/CONTRATOS-TECNICOS.md).

## Regras (verificadas)

- Um módulo importa só `core.result`, `core.domain`, `core.contracts` e os próprios arquivos. Nunca `core/application`, `simulation/`, `persistence/`, `ui/` nem outro módulo.
- Valem as proibições das camadas puras (cena, IO, tempo real, rede, renderização, aleatoriedade global, threads) e as de plataforma.
- O módulo escreve só a própria seção. Mudança no estado-base é um pedido em `baseOps`, aceito só do responsável pelo campo; efeito em outro módulo passa por evento.
- Leitura de outro módulo só por `ask`, com o módulo declarado em `dependsOn`.
- Sorteio só por `ctx.random`; data e hora só por `ctx.time` (a data também por `ctx.career`).

## Agendamento (DEV-013)

- Vencimentos são expostos em `<id>:next_due` e tratados em `calendar.due`; o módulo entra em `DEPENDS_ON` do `calendar`. Contrato completo em [CONTRATOS-TECNICOS.md §13.2](../docs/CONTRATOS-TECNICOS.md).
- Um item só pode ser agendado em posição posterior à atual. Conferir com `SimInstant.check_schedule` antes de guardar, em comando, assinante ou cascata.
- Guardar na seção pouco e em ordem de posição: o núcleo copia e valida todas as seções a cada passo. Preferir derivar o vencimento de uma regra a guardar uma lista de itens futuros, e não acumular os já processados.

## Para acrescentar um módulo

1. Criar `modules/<id>/` com uma função que devolve o descritor.
2. Acrescentar uma linha em `ui/composition/production_modules.gd`, depois dos módulos de que ele depende e antes do `calendar`.
3. Definir `initialSection` se saves anteriores ao módulo devem continuar abrindo. Sem ela, um save sem a seção é incompatível.
