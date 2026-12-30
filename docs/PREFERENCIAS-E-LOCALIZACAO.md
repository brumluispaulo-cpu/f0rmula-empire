# Preferências e localização (DEV-009)

Revisão 1.2 | 09/12/2026 (1.1: correções C01–C03 da auditoria; 1.2: A01–A02 da auditoria final, PR nº 59) | Contrato técnico das preferências do aplicativo, do arquivo de preferências e da localização pt-BR/en. A especificação é [entregas/DEV-009.md](entregas/DEV-009.md). Em caso de divergência, ela e o GDD prevalecem.

## 1. Preferências

Valem para o aplicativo inteiro, não para uma carreira. Não decidem regra de jogo, criação de carreira nem salvamento.

| Chave | Valores | Padrão | Efeito |
| --- | --- | --- | --- |
| `language` | `"pt_BR"`, `"en"` | `"pt_BR"` | Textos da interface (§4) |
| `textSize` | `"small"`, `"normal"`, `"large"` | `"normal"` | Perfil de texto do ThemeFactory (0,9×, 1,0×, 1,2×) |
| `maxFps` | `30`, `60` | `30` | `Engine.max_fps`, só pelo adaptador `ui/composition/platform_effects.gd` |
| `volumeEngines`, `volumeInterface`, `volumeAlerts` | inteiros 0..100 | `100` | Volume dos barramentos `Engines`, `Interface` e `Alerts` |

**Validação** ([core/contracts/preferences.gd](../core/contracts/preferences.gd)):

- O conjunto é fechado e exige exatamente as seis chaves.
- O tipo é exato: inteiro, não float; String, não StringName.
- Um valor fora do domínio recusa o conjunto inteiro; nada é corrigido em silêncio.

**Limite de quadros:** limita só a atualização da tela. `physics_ticks_per_second`, `time_scale`, o tempo de simulação e a aleatoriedade não são tocados. Nenhuma meta de FPS é afirmada para aparelho; a medição física fica para o DEV-010.

**Volumes:**

- Cada valor afeta só o seu barramento, que é criado se faltar e envia ao Master.
- Zero significa mudo: o barramento recebe `mute` e −80 dB, sem calcular log de zero.
- Os demais valores usam `linear_to_db(v/100)`; por exemplo, 50 dá cerca de −6,02 dB.
- Não há som, música nem motor de som nesta versão. A tela informa que os sons ainda não foram implementados.

**Qualidade gráfica:** uma única opção, otimizada. Não há modo bateria, conta, rede nem telemetria.

**Marca.** [NOME-001](NOME-001.md) · 22/12/2026. **Motorsport Empire** é o jogo e a modalidade é **Fórmula Empire** em pt-BR e **Formula Empire** em inglês. Empire Bronze, Empire Silver e Empire Gold correspondem às categorias de entrada, intermediária e elite. A DEV-012 deve conferir `app.name`, `credits.project`, `app.brand_note` e `team_creation.subtitle` nos dois idiomas. O subtítulo deve indicar Empire Bronze. A troca de nomes de exibição preserva o pacote Android e os identificadores internos.

## 2. Arquivo de preferências

[persistence/preferences/preferences_store.gd](../persistence/preferences/preferences_store.gd), em `user://preferences/`, separado de `user://careers/`. Não reutiliza o protocolo dos cinco slots.

| Arquivo | Papel |
| --- | --- |
| `settings.json` | Atual |
| `settings.prev.json` | Cópia anterior válida, usada na recuperação |
| `settings.tmp`, `settings.prev.tmp` | Temporários da gravação e da cópia anterior |
| `settings.rejected.json`, `settings.rejected.2.json`, `settings.rejected.3.json` | Arquivos inválidos ou de versão desconhecida, guardados (copiados e conferidos) ao serem substituídos com confirmação. Nunca são sobrescritos; bytes idênticos já guardados são reaproveitados; com os três nomes ocupados, a gravação é recusada (`rejected_full`) em vez de apagar algo |

**Formato físico v1.** O arquivo é JSON canônico, só com ASCII:

```json
{
	"preferences": {
		"language": "en",
		"maxFps": 60,
		"textSize": "large",
		"volumeAlerts": 0,
		"volumeEngines": 50,
		"volumeInterface": 100
	},
	"schemaVersion": 1
}
```

As chaves ficam em ordem alfabética, com tabulação e `\n` final. A leitura é estrita:

