# Instalação fácil da DINX

[Português (Brasil)](install.md) · [English](../install.md)

## Estado atual da alpha

A imagem atual da DINX é uma **ISO live de validação com um instalador de disco experimental**. O Calamares instala a partir do root filesystem da ISO sem exigir rede; cria o usuário, configura o dinit e o GRUB e remove os pacotes exclusivos da sessão live. Este guia cobre os caminhos seguros de download, verificação, boot e instalação experimental. Ele não promete suporte de hardware de produção, atualizações da ISO instalada, rollback do filesystem ou preservação de dados.

O release publicado mais recente é o **Alpha 0.16** ([v0.1.0-alpha.16](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.16)), também disponível pelo alias contínuo [`dinx-latest-x86_64.iso`](https://github.com/rufl/DINX/releases/download/alpha-latest/dinx-latest-x86_64.iso) (2.133.706.752 bytes, com [SHA-512](https://github.com/rufl/DINX/releases/download/alpha-latest/dinx-latest-x86_64.iso.sha512)). A Beta 0.1 é um marco planejado e sem data para qualificação do sistema; veja o [roadmap](roadmap.md).

O P0 da main após a Alpha 10, [40894570770](https://github.com/rufl/DINX/actions/runs/40894570770), passou pelos gates de build, QEMU, instalação e recuperação, mas não alterou a ISO marcada. A Alpha 12 foi publicada depois; o qualificador compartilhado atual testa VGA padrão e Virtio-VGA. QEMU 11.1.2/KVM com `vmware-svga` trava no udev inicial quando `vmwgfx` carrega; esse caminho não qualifica o VirtualBox e o boot direto no VBox continua sem validação.

O Pori é a ferramenta gráfica de armazenamento dinit. Use-o para inspecionar discos e criar serviços persistentes de montagem em `/etc/dinit.d`; use o File Roller para abrir, criar e extrair arquivos compactados, o GParted para editar partições fora do instalador e o Calamares para a transação final de particionamento e instalação.

Não use a ISO em uma máquina com dados que não possam ser restaurados. A sessão live e o instalador são software alpha.

## Requisitos

- computador ou máquina virtual x86_64;
- firmware UEFI recomendado; máquinas BIOS/MBR legadas iniciam a mesma imagem pelo MBR híbrido;
- pendrive de pelo menos 4 GB; a gravação apaga o dispositivo inteiro;
- 4 GB de RAM recomendados para teste em hardware. O smoke test de CI usa 2 GB, mas isso não é um mínimo de hardware suportado;
- um segundo dispositivo ou sistema existente para baixar e verificar a imagem;
- backup de todos os discos que possam ser selecionados por engano.

A alpha atual não possui bootloader assinado, caminho Secure Boot suportado nem matriz final de compatibilidade de GPU/hardware. Uma máquina pode inicializar e ainda ter gráficos, Wi-Fi, áudio ou suspensão não suportados.

## 1. Obter o artefato ISO

O alpha de sistema publicado mais recente (**Alpha 0.16**) oferece ISO direta e checksum SHA-512 correspondente no [release com tag](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.16) e pelo alias [`alpha-latest`](https://github.com/rufl/DINX/releases/download/alpha-latest/dinx-latest-x86_64.iso). Use esse release como download principal. Os artefatos do workflow P0 são alternativas temporárias, retidas por sete dias e substituídas por execuções posteriores.

### Release alpha com tag

1. Abra os [releases da DINX](https://github.com/rufl/DINX/releases).
2. Selecione o pre-release mais recente.
3. Baixe `dinx-<versão>-x86_64.iso` e seu `.iso.sha512` correspondente. Releases antigos sem ISO direta exigem todos os arquivos `dinx-<versão>-x86_64.iso.part-*` e `.iso.parts.json`.
4. Para uma ISO dividida, concatene as partes em ordem lexicográfica:

   ```bash
   cat dinx-<versão>-x86_64.iso.part-* > dinx-<versão>-x86_64.iso
   ```

5. Continue com a verificação de checksum abaixo.

### Navegador

1. Abra o [workflow da ISO P0](https://github.com/rufl/DINX/actions/workflows/p0-iso.yml).
2. Abra a execução mais recente com marca verde de sucesso.
3. Em **Artifacts**, baixe `dinx-p0-success-<commit>` dessa execução bem-sucedida.
4. Extraia o arquivo baixado em um diretório novo.
5. Continue usando a `.iso` e o `.iso.sha512` correspondente no diretório extraído.

### GitHub CLI

Instale e autentique o GitHub CLI se ele ainda não estiver disponível:

```bash
gh auth login
```

Baixe o artefato da execução bem-sucedida mais recente:

```bash
repo=rufl/DINX
run_id=$(gh run list \
  --repo "$repo" \
  --workflow p0-iso.yml \
  --status success \
  --limit 1 \
  --json databaseId \
  --jq '.[0].databaseId')
test -n "$run_id"
commit=$(gh run view "$run_id" --repo "$repo" --json headSha --jq '.headSha')
gh run download "$run_id" \
  --repo "$repo" \
  --name "dinx-p0-success-$commit" \
  --dir dinx-iso
```

Liste a imagem extraída:

```bash
find dinx-iso -type f \( -name '*.iso' -o -name '*.sha512' \) -print
```

## 2. Verificar a imagem antes de inicializar

Entre no diretório que contém a ISO e o checksum. O arquivo de checksum deve apontar para o mesmo nome de ISO:

```bash
cd dinx-iso/dinx
sha512sum -c artix-dinx-dinit-*-x86_64.iso.sha512
```

Resultado esperado:

```text
artix-dinx-dinit-<data>-x86_64.iso: OK
```

Se a verificação falhar, pare. Apague o download incompleto e baixe o artefato novamente. Nunca grave uma imagem com checksum ausente ou inválido.

O checksum autentica os bytes baixados contra a saída do workflow; não prova que as entradas do workflow público são seguras para produção. Leia o commit, o log do workflow e as limitações documentadas antes de testar hardware.

## 3. Gravar um pendrive inicializável

O destino deve ser o **dispositivo USB inteiro**, por exemplo `/dev/sdb`, não uma partição como `/dev/sdb1`. Selecionar o dispositivo errado destrói os dados dele.

### Linux

Identifique o USB pelo modelo, tamanho e transporte. Desmonte as partições existentes e grave a ISO verificada:

```bash
lsblk -p -o NAME,SIZE,MODEL,TRAN,MOUNTPOINTS
sudo umount /dev/sdX1   # substitua pela(s) partição(ões) montada(s) do USB
sudo dd if=artix-dinx-dinit-<data>-x86_64.iso \
  of=/dev/sdX \
  bs=4M status=progress conv=fsync
sync
```

Substitua os dois placeholders somente depois de conferir o `lsblk` novamente. Nunca use um disco interno como `of=`.

### macOS

Encontre o disco USB, desmonte-o sem ejetá-lo, grave no dispositivo raw e ejete-o:

```bash
diskutil list
diskutil unmountDisk /dev/diskN
sudo dd if=artix-dinx-dinit-<data>-x86_64.iso \
  of=/dev/rdiskN \
  bs=4m
sync
diskutil eject /dev/diskN
```

Use o `rdiskN` correspondente ao USB, nunca o disco interno.

### Windows

Use um gravador confiável como o Rufus. Selecione a ISO verificada e o pendrive correto, escolha GPT/UEFI quando solicitado e use o modo raw/DD se o gravador perguntar. Confirme cada aviso de apagamento somente depois de conferir o tamanho e o modelo do dispositivo.

## 4. Inicializar a sessão live

1. Insira o pendrive.
2. Reinicie e abra o menu de boot (`F12`, `F11`, `Esc` ou a tecla específica do fabricante).
3. Selecione a entrada UEFI do USB, ou a entrada USB simples/legada em máquinas só BIOS (por exemplo notebooks antigos como o HP dm1 com AMD E-350); o MBR híbrido abre o mesmo menu GRUB.
4. Se o firmware recusar a imagem, desative Secure Boot para este teste; a alpha atual não fornece um caminho Secure Boot assinado.
5. A imagem atual da main inicia diretamente em `River + KWM (DINX)`; a live não solicita usuário nem senha. A Alpha 12 publicada é anterior a esta pilha de sessão e não é coberta por este passo.

A ISO live abre diretamente a conta descartável `dinx` em `River + KWM (DINX)`. Isso vale somente para a live; o login instalado e o autologin do Calamares continuam desativados. Quem consegue inicializar a ISO já controla a máquina live; nunca reutilize a senha pública `dinx` em outro lugar.

Quando o desktop aparecer, o estado gráfico testado é River/KWM. Rede, áudio, aceleração de GPU, suspensão/retomada e TTY de recuperação continuam áreas dependentes de validação em hardware.
O River é o compositor ativo e o KWM o gerenciador de janelas ativo. O tema estático DINX é aplicado pelas bridges GTK/Qt versionadas; o greeter instalado é o agreety sob o greetd, executado pela conta `greeter` com `command = "env XDG_CACHE_HOME=/var/cache/agreety agreety --cmd /usr/local/libexec/dinx-river-session"`, sem arquivo JSON de greeter e sem X11 nem UWSM.

O KWM inicia por padrão em layout flutuante empilhado: a regra global empacotada marca toda janela gerenciada como flutuante, preserva a geometria e desativa o swallowing de terminais, fazendo as janelas se comportarem como em um desktop convencional de Windows/macOS em vez de mosaico. O usuário ainda pode editar `~/.config/kwm/config.zon` para escolher outro layout; o `dinx-river-session` semeia esse arquivo a partir de `/etc/xdg/kwm/config.zon` somente quando ele não existe, preservando alterações posteriores. River e KWM negociam `xdg-decoration`: janelas decoradas pelo compositor recebem a decoração própria dele, e clientes que mantêm suas próprias decorações não são decorados duas vezes. O layout fixo `:minimize,maximize,close` se aplica aos toolkits com decoração do cliente.
O PCManFM é o manipulador padrão de diretórios e o gerenciador de arquivos, e renderiza os ícones de `~/Desktop` via `pcmanfm --desktop`. O File Roller fornece ações gráficas para abrir, criar e extrair arquivos compactados. O GParted edita partições fora do fluxo de instalação. O Pori é a interface de armazenamento para inspecionar discos e criar serviços persistentes de montagem do usuário; usa UDisks2 para descoberta e dinit para o ciclo de vida dos serviços. A ISO base inclui o wrapper DINX `dinx-wdisplays` para configuração interativa de displays Wayland; ao fechar, ele salva o layout atual como o perfil `DINX wdisplays` e recarrega o Shikane, que inicia dentro da sessão River/KWM e reaplica perfis correspondentes. O Dintor é o editor Zig incluso. River e KWM são os únicos componentes de sessão selecionáveis.

### Suporte opcional à BC-250

A ISO genérica da Alpha 12 exclui o BC250 Control Center e o governor Cyan Skillfish. Os pacotes fixados estão disponíveis no repositório DINX assinado; instale-os somente após confirmar o PCI `1002:13fe`. Primeiro configure e confie localmente no repositório assinado conforme `release.md`:

```bash
if lspci -n -d 1002:13fe | grep -Fq '1002:13fe'; then
  pkexec pacman -Syu --needed bc250-control-center cyan-skillfish-governor-smu-dinit
else
  printf 'PCI 1002:13fe não detectado; os pacotes BC-250 não foram instalados.\n' >&2
  exit 1
fi
```

O governor verifica o PCI `1002:13fe` antes de aplicar configurações. A proteção acima impede que a instalação rode em outro hardware. Nenhum dos pacotes BC-250 vem pré-instalado na ISO genérica.

## Atualizações seguras de pacotes

O código da DINX agora configura um repositório pacman móvel e assinado na URL
da GitHub Release
`https://github.com/rufl/DINX/releases/download/dinx-packages-latest`. Toda
segunda-feira às 04:17 UTC, o atualizador verifica 13 pins de origens com
releases upstream e abre um pull request para revisão. O commit privado do
Deetty e os pins acoplados do ZLS/Zig 0.16 continuam manuais. Alterações de
pacotes integradas usam um workflow separado, assinado e sem montagem de ISO;
elas não acionam a montagem P0. Os workflows estão configurados, mas ainda
não foram confirmados verdes nem publicados.

Quando `dinx-keyring` estiver disponível, instale-o e atualize pelo pacman e pelo Octopi:

```bash
pkexec pacman -Syu --needed dinx-keyring
checkupdates
paru -Qu
```

O `checkupdates` (do `pacman-contrib`) lista as atualizações pendentes dos
repositórios oficiais e o `paru -Qu` lista o lado do AUR; ambos são somente
leitura. Aplique as atualizações interativamente no **Octopi**, aberto pelo
botão `Package manager` da DINXPanel ou pelo dock, ou execute
`pkexec pacman -Syu` no terminal. O Octopi não tem interface de linha de
comando. A DINX não envia sudo, então a elevação do Octopi usa `pkexec` e
polkit com o `lxqt-policykit-agent`. O pacman exige assinaturas válidas para o repositório `[dinx]`.

Para preparar o sistema quando o repositório móvel estiver publicado, mas
`dinx-keyring` ainda não estiver disponível, siga a verificação manual da
chave pública e a configuração do repositório no
[guia de release](../release.md). Verifique o SHA-256 da chave e o fingerprint
completo `D8F294B7367BD0DAF626E4DCD411E36494CB9CEB` antes de confiar localmente
nela. `dinx-keyring` configura `[dinx]` e `/etc/pacman.d/dinx-mirrorlist`; o
arquivo de mirrors pode ser editado para adicionar mirrors futuramente.

## 5. Instalação persistente experimental

A partir do desktop live:

1. Abra o atalho **Instalar DINX** na área de trabalho ou escolha **Instalar DINX** no launcher de aplicativos; a entrada duplicada upstream do Calamares fica oculta. No desktop DINX live, o atalho pertencente ao pacote já é executável e aprovado antes da sessão iniciar, sem exigir a ação separada “Permitir lançamento” no primeiro uso.
2. Se nenhum dos atalhos estiver disponível, execute `/usr/local/libexec/dinx-installer` em um terminal da sessão desktop live; o helper preserva Wayland/D-Bus para o polkit, verifica os pré-requisitos e mostra erros de autorização ou inicialização.
3. Leia **Opções de instalação / Install choices** antes de escolher as partições.
4. Escolha o layout adequado à sua intenção:
   - **Apagar disco** cria o layout automaticamente e apaga todos os dados do disco selecionado. Escolha somente se essa for sua intenção; confira o modelo e o tamanho do disco.
   - **Instalar ao lado** mantém outro sistema quando o Calamares oferece essa opção.
   - **Substituir uma partição** apaga a partição selecionada. **Particionamento manual** é para usuários avançados; exige `/` e, em UEFI, uma partição EFI FAT32 montada em `/boot/efi`.
5. Swap é opcional. O padrão é sem swap; a DINX instala e inicia sem uma partição de swap.
6. Confira o disco-alvo, o modo do firmware, os pontos de montagem e as alterações previstas na página de resumo antes de confirmar.
7. Para operações avançadas de armazenamento, abra o **Pori** pelo launcher de aplicativos. Ele descobre dispositivos de bloco pelo UDisks2 e persiste as montagens escolhidas pelo usuário como serviços dinit em `/etc/dinit.d`; use o **GParted** para editar partições fora do Calamares, o **File Roller** para trabalhar com arquivos compactados, o `dinx-wdisplays` para configurar saídas interativamente e persistir automaticamente o perfil Shikane.
8. Mantenha a ISO/USB conectado até o instalador terminar. O primeiro perfil suporta ext4 e btrfs; o instalador copia o root filesystem sem rede.

O root filesystem DINX ocupa cerca de 7 GiB instalado. No VirtualBox, use um disco virtual de pelo menos 16 GiB e mantenha espaço livre no host para o arquivo do disco virtual. Um disco-alvo pequeno ou o armazenamento do host cheio pode fazer o Calamares falhar ao copiar o root filesystem; o código 11 do rsync indica erro de E/S de arquivo, não uma causa específica.

O Calamares e o GParted podem apagar, formatar ou redimensionar dados. As ações de montagem do Pori não formatam discos, mas confira o dispositivo, o filesystem e o destino de montagem antes de confirmar qualquer ação privilegiada. A confirmação final não protege contra a seleção do disco errado. Faça backup e confira modelo, tamanho e informações de série do dispositivo-alvo.
A qualificação do Calamares da Alpha 12 cobre um layout GPT típico de Windows: uma ESP FAT32 existente contendo `EFI/Microsoft`, uma partição Windows NTFS e espaço para a raiz DINX criado depois dela. O smoke preserva a partição Windows e o caminho de boot da Microsoft enquanto grava fstab e dados GRUB da DINX tanto no resultado side-by-side quanto em um layout manual explícito. A ISO live e a instalação base usam o driver de kernel `ntfs3` para leitura e escrita NTFS; o `ntfs-3g` legado é opcional após a instalação para compatibilidade e ferramentas de reparo. O perfil inclui `os-prober`, habilita a detecção do Windows pelo GRUB e usa um diretório EFI separado para `DINX`. Uma ESP existente de pelo menos 64 MiB é aceita porque a DINX mantém `/boot` no root filesystem; uma ESP nova é recomendada com 1 GiB. Se a ESP existente for menor ou estiver cheia, crie uma nova ESP FAT32 no espaço livre pelo layout manual em vez de formatar a ESP da Microsoft. Não formate a ESP existente nem as partições Windows/MSR/Recovery. Inicialize a DINX no mesmo modo UEFI do Windows, desligue o Windows completamente, desabilite Fast Startup/hibernação, suspenda o BitLocker mantendo a chave de recuperação disponível e faça backup verificado antes de tentar redimensionar.
### Primeiro boot e TTY de recuperação

O contrato de instalação do CI inicializa o root filesystem copiado em discos BIOS e UEFI descartáveis e habilita `getty@tty2` e `getty@tty3` para recuperação. Esses são smokes em discos QEMU, não uma qualificação de hardware físico. Em uma instalação real, pressione `Ctrl+Alt+F2` ou `Ctrl+Alt+F3` no greeter do sistema instalado para abrir uma TTY e faça login com o usuário criado durante a instalação. Comandos úteis:

```bash
dinitctl status greetd
dinitctl restart greetd
```

Deetty é o único emulador de terminal da ISO live e da instalação nova. As sessões live e instalada definem `$TERMINAL` como `deetty`; Nano continua disponível como editor de recuperação. O agreety é a superfície de login do greetd, não uma configuração de sessão do usuário.

Para registrar o estado sem alterar o sistema, execute:

```bash
dinx-doctor
```

O relatório usa o schema `dinx-doctor/v1` e marca capacidades ausentes como `missing` ou `unknown`. Para incluir a lista somente leitura dos serviços do dinit de usuário, use `DINX_DOCTOR_QUERY_DINIT=1 dinx-doctor`; para ver as últimas 100 linhas dos logs da sessão e dos componentes, use `dinx-doctor --logs`. Core dumps são opt-in por `DINX_ENABLE_CORE_DUMPS=1` no ambiente da sessão e limitados a 64 MiB por processo. Não use o relatório como prova de compatibilidade de hardware: brilho físico, suspensão, GPU, áudio, NTFS compartilhado e montagem de volumes ainda exigem teste no equipamento.



## 6. O que esta alpha pode e não pode fazer

### Comprovado pelo smoke test atual

- caminho de boot x86_64 em QEMU;
- superfície de login agreety e configuração do greetd;
- login gráfico na sessão River/KWM;
- inicialização do River 0.5 pelo supervisor de sessão DINX, incluindo o KWM obrigatório e o KWIM gerenciado pelo KWM;
- presença dos payloads esperados de dinit, rede, PipeWire e portais na ISO;
- smoke transacional de layout GPT Windows side-by-side e manual: a ESP FAT32/caminho Microsoft e a partição NTFS existentes permanecem intactos enquanto a raiz DINX, o fstab e os dados GRUB são adicionados;
- contrato de instalação do rootfs persistente em discos BIOS e UEFI descartáveis, primeiro boot dinit, Pori, PCManFM, caminho de armazenamento `ntfs3` e captura da TTY de recuperação no CI.

### Ainda não suportado para produção

- o instalador persistente é experimental. O CI qualifica discos BIOS e UEFI efêmeros; hardware UEFI/BIOS real ainda exige relatório de hardware e revisão do risco de apagar o dispositivo.
- não existe procedimento de atualização da ISO instalada ou rollback do filesystem;
- a imagem atual não é um release de desktop ou jogos para produção;
- não particione nem formate um disco interno baseando-se apenas neste guia.

Para instalação de produção, aguarde um release com suporte de hardware físico,
recuperação do filesystem e procedimento de atualização da ISO instalada. Releases alpha
publicados podem fornecer um repositório pacman DINX assinado e um caminho de transação
de pacotes, mas isso não torna o instalador ou a recuperação do filesystem prontos para
produção. O caminho selecionado e os gates restantes estão registrados na [decisão de arquitetura](architecture.md).

## Solução de problemas

### O USB não aparece

Confirme que o checksum passou, que a imagem foi gravada no dispositivo inteiro, que o firmware está em modo UEFI e que o USB aparece em `lsblk`/`diskutil`. Tente outra porta ou outro pendrive.

### A inicialização trava com `No irq handler for vector`

Chipsets BIOS legados antigos (AMD E-350 "Zacate" e notebooks semelhantes anteriores a 2012, como o HP dm1) podem parar no início em `do_IRQ: 1.55 No irq handler for vector`. O menu GRUB em si iniciou pelo MBR híbrido; o kernel precisa da correção de interrupção legado. Reinicie e escolha `Start DINX Linux (compatibility)`, que adiciona `noapic irqpoll`. Se a tela ficar preta depois disso, veja abaixo. O TTY de recuperação em modo texto (`Ctrl+Alt+F2`/`F3`) continua disponível se o frame buffer ainda falhar.

### HP Pavilion dm1 (Radeon HD 6310)

Use a opção de boot padrão para OpenGL por hardware. Se o computador travar em uma interrupção, use `(compatibility)`, que mantém o modeset Radeon e o OpenGL. No RediWM, confira o renderizador real do compositor com `grep 'GL renderer:' ~/.local/state/rediwm/session.log | tail -1`. O esperado é AMD Radeon, não `llvmpipe`. Use `(software GL)` apenas se a renderização por hardware não iniciar ou ficar instável.

O BeeModel desenha a viewport na CPU. No Bobcat, a DINX emula as instruções mais novas exigidas pelo BeeModel sem mudar o renderizador do RediWM. A modelagem pode ser mais lenta do que em uma CPU recente.

Escolha **Compatibilidade** ao criar um projeto Godot para essa GPU. As contas novas da DINX já oferecem essa opção como padrão para projetos novos; projetos existentes mantêm o renderizador. O Pixelorama já usa a compatibilidade OpenGL. A Radeon HD 6310 não tem Vulkan por hardware; use a exportação por CPU do Greycard quando o processamento por GPU não estiver disponível.

### Tela preta mesmo escolhendo `Start DINX Linux (compatibility)`

Quando a tela continua preta depois que `noapic irqpoll` resolve a travada de interrupção, o suspeito restante é o modeset da GPU ou o splash do Plymouth (comum em gráficos integrados anteriores a 2012, como a Radeon HD 6310 do HP dm1). Ordem de boot:

1. `Start DINX Linux (verbose boot)` — imprime o console completo do kernel em vez do splash, mostrando exatamente onde o boot para. Anote as últimas linhas.
2. `Start DINX Linux (safe graphics)` — adiciona `nomodeset plymouth.enable=0` e roda a sessão em modo texto, contornando a travada do modeset.
3. Se (2) funcionar, mantenha: após instalar, fixe os mesmos parâmetros permanentemente com `GRUB_CMDLINE_LINUX_DEFAULT="quiet splash noapic irqpoll nomodeset plymouth.enable=0"` em `/etc/default/grub`, depois `pkexec grub-mkconfig -o /boot/grub/grub.cfg`.

### A tela fica vazia

O `dinx-graphics-profile` escolhe um perfil pelo driver de cada render node DRM acessível, não pela ordem das placas. O RediWM usa GLES2: pode usar OpenGL por hardware em Virtio-GPU com virgl (`virtual-gl`) ou Radeon pré-GCN (`legacy-gl`) e força GL por software para VirtualBox, outros adaptadores 2D e sistemas sem render node acessível (`cpu`). Pixman é usado pelo River no perfil `cpu`, não pelo RediWM.

O log fornecido do VirtualBox 7.2.22/Windows 11 informa VT-x indisponível e modo Hyper-V NEM “Snail execution mode”; isso indica uma via de execução mais lenta, não um resultado gráfico do guest. Ele não comprova se o desktop apareceu nem por que a VM desligou, e lista uma ISO Alpha 12 e um VDI chamado Alpha 0.10 sem checksum verificado da ISO ou confirmação da origem do boot. Considere essa execução não qualificada; repita em uma VM nova, com SHA-512 exato da ISO e sem VDI antigo anexado durante o boot live.


### Gráficos, drivers e mídia

A DINX fornece Mesa/RADV para hardware, Lavapipe para aplicativos Vulkan por CPU, diagnóstico Vulkan, FFmpeg e Haruna (Qt/QML sobre libmpv) para o caminho de mídia open source suportado. Se faltar aceleração em outro hardware ou um driver proprietário de GPU, abra **DINXPanel → GPU drivers**, execute a detecção, revise o plano fixo de pacotes Artix e reinicie quando for informada uma mudança de kernel ou driver. A DINX não instala drivers proprietários silenciosamente nem afirma que hardware não suportado está funcionando. Anexe a saída de `dinx-alpha7-hardware-report` ao relatar vídeo vazio, fallback de renderização ou falha ao iniciar um jogo.

Para verificar a decodificação H.264 por hardware no Pavilion dm1 ou no M2 Air, execute este comando no RediWM com um clipe H.264 (ajuste o render node se o da GPU for outro):

```sh
ffmpeg -v info -hwaccel vaapi -hwaccel_device /dev/dri/renderD128 \
  -hwaccel_output_format vaapi -i clip.mp4 -an -f null -
```

Procure `vaapi` no formato de vídeo de saída. Isso testa o driver independentemente do aplicativo. No Firefox, confira também a decodificação de vídeo por hardware em `about:support`. Para edição nas duas máquinas, o Kdenlive usa prévias em 540p nos monitores, a menos que você tenha salvo outra preferência. Ative **Clipes proxy** por projeto se a linha do tempo ainda engasgar; as configurações de prévia não reduzem a resolução da exportação.

Para QEMU virgl, use uma build do QEMU no host com GTK/OpenGL e suporte a virgl, depois solicite `virtio-vga-gl`, por exemplo:

```sh
DINX_QEMU_DISPLAY=gtk,gl=on \
DINX_QEMU_VIDEO_DEVICE=virtio-vga-gl \
scripts/smoke-iso.sh /caminho/para/dinx.iso
```

No VirtualBox, qualifique a ISO exata com SHA-512 verificado em uma VM descartável nova. Teste VMSVGA com a aceleração 3D desabilitada e habilitada separadamente. Registre o firmware e a configuração da VM, confirme que o boot live chega ao RediWM e salve o log do VBox e capturas de tela. Teste Calamares, RustDesk e Kdenlive na sessão live. Instale em um disco virtual descartável novo, ejete a ISO e verifique a sessão instalada. O smoke QEMU Virtio-VGA não qualifica o VirtualBox.

Para hardware real, use a matriz de dispositivos e o procedimento de relatório em [qualificação de hardware DINX](alpha7-qualification.md). Verifique o checksum exato da ISO e registre função da máquina, firmware, GPU e cada resultado observado; use um disco externo descartável para testes de instalação. Evidências de CI/QEMU e VirtualBox não substituem as verificações físicas de display, entrada, áudio, rede, suspensão/retomada, brilho e GPU.

A DINX também fornece
`fwupdmgr` para descoberta explícita de metadados e atualizações de firmware,
Flatpak para fontes de aplicativos escolhidas pelo usuário e PaintFE como editor
de imagens, junto com Krita, Inkscape, Pixelorama e Patchy. O PaintFE é um
AppImage upstream com checksum fixado reempacotado como árvore pré-extraída em
`/opt/paintfe/`, sem precisar de FUSE. O Audionaut, editor e gravador de áudio
multifaixa, vem como um único AppImage executado com
`--appimage-extract-and-run`, e o Blender é a suíte de criação 3D. O Swayimg
continua sendo o visualizador padrão.

### MLLSE M2 Air (Intel N4000)

Inicialize pela entrada do USB marcada como **UEFI**. No Calamares, identifique o armazenamento interno pelo tamanho e modelo; o eMMC aparece como `/dev/mmcblkN`. Na instalação manual, monte a partição de sistema EFI FAT32 desse disco em `/boot/efi`. Se o firmware recusar a entrada de boot `DINX`, o instalador também grava `EFI/BOOT/BOOTX64.EFI` na mesma partição EFI. Após remover o USB, selecione a entrada UEFI do disco interno se o firmware não inicializá-lo automaticamente.

A ISO inclui drivers OpenGL, Vulkan e VA-API para a Intel UHD 600, drivers eMMC para o início do boot e o driver Motorcomm YT6801 do kernel para unidades com esse controlador Ethernet. `vulkaninfo --summary` deve listar a Intel UHD Graphics 600, não apenas o renderizador por CPU `llvmpipe`. Se o disco não aparecer ou a instalação falhar, envie `lsblk -o NAME,SIZE,MODEL,TRAN,FSTYPE,PARTTYPE`, `lspci -nnk` e o erro exato do Calamares.

### Pacotes gaming opcionais

A ISO genérica da Alpha 12 exclui Gamescope, Steam, GameMode, MangoHud, regras de dispositivos Steam e bibliotecas gaming de 32 bits. A base mantém RADV e diagnósticos Vulkan; o usuário pode optar pelo conjunto gaming após a instalação:

1. Em `/etc/pacman.conf`, adicione o repositório oficial Artix somente se `[lib32]` ainda não estiver definido:

   ```ini
   [lib32]
   Include = /etc/pacman.d/mirrorlist
   ```

2. Instale os pacotes gaming opcionais:

   ```bash
   pkexec pacman -Syu --needed \
     gamescope gamemode mangohud steam steam-devices \
     lib32-gamemode lib32-mesa lib32-vulkan-radeon lib32-vulkan-mesa-layers
   ```

Não é necessário adicionar repositórios Arch. A entrada DINX Gaming continua oculta no greeter; o launcher informa se Gamescope ou Steam estiver faltando antes de alterar o perfil Dinit. Gaming DRM real, Steam autenticado, jogos comerciais, controles e áudio do jogo continuam sem qualificação.

O Flatpak é instalado sem aplicativos Flatpak pré-instalados. Adicionar um
remote e instalar um aplicativo continuam sendo ações explícitas do usuário; a
DINX não instala remotes ou aplicativos silenciosamente.

Para impressão opcional após a instalação, abra **DINXPanel → Pacotes opcionais
→ Instalar CUPS**. A ação baixa o pacote assinado `cups-dinit` do repositório
Artix configurado; a dependência baixa o CUPS e o pacote fornece o serviço
`cupsd` do dinit. Use o DinitUI para habilitar ou iniciar `cupsd` quando
precisar imprimir. O CUPS fica intencionalmente fora da ISO offline.

### A sessão live não abre

O caminho esperado é autologin direto em `dinx`/`River + KWM (DINX)`. Se a tela de login do agreety aparecer em vez do autologin da live, ela deve oferecer somente `River + KWM (DINX)`; registre o commit do workflow e os detalhes do hardware se a sessão não iniciar. Não tente credenciais aleatórias.

### O checksum falha

Não inicialize nem grave o arquivo. Remova o artefato parcial e baixe novamente a ISO e o `.sha512` da mesma execução do workflow.

## Relatar resultados de hardware

Inclua estes dados em uma issue ou relatório de hardware:

```bash
uname -a
lspci -nnk
lsusb
```

Inclua também o commit do workflow DINX, o modo do firmware (UEFI/legacy), GPU, hardware de Wi-Fi/áudio, se o checksum passou e a etapa exata da falha. Remova números de série, nomes de usuário, endereços de rede e logs privados antes de publicar.
