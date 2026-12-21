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
  RediTerm · TuxManager · Pori · Octopi · Atlas · dinx-greeter · dinx-first-run

Contratos compartilhados
  Temas Orchis/Skeuos GTK + qt6ct · XDG · .desktop · $TERMINAL · D-Bus padrão

Sessão do desktop
  Wayland · RediWM (compositor, painel, menu inicial, RediWM Files, RediTerm, configurações, monitor, editor, PDF)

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
- RediWM como compositor Wayland, painel, menu inicial, RediWM Files (handler padrão de `inode/directory`), RediTerm (terminal padrão), configurações, monitor de sistema, editor e PDF integrados;
- 7zip para abrir/criar/extrair arquivos compactados e GParted para particionamento independente;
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

### Mission Center e ZLS

`Mission Center` é o monitor base GTK4 de recursos e processos, incluído na ISO e no repositório DINX assinado. Sua receita não introduz dependência de systemd.

A configuração de display vive nas próprias configurações RediWM e no seu TOML; nenhum daemon externo de display ou salvador de perfil é distribuído. DinitUI, DINXPanel e Qt6ct continuam sendo as superfícies de serviços, painel e tema Qt. O Nano continua como editor de recuperação.

`RediWM (DINX)`, em `/usr/share/wayland-sessions/dinx-rediwm.desktop`, é a sessão selecionável (`DesktopNames=rediwm`) e executa `dinx-rediwm-session` via `dbus-run-session`. O RediWM é o compositor, gerenciador de janelas e shell embutido (painel, menu e área de trabalho); não há shell, dock ou daemon de display externo. A DINX distribui o greeter embutido do RediWM em vez do greetd.

### RediWM e o limite dinit

RediWM é a única sessão de usuário base. `dinx-rediwm-session` detecta o perfil gráfico, aplica a política compartilhada de renderização, seleciona o backend de seat e executa o RediWM. Quando o socket Wayland do RediWM está pronto, `dinx-rediwm-session-ready` inicia o agente PolicyKit e o assistente de primeira execução nesse display; falhas ali são não fatais. O próprio RediWM controla shell, idle e bloqueio; nenhum supervisor de sessão é necessário. Na imagem live, o `dinx-live-autologin` autologin a conta descartável `dinx` pelo `rediwm-dm` embutido, provisiona `/run/dinx-session` e concede os grupos `render` e `seat`. O daemon BC-250 opcional inicia somente quando seu pacote assinado separado está instalado.



O login instalado usa `rediwm-dm` com o greeter embutido do RediWM (`rediwm --greeter`) no VT7; a sessão padrão é a DINX RediWM e nenhum greeter externo/DINX é iniciado.

Usuários live e recém-instalados acessam os render nodes DRM pelo grupo `render`. O `dinx-graphics-profile` considera o driver de cada render node acessível, não a ordem das placas DRM. Seleciona `virtual-gl` para Virtio-GPU no QEMU, `legacy-gl` para `radeon`, `cpu` para VirtualBox (`vmwgfx`/`vboxvideo`), outros adaptadores 2D ou ausência de render node acessível, e `hardware` nos demais casos. O RediWM usa GLES2, força GL por software do Mesa no perfil `cpu` e usa Cairo por padrão no GTK4. A política compartilhada usada pelo River seleciona Pixman no perfil `cpu`.

`dinx-doctor` é uma superfície somente leitura para sessão, dinit, armazenamento, display e pacotes. Não inicia serviços, monta dispositivos, executa transações ou acessa a rede. `DINX_DOCTOR_QUERY_DINIT=1` habilita a consulta somente leitura dos serviços dinit do usuário. `dinx-doctor --logs` inclui as últimas 100 linhas do log da sessão em `$XDG_STATE_HOME/dinx/logs/`; `session.log` mantém a linha do tempo. O assistente de primeira execução roda depois que o socket do RediWM está pronto e é não fatal: fechá-lo cedo não encerra a sessão. Core dumps ficam desativados por padrão. `DINX_ENABLE_CORE_DUMPS=1` habilita limite de 64 MiB por processo e grava dumps com caminho relativo no diretório privado `cores/`; `core_pattern` do kernel pode redirecioná-los.

