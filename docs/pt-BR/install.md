# Instalação da DINX

[Português (Brasil)](install.md) · [English](../install.md)

## Estado atual

A DINX é uma **ISO live alpha de validação**, com instalação persistente experimental pelo Calamares. A imagem live inicia uma sessão RediWM automaticamente; o instalador copia o root filesystem localmente, sem exigir rede, cria o usuário, configura dinit e GRUB e remove componentes exclusivos da sessão live.

A alpha **não é um release de produção**. Ainda não há bootloader assinado/Secure Boot suportado, procedimento de upgrade da instalação, rollback de filesystem ou garantia de preservação de dados. Faça backup de todos os discos antes de testar.

O roster atual da ISO usa:

- sessão: **RediWM**;
- terminal padrão: **Ashyterm**;
- gerenciador de arquivos padrão: **Nemo**;
- armazenamento/partições: Pori, GParted e Calamares;
- pacotes: Octopi, paru e `pacman-contrib`;
- aplicativos principais: LibreWolf, Ibis Office, 7-Zip GUI, Amberol, Cine, Kdenlive, Video Trimmer, Sessions, Godot, Pixelorama, BeeModel, OxyBrush, Arandu, Notepad Studio, Flameshot, Audacity, Inkscape, Krita, LocalSend, qBittorrent, Tailremote, DeskVNCViewer e Vengi VoxEdit.

QTFM, Deetty, Ptyxis, Qhostty, Qterminal, Velocitty, RediWM Calculator e os outros terminais retirados não fazem parte do roster atual.

## Requisitos

- computador ou máquina virtual x86_64;
- UEFI recomendado; BIOS/MBR legado usa o MBR híbrido da mesma ISO;
- pendrive de pelo menos 4 GiB; a gravação apaga o dispositivo inteiro;
- 4 GiB de RAM recomendados para teste físico. O smoke test de CI usa 2 GiB, mas isso não é um mínimo suportado;
- backup verificável de qualquer disco que possa ser selecionado;
- Secure Boot desativado durante este teste, pois a imagem não tem caminho assinado.

A DINX foi testada manualmente em um Intel N4000, em um HP dm1 com AMD E-350 e em um Lenovo com Intel Core Ultra 9 285H/Intel Arc 140. Isso comprova apenas boot e uso inicial nessas máquinas; não certifica rede, áudio, suspensão, brilho, instalação ou atualizações.

## 1. Baixar a ISO

