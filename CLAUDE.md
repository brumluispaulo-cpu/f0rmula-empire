# CLAUDE.md — instruções permanentes do executor (Claude Code)

Revisão 1.0 | 07/12/2026 | Origem: instrução do criador sobre o uso do Claude Code Game Studios 1.3.0, com base em [`docs/REFERENCIAS-EXTERNAS.md`](docs/REFERENCIAS-EXTERNAS.md) (REF-001).

**Este arquivo é operacional, não normativo.** As regras de jogo, os parâmetros, a arquitetura e o fluxo vêm de `GDD-MESTRE.md`, `GDD-CONSOLIDADO.md`, `REGISTRO-DE-DECISOES.md`, `ARQUITETURA-TECNICA.md`, `PLANO-DE-DESENVOLVIMENTO.md` e das especificações em `docs/entregas/`. Se algo aqui divergir delas, elas prevalecem.

## Fluxo de trabalho

- Uma branch e um PR por entrega (`dev/NNN-...` para entregas, `docs/...` para documentação), conforme [`docs/PROCEDIMENTO-PROTECAO-MAIN.md`](docs/PROCEDIMENTO-PROTECAO-MAIN.md). Nada de commit direto na `main`, nem merge sem CI aprovado, parecer de auditoria e autorização do criador.
- Convenções de código e testes: [`docs/PADROES-DE-CODIGO.md`](docs/PADROES-DE-CODIGO.md). Testes: `GODOT=/caminho/Godot_v4.7.2-stable_linux.x86_64 tools/run_tests.sh`.

## Referência complementar: Claude Code Game Studios 1.3.0 (REF-001)

Versão fixada 1.3.0, origem, hashes e licença registrados em [`docs/REFERENCIAS-EXTERNAS.md`](docs/REFERENCIAS-EXTERNAS.md). Usar outra versão exige novo registro.

### Recursos autorizados

| Recurso | Caminho no pacote | Uso típico |
| --- | --- | --- |
| `code-review` | `.claude/skills/code-review/SKILL.md` | Revisão complementar antes de encaminhar cada PR |
| `tech-debt` | `.claude/skills/tech-debt/SKILL.md` | Dívida técnica ao fim das releases |
| `perf-profile` | `.claude/skills/perf-profile/SKILL.md` | Metas de desempenho (029F, DEV-010) |
| `security-audit` | `.claude/skills/security-audit/SKILL.md` | Saves e validação de entrada (DEV-008) |
| `localize` | `.claude/skills/localize/SKILL.md` | Textos pt-BR e en (DEV-009) |
| `ux-review` | `.claude/skills/ux-review/SKILL.md` | Telas e componentes (DEV-003, DEV-007) |
| `godot-gdscript-specialist` | `.claude/agents/godot-gdscript-specialist.md` | GDScript tipado e idiomático |
| `engine-reference/godot` | `docs/engine-reference/godot/` | Mudanças e APIs do Godot 4.5–4.7 |

Nenhum outro recurso do pacote está autorizado.

### Onde ficam os recursos

- Os recursos ficam **fora deste repositório**, num ambiente auxiliar (por exemplo `/root/ccgs-1.3.0-ref/`), extraídos do zip fornecido pelo criador depois de conferir o SHA-256 registrado. Extrair só os oito recursos acima e o `LICENSE`.
- Os arquivos são lidos como texto de consulta. Não registrá-los como skills ou agentes do Claude Code: os `SKILL.md` do pacote trazem uma linha de pré-processamento que executa `hooks/yaml-helper.sh` ao serem carregados.
- Referências internas do pacote a caminhos como `production/`, `design/`, `.claude/docs/` ou a outros skills e agentes não existem aqui e são ignoradas. O equivalente local são os documentos em `docs/` e `docs/entregas/`.
- Em ambiente efêmero (sessão na nuvem), a extração se refaz a cada sessão a partir do zip. Se o zip não estiver disponível, registrar a limitação no relatório.

### Instruções permanentes

1. Não instalar o framework no repositório, nem completo nem parcialmente (nada de `.claude/skills`, `.claude/agents`, `.claude/hooks`, `CLAUDE.md` do pacote, templates ou configurações dele).
2. Não executar automaticamente hooks, scripts ou automações externas do pacote.
3. Usar os recursos especializados antes, durante e depois da implementação, conforme a pertinência para a entrega.
4. Fazer a revisão complementar de código (`code-review`, com `godot-gdscript-specialist` e `engine-reference/godot` quando houver GDScript) antes de encaminhar cada PR ao ChatGPT.
5. Registrar nos relatórios de entrega (seção "Revisão complementar") ou em comentário no PR os recursos usados, os problemas encontrados e as recomendações aplicadas. Acrescentar uma linha no "Registro de uso" de `docs/REFERENCIAS-EXTERNAS.md`.
6. Preservar o GDD, a arquitetura, os parâmetros e as decisões aprovadas.
7. Não implementar recomendações que ampliem o escopo sem autorização. Achado fora do escopo vira pendência para decisão do criador, com identificador próprio, e não é corrigido por conta própria.
8. Em caso de divergência, a documentação oficial do Godot 4.7 prevalece. A referência de motor do pacote declara corte de conhecimento em maio de 2025. Se `docs.godotengine.org` estiver bloqueado, consultar a fonte oficial em `raw.githubusercontent.com/godotengine/godot-docs/4.7/` ou a referência de classes do Godot 4.7.2-stable, e registrar isso.
9. A revisão complementar não substitui a auditoria independente do ChatGPT.
10. Toda recomendação técnica se apoia em teste ou evidência verificável (reprodução, log, captura).
