# Release alpha da DINX

## Alpha 22 em resumo

- **ISO:** [Baixar DINX v0.1.0-alpha.22](https://github.com/rufl/DINX/releases/download/v0.1.0-alpha.22/dinx-0.1.0-alpha.22-x86_64.iso) · [Checksum SHA-512](https://github.com/rufl/DINX/releases/download/v0.1.0-alpha.22/dinx-0.1.0-alpha.22-x86_64.iso.sha512)
- **Notas e arquivos do release:** [Release Alpha 22 no GitHub](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.22)
- **Problemas conhecidos e limites:** [Problemas conhecidos da Alpha 22](known-issues-alpha-22.md)
- **Desktop:** compositor/shell RediWM, RediWM Files e RediTerm; init dinit; Wayland + XWayland.

## Ciclo de vida dos releases

- **Alpha:** snapshots experimentais de validação. Espere regressões; verifique checksums, faça backup e não presuma upgrade ou rollback do sistema instalado.
- **Beta:** marco separado de qualificação do sistema. Deve declarar hardware suportado e passar pelos gates publicados de boot, instalação, recuperação, atualização e compatibilidade.
- **Stable:** somente após publicar critérios de release, política de segurança/atualização, hardware suportado, recuperação e compromissos de manutenção. A DINX ainda não declarou uma versão estável.
- **Atualizações rolling:** `alpha-latest` aponta para a ISO alpha qualificada mais recente; não é um canal de upgrade do sistema instalado. Atualizações pacman são separadas e dependem da configuração de repositório/chave assinada descrita abaixo. Substituir/reinstalar a ISO não é atualmente um caminho de upgrade suportado.

[English](../release.md)

Os releases da DINX são snapshots de validação em pré-release, não releases de
instalação persistente suportados. O workflow de release é acionado por uma tag `v*`
e reutiliza o build Artix do P0, a verificação de payload, a geração de SHA-512 e os smokes de boot QEMU configurados antes de publicar. A qualificação P0 atual cobre VGA padrão e Virtio-VGA; o boot direto VMSVGA no VirtualBox continua sem qualificação. O caminho `vmware-svga` do QEMU 11.1.2/KVM trava no udev inicial com `vmwgfx` carregado e não qualifica o VirtualBox.

O workflow mantém o pré-release móvel `alpha-latest`. Releases por tag o atualizam; use `workflow_dispatch` com `release_tag` somente para inicializar ou resincronizar o alias. Quando a ISO mais recente cabe no limite de 2 GiB por asset do GitHub, o alias contém `dinx-latest-x86_64.iso` e seu checksum SHA-512. Quando excede o limite, o alias aponta para as partes ordenadas e o checksum do release versionado e remove os arquivos de download direto obsoletos. O publicador tenta novamente erros 404 transitórios enquanto metadados, arquivos e uploads do alias ficam disponíveis, aguarda a listagem de releases e impede que uma alpha antiga reverta o alias.

A metadata do build fica vinculada ao artefato exato da ISO nos caminhos P0 e de
release com tag: o CI recalcula o tamanho em bytes e o SHA-512 da ISO e rejeita
metadados que não correspondam ao arquivo baixado.



## Snapshot validado atual

O release atual com tag é a [v0.1.0-alpha.22](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.22), reconstruída no commit `d62120e1c462958ad4888892eb77e11014b558e4` pelo [workflow marcado #52333371027](https://github.com/rufl/DINX/actions/runs/52333371027), concluído com sucesso nos jobs de build, publicação e alias móvel. A [ISO direta](https://github.com/rufl/DINX/releases/download/v0.1.0-alpha.22/dinx-0.1.0-alpha.22-x86_64.iso) tem 2.027.241.472 bytes, 120.242.176 bytes abaixo de 2 GiB; o [arquivo SHA-512](https://github.com/rufl/DINX/releases/download/v0.1.0-alpha.22/dinx-0.1.0-alpha.22-x86_64.iso.sha512) registra `af81d180b3ae66b1baea21a121f93f350f019fced1eb54fad150441360b9c3bbffd8a74650ab548b7710cd11f24e76d20b80c9bad95c0b892fefbbcc481c47ba`. Download da ISO e do checksum, `sha512sum -c`, metadados de build e `SHA256SUMS` passaram. O repositório usa chave de assinatura persistente; SBOM, procedência, boots QEMU VGA padrão/Virtio-VGA e instalação/recuperação em discos BIOS/UEFI descartáveis passaram. O SBOM do rootfs registra `pig 0.9.6-1` e `pragtical 3.16.0-1`, sem `pi`, `nodejs` ou `npm`. Pragtical e PiG nativo integram o roster, mas não há plugin Pragtical–PiG–Dintor na ISO. Uso interativo dos aplicativos e boot direto no VirtualBox não foram verificados. A ISO direta em `alpha-latest` tem o mesmo SHA-256 do asset versionado, seu arquivo SHA-512 corresponde e assets obsoletos do alias foram removidos.

A [Alpha 21](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.21) anterior foi reconstruída pelo [workflow #52276579239](https://github.com/rufl/DINX/actions/runs/52276579239) no commit `e39b0cfd0544d4b68ab41edeb527be4529628b14`. Sua ISO tinha 2.045.747.200 bytes, 101.736.448 bytes abaixo de 2 GiB, e SHA-512 `affaca1b38c1fc395e26dfebbdb0cbbbd76fd8e2d056efd6542d9dc351c51fbd6c34ce5b3c3a5371c3a8c67f14e282abbbdadd713ddfe538d95adbdd096074e7`. Incluía HopToDesk, FormPortal, Craft Launcher e Fastfetch; passaram build, qualificação da ISO, repositório assinado com chave persistente, publicação, metadados do launcher Windows e o alias direto daquela época. Uma ISO anterior da Alpha 21 no commit dos wallpapers `220725c462a5807422093b4f854b21e50cf989d6` permanece como evidência histórica no [run #52206985759](https://github.com/rufl/DINX/actions/runs/52206985759); seu checksum não verifica a ISO Alpha 21 reconstruída.

A [Alpha 20](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.20) foi republicada pelo [workflow #52158462681](https://github.com/rufl/DINX/actions/runs/52158462681) no commit `02442e59c85ca4011432017603dba9f0b3f7283f` (1.960.005.632 bytes). A Alpha 19 é histórica. O qualificador compartilhado atual testa VGA padrão e Virtio-VGA; o caminho `vmware-svga` do QEMU 11.1.2/KVM trava no udev inicial com `vmwgfx` carregado e não é um passe de VirtualBox. O boot direto no VirtualBox continua sem qualificação formal.

A execução P0 da main [43618288202](https://github.com/rufl/DINX/actions/runs/43618288202), no commit `c4412214ed3f99a5eceba6fda80786d51e62eff5`, passou pelo build completo, QEMU, payload gráfico, Calamares e gates de instalação persistente/recuperação BIOS/UEFI, além de metadados, atestação e upload do artefato, com a ISO contendo EuroOffice abaixo do limite de 2 GiB; a Alpha 16 foi publicada pela execução marcada [43622209772](https://github.com/rufl/DINX/actions/runs/43622209772), no commit `81d2606e8711c6e7a3d5efaedff118df0f4fc7a7`.

A próxima etapa de sistema é a qualificação planejada e sem data da Beta 0.1. Ela é separada do gaming P5; veja no [roadmap](roadmap.md) os gates de hardware, instalador, atualização e recuperação.

Alpha 9 e as candidatas anteriores são evidência histórica, não o release atual. O workflow de release recompila o commit marcado e só publica depois que passam as verificações correspondentes de metadados da ISO, repositório assinado, checksum e procedência.

O SquashFS final usa o caminho determinístico de ISO compacta de
`scripts/build-iso.sh`: compressão xz com filtro BCJ x86, blocos e dicionário
de 1 MiB (máximo do squashfs-tools do builder) e 4 threads de compressão. A Alpha 22 cabe no limite de 2 GiB por arquivo do GitHub e é publicada como ISO direta.
O manifesto comum versionado mantém o caminho documentado de firmware AMDGPU, deixa firmware genérico e `powertop` fora da imagem final e mantém os headers do kernel apenas para a geração do initramfs da ISO; sua árvore de fontes é excluída do SquashFS final.

## Artefatos publicados

Cada release alpha contém:

- `dinx-<versão>-x86_64.iso` quando ela couber no limite por arquivo do GitHub, como a Alpha 22; releases que excedam o limite usam arquivos ordenados `.iso.part-*` mais `.iso.parts.json`;
- o arquivo `.iso.sha512` correspondente;
- um pré-release móvel `alpha-latest`: arquivo direto `dinx-latest-x86_64.iso` e `.sha512` somente para uma ISO única, ou links para as partes versionadas e o checksum quando a ISO é dividida;
- capturas PPM do menu de boot, gráficas e da sessão posterior do QEMU Linux, além do log serial;
- `dinx-<versão>-dogfood.1-windows-x86_64.zip` — pacote pequeno de launcher Windows;
- metadados do pacote Windows, manifesto de deploy ZTASH e `SHA256SUMS`;
- `dinx-<versão>-build-metadata.txt` — imagem do builder, commit da fonte, snapshot de pacotes, checksums das fontes e digest da ISO;
- assets do repositório pacman DINX assinado: `dinx.db`, `dinx.db.tar.gz`, suas
  assinaturas, `dinx-package-signing-key.gpg`, `dinx-repository-metadata.txt` e
  os arquivos customizados `*.pkg.tar.zst` com assinaturas destacadas;

A ISO base da Alpha 22 usa RediWM como única sessão gráfica, com RediWM Files e RediTerm integrados ao desktop. O perfil atual também inclui LibreWolf, Calamares, Pori, GParted, Octopi, 7zipl, Krita, Inkscape, Godot, Kdenlive, Pixelorama, FormPortal, HopToDesk, Craft Launcher, Pragtical e PiG nativo. O SBOM registra `pragtical 3.16.0-1` e `pig 0.9.6-1`, sem `pi`, `nodejs` ou `npm`; o plugin de integração Pragtical–PiG–Dintor não é distribuído. O CI confirma o payload, não o uso interativo dessas GUIs. Pacotes gaming opcionais ficam fora da ISO base. O contrato de integração e os limites de hardware estão em `compatibility.md`; o perfil do repositório é a fonte de verdade para a lista exata de pacotes.

## Repositório móvel de pacotes assinado

O código da DINX agora configura um repositório pacman móvel e assinado,
hospedado como assets de GitHub Release sob `dinx-packages-latest`, em
`https://github.com/rufl/DINX/releases/download/dinx-packages-latest`.
O atualizador semanal verifica 20 pins de origem de pacotes toda segunda-feira,
às 04:17 UTC, e abre um pull request para revisão; nunca altera pins diretamente
na `main`. O EuroOffice acompanha os releases lean `eurooffice/v*` publicados
pela branch office (consumidor `eurooffice-refresh.yml` na main); os pins
acoplados do ZLS/Zig 0.16 continuam mantidos manualmente. Após a integração de
alterações de pacotes, um workflow separado compila e assina o
repositório sem montar uma ISO; alterações somente de pacotes não acionam mais a
montagem P0 da ISO. Esses workflows estão configurados, mas ainda não foram
confirmados verdes nem publicados no release móvel.

`dinx-keyring` configura o repositório `[dinx]` com assinaturas de pacotes
obrigatórias e `/etc/pacman.d/dinx-mirrorlist`. Esse arquivo de mirrors
editável permite que operadores adicionem mirrors futuramente sem alterar a
configuração do repositório. O fingerprint de confiança da chave de assinatura
de produção é `D8F294B7367BD0DAF626E4DCD411E36494CB9CEB`; o SHA-256 esperado do
arquivo da chave pública publicado é
`dcebc6d08e1e46738e768bcd91ece5beb3ef4f8752079f0babba864fb41a6445`.

### Configurar o segredo de assinatura de produção

Antes de habilitar a publicação, um operador confiável de release deve
configurar o segredo do GitHub Actions `DINX_PACKAGE_SIGNING_KEY` com a chave
privada de produção armored sem senha e `DINX_PACKAGE_SIGNING_FINGERPRINT` com
seu fingerprint exato. A chave deve poder ser usada sem interação pelo
`makepkg --sign`. Configure os segredos em uma máquina confiável do operador;
nunca faça commit nem upload da chave privada.


```bash
fingerprint='D8F294B7367BD0DAF626E4DCD411E36494CB9CEB'
gpg --armor --export-secret-keys "$fingerprint" > /tmp/dinx-package-signing-key.asc
gh secret set DINX_PACKAGE_SIGNING_KEY --repo rufl/DINX < /tmp/dinx-package-signing-key.asc
gh secret set DINX_PACKAGE_SIGNING_FINGERPRINT --repo rufl/DINX --body "$fingerprint"
shred -u /tmp/dinx-package-signing-key.asc
```

Mantenha separadamente o backup offline da master key e faça rotações
deliberadas. A qualificação P0 usa uma chave CI efêmera, não a chave de
atualização de produção.

### Preparar a confiança dos pacotes

Quando o repositório móvel estiver publicado, mas `dinx-keyring` ainda não
estiver disponível, configure a confiança manualmente no sistema que precisa
dos pacotes. Baixe a chave pública e verifique seu SHA-256 e fingerprint
OpenPGP completo antes de importá-la ou confiar localmente nela:

```bash
set -euo pipefail
repo_url='https://github.com/rufl/DINX/releases/download/dinx-packages-latest'
key=/tmp/dinx-package-signing-key.gpg
curl --fail --location "$repo_url/dinx-package-signing-key.gpg" --output "$key"
printf '%s  %s\n' \
  'dcebc6d08e1e46738e768bcd91ece5beb3ef4f8752079f0babba864fb41a6445' "$key" |
  sha256sum --check
gpg --show-keys --with-colons "$key" |
  awk -F: '$1 == "fpr" { print $10; exit }' |
  grep --fixed-strings --line-regexp 'D8F294B7367BD0DAF626E4DCD411E36494CB9CEB'
pkexec pacman-key --add "$key"
pkexec pacman-key --lsign-key D8F294B7367BD0DAF626E4DCD411E36494CB9CEB
```

Adicione o repositório a `/etc/pacman.conf`, depois dos repositórios Artix:

```ini
[dinx]
SigLevel = Required
Include = /etc/pacman.d/dinx-mirrorlist
```

Crie `/etc/pacman.d/dinx-mirrorlist` com a URL móvel do release:

```ini
Server = https://github.com/rufl/DINX/releases/download/dinx-packages-latest
```

Atualize os bancos e instale o keyring quando estiver disponível:

```bash
pkexec pacman -Syu --needed dinx-keyring
```

Depois da configuração, o pacman e o repositório `[dinx]` carregam as
atualizações de pacotes: descubra pendências somente leitura com `checkupdates`
(do `pacman-contrib`) para os repositórios oficiais e `paru -Qu` para o AUR,
depois aplique-as interativamente no Octopi, que não tem interface de linha de
comando e eleva por `pkexec` e polkit porque a DINX não envia sudo
(ou `pkexec pacman -Syu` no terminal). As assinaturas
obrigatórias fazem o pacman rejeitar pacotes não assinados ou não confiáveis.

O workflow de releases marcados atualmente documentado também pode anexar assets
de repositório assinado a um release da ISO. Esses assets não significam que o
repositório móvel separado ou seu workflow de atualização já tenham sido
publicados.

Para uma ISO direta, verifique o checksum correspondente:

```bash
sha512sum -c dinx-<versão>-x86_64.iso.sha512
```

Quando um release publicar partes, concatene-as em ordem lexicográfica e
depois verifique a imagem completa:

```bash
cat dinx-<versão>-x86_64.iso.part-* > dinx-<versão>-x86_64.iso
sha512sum -c dinx-<versão>-x86_64.iso.sha512
```

O pacote Windows não contém uma segunda cópia da ISO. Ele contém uma URL HTTPS
fixada e o SHA-512 da ISO, além da lista ordenada de partes quando necessário. Na
primeira execução, baixa os assets exatos do release para o diretório privado,
verifica cada parte quando presente, monta a ISO quando necessário, verifica o
checksum completo e só então inicia o QEMU.
## Verificar a procedência do release

O workflow cria atestações de artefato do GitHub para a ISO ou suas partes, seus checksums,
o launcher Windows e os metadados do release. Verifique cada arquivo baixado online
com o GitHub CLI:

```bash
gh attestation verify dinx-<versão>-x86_64.iso -R rufl/DINX
gh attestation verify dinx-<versão>-x86_64.iso.part-00 -R rufl/DINX
gh attestation verify dinx-<versão>-dogfood.1-windows-x86_64.zip -R rufl/DINX
gh attestation verify dinx-<versão>-build-metadata.txt -R rufl/DINX
```

Use o comando da ISO direta somente quando esse artefato existir; caso contrário, repita
o comando da parte para cada arquivo `.iso.part-*`. Os arquivos `.sha512` e `SHA256SUMS`
continuam úteis para verificações offline. A atestação prova a procedência do build no GitHub
Actions; não torna o instalador experimental nem o suporte de hardware adequados para produção.


## Verificar o arquivo ZIP do Windows

Baixe `SHA256SUMS` do mesmo release do GitHub que contém o ZIP. Não copie um
checksum de um pacote ou release anterior:

```powershell
$downloadRoot = (Get-Location).Path
$releaseUrl = 'https://github.com/rufl/DINX/releases/download/v0.1.0-alpha.10'
$zipName = 'dinx-0.1.0-alpha.10-dogfood.1-windows-x86_64.zip'
$zipPath = Join-Path $downloadRoot $zipName
$sumPath = Join-Path $downloadRoot 'SHA256SUMS'

if (-not (Test-Path -LiteralPath $zipPath -PathType Leaf)) {
    Invoke-WebRequest -UseBasicParsing -Uri "$releaseUrl/$zipName" -OutFile $zipPath
}
if (-not (Test-Path -LiteralPath $sumPath -PathType Leaf)) {
    Invoke-WebRequest -UseBasicParsing -Uri "$releaseUrl/SHA256SUMS" -OutFile $sumPath
}

$expected = @(
    Get-Content -LiteralPath $sumPath |
        Where-Object { $_ -match [regex]::Escape($zipName) } |
        ForEach-Object { ($_ -split '\s+')[0] }
)
if ($expected.Count -ne 1) {
    throw "Checksum do ZIP não foi encontrado exatamente uma vez em SHA256SUMS"
}
$actual = (Get-FileHash -LiteralPath $zipPath -Algorithm SHA256).Hash.ToLowerInvariant()
if ($actual -ne $expected[0].ToLowerInvariant()) {
    throw "SHA-256 do ZIP divergente. Esperado: $($expected[0]); atual: $actual"
}
Write-Host "SHA-256 do ZIP verificado: $actual"
```

## Smoke test visual no Windows

Requisitos:
- Windows PowerShell ou PowerShell 7;
- Windows x86_64;
- QEMU System x86_64, com `qemu-system-x86_64.exe` no `PATH` ou `DINX_QEMU` definido;
- sessão gráfica para a janela SDL;
- espaço suficiente para a ISO e pelo menos 2 GiB de memória do guest.

No pacote extraído:

```powershell
.\dinx.exe --visual-test
```

O comando padrão (`.\dinx.exe`) é equivalente. O launcher inicia a ISO com QEMU,
captura o quadro gráfico do menu de boot antes de enviar as teclas testadas,
captura o quadro da sessão aberta automaticamente e outro quadro posterior,
valida os três como PPM binário e encerra o QEMU. As evidências ficam em
`evidence\` ao lado do pacote. O gate headless limitado usado na qualificação do
pacote é:

```powershell
.\dinx.exe --package-smoke
```

Este teste prova a inicialização do QEMU, a janela de boot da ISO e a criação das
capturas. Não prova aceleração GPU de hardware, áudio, rede ou instalação persistente.

## Deploy ZTASH para DDJARIN

Os metadados do pacote apontam para o receptor Windows registrado `ddjarin`. Na máquina
do proprietário, faça primeiro o preview da atribuição imutável:

```bash
scripts/deploy-ztash.sh v0.1.0-alpha.10
```

O script lê os metadados do release, verifica URL HTTPS, SHA-256, tamanho, target e
identidade da aplicação `dinx`, depois chama `zeer ztash assign` em modo preview. Nunca
imprime o token e nunca cria credenciais.

Depois de revisar o preview, aplique explicitamente:

```bash
scripts/deploy-ztash.sh v0.1.0-alpha.10 --apply
```

A operação exige o token privado do proprietário para DDJARIN em `ZEER_TOKEN_FILE`
(padrão: `~/.config/overzeer/ddjarin-agent.token`) e define a ação dogfood limitada e
tipada. O ZTASH baixa o pacote launcher fixado pelos metadados; a ISO não é enviada
pelo upload do pacote. O launcher baixa a ISO do artefato público do release e a
verifica localmente.

O receptor já deve ter o QEMU instalado. O deploy não instala serviço Windows nem
concede acesso a shell. Se o QEMU estiver ausente, a qualificação falha explicitamente
em vez de substituir silenciosamente o renderer.

## Gate da próxima alpha

Antes de criar a próxima tag alpha, o commit da tag deve passar pelo workflow P0 local atual, incluindo os contratos de lock/idle/brilho, os checks de orçamento e o contrato de particionamento do Calamares. A ISO resultante deve passar a validação de conteúdo SquashFS, o caminho de boot/captura QEMU de 90 segundos, o smoke de instalação Calamares/TTY de recuperação em disco descartável, o smoke transacional BIOS/UEFI/Btrfs com subvolumes preexistentes, o smoke Windows side-by-side com encolhimento NTFS e layout manual preservando ESP/dados de boot Microsoft, geração de checksum, atestação do artefato e montagem dos assets de release.
O gate automatizado também executa a qualificação real do daemon/GTK do DinitUI e um smoke limitado de inicialização do Calamares com Xvfb. Eles complementam os smokes transacionais de particionamento e rootfs offline; `scripts/smoke-install.sh` continua sendo um teste de contrato de rootfs/instalação e não afirma uma instalação completa pela interface do Calamares.

O builder P0 assina seu repositório pacman temporário e registra o snapshot, o
checksum do banco, o checksum da chave pública e o fingerprint da assinatura
nos metadados do build. Essa qualificação é distinta do repositório móvel
planejado. Configure os segredos de assinatura de produção antes de habilitar
esse caminho de publicação; ele publica alterações de pacotes
independentemente da ISO após a integração de mudanças revisadas nos pins das
origens.

O responsável pelo release deve registrar manualmente uma qualificação real de sessão Wayland: `dinx-lock`, lock após 600 segundos de idle, lock antes da suspensão, desbloqueio após resume e brilho físico para cima/baixo. Uma VM pode qualificar a ordem da sessão; hardware físico é necessário para afirmar suporte a brilho e suspensão.

Atualize IDs de execução, commits, tamanhos/digests de artefato e links de release nos documentos de status em inglês e português somente depois que o workflow correspondente passar. O release planejado Beta 0.1 do sistema não afirma suporte gaming; P5 continua separado até passarem os testes de DRM real, Steam/jogo, controle/áudio, retorno ao greeter e suspend/GPU em hardware físico.
O caminho de release com tag agora possui atualização assinada e downgrade de pacote
documentados. Ele não afirma atualização da ISO instalada, rollback do filesystem ou
recuperação física. WIZP e o CUPS opcional continuam fora das afirmações de payload
da ISO até que o artefato externo ou a transação real do pacote seja qualificada de
ponta a ponta.

Use a [matriz de qualificação de hardware](alpha7-qualification.md); seu
utilitário mantém o nome Alpha 7 por compatibilidade. A ISO gerada inclui
`dinx-alpha7-hardware-report`, um utilitário somente de leitura para anexar
evidências de hardware e sessão sem alterar o estado do sistema.

## Limites do release

- A imagem live faz autologin na conta descartável `dinx` e mantém a senha pública `dinx` apenas como fallback diagnóstico se a tela de login do agreety aparecer após uma inicialização manual da live. Ela nunca é uma fronteira de autenticação e não deve ser reutilizada.
- A imagem ainda é um instalador de disco experimental, sem atualização da ISO instalada,
  rollback do filesystem ou caminho Secure Boot assinado. O CI qualifica o contrato
  offline do rootfs em discos BIOS e UEFI descartáveis e captura um quadro da TTY de
  recuperação; isso não qualifica hardware arbitrário.
- Os arquivos do release têm atestação de artefato do GitHub e, depois da configuração
  do segredo da chave de produção, um banco pacman DINX assinado e chave pública. Isso
  qualifica transações de pacotes, não o ciclo de vida completo do sistema instalado.
- O teste Windows com QEMU é uma qualificação externa do receptor. Sucesso nele não
  transforma a imagem alpha em release de hardware suportado.
