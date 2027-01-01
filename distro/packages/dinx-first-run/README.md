<!-- SPDX-FileCopyrightText: 2026 DINX Contributors -->
<!-- SPDX-License-Identifier: Apache-2.0 -->
# DINX First Run

`dinx-first-run` é o assistente de configuração inicial do DINX, em
GTK4/libadwaita. A janela central apresenta a marca DINX, progresso, navegação
Voltar/Continuar/Ignorar e seis páginas: idioma e formatos, país e fuso
horário, posição da barra, dock, aparência e modo da área de trabalho.
O dock pode ser desativado ou colocado em cima, embaixo, à esquerda ou à
direita, com opções independentes de ocultação automática e reserva de espaço.
A aparência permite escolher claro/escuro e cantos arredondados/quadrados,
com prévia imediata no assistente, sem mudar a sessão antes de **Aplicar**.
A área de trabalho oferece **Clássico** (janelas flutuantes), **Ampliado / Canvas**
(área ampliada para distribuir e navegar entre janelas) e **Lado a lado / Tiled**
(janelas organizadas sem sobreposição). Não há seletor de família de tema;
temas personalizados existentes são preservados.

O helper `/usr/local/libexec/dinx-desktop-first-run` inicia o assistente uma
vez por conta, publica a localização na sessão e executa
`dinx-sync-session-theme`. O Calamares consome as preferências de instalação.

## Comportamento

- `${XDG_STATE_HOME:-$HOME/.local/state}/dinx/desktop-first-run-complete`
  marca a conclusão. Se já existe, o programa encerra com código 0 sem alterar arquivos.
- `$DINX_FIRST_RUN_PRESET` aceita um caminho absoluto para JSON com idioma,
  locale, fuso horário, barra, dock, `dock_auto_hide`, `dock_reserve_space`,
  `variant` (`light`/`dark`), `corners` (`rounded`/`square`) e `desktop_mode`
  (`classic`/`canvas`/`tiling`). Campos ausentes ou valores desconhecidos usam
  os padrões. A família `theme` não é selecionada pelo preset.
  Presets ausentes, relativos, ilegíveis ou corrompidos abrem a interface.
- Fechar antes de **Aplicar**, ou executar sem display, grava os padrões somente
  se não há `appearance.json`, cria o marcador e encerra com código 0.
  A sessão nunca é bloqueada nem há nova cobrança de configuração.
- **Aplicar** ou usar um preset atualiza os campos de idioma, locale, fuso,
  teclado, barra, dock, variante, cantos e modo da área de trabalho. Em um
  `appearance.json` válido já existente, a família de tema personalizada
  e os campos desconhecidos são preservados.
  Se os valores não mudaram, o arquivo permanece intacto. A escolha também
  atualiza `[compositor] taskbar_position` em `rediwm/config.toml` sem alterar
  as demais opções e executa `rediwm-msg reload` quando há mudança. Se a
  sessão RediWM ainda não está ativa, a posição salva vale no próximo login.
  A configuração do dock também é aplicada à sessão ativa quando disponível.
  Após validar as preferências salvas, o assistente executa
  `/usr/libexec/dinx-first-run/apply-rediwm-appearance`, sem argumentos,
  para atualizar RediWM e sincronizar GTK/Qt. Para testes isolados, substitua
  esse caminho com `DINX_FIRST_RUN_APPEARANCE_HELPER` (caminho absoluto).
  Se o dock estiver desligado, seu valor é `"dock":"none"`; o padrão inicial
  mantém o dock desligado até o usuário ativá-lo.
- **Voltar** mantém as seleções já feitas; **Ignorar** e fechar a janela não
  mudam uma configuração existente nem executam os helpers de aplicação.
  Ao reabrir sem marcador, o assistente recupera as preferências salvas.
- As preferências de instalação existentes nunca são substituídas. Ao fechar
  sem aplicar, um novo arquivo de preferências usa a localização já salva em
  `appearance.json`, quando válida, em vez de trocar o idioma pelos padrões.

## Saídas

Os arquivos usam escrita atômica, permissão `600` e diretórios novos com `700`:

- `$XDG_CONFIG_HOME/dinx/appearance.json`: localização, barra, dock e aparência.
  Novos registros mantêm a versão 1 do esquema, com padrões
  `"theme":"adw-gtk3"`, `"variant":"dark"`, `"corners":"square"`,
  `"desktop_mode":"classic"` e `"dock":"none"`.
- `$XDG_CONFIG_HOME/dinx/installer-preferences.json`: idioma, locale,
  fuso horário e teclado para o instalador, criado apenas quando ausente.
- `$XDG_STATE_HOME/dinx/desktop-first-run-complete`: marcador de conclusão.
- `$XDG_CONFIG_HOME/rediwm/config.toml`: posição da barra, variante, cantos
  e modo da área de trabalho, atualizados somente após Aplicar ou preset.

