# localization/

Textos da interface separados do código (DEV-009): `pt_br.gd` e `en.gd`, só com constantes (`APP` e `CREATION`), com as mesmas chaves e os mesmos marcadores nos dois idiomas. Trazem os textos do aplicativo e os da criação.

Os textos de cada módulo ou área ficam em [`modules/`](modules/README.md), um fragmento por dono (DEV-027A).

Só a composição (`ui/composition/localization_setup.gd`) carrega estas tabelas; as telas usam as fachadas `ui/screens/app_text.gd`, `reason_text.gd` e `team_creation_text.gd`. Contrato: [docs/PREFERENCIAS-E-LOCALIZACAO.md](../docs/PREFERENCIAS-E-LOCALIZACAO.md).
