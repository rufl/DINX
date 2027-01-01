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

> **Software alpha público.** Faça backup antes de testar. A ISO live e o instalador são experimentais; um boot bem-sucedido não é uma qualificação completa de hardware. A evidência manual inicial de boot live está registrada para um notebook Intel N4000, um HP Pavilion dm1 e um notebook Lenovo Core Ultra 9 285H/Intel Arc 140.

## Comece aqui

| Você quer… | Vá para |
|---|---|
| Baixar a ISO direta mais recente (Alpha 22) | [ISO direta](https://github.com/rufl/DINX/releases/download/v0.1.0-alpha.22/dinx-0.1.0-alpha.22-x86_64.iso) · [SHA-512](https://github.com/rufl/DINX/releases/download/v0.1.0-alpha.22/dinx-0.1.0-alpha.22-x86_64.iso.sha512) · [Release Alpha 22](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.22) · [Todas as releases](https://github.com/rufl/DINX/releases) |
| Verificar e instalar a ISO | [Guia de instalação](docs/pt-BR/install.md) |
| Começar no desktop | [Primeiros passos](docs/pt-BR/getting-started.md) |
| Ver o que o CI realmente provou | [Status do build P0](docs/pt-BR/p0-build.md) |
| Entender compatibilidade e limites | [Compatibilidade](docs/pt-BR/compatibility.md) · [Roadmap](docs/pt-BR/roadmap.md) |
| Consultar problemas e recuperação | [Problemas conhecidos Alpha 22](docs/pt-BR/known-issues-alpha-22.md) · [Solução de problemas](docs/pt-BR/troubleshooting.md) |
| Ler o processo de release | [Release alpha](docs/pt-BR/release.md) |
| Contribuir | [Guia de contribuição](docs/pt-BR/contributing.md) |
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

A `main` mantém disponível o pipeline de releases da branch `office`, mas os builds genéricos da ISO da `main` não fazem stage nem copiam o payload EuroOffice/CEF; as branches não são mergeadas entre si sem revisão.

## Em resumo

DINX é uma distribuição Artix para uma sessão gráfica pequena, legível e controlável:

- **Artix Linux + dinit** como base, sem trocar o init por systemd;
- **RediWM** como compositor Wayland e shell tudo-em-um em Zig (com painel, menu inicial com o emblema DINX, configurações, monitor, editor e PDF integrados), iniciado diretamente sobre dinit; **RediWM Files** é o gerenciador de arquivos padrão; o greeter embutido do RediWM fornece o login;
- **RediTerm** como terminal, com **btop**, **htop**, **top**, **nvtop**, **glances** e **fastfetch**;
- **TuxManager**, **Octopi**, **Atlas** e **Paru** para serviços dinit, hardware, drivers, kernels e gerenciamento de pacotes;
- **Calamares** para a instalação experimental, **GParted** para particionamento separado, **Pori** para discos e montagens persistentes via dinit e **7-Zip (CLI) e 7zipl (GUI)** para arquivos compactados;
- **LibreWolf**, **Ladybird** (navegador alternativo), **Ibis Office** (modo escuro), **Atrium** e **Por-AI** para web, escritório, mensagens e IA;
- **Godot**, **Vengi VoxEdit**, **BeeModel**, **OxyBrush**, **Paint.software**, **Pixelorama**, **Greycard**, **Venturi**, **Altered Audio Editor**, **Qtractor**, **Mydia**, **Rufin**, **Dintor** (editor de texto padrão), **Amberol**, **Cine**, **Kdenlive**, **Video Trimmer** e **Patchy** para criação 2D/3D/voxel/áudio/vídeo, edição e mídia;
- Tailscale e suas interfaces de acesso remoto não vêm pré-instalados;
- o módulo de kernel **ntfs3** para leitura e escrita NTFS na ISO live e no sistema instalado;
- **Mesa/RADV e gráficos:** qualificação no QEMU mais smoke manual inicial de boot live em Intel N4000, AMD E-350/HP dm1 e Intel Arc 140/Lenovo; a detecção automática cobre VMs sem GPU dedicada, enquanto o boot direto no VirtualBox ainda precisa de qualificação formal. Veja o [guia de instalação](docs/pt-BR/install.md);
- **DINX Gaming** mantém o launcher manual oculto; o conjunto gaming (Gamescope, Steam, GameMode, MangoHud, 32 bits) é opcional após a instalação.
### Roster atual da ISO da main

A ISO live/instalada atual da `main` inclui:

- **Desktop e terminal:** shell integrado do RediWM, RediWM Files, RediTerm, btop, htop, nvtop, ícones MoreWaita com fallback Adwaita;
- **Sistema e armazenamento:** Calamares, GParted, Pori, Octopi, Atlas, Firewalld, 7-Zip (CLI) e 7zipl (GUI);
- **Web e conectividade:** LibreWolf, qBittorrent, LocalSend GTK, HopToDesk, Atrium;
- **Criação e mídia:** Godot, Craft Launcher, Pixelorama, BeeModel, OxyBrush, Arandu, Notepad Studio, Open Audio Editor, Tinycorder, Greycard, Paint.software, Inkscape, Krita, Kdenlive, Amberol, Cine, Patchy, Pragtical e PiG nativo (sem `pi`, `nodejs` ou `npm`), Por-AI, FormPortal; a integração Pragtical–PiG–Dintor por plugin não está incluída.
- **Pacotes normais:** Amberol, Cine, Kdenlive, Sessions e Video Trimmer.

QTerminal, Qhostty, Deetty, Ghostty, calculadoras alternativas, lxqt-archiver, Swayimg, WIZP/WIZP-lite e CEF não fazem parte do roster genérico da ISO.


`dinx-doctor` produz um relatório somente leitura da sessão, do dinit, dos caminhos de armazenamento/display e dos pacotes DINX. Defina `DINX_DOCTOR_QUERY_DINIT=1` somente quando também quiser consultar o socket do dinit do usuário. Ele não inicia serviços, monta dispositivos, executa transações de pacotes nem acessa a rede. Os contratos `scripts/check_dinx_doctor.sh` e `scripts/smoke_dinx_doctor.sh` verificam esse limite.

## Pilha da sessão (Alpha 22 / `main`)

O **RediWM** é o desktop Wayland padrão da live e do sistema instalado (`dinx-rediwm.desktop`), com o greeter embutido do RediWM via `rediwm-dm` (sem systemd, `systemctl` ou UWSM). O RediWM Files (`rediwm-files`, `rediwm-files.desktop`) é o gerenciador de arquivos padrão e o RediTerm (`rediwm-terminal`, `rediwm-terminal.desktop`) é o terminal padrão. Ambos fazem parte do pacote RediWM.

## Estado atual

| Item | Estado |
|---|---|
| ISO direta | [`dinx-0.1.0-alpha.22-x86_64.iso`](https://github.com/rufl/DINX/releases/download/v0.1.0-alpha.22/dinx-0.1.0-alpha.22-x86_64.iso), com [SHA-512](https://github.com/rufl/DINX/releases/download/v0.1.0-alpha.22/dinx-0.1.0-alpha.22-x86_64.iso.sha512): 2.027.241.472 bytes (120.242.176 abaixo de 2 GiB), digest `af81d180b3ae66b1baea21a121f93f350f019fced1eb54fad150441360b9c3bbffd8a74650ab548b7710cd11f24e76d20b80c9bad95c0b892fefbbcc481c47ba` |
| Release mais recente | [Alpha 22 (`v0.1.0-alpha.22`)](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.22): build/publicação e alias `alpha-latest` passaram no [workflow marcado #52333371027](https://github.com/rufl/DINX/actions/runs/52333371027); uso interativo dos aplicativos e VirtualBox ainda não foram verificados |
| Releases anteriores | [Alpha 21](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.21) e [Alpha 20](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.20) |
| Base | Artix Linux x86_64 com dinit |
| Próximo marco | Beta 0.1 do sistema: planejada, ainda não publicada e sem data |
| Qualificação gaming | P5 separada da beta do sistema; ainda não concluída |

O [limite por arquivo de release do GitHub](https://docs.github.com/en/repositories/releasing-projects-on-github/about-releases) é **2 GiB** (`2.147.483.648` bytes). ISOs acima dele usam a entrega dividida (`.iso.part-*` + `.iso.parts.json`); o alias rolante de ISO direta só avança quando uma release qualifica com imagem única abaixo do limite. [Critérios completos no roadmap](docs/pt-BR/roadmap.md).

## RediWM — compositor e shell da sessão

**RediWM** é um compositor Wayland e shell completo escrito em Zig sobre `wlroots 0.20`, unificando barra, menu inicial (com o emblema `D` da DINX), RediWM Files como gerenciador de arquivos padrão de `inode/directory`, RediTerm, configurações, monitor de sistema, editor e leitor de PDF em um conjunto leve e coerente. Na sessão `dinx-rediwm-session`, a DINX aplica automaticamente `WLR_RENDERER=gles2`, fallback UTF-8 (`C.UTF-8`), `GSK_RENDERER=cairo`, `QT_QUICK_CONTROLS_STYLE=Fusion` e modo software em VMs (`LIBGL_ALWAYS_SOFTWARE=1`, `WEBKIT_DISABLE_DMABUF_RENDERER=1`).

## Instalação rápida

1. Baixe a [ISO direta Alpha 22](https://github.com/rufl/DINX/releases/download/v0.1.0-alpha.22/dinx-0.1.0-alpha.22-x86_64.iso) e seu [arquivo SHA-512](https://github.com/rufl/DINX/releases/download/v0.1.0-alpha.22/dinx-0.1.0-alpha.22-x86_64.iso.sha512). O alias `alpha-latest` também aponta para esta ISO direta verificada.
2. No mesmo diretório, verifique o arquivo:

   ```bash
   sha512sum -c dinx-0.1.0-alpha.22-x86_64.iso.sha512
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
- **Renovação do EuroOffice** (`eurooffice-refresh.yml`, a cada 3 dias): mantém artefatos opcionais da branch `office` e verifica `SHA256SUMS`; os builds genéricos da ISO da `main` não fazem stage do payload CEF.

## Evidência e limites

| A qualificação atual cobre | Ainda não é alegado |
|---|---|
| Boot x86_64 e payload gráfico em QEMU, mais smoke manual inicial de boot live em três notebooks | Matriz física completa, instalação e saúde de longo prazo dos dispositivos |
| Contratos de particionamento Calamares BIOS/UEFI/Btrfs | Secure Boot |
| Instalação descartável BIOS/UEFI, primeiro boot dinit e TTY de recuperação | Steam autenticado, jogo comercial, controle e áudio PipeWire |
| ISO Alpha 22 de 2.027.241.472 bytes, SHA-512 verificado, metadados, SBOM, procedência e repositório assinado | Uso interativo dos aplicativos, boot direto no VirtualBox, suspensão/retomada, recuperação de GPU e upgrade/rollback da ISO instalada |

## REUSE e licenciamento

**Este repositório é compliant com a [REUSE Specification 3.3](https://reuse.software/).** `reuse lint` passa sem erros: todos os arquivos carregam copyright e licença SPDX (`REUSE.toml` + textos em `LICENSES/`). As entradas próprias da DINX são Apache-2.0; componentes upstream mantêm suas licenças (MIT, GPL-3.0-only, OFL-1.1-no-RFN, entre outras) declaradas por arquivo.

- [Licenciamento e REUSE](docs/pt-BR/licensing.md)
- [Código no GitHub](https://github.com/rufl/DINX) · [Issues](https://github.com/rufl/DINX/issues) · [Releases](https://github.com/rufl/DINX/releases)
- [Workflow de validação](https://github.com/rufl/DINX/actions/workflows/p0-iso.yml)

## Documentação

- [Arquitetura](docs/pt-BR/architecture.md)
- [Primeiros passos](docs/pt-BR/getting-started.md)
- [Problemas conhecidos Alpha 22](docs/pt-BR/known-issues-alpha-22.md)
- [Solução de problemas](docs/pt-BR/troubleshooting.md)
- [Contribuir](docs/pt-BR/contributing.md)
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
