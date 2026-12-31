<!-- SPDX-FileCopyrightText: 2026 DINX Contributors -->
<!-- SPDX-License-Identifier: Apache-2.0 -->
# DINX First Run

`dinx-first-run` é o assistente de configuração inicial do DINX, em
GTK4/libadwaita. A janela central apresenta a marca DINX, progresso, navegação
Voltar/Continuar/Ignorar e quatro páginas: idioma e formatos, país e fuso
horário, posição da barra com prévias superior/inferior e configuração do dock.
O dock pode ser desativado ou colocado em cima, embaixo, à esquerda ou à
direita, com opções independentes de ocultação automática e reserva de espaço.
Não há seletor de
família de tema, variante ou cantos: a janela usa o estilo escuro padrão do
libadwaita, sem carregar CSS de prévia.

O helper `/usr/local/libexec/dinx-desktop-first-run` inicia o assistente uma
vez por conta, publica a localização na sessão e executa
`dinx-sync-session-theme`. O Calamares consome as preferências de instalação.

## Comportamento

- `${XDG_STATE_HOME:-$HOME/.local/state}/dinx/desktop-first-run-complete`
  marca a conclusão. Se já existe, o programa encerra com código 0 sem alterar arquivos.
- `$DINX_FIRST_RUN_PRESET` aceita um caminho absoluto para JSON com idioma,
  locale, fuso horário, barra, dock, `dock_auto_hide` e `dock_reserve_space`.
  Os campos antigos de tema são ignorados.
  Presets ausentes, relativos, ilegíveis ou corrompidos abrem a interface.
- Fechar antes de **Aplicar**, ou executar sem display, grava os padrões somente
  se não há `appearance.json`, cria o marcador e encerra com código 0.
  A sessão nunca é bloqueada nem há nova cobrança de configuração.
- **Aplicar** ou usar um preset atualiza os campos de idioma, locale, fuso,
  teclado, barra e dock. Em um `appearance.json` válido já existente, os campos de
  aparência personalizados e os campos desconhecidos são preservados.
  Se os valores não mudaram, o arquivo permanece intacto. A escolha também
  atualiza `[compositor] taskbar_position` em `rediwm/config.toml` sem alterar
  as demais opções e executa `rediwm-msg reload` quando há mudança. Se a
  sessão RediWM ainda não está ativa, a posição salva vale no próximo login.
  A configuração do dock também é aplicada à sessão ativa quando disponível.
  Se o dock estiver desligado, seu valor é `"dock":"none"`; o padrão inicial
  mantém o dock desligado até o usuário ativá-lo.
- **Voltar** mantém as seleções já feitas; **Ignorar** não muda uma configuração
  de barra existente.
- As preferências de instalação existentes nunca são substituídas. Ao fechar
  sem aplicar, um novo arquivo de preferências usa a localização já salva em
  `appearance.json`, quando válida, em vez de trocar o idioma pelos padrões.

## Saídas

Os arquivos usam escrita atômica, permissão `600` e diretórios novos com `700`:

- `$XDG_CONFIG_HOME/dinx/appearance.json`: entradas de localização, posição
  da barra e preferências do dock. Novos registros mantêm compatibilidade com a versão 1 do esquema,
  com `"theme":"adw-gtk3"`, `"variant":"dark"` e `"corners":"rounded"` fixos.
  Esses campos não oferecem configuração de tema pelo assistente.
- `$XDG_CONFIG_HOME/dinx/installer-preferences.json`: idioma, locale,
  fuso horário e teclado para o instalador, criado apenas quando ausente.
- `$XDG_STATE_HOME/dinx/desktop-first-run-complete`: marcador de conclusão.
- `$XDG_CONFIG_HOME/rediwm/config.toml`: posição da barra nativa do RediWM
  (`top` ou `bottom`), atualizada somente após Aplicar ou preset.

O assistente não escreve CSS de shell nem altera dconf ou tema GTK
personalizado. A sincronização dos toolkits pertence ao helper da sessão.

## CLI

```text
dinx-first-run --dry-run   # imprime o JSON do preset ou dos padrões, sem gravar arquivos
dinx-first-run --version   # imprime 0.1.0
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

Verifique a navegação **Idioma → Localização → Barra → Dock → Aplicar**, o botão
**Voltar**, **Ignorar**, as quatro posições do dock, suas opções de ocultação e
reserva de espaço, as prévias de barra superior/inferior, a ausência dos
controles de tema, o arquivo de preferências do instalador e o marcador.
Também verifique o fechamento antecipado, a preservação de aparência
personalizada e uma segunda execução com o marcador presente. Execute
`scripts/test_dinx_first_run_bar.sh` para verificar as duas posições e o
reload contra arquivos e IPC descartáveis, sem tocar na sessão real.