1. Bytes fora de ASCII imprimível, tab e LF são recusados antes do parser.
2. O documento passa pelo decodificador JSON estrito dos catálogos (`persistence/catalogs/strict_json_parser.gd`): RFC 8259 sem extensões, chave duplicada recusada, só inteiros canônicos, resultado `TYPE_INT` exato.
3. O conteúdo precisa ser idêntico à forma canônica dos valores validados. Formato diferente, como `60.0`, `1e2`, outra indentação ou vírgula sobrando, conta como corrompido.

O formato é JSON, e não um formato próprio, porque já existe um decodificador estrito revisado, e a comparação canônica fecha o que o parser do motor aceitaria.

**Leitura** (`load_prefs`, nunca altera arquivos):

| Estado | Quando | Valores efetivos |
| --- | --- | --- |
| `ok` | Atual válido | Do arquivo |
| `missing` | Sem arquivo | Padrões |
| `recovered` | Atual ausente ou inválido, anterior válido | Do anterior, com aviso |
| `corrupt` | Atual inválido, sem anterior válido | Padrões, com aviso |
| `unknown_version` | `schemaVersion` inteiro diferente de 1 | Padrões, com aviso |
| `io_error` | Leitura falhou | Padrões, com aviso |
| `preserved` | Atual ausente, anterior inválido ou desconhecido mantido | Padrões, com aviso (nunca `missing` com um arquivo guardado) |

O arquivo inválido ou de versão desconhecida nunca é apagado nem sobrescrito em silêncio. Para gravar com ele presente, o jogador precisa confirmar ("Guardar cópia e gravar" ou "Restaurar padrões"). Os bytes dele são copiados e conferidos num nome livre de `settings.rejected*.json` antes do commit.

**Gravação** (`save_prefs`, revisada em C01):

1. Grava o temporário, com flush e close.
2. Relê e valida o temporário.
3. Faz a cópia de segurança **sem tirar o atual do lugar**:
   - atual válido: copiado para `settings.prev.tmp`, conferido e renomeado para `settings.prev.json`, só se o anterior estiver ausente ou for válido. Um anterior inválido ou de versão desconhecida é preservado, e não se faz cópia nova;
   - atual inválido (com confirmação): bytes copiados e conferidos num nome livre de `settings.rejected*.json`.
4. **Commit:** `rename(temporário, atual)`, uma substituição atômica, sem janela com o atual ausente.
5. Relê o atual.

| Resultado | Situação |
| --- | --- |
| Falha antes do commit | `indeterminate: false`; o atual continua no lugar, intacto, e os temporários e cópias parciais criados na tentativa são removidos |
| Falha na releitura final | `commit_unverified`, `indeterminate: true`; o coordenador relê e, se o arquivo confere, conta como sucesso |

O motor não expõe fsync, então não há garantia contra perda de energia (pendência física do DEV-010). Abrir, fechar, cancelar, trocar de idioma ou aplicar preferências nunca grava save de carreira.

## 3. Tela de Configurações

Rota `settings`, acessível pelo menu inclusive com carreira em memória. Voltar leva ao menu.

A tela edita um **rascunho**; nada vale até "Aplicar":

| Ação ou situação | Comportamento |
| --- | --- |
| Voltar com alterações | Pede confirmação para descartar |
| Aplicar com sucesso | Passa a valer e fica gravado |
| Falha antes do commit | Nada muda, valem as anteriores. O motivo aparece traduzido e o rascunho fica na tela para tentar de novo |
| Gravação indeterminada | As preferências passam a valer na sessão, com o aviso de que a gravação não foi confirmada; "Aplicar" fica ativo para gravar de novo |
| Nova tentativa depois de indeterminado (C02) | Primeiro relê o arquivo para comprovar a gravação anterior. O resultado da tentativa **atual** decide: se ela falha antes do commit, o rascunho novo fica na tela, com o erro dela e, se ainda não comprovada, o aviso da incerteza anterior |
| Sem armazenamento | "Aplicar sem gravar" após confirmação. O aviso diz que vale só até fechar o aplicativo |
| Falha de acesso ao armazenamento (C03) | Com o armazenamento de produção presente, mas inacessível, aparece "Aplicar só nesta sessão", com confirmação. Não aparece para as recusas que pedem outra decisão (arquivo inválido sem confirmação, cópias guardadas cheias). Aplicar assim não apaga os avisos do arquivo (versão desconhecida, recuperado) nem uma incerteza anterior, e gravar depois continua pedindo as mesmas confirmações |
| Restaurar padrões | Pede confirmação e aplica. Nunca exclui carreira; vale como autorização para guardar e substituir um arquivo inválido |
| Situação do arquivo | Relida depois de cada falha antes do commit, para que a confirmação de substituição nunca fique obsoleta |
| Releitura inconclusiva (A01) | Se essa releitura falha por acesso (`io_error`), a **última classificação comprovada** continua valendo: o aviso dela (por exemplo, versão desconhecida) e a confirmação de substituição. A falha de leitura aparece num aviso **à parte**. Uma releitura conclusiva volta a classificar normalmente e limpa esse aviso |
| Texto ligado às preferências efetivas (A01) | O aviso do arquivo só diz "valem os padrões" ou "valem as anteriores" quando as preferências efetivas são exatamente essas. Depois de aplicar só na sessão (ou com gravação incerta), aparece a variante que descreve só o arquivo |
| Regravar o que vale só na sessão (A02) | Com armazenamento presente, depois de "Aplicar só nesta sessão", "Aplicar" fica ativo **sem nova edição**, para tentar gravar os mesmos valores, com as mesmas confirmações (inclusive a de substituição). Sem armazenamento algum, continua inativo |

