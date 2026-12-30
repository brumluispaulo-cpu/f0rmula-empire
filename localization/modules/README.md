# localization/modules/

Textos de um módulo de regras ou de uma área da interface (DEV-027A §4.3). Uma pasta por dono (`economy`, `people`, `home`...), com `pt_br.gd` e `en.gd`, cada um só com `const TEXTS := {chave: texto}`.

- Toda chave começa com `<id>.`, o nome da pasta. Motivo de recusa: `<id>.reason.<código>`, com o código do comando.
- As mesmas chaves e os mesmos marcadores (`%s`, `%d`) nos dois idiomas.
- Uma chave existe numa só tabela, e um motivo tem um só dono em todas elas.

**Fragmento novo:** crie a pasta com os dois arquivos e acrescente uma linha por idioma em `FRAGMENTS`, em `ui/composition/localization_setup.gd`. Nada mais muda: as telas leem por `Text.t("<id>.chave")` e, os motivos, por `Reason.text(codigo)`.

Fragmento com erro (prefixo, repetição, idioma ausente, marcador diferente) fica de fora inteiro e registra um erro. Os outros continuam valendo.

Contrato: [docs/PREFERENCIAS-E-LOCALIZACAO.md](../../docs/PREFERENCIAS-E-LOCALIZACAO.md).
