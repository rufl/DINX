<h1 align="center">
  <img src="design/brand/dinx-linux-logo.svg" alt="Logotipo DINX Linux" width="420">
</h1>

<p align="center">
  <strong>Artix Linux + dinit, com um desktop Wayland enxuto, simples e fácil de usar.</strong><br>
  Um alpha público para testar a base, os limites e o caminho de instalação — sem esconder o que ainda falta.
</p>

<p align="center">
  🌐 <strong>Português (Brasil)</strong> (página principal) ·
  <a href="README.en.md"><strong>Read in English</strong></a> — não fala português? Clique para abrir a versão em inglês.
</p>

<p align="center">
  <a href="https://github.com/rufl/DINX/releases/download/alpha-latest/dinx-latest-x86_64.iso"><img alt="Baixar ISO alpha mais recente" src="https://img.shields.io/badge/baixar-ISO%20alpha%20mais%20recente-ef3340?logo=linux&amp;logoColor=white"></a>
  <a href="https://github.com/rufl/DINX/releases"><img alt="Última release alpha" src="https://img.shields.io/github/v/release/rufl/DINX?include_prereleases&amp;sort=semver&amp;label=alpha&amp;color=38bdf8"></a>
  <a href="https://github.com/rufl/DINX/actions/workflows/p0-iso.yml"><img alt="Status da validação P0" src="https://github.com/rufl/DINX/actions/workflows/p0-iso.yml/badge.svg?branch=main"></a>
  <a href="docs/pt-BR/licensing.md"><img alt="REUSE 3.3 compliant" src="https://img.shields.io/badge/REUSE-3.3%20compliant-22c55e"></a>
  <a href="LICENSE"><img alt="Licença Apache 2.0" src="https://img.shields.io/github/license/rufl/DINX?color=22c55e"></a>
</p>

> **Software alpha público.** Faça backup antes de testar. A ISO live e o instalador são experimentais; um boot bem-sucedido não é uma qualificação de hardware.

## Comece aqui

