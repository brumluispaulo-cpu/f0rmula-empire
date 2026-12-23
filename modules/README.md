# modules/

Módulos de jogo (empresa, pessoas, engenharia, garagem, mercado, competição, análises) sobre o núcleo.

Vazio: a DEV-011 entregou os contratos, não os módulos. Os identificadores e as fronteiras de cada módulo administrativo estão na [DEV-011 §3](../docs/entregas/DEV-011.md); os contratos, em [CONTRATOS-TECNICOS.md §12](../docs/CONTRATOS-TECNICOS.md).

## Regras (verificadas)

- Um módulo importa só `core.result`, `core.domain`, `core.contracts` e os próprios arquivos. Nunca `core/application`, `simulation/`, `persistence/`, `ui/` nem outro módulo.
- Valem as proibições das camadas puras (cena, IO, tempo real, rede, renderização, aleatoriedade global, threads) e as de plataforma.
- O módulo escreve só a própria seção. Mudança no estado-base é um pedido em `baseOps`, aceito só do responsável pelo campo; efeito em outro módulo passa por evento.
- Leitura de outro módulo só por `ask`, com o módulo declarado em `dependsOn`.
- Sorteio só por `ctx.random`; data só por `ctx.time` ou `ctx.career`.

## Para acrescentar um módulo

1. Criar `modules/<id>/` com uma função que devolve o descritor.
2. Acrescentar uma linha em `ui/composition/production_modules.gd`, depois dos módulos de que ele depende.
3. Definir `initialSection` se saves anteriores ao módulo devem continuar abrindo. Sem ela, um save sem a seção é incompatível.
