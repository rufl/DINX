# Arquitetura da DINX

[Português (Brasil)](architecture.md) · [English](../architecture.md)

## Princípios

1. **Integração profunda, dependências fracas.** Os aplicativos compartilham contratos e experiência sem exigir toda a distribuição em tempo de execução.
2. **Componentes de baixo nível comprovados.** Terminal, edição, parsing e ferramentas de linguagem são pontos de integração, não motivos para reimplementar subsistemas maduros.
3. **O sistema inicializável é o primeiro produto.** Instalação, login, recuperação e atualização devem ser testáveis antes de ampliar o payload.
4. **Operações privilegiadas restritas.** Interfaces não podem transformar entrada arbitrária em comandos privilegiados.
5. **Tarefas comuns no primeiro boot.** Handlers, mídia, diagnóstico, recuperação e fontes de pacotes devem ter um caminho funcional ou estado indisponível explícito.
6. **Padrões antes de lock-in.** A DINX usa XDG, Wayland, PipeWire, D-Bus, entradas desktop e interfaces dinit documentadas.
7. **Evidência antes de afirmações.** Recursos enviados têm gate estático, fixture, CI, QEMU ou hardware físico; caminhos experimentais permanecem identificados.

## Camadas do sistema

```text
Aplicativos DINX
  Qhostty · QTerminal · TuxManager · Pori · Octopi · Shelly · dinx-greeter · dinx-first-run

Contratos compartilhados
  Temas Orchis/Skeuos GTK + qt6ct · XDG · .desktop · $TERMINAL · D-Bus padrão

Sessão do desktop
  Wayland · RediWM (compositor, painel, menu inicial, rediwm-files, configurações, monitor, editor, PDF, player)

Fundação
  Artix Linux · dinit · kernel · Mesa/Vulkan · PipeWire · D-Bus · portais · polkit

Release e validação
  manifestos · assinatura · build ISO · checksums · VM · relatórios de hardware
```

## Fundação da distribuição

O alvo é Artix Linux com dinit em x86_64. A imagem base fornece:

- ISO inicializável e caminho de instalação documentado;
- login gráfico (`dinx-greeter` via `greetd`) com TTY de recuperação;
- rede, PipeWire, D-Bus, portais, polkit e gráficos acelerados;
- Pori para discos/montagens sobre UDisks2, com serviços persistentes dinit em `/etc/dinit.d`;
- RediWM como compositor Wayland, painel, menu inicial, gerenciador de arquivos `rediwm-files` (handler padrão de `inode/directory`), configurações, monitor de sistema, editor, PDF e player integrados;
- LXQt Archiver para abrir/criar/extrair arquivos compactados e GParted para particionamento independente;
- manifestos que identificam cada entrada específica da DINX;
- snapshot reproduzível em ambiente de build limpo.

Pacotes upstream são preferidos. Pacotes e patches específicos da DINX permanecem pequenos, explícitos e identificáveis.

## Limites dos aplicativos

### Deetty e Dintor

Deetty é responsável pela janela, preferências, atalhos, abas/painéis e sessões de terminal. Seu núcleo Zig possui parsing VT, células Unicode, cursor/modos, scrollback limitado, seleção, paste e ciclo de vida PTY. O pacote `ghostty-vt-runtime` fornece somente o adaptador VT público do Ghostty; o aplicativo de terminal Ghostty não faz parte do payload da DINX.

Dintor é um editor leve, não um IDE completo. Seus limites são estado/UI Zig, motor de edição, parser de sintaxe, cliente LSP, status/diff Git limitado e abertura XDG. O ZLS é um pacote opcional para projetos Zig; C/C++ pode usar `clangd` quando o pacote opcional `clang` estiver instalado. O editor escolhe o esquema por `DINX_COLOR_SCHEME` ou `DINTOR_THEME` e usa o esquema escuro DINX por default. Ele continua funcional sem serviço de shell ou IPC privado.

### DinitUI

