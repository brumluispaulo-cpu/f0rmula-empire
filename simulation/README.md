# simulation/

Simulação determinística, sem renderização nem dependência de UI ou persistência. Contratos em [`docs/CONTRATOS-TECNICOS.md`](../docs/CONTRATOS-TECNICOS.md) §7–9.

- `rng_pm48271.gd` — PRNG `pm48271-v1` (Park–Miller 48271), seed validada, amostragem sem viés, estado versionado capturável e restaurável. Implementa `core/contracts/ports/random_source_port.gd`.
- `logical_clock.gd` — relógio lógico: ticks inteiros, 1 tick = 500 ms simulados (029E.2.03), avanço explícito, overflow detectado, pausa sem ticks.

O motor esportivo (física, desgaste, classificação, IA) tem especificação própria e não está aqui.