Use o [último release publicado](https://github.com/rufl/DINX/releases) quando houver um artefato compatível. Para validar a `main`, prefira o artefato de uma execução P0 verde:

1. Abra o [workflow P0 ISO](https://github.com/rufl/DINX/actions/workflows/p0-iso.yml).
2. Abra a execução mais recente com status **Success**.
3. Baixe `dinx-p0-success-<commit>` em **Artifacts**.
4. Extraia o artefato em um diretório novo.
5. Use a ISO e o arquivo `.iso.sha512` correspondentes.

Pelo GitHub CLI:

```bash
gh auth login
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
find dinx-iso -type f \( -name '*.iso' -o -name '*.sha512' \) -print
```

A ISO P0 é gerada para validação contínua. Antes de publicar ou distribuir uma imagem, confirme o tamanho do arquivo, o release correspondente e o checksum; o limite de asset do GitHub é estrito em 2 GiB.

## 2. Verificar o checksum

Entre no diretório que contém a ISO e o checksum. O checksum deve citar exatamente o mesmo nome de arquivo:

```bash
cd dinx-iso/dinx
sha512sum -c dinx-dinit-*-x86_64.iso.sha512
```

Resultado esperado:

```text
dinx-dinit-<data>-x86_64.iso: OK
```

Se falhar, apague o download incompleto e baixe novamente. Nunca grave uma ISO sem checksum válido.

O SHA-512 confirma os bytes baixados contra o artefato do workflow; não transforma uma alpha em release de produção.

## 3. Gravar o pendrive

O destino deve ser o **dispositivo USB inteiro**, por exemplo `/dev/sdb`, nunca uma partição como `/dev/sdb1`. Confira modelo, tamanho e transporte duas vezes.

### Linux

```bash
lsblk -p -o NAME,SIZE,MODEL,TRAN,MOUNTPOINTS
sudo umount /dev/sdX1   # substitua pelas partições montadas do USB
sudo dd if=dinx-dinit-<data>-x86_64.iso \
  of=/dev/sdX \
  bs=4M status=progress conv=fsync
sync
```

### macOS

```bash
diskutil list
diskutil unmountDisk /dev/diskN
sudo dd if=dinx-dinit-<data>-x86_64.iso \
  of=/dev/rdiskN \
  bs=4m
sync
diskutil eject /dev/diskN
```

### Windows

Use Rufus ou outro gravador confiável. Selecione a ISO verificada, o pendrive correto e GPT/UEFI quando solicitado. Use o modo raw/DD se o programa perguntar. Confirme a operação de apagamento somente depois de conferir o dispositivo.

## 4. Inicializar a live

1. Insira o pendrive e abra o menu de boot (`F12`, `F11`, `Esc` ou a tecla do fabricante).
2. Prefira a entrada UEFI do USB. Em máquinas BIOS-only, escolha a entrada USB legada.
3. Desative Secure Boot para este teste.
4. Selecione **RediWM (DINX)** no menu, quando a entrada for exibida.

A live entra automaticamente na conta descartável `dinx`; não há um prompt de login normal. Isso vale apenas para a live. A instalação persistente usa o greeter do RediWM apresentado pelo `rediwm-dm`.

A renderização gráfica, Wi-Fi, áudio, Bluetooth, suspensão, brilho e aceleração de GPU continuam dependentes do hardware. Em máquinas antigas, use a entrada de compatibilidade se o boot normal travar por interrupções. `nomodeset` e modo de software devem ser usados apenas para diagnóstico, pois podem impedir a sessão gráfica completa.

## 5. Instalar no disco

No desktop live:

1. Abra **Instalar DINX** pelo atalho da área de trabalho ou pelo launcher.
2. Se o atalho não aparecer, execute `/usr/local/libexec/dinx-installer` no Ashyterm.
3. Leia **Opções de instalação** antes de selecionar o disco.
4. Escolha entre apagar o disco, instalar ao lado, substituir uma partição ou particionamento manual.
5. Em particionamento manual, forneça `/` e, em UEFI, uma ESP FAT32 montada em `/boot/efi`.
6. Swap é opcional; o padrão é sem swap.
7. Confira disco, firmware, partições, pontos de montagem e resumo antes de confirmar.
8. Mantenha o USB conectado até o fim da cópia.

O perfil inicial suporta ext4 e btrfs. Calamares instala offline a partir do root filesystem da ISO. Para layouts Windows, desative Fast Startup/hibernação antes de usar uma partição NTFS compartilhada. O suporte base usa o módulo de kernel `ntfs3`; `ntfs-3g` é opcional depois da instalação.

Use **Pori** para inspecionar discos e persistir montagens como serviços dinit; use **GParted** para editar partições fora da transação do Calamares. Essas ferramentas não protegem contra a seleção do disco errado.

Como referência conservadora, use pelo menos 16 GiB no disco virtual do VirtualBox e espaço livre adicional no host. O tamanho real da instalação depende do roster e das dependências; erro de I/O durante a cópia normalmente indica armazenamento insuficiente ou defeituoso.

## 6. Primeiro boot e recuperação

Após instalar, o sistema usa o greeter do RediWM. O terminal padrão é Ashyterm e o gerenciador de arquivos padrão é Nemo.

Para abrir uma TTY de recuperação, pressione `Ctrl+Alt+F2` ou `Ctrl+Alt+F3` e entre com o usuário criado no instalador. Comandos úteis:

```bash
dinitctl status rediwm-dm
dinitctl restart rediwm-dm
dinx-doctor
```

O relatório `dinx-doctor` é somente leitura. Para incluir a lista de serviços dinit do usuário:

```bash
DINX_DOCTOR_QUERY_DINIT=1 dinx-doctor
```

Para investigar logs recentes da sessão:

```bash
dinx-doctor --logs
```

## Atualizações de pacotes

A DINX usa um repositório pacman assinado em:

```text
https://github.com/rufl/DINX/releases/download/dinx-packages-latest
```

A configuração do repositório e a chave devem vir do pacote `dinx-keyring` ou do procedimento de bootstrap documentado no [guia de release](../release.md). Não adicione repositórios Arch Linux a uma instalação Artix DINX.

Consultas somente leitura:

```bash
checkupdates
paru -Qu
```

Aplique atualizações pelo **Octopi** ou pelo terminal:

```bash
pkexec pacman -Syu
```

O pacman exige assinaturas válidas para o repositório `[dinx]`. Não desative a verificação de assinatura para contornar erros.

## O que está qualificado

Os gates P0 verificam build, payload, checksums, conteúdo da ISO, boot QEMU, Calamares, instalações descartáveis BIOS/UEFI e TTY de recuperação. Isso é evidência automatizada de infraestrutura, não certificação de hardware físico.

Ainda não são garantidos:

- upgrade de uma instalação existente;
- rollback de filesystem;
- recuperação automática de dados;
- Secure Boot;
- compatibilidade universal de GPU, Wi-Fi, áudio, Bluetooth ou suspensão;
- release de produção ou suporte comercial.

## Solução de problemas

### USB não aparece

Confirme o checksum, grave a ISO no dispositivo inteiro e verifique o modo UEFI/BIOS. Tente outra porta ou outro pendrive.

### Boot trava em uma máquina antiga

Use a entrada **compatibility**. Se ainda houver tela preta, tente a entrada **safe graphics** apenas para diagnóstico e registre as últimas mensagens do console.

### Desktop inicia sem janela ou sem decoração

Confirme que a sessão selecionada é **RediWM (DINX)** e reinicie o `rediwm-dm` pela TTY. Não troque o terminal por executáveis retirados do roster; o terminal suportado pela imagem atual é Ashyterm.

### Instalação falha ao copiar o root filesystem

Verifique espaço livre no disco-alvo e no host da VM, mantenha o USB conectado e repita a transação somente depois de revisar o disco selecionado. Não tente “resolver” erro de I/O desativando verificações de checksum.