DinitUI é o frontend DINX do dinit. Descobre serviços carregados e arquivos de descrição, exibe status, logs em buffer, dependências, ambiente, sinais e ações do daemon por argv validado do `dinitctl`. Nunca interpola texto do usuário em shell.

O escopo de usuário usa `dinitctl --user`. O escopo de sistema usa `dinitctl --system` e recorre a `pkexec` somente após falha explícita de autorização. Os perfis `normal`, `lite`, `gaming` e customizados persistem em `~/.config/dinx/dinitui/profiles.conf`; `lite` desabilita somente o Bluetooth opcional e `gaming` habilita Bluetooth para controles. O Firewalld é um serviço de sistema separado, habilitado no boot e fora desses perfis.

### DINXPanel

A DINXPanel é o centro de controle. Ela agrupa entradas fixas para rede, Bluetooth, display, áudio, firewall, serviços dinit, upgrades e firmware, além do catálogo de kernels Artix (`linux`, `linux-lts`, `linux-zen`, `linux-hardened`). O botão Firewall abre a interface `firewall-config`; `firewalld-dinit` habilita o daemon no boot. O relatório somente leitura de upgrades usa `checkupdates` do `pacman-contrib` para os repositórios oficiais, `paru -Qu` para o AUR e metadados opcionais de fwupd; o botão `Package manager` abre o Octopi, cuja elevação ocorre por `pkexec` e polkit porque a DINX não envia sudo. Kernels nunca são removidos, e mudanças informam a necessidade de reinicialização.

CUPS é uma opção pós-instalação: a DINXPanel baixa `cups-dinit` e o usuário habilita o serviço pelo DinitUI quando necessário.

### Mission Center, Seafoam Settings e ZLS

`Mission Center` é o monitor base GTK4 de recursos e processos, incluído na ISO e no repositório DINX assinado. Sua receita não introduz dependência de systemd.

`Seafoam Settings` é um launcher base nativo em Zig/GTK4 para as superfícies DINX de display/sessão: `dinx-wdisplays`, `dinx-save-shikane-profile`, Shikane, DinitUI, DINXPanel, Qt6ct e Mission Center. Usa vetores de argumentos fixos e abre diretamente no Dintor os caminhos de configuração River/KWM/Morghulis e Shikane. Deetty é o único emulador de terminal da ISO; Nano continua como editor de recuperação.

`River + KWM + Redbean (DINX)`, em `/usr/share/wayland-sessions/dinx-river-kwm-redbean.desktop`, é a sessão selecionável (`DesktopNames=river;kwm;redbean`). O KWM fornece `river-window-management-v1` sem barra própria, o KWIM gerencia entrada, e o Redbean fornece painel e menu em Qt6/Quickshell com backend Zig. O PCManFM-Qt gerencia a área de trabalho e diretórios; o Zenkai é um lançador adicional.

### River, KWM, Morghulis e o limite dinit

River/KWM/Morghulis é a única sessão de usuário base. Na imagem live, o serviço Dinit reiniciável `dinx-live-session` inicia a sessão diretamente: `runuser` entra na conta descartável `dinx`, `dbus-run-session` fornece o barramento, `/run/dinx-session` fornece runtime e o seatd controla o seat. `dinx-river-session` prepara diretórios XDG e política gráfica; `dinx-river-init` inicia KWM, Morghulis, PCManFM, Shikane, PolicyKit e idle. O daemon BC-250 opcional inicia somente quando seu pacote assinado separado está instalado.

O supervisor espera Wayland e o D-Bus da sessão, aplica a aparência da primeira execução e inicia obrigatoriamente KWM, Shikane, agente PolicyKit, idle, Redbean e PCManFM-Qt. `bc250-control-centerd` é opcional no hardware compatível. Status e logs ficam em `$XDG_STATE_HOME/dinx/`; os processos filhos são encerrados quando o compositor termina.