A prévia usa o estilo nativo libadwaita e um contorno local; não grava CSS
na conta. A aplicação à sessão pertence aos helpers empacotados e à
sincronização dos toolkits.

## CLI

```text
dinx-first-run --dry-run   # imprime o JSON do preset ou dos padrões, sem gravar arquivos
dinx-first-run --version   # imprime 0.2.0
```

Idiomas aceitos e valores padrão:

| Idioma | Locale | Teclado | Localização padrão |
| --- | --- | --- | --- |
| `en-US` | `en_US.UTF-8` | `us` | `America/New_York` |
| `pt-BR` | `pt_BR.UTF-8` | `br` | `America/Sao_Paulo` |
| `fr` | `fr_FR.UTF-8` | `fr` | `Europe/Paris` |
| `de` | `de_DE.UTF-8` | `de` | `Europe/Berlin` |
| `nl` | `nl_NL.UTF-8` | `nl` | `Europe/Amsterdam` |
| `da` | `da_DK.UTF-8` | `dk` | `Europe/Copenhagen` |
| `pt-PT` | `pt_PT.UTF-8` | `pt` | `Europe/Lisbon` |
| `es` | `es_ES.UTF-8` | `es` | `Europe/Madrid` |
| `it` | `it_IT.UTF-8` | `it` | `Europe/Rome` |
| `en-GB` | `en_GB.UTF-8` | `gb` | `Europe/London` |
| `uk` | `uk_UA.UTF-8` | `ua` | `Europe/Kyiv` |
| `ja` | `ja_JP.UTF-8` | `jp` | `Asia/Tokyo` |
| `zh-CN` | `zh_CN.UTF-8` | `cn` | `Asia/Shanghai` |
| `zh-TW` | `zh_TW.UTF-8` | `tw` | `Asia/Taipei` |

A localização independe do idioma. As listas de países e fusos vêm de
`iso3166.tab` e `zone.tab` do tzdata; os locales UTF-8 vêm de
`/usr/share/i18n/SUPPORTED`, filtrados pelas famílias de idiomas acima.
Há uma tabela interna de fusos para imagens sem essas bases.

## Compilação

```sh
zig build -Dcpu=baseline -Doptimize=ReleaseSafe --prefix ./stage
```

Execute no diretório deste pacote. Requer Zig 0.17 e os cabeçalhos de
desenvolvimento de GTK4 e libadwaita.

## Verificação da interface

Use diretórios XDG temporários, sem preset e sem marcador anterior, para abrir
a interface real sem alterar a conta atual:

```sh
sandbox=$(mktemp -d)
mkdir -m 700 "$sandbox/config" "$sandbox/state" "$sandbox/runtime"
env -u DINX_FIRST_RUN_PRESET HOME="$sandbox" \
  XDG_CONFIG_HOME="$sandbox/config" XDG_STATE_HOME="$sandbox/state" \
  XDG_RUNTIME_DIR="$sandbox/runtime" GDK_BACKEND=x11 GSK_RENDERER=cairo \
  DINX_FIRST_RUN_REDUCED_MOTION=1 \
  xvfb-run -a -s '-screen 0 1024x768x24' \
  dbus-run-session -- ./stage/bin/dinx-first-run
```

O Xvfb mantém uma interface interativa: automatize o teclado ou capture a
janela no mesmo display. Alternativamente, lance `Xvfb :99 -screen 0 1024x768x24`
separadamente e use `DISPLAY=:99` no lugar de `xvfb-run` para compartilhar o
display com a ferramenta de inspeção. A variável `DINX_FIRST_RUN_REDUCED_MOTION=1`
desativa animações e facilita capturas; não altera as páginas.

Verifique a navegação **Idioma → Localização → Barra → Dock → Aparência →
Área de trabalho → Aplicar** e o progresso de seis etapas. Escolha claro e
cantos arredondados, avance, volte e confira que a prévia mantém a seleção.
Repita para os três modos da área de trabalho, as posições do dock e as
prévias da barra. Verifique **Ignorar** e o fechamento após mudar seleções:
um `appearance.json` existente deve permanecer idêntico. Remova apenas o
marcador no sandbox para conferir a recuperação dos valores salvos ao reabrir.

Execute a partir da raiz do repositório, com o binário recém-compilado:

```sh
bash scripts/check_dinx_first_run.sh
bash scripts/smoke_dinx_first_run_dock.sh distro/packages/dinx-first-run/stage/bin/dinx-first-run
bash scripts/smoke_dinx_first_run_appearance.sh distro/packages/dinx-first-run/stage/bin/dinx-first-run
bash scripts/test_dinx_first_run_bar.sh
```

O smoke de aparência verifica as 12 combinações, recuperação de valores,
preservação de temas e campos desconhecidos, marcador, saída sem display
e aplicação somente após persistência válida. Os helpers são substituídos
por processos descartáveis; os testes não alteram a sessão real.