Uma falha do assistente de primeira execução ou do agente PolicyKit é registrada e isolada, sem encerrar a sessão RediWM.

## Tema e contratos compartilhados

Os contratos compartilhados são versionados independentemente dos detalhes internos:

- tema e tokens de design;
- locais XDG de configuração;
- metadados `.desktop` e comportamento de linha de comando;
- `$TERMINAL` e diretório de trabalho;
- adaptadores D-Bus padrão para notificações;
- convenções de logs e diagnósticos.

O contrato do Tema DINX v1 é uma paleta estática em `/usr/share/dinx/theme/DINX.json` com papéis semânticos de superfície/texto/primário/erro, variantes clara/escura, paleta ANSI completa, Noto Sans 10 para bridges gráficas, geometria quadrada, MoreWaita como tema padrão de ícones da área de trabalho, com fallback para ícones Adwaita; o `DINX.json` continua sendo o default da marca. A DINX envia uma aparência selecionável: o assistente `dinx-first-run`, executado pela sessão RediWM uma vez por conta atrás do marcador `~/.local/state/dinx/desktop-first-run-complete`, suporta todos os idiomas lean do EuroOffice, locales/teclados correspondentes e opções de cidade/fuso, além de família de tema (Skeuos, Orchis, Fluent ou Jasper), variante escura ou clara, cantos arredondados ou quadrados e posição da barra; grava `~/.config/dinx/appearance.json` e `~/.config/dinx/installer-preferences.json`. O `dinx-rediwm-session` exporta `DINX_COLOR_SCHEME=dark` e `QT_QPA_PLATFORMTHEME=qt6ct` como defaults de recuperação, define `XDG_CURRENT_DESKTOP=rediwm` e semeia a paleta DINX do Qt6ct para usuários existentes. `scripts/check_dinx_theme.sh` faz a qualificação desse contrato.

## Sessão gaming

DINX Gaming é um launcher manual oculto, não uma sessão selecionável. A ISO base mantém apenas o launcher e a entrada desktop; Gamescope, Steam, regras de dispositivos Steam, GameMode, MangoHud e bibliotecas de 32 bits ficam no grupo opcional `gaming` (`iso:false`) e vêm do Artix após a instalação. A base mantém RADV e ferramentas Vulkan de 64 bits. O builder P0 instala Gamescope somente para a qualificação headless; não habilita `[lib32]` nem inclui esses pacotes na ISO. O launcher verifica Gamescope e Steam antes de alterar o perfil Dinit; o fixture confirma falha fechada se faltar qualquer um. Saída DRM real e gaming autenticado continuam sem qualificação.

## Armazenamento, NTFS e display

Pori usa UDisks2 e grava serviços dinit `process` em `/etc/dinit.d` que aguardam dispositivos, repetem montagens, mantêm somente montagens próprias e desmontam no encerramento. Nenhuma unidade de montagem systemd é gerada.

O RediWM Files (`rediwm-files.desktop`) é o gerenciador de arquivos padrão e o RediTerm (`rediwm-terminal.desktop`) é o terminal padrão, ambos fornecidos pelo pacote `rediwm`. 7zip e GParted cobrem arquivos compactados e particionamento independente. O módulo `ntfs3` fornece leitura/escrita NTFS na live e no sistema instalado; `ntfs-3g` é opcional pós-instalação. Fast Startup e hibernação do Windows devem ser desativados antes de montar um volume compartilhado.

A configuração de saída vive nas próprias configurações do RediWM; nenhum daemon externo de display é distribuído.

## Manifesto e CI

`feature-groups.json` inventaria rootfs, init dinit, boot e livefs. `scripts/check_dinx_feature_groups.sh` compara inventários com as fontes YAML, rejeita ownership duplicado e impede pacotes opcionais no perfil base. `contracts.yml` executa checks não privilegiados; o workflow P0 permanece o gate privilegiado de build, QEMU, instalação, recuperação, atestação e release.

`scripts/check_dinx_budget.sh` mantém os tetos de pacotes rootfs, entradas dinit, binários e ISO. `scripts/check_dinx_session.sh`, `scripts/check_dinx_theme.sh`, `scripts/check_dinx_display_persistence.sh` e `scripts/check-iso-content.sh` verificam a integração observável antes da montagem final.