A imagem live inicia o wrapper pelo serviço dinit reiniciável `dinx-live-session` em vez de um display manager: a livefs sombreia `/etc/dinit.d/greetd` com uma unidade no-op roteirizada, então nenhum display manager entra no boot live. O `openvt` cria e ativa o VT 7 dedicado, o `runuser` entra na conta descartável `dinx` e o `dbus-run-session` fornece o barramento. O pacote exclusivo da live `dinx-live-autologin` define o hostname `dinxlive`, provisiona `/run/dinx-session` em modo 0700 para `dinx`, adiciona `dinx` aos grupos `render` e `seat` e espera `/run/seatd.sock` por até cinco segundos.

O login instalado usa `rediwm-dm` com o greeter embutido do RediWM (`rediwm --greeter`) no VT7; a sessão padrão é a DINX RediWM e nenhum greeter externo/DINX é iniciado.

Os usuários live e recém-instalados recebem acesso ao grupo `render`: o `dinx-live-autologin` adiciona `dinx` ao grupo na preparação do boot e o `users.conf` do Calamares concede o grupo ao usuário instalado. O helper de gráficos se vincula ao driver por trás de cada render node DRM acessível, não à ordem das placas DRM, e o `dinx-graphics-environment.sh` aplica o perfil resultante: QEMU `virtio_gpu`/virgl seleciona `virtual-gl` com `WLR_RENDERER=gles2`; VirtualBox VMSVGA (`vmwgfx`) e o `vboxvideo` legado selecionam `cpu` com `WLR_RENDERER=pixman`, pois o vmwgfx não tem suporte a DMA-BUF prime; assim um compositor GLES2 anuncia formatos linux-dmabuf que seu driver de kernel não consegue importar e clientes dmabuf (Calamares, RustDesk) morrem com erros de protocolo; o renderer pixman não anuncia dmabuf, então os clientes recorrem a wl_shm; ausência de render node acessível, `qxl`, `bochs`, `simpledrm` e `cirrus` selecionam `cpu` com `WLR_RENDERER=pixman`; qualquer outro driver seleciona `hardware` sem override. `GSK_RENDERER` fica…

`dinx-doctor` é uma superfície somente leitura para sessão, dinit, armazenamento, display e pacotes. Não inicia serviços, monta dispositivos, altera Shikane, executa transações ou acessa a rede. `DINX_DOCTOR_QUERY_DINIT=1` habilita a consulta somente leitura dos serviços dinit do usuário. `dinx-doctor --logs` inclui as últimas 100 linhas do log da sessão e dos logs por componente em `$XDG_STATE_HOME/dinx/logs/`; `session.log` mantém a linha do tempo, e `river.log` captura stdout/stderr do River. A saída do KWIM também aparece no log do KWM, pois o KWM inicia o KWIM. O first-run é síncrono antes do Morghulis: manter a janela aberta atrasa o início do shell; fechá-la não encerra a sessão. Core dumps ficam desativados por padrão. `DINX_ENABLE_CORE_DUMPS=1` habilita limite de 64 MiB por processo e grava dumps com caminho relativo no diretório privado `cores/`; `core_pattern` do kernel pode redirecioná-los.

Se um helper opcional encerrar, o supervisor registra a saída e deixa de monitorá-lo sem encerrar o River; a saída de helpers obrigatórios continua encerrando a sessão.

## Tema e contratos compartilhados

Os contratos compartilhados são versionados independentemente dos detalhes internos:

- tema e tokens de design;
- locais XDG de configuração;
- metadados `.desktop` e comportamento de linha de comando;
- `$TERMINAL` e diretório de trabalho;
- adaptadores D-Bus padrão para notificações;
- convenções de logs e diagnósticos.