| Você quer… | Vá para |
|---|---|
| Baixar a ISO direta mais recente (Alpha 0.18) | [ISO direta](https://github.com/rufl/DINX/releases/download/alpha-latest/dinx-latest-x86_64.iso) · [SHA-512](https://github.com/rufl/DINX/releases/download/alpha-latest/dinx-latest-x86_64.iso.sha512) · [Release Alpha 0.18](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.18) · [Todas as releases](https://github.com/rufl/DINX/releases) |
| Verificar e instalar a ISO | [Guia de instalação](docs/pt-BR/install.md) |
| Ver o que o CI realmente provou | [Status do build P0](docs/pt-BR/p0-build.md) |
| Entender compatibilidade e limites | [Compatibilidade](docs/pt-BR/compatibility.md) · [Roadmap](docs/pt-BR/roadmap.md) |
| Ler o processo de release | [Release alpha](docs/pt-BR/release.md) |
| Consultar a licença e o REUSE | [Licenciamento](docs/pt-BR/licensing.md) |
| Ler em inglês | [README in English](README.en.md) |

## Branches oficiais

| Branch | Papel |
|---|---|
| [`main`](https://github.com/rufl/DINX/tree/main) | Distribuição Linux: ISO, pacotes, desktop, qualificação e releases |
| [`feat/bsd`](https://github.com/rufl/DINX/tree/feat/bsd) | Variante FreeBSD da DINX (sem CEF/EuroOffice; escritório via apps nativos/browser) |
| [`office`](https://github.com/rufl/DINX/tree/office) | Pipeline do EuroOffice: repack lean do upstream, publicação de releases `eurooffice/v*` |
| [`themes`](https://github.com/rufl/DINX/tree/themes) | Ports de temas (Skeuos/Orchis) para o formato de temas GTK da DINX |
| [`tools`](https://github.com/rufl/DINX/tree/tools) | Tooling auxiliar de build, qualificação e lançamento |

A `main` consome os releases lean do EuroOffice publicados pela branch `office` (pin + verificação SHA256 + merge no rootfs/livefs); as branches não são mergeadas entre si sem revisão.

## Em resumo

DINX é uma distribuição Artix para uma sessão gráfica pequena, legível e controlável:

- **Artix Linux + dinit** como base, sem trocar o init por systemd;
- **RediWM** como compositor Wayland e shell tudo-em-um em Zig (com painel, menu inicial com o emblema DINX, gerenciador de arquivos `rediwm-files`, configurações, monitor, editor, PDF e player integrados), iniciado diretamente sobre dinit; `greetd` usa `dinx-greeter` (com traduções em `pt-BR`, `pt-PT` e `es`) para login;
- **Qhostty** (frontend nativo Qt6 para o core Ghostty) e **QTerminal** como terminais, com **btop**, **htop**, **top**, **nvtop**, **glances** e **fastfetch**;
- **TuxManager**, **Octopi**, **Shelly** e **Paru** para serviços dinit, hardware, drivers, kernels e gerenciamento de pacotes;
- **Calamares** para a instalação experimental, **GParted** para particionamento separado, **Pori** para discos e montagens persistentes via dinit e **LXQt Archiver** para arquivos compactados;
- **Firefox** (com pacote `pt-BR`), **Ladybird** (navegador alternativo), **Ibis Office** (modo escuro), **Tauridium**, **DucksDrive** e **Por-AI** para web, escritório, nuvem e IA;
- **Godot**, **Vengi VoxEdit**, **BeeModel**, **OxyBrush**, **Paint.software**, **Pixelorama**, **RapidRAW**, **Venturi**, **WaveEdit**, **Altered Audio Editor**, **Qtractor**, **Mydia**, **Top Player**, **Rufin**, **Dintor** (editor de texto padrão), **Swayimg** e **Patchy** para criação 2D/3D/voxel/áudio/vídeo, edição e mídia;
- **Tailscale + KTailctl** (serviço dinit desativado por padrão) para VPN mesh sob demanda;
- o módulo de kernel **ntfs3** para leitura e escrita NTFS na ISO live e no sistema instalado;
- **Mesa/RADV e gráficos em VM:** qualificação em VGA padrão e Virtio-VGA do QEMU, com detecção automática de perfil gráfico (`LIBGL_ALWAYS_SOFTWARE=1`, `GSK_RENDERER=cairo` e `WEBKIT_DISABLE_DMABUF_RENDERER=1` em VMs sem GPU dedicada); boot direto no VirtualBox ainda precisa de qualificação formal. Veja o [guia de instalação](docs/pt-BR/install.md);
- **DINX Gaming** mantém o launcher manual oculto; o conjunto gaming (Gamescope, Steam, GameMode, MangoHud, 32 bits) é opcional após a instalação.

`dinx-doctor` produz um relatório somente leitura da sessão, do dinit, dos caminhos de armazenamento/display e dos pacotes DINX. Defina `DINX_DOCTOR_QUERY_DINIT=1` somente quando também quiser consultar o socket do dinit do usuário. Ele não inicia serviços, monta dispositivos, executa transações de pacotes nem acessa a rede. Os contratos `scripts/check_dinx_doctor.sh` e `scripts/smoke_dinx_doctor.sh` verificam esse limite.

## Pilha da sessão (Alpha 0.18 / `feat/next`)

O **RediWM** é o desktop Wayland padrão da live e do sistema instalado (`dinx-rediwm.desktop`), com o `dinx-greeter` via `greetd` (sem systemd, `systemctl` ou UWSM). Os componentes legados (`redbean`, `dinx-dock`, `pcmanfm-qt`, `deetty`, `dinitui`, `dinxpanel`, `eurooffice`, `losslesscut`, `audionaut`, `omp`, `unityhub`) foram removidos ou aposentados da ISO base para manter a imagem enxuta e coesa (`132/145` pacotes no rootfs).

## Estado atual

| Item | Estado |
|---|---|
| ISO direta (alias rolante) | [`dinx-latest-x86_64.iso`](https://github.com/rufl/DINX/releases/download/alpha-latest/dinx-latest-x86_64.iso) (Alpha 0.18), com [SHA-512](https://github.com/rufl/DINX/releases/download/alpha-latest/dinx-latest-x86_64.iso.sha512) |
| Release mais recente | [Alpha 0.18 (`v0.1.0-alpha.18`)](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.18): corrige persistência de configurações do RediWM após relogin (modo `desktop_mode` inválido causava perda de preferências no painel de configurações) |
| Releases anteriores | [α.17](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.17) · [α.16](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.16) · [α.15](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.15) · [α.14](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.14) · [α.13](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.13) · [α.12](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.12) · [α.11](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.11) · [α.10](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.10) · [α.9](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.9) · [α.8](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.8) · [α.7](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.7) · [α.6](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.6) · [α.5](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.5) · [α.4](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.4) · [α.3](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.3) · [α.2](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.2) · [α.1](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.1) |
| Base | Artix Linux x86_64 com dinit |
| Próximo marco | Beta 0.1 do sistema: planejada, ainda não publicada e sem data |
| Qualificação gaming | P5 separada da beta do sistema; ainda não concluída |

O [limite por arquivo de release do GitHub](https://docs.github.com/en/repositories/releasing-projects-on-github/about-releases) é **2 GiB** (`2.147.483.648` bytes). ISOs acima dele usam a entrega dividida (`.iso.part-*` + `.iso.parts.json`); o alias rolante de ISO direta só avança quando uma release qualifica com imagem única abaixo do limite. [Critérios completos no roadmap](docs/pt-BR/roadmap.md).

## RediWM — compositor e shell da sessão

**RediWM** é um compositor Wayland e shell completo escrito em Zig sobre `wlroots 0.20`, unificando barra, menu inicial (com o emblema `D` da DINX), gerenciador de arquivos (`rediwm-files` como handler padrão de `inode/directory`), configurações, monitor de sistema, editor, leitor de PDF e player de mídia em um conjunto leve e coerente. Na sessão `dinx-rediwm-session`, a DINX aplica automaticamente `WLR_RENDERER=gles2`, fallback UTF-8 (`C.UTF-8`), `GSK_RENDERER=cairo`, `QT_QUICK_CONTROLS_STYLE=Fusion` e modo software em VMs (`LIBGL_ALWAYS_SOFTWARE=1`, `WEBKIT_DISABLE_DMABUF_RENDERER=1`).

## Instalação rápida

1. Baixe a [ISO direta mais recente](https://github.com/rufl/DINX/releases/download/alpha-latest/dinx-latest-x86_64.iso) e seu [arquivo SHA-512](https://github.com/rufl/DINX/releases/download/alpha-latest/dinx-latest-x86_64.iso.sha512).
2. No mesmo diretório, verifique o arquivo:

   ```bash
   sha512sum -c dinx-latest-x86_64.iso.sha512
   ```

3. Grave a ISO verificada no dispositivo USB inteiro — não em uma partição — e inicialize em UEFI.
4. A imagem live abre diretamente em `RediWM (DINX)`; ela não solicita usuário ou senha. O login instalado usa `dinx-greeter` e o autologin do Calamares continua desativado.

Leia o [guia de instalação](docs/pt-BR/install.md) antes de tocar em qualquer disco. Windows Fast Startup e hibernação devem estar desativados antes de montar um volume NTFS compartilhado.

## Automação

Cinco automações independentes com concorrência controlada (detalhes em [Automação](docs/pt-BR/automation.md)):

- **Prefetch upstream** (`upstream-cache-prefetch.yml`, 04:17/16:17 UTC): cache delta verificada de pacotes Artix;
- **Renovação de fontes** (`upstream-package-refresh.yml`, 03:17 UTC): pins checksumados (SHA-256 64 hex / BLAKE2b 128 hex) abertos como PR;
- **Auditoria de dependências** (`security-scan.yml`, 01:17 UTC + PR/push): SBOM SPDX + Grype/Trivy/OSV;
- **ISO noturna** (`p0-iso.yml`, 02:17 UTC): build + gates P0 + boot QEMU + instalação descartável;
- **Renovação do EuroOffice** (`eurooffice-refresh.yml`, a cada 3 dias): dispara o pipeline da branch `office`, verifica `SHA256SUMS`, fixa o pin e dispara o P0.

## Evidência e limites

| A qualificação atual cobre | Ainda não é alegado |
|---|---|
| Boot x86_64 e payload gráfico em QEMU | Matriz de hardware físico |
| Contratos de particionamento Calamares BIOS/UEFI/Btrfs | Secure Boot |
| Instalação descartável BIOS/UEFI, primeiro boot dinit e TTY de recuperação | Steam autenticado, jogo comercial, controle e áudio PipeWire |
| ISO compacta, checksums, metadados, atestação e repositório assinado | Suspensão/retomada, recuperação de GPU e upgrade/rollback da ISO instalada |

## REUSE e licenciamento

**Este repositório é compliant com a [REUSE Specification 3.3](https://reuse.software/).** `reuse lint` passa sem erros: todos os arquivos carregam copyright e licença SPDX (`REUSE.toml` + textos em `LICENSES/`). As entradas próprias da DINX são Apache-2.0; componentes upstream mantêm suas licenças (MIT, GPL-3.0-only, OFL-1.1-no-RFN, entre outras) declaradas por arquivo.

- [Licenciamento e REUSE](docs/pt-BR/licensing.md)
- [Código no GitHub](https://github.com/rufl/DINX) · [Issues](https://github.com/rufl/DINX/issues) · [Releases](https://github.com/rufl/DINX/releases)
- [Workflow de validação](https://github.com/rufl/DINX/actions/workflows/p0-iso.yml)

## Documentação

- [Arquitetura](docs/pt-BR/architecture.md)
- [Guia de instalação](docs/pt-BR/install.md)
- [Compatibilidade DINX](docs/pt-BR/compatibility.md)
- [Status do build P0](docs/pt-BR/p0-build.md)
- [Roadmap](docs/pt-BR/roadmap.md)
- [Processo de release](docs/pt-BR/release.md)
- [Qualificação de hardware](docs/pt-BR/alpha7-qualification.md)
- [Fundação da ISO](distro/iso/README.pt-BR.md)
- [Modelo de segurança](docs/pt-BR/security-model.md)
- [Automação de pacotes, segurança e ISO](docs/pt-BR/automation.md)
- [Licenciamento e REUSE](docs/pt-BR/licensing.md)
- [Changelog](CHANGELOG.pt-BR.md)