**Reconstrução:** idioma e tamanho do texto refazem só a apresentação da rota atual, preservando foco e rolagem. Os modais abertos são invalidados. Sessão, slot, rascunho da criação, sequência e RNG não são tocados.

## 4. Localização

**Tabelas:** [localization/pt_br.gd](../localization/pt_br.gd) e [localization/en.gd](../localization/en.gd) são só constantes. A seção `APP` atende menu, créditos, slots, salvamentos, shell, Início, configurações e motivos `io.*`; a seção `CREATION` atende a criação da equipe. As chaves são estáveis, e os marcadores (`%s`, `%d`, `%02d`, `%%`) são os mesmos e na mesma ordem nos dois idiomas, conferidos por teste.

**Fragmentos (DEV-027A):** os textos de cada módulo ou área ficam em [localization/modules/](../localization/modules/README.md), com chaves que começam pelo nome do dono (`economy.ledger.loan_principal`). A composição junta tudo e confere prefixo, repetição, paridade entre os idiomas, marcadores e dono único de cada motivo. Fragmento com erro fica de fora inteiro e registra um erro; o jogo abre.

- `Text.t(chave)` procura em `APP` e nos fragmentos, primeiro no idioma atual e depois em pt-BR. O prefixo não decide onde procurar.
- Texto novo de módulo ou área vai para o fragmento, não para `pt_br.gd` e `en.gd`.

**Motivos de recusa:** `ui/screens/reason_text.gd` traduz o código de um comando, de uma cotação ou de uma resposta, sem que a tela saiba o dono: `Reason.text(codigo)`. No fragmento, a chave é `<id>.reason.<código>`. Sem texto próprio, cai no genérico, e o código nunca aparece.

- Todo motivo do código está classificado em `tests/fixtures/ui/reason_table.gd`. Motivo novo sem linha ali reprova a suíte.
- Classes: do jogador, de resposta e defensivo exigem texto nos dois idiomas; técnico não leva texto, e a tabela diz por quê.
- Motivo não se monta com texto somado ou formatado: o teste não conseguiria lê-lo, e reprova.

**Fachadas:** `ui/screens/app_text.gd` e `team_creation_text.gd` continuam sendo a única porta das telas, sem fonte concorrente. O idioma atual fica em `ui/screens/ui_locale.gd`. As tabelas são instaladas pela composição (`ui/composition/localization_setup.gd`); a UI não carrega `localization/`, não lê arquivo e não usa o locale do sistema nem o TranslationServer. Os testes reinstalam o pt-BR antes e depois de cada teste.

**Fallback:**

- Chave ausente no idioma atual usa o pt-BR.
- Chave ausente também em pt-BR devolve "", nunca a chave interna. O teste de cobertura impede que isso aconteça nas telas.
- Motivos técnicos aparecem como texto `io.*` ou `reason.*`; um código desconhecido vira um texto genérico e nunca vai para a tela.

**Catálogos:**

- Os nomes vêm dos campos do próprio catálogo (`nameEn`, `profileNameEn`, `referenceNameEn`). Em inglês, se o campo estiver vazio, usa-se o pt-BR; nenhum nome é inventado.
- Nomes próprios cujo `nameEn` é igual ao português (por exemplo, "Velmora Participações") ficam como estão, porque são dados oficiais.
- Os dados oficiais não foram alterados.

**Números e datas:**

| Item | pt-BR | en |
| --- | --- | --- |
| Moeda (USD) | `US$ 1.400.000,50` | `US$ 1,400,000.50` |
| Data do jogo | "Temporada 1 · dia 03/02" | "Season 1 · day 03/02" |

Na moeda, só a apresentação muda; os centavos e o estado não. Na data, a ordem é a mesma (dia/mês) nos dois idiomas.

**Não traduzido:** nome do jogador, IDs, seed e o texto original da licença do motor.