O contrato do Tema DINX v1 é uma paleta estática em `/usr/share/dinx/theme/DINX.json` com papéis semânticos de superfície/texto/primário/erro, variantes clara/escura, paleta ANSI completa, Noto Sans 10 para bridges gráficas, geometria quadrada, Papirus como tema padrão de ícones da área de trabalho e bridge de ícones Adwaita para os controles DINX; o `DINX.json` continua sendo o default da marca. A DINX envia uma aparência selecionável: o assistente `dinx-first-run`, executado pelo supervisor antes do shell por meio de `/usr/local/libexec/dinx-desktop-first-run` e uma vez por conta atrás do marcador `~/.local/state/dinx/desktop-first-run-complete`, suporta todos os idiomas lean do EuroOffice, locales/teclados correspondentes e opções de cidade/fuso, além de família de tema (DINX, Skeuos, Orchis, Fluent ou Jasper), variante escura ou clara, cantos arredondados ou quadrados, posição da barra e posição do dock; grava `~/.config/dinx/appearance.json` e `~/.config/dinx/installer-preferences.json`, define a chave GSettings `navbar-anchor` do Morghulis e recarrega o dock via SIGHUP. O `dinx-river-session` exporta `DINX_COLOR_SCHEME=dark`, `DINTOR_THEME=prefer-dark`, `GTK_CSD=1` e `GTK_DECORATION_LAYOUT=:minimize,maximize,close`, além de `QT_QPA_PLATFORMTHEME=qt6ct`, define `XDG_CURRENT_DESKTOP=river` exatamente porque o Morghulis precisa da string literal e nunca força uma titlebar do lado do servidor. O KWM força decorações do lado do cliente e fornece somente a borda neutra de 1 px; GTK, Qt e Godot/libdecor renderizam os botões temáticos da titlebar. `scripts/check_dinx_theme.sh` faz a qualificação desse contrato.

## Sessão gaming

DINX Gaming é um launcher manual oculto, não uma sessão selecionável. A ISO base mantém apenas o launcher e a entrada desktop; Gamescope, Steam, regras de dispositivos Steam, GameMode, MangoHud e bibliotecas de 32 bits ficam no grupo opcional `gaming` (`iso:false`) e vêm do Artix após a instalação. A base mantém RADV e ferramentas Vulkan de 64 bits. O builder P0 instala Gamescope somente para a qualificação headless; não habilita `[lib32]` nem inclui esses pacotes na ISO. O launcher verifica Gamescope e Steam antes de alterar o perfil Dinit; o fixture confirma falha fechada se faltar qualquer um. Saída DRM real e gaming autenticado continuam sem qualificação.

## Armazenamento, NTFS e display

Pori usa UDisks2 e grava serviços dinit `process` em `/etc/dinit.d` que aguardam dispositivos, repetem montagens, mantêm somente montagens próprias e desmontam no encerramento. Nenhuma unidade de montagem systemd é gerada.

O PCManFM é o único gerenciador de arquivos base e renderiza os ícones de `~/Desktop` via `pcmanfm --desktop`. File Roller e GParted cobrem arquivos compactados e particionamento independente. O módulo `ntfs3` fornece leitura/escrita NTFS na live e no sistema instalado; `ntfs-3g` é opcional pós-instalação. Fast Startup e hibernação do Windows devem ser desativados antes de montar um volume compartilhado.

`dinx-wdisplays` serializa exports com `flock`, substitui atomicamente o perfil `DINX wdisplays` em `~/.config/shikane/config.toml` e falha visivelmente se o reload do Shikane falhar. Shikane inicia dentro da sessão River/KWM e reaplica perfis quando as saídas mudam.

## Manifesto e CI

`feature-groups.json` inventaria rootfs, init dinit, boot e livefs. `scripts/check_dinx_feature_groups.sh` compara inventários com as fontes YAML, rejeita ownership duplicado e impede pacotes opcionais no perfil base. `contracts.yml` executa checks não privilegiados; o workflow P0 permanece o gate privilegiado de build, QEMU, instalação, recuperação, atestação e release.

`scripts/check_dinx_budget.sh` mantém os tetos de pacotes rootfs, entradas dinit, binários e ISO. `scripts/check_river_session.sh`, `scripts/check_morghulis_theme.sh`, `scripts/check_mission_center.sh`, `scripts/check_dinx_display_persistence.sh` e `scripts/check-iso-content.sh` verificam a integração observável antes da montagem final.
