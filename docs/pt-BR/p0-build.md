# Status do build P0

[Português (Brasil)](p0-build.md) · [English](../p0-build.md)

## Checkpoint P0 das traduções (2026-12-29)

A [PR #167](https://github.com/rufl/DINX/pull/167) completou os catálogos de interface pt-BR, pt-PT e espanhol do Atlas, Pori e RediWM, inclusive formatos regionais de data/hora do Clock. As [PRs #168](https://github.com/rufl/DINX/pull/168), [#169](https://github.com/rufl/DINX/pull/169), [#170](https://github.com/rufl/DINX/pull/170) e [#171](https://github.com/rufl/DINX/pull/171) corrigiram os pré-requisitos do gettext e dos testes de locale durante o empacotamento Artix. Os runs iniciados por push [#52376829425](https://github.com/rufl/DINX/actions/runs/52376829425), [#52463399612](https://github.com/rufl/DINX/actions/runs/52463399612), [#52470906138](https://github.com/rufl/DINX/actions/runs/52470906138) e [#52475008922](https://github.com/rufl/DINX/actions/runs/52475008922) falharam antes da montagem da ISO; os diagnósticos apontaram ausência do gettext, testes de animação upstream incompatíveis com os padrões de baixo desempenho da DINX e a disponibilização de locales pré-compilados pelo Artix. Nenhuma ISO desses runs foi qualificada.

O [P0 #52480712122](https://github.com/rufl/DINX/actions/runs/52480712122), disparado pelo push, **passou** na `main` em `bb0be2a93bd70f0e9bea2792ed24afb5730e1437`. Seu [artefato](https://github.com/rufl/DINX/actions/runs/52480712122/artifacts/18130421818) foi baixado: `dinx-dinit-20261229-x86_64.iso` tem 2.027.892.736 bytes (119.590.912 bytes abaixo de 2 GiB), SHA-512 `7009dca1bbecdd58e4f9a890c993b4be75b8caff0f3cdd41a1cf7f1267338efadd4a9d9f963d76368a206f5b3eb255caf5c2cfec8fdb7370b465219570d1771a`. `sha512sum -c` e `scripts/check_build_metadata.sh` verificaram o digest, o run/commit exatos e as entradas de código e repositório. Passaram conteúdo e limites da ISO, atualizações de pacotes assinados, boots live QEMU VGA/Virtio-VGA, boot híbrido MBR, boots da instalação BIOS/UEFI, verificações da área de trabalho e TTY de recuperação, SBOM e atestação de procedência. São testes no QEMU, não no VirtualBox nem uma instalação completa pela GUI do Calamares. Esta ISO é um artefato do workflow, **não** um novo alpha publicado; ainda falta revisão da redação pt-PT por falante nativo.

## Implementação selecionada

A DINX usa o fluxo atual `artools`/`buildiso` do Artix com um `profile.yaml` local no repositório, em `distro/iso/iso-profiles/dinx`. Isso mantém a seleção de pacotes de serviços dinit no caminho suportado pelo Artix e evita inventar uma segunda ferramenta de ISO.

Os pontos de entrada são:

- `scripts/check-iso-host.sh` — probe de pré-requisitos;
- `scripts/build-iso.sh` — wrapper de build com suporte a root;
- `scripts/prepare_first_party_apps.sh` — gerador determinístico do archive do commit fixado do upstream Deetty que fornece Deetty/Dintor;
- `scripts/check_first_party_apps.sh` — verificação do contrato do código, pacote e perfil first-party;
- `scripts/check_build_metadata.sh` — valida a procedência do builder, snapshots de pacotes, hashes da configuração pacman do builder, checksums das fontes e o digest emitido da ISO; no CI os metadados são vinculados a snapshots prévios do source tree completo e a um digest separado das mudanças rastreadas, permitindo artefatos gerados não rastreados sem ocultar alterações em arquivos rastreados;
- `scripts/check_dinx_package_repository.sh` — verifica metadados do snapshot do repositório, assinaturas dos pacotes/banco, fingerprint da chave e caminhos duplicados nos archives;
- `scripts/smoke_dinx_update.sh` — transação real assinada de instalação/atualização/downgrade pacman contra raízes descartáveis;
- `scripts/check_dinx_release_preflight.sh` — preflight do canal stable, da chave persistente e dos assets do release GitHub;
- `scripts/check_dinx_package_provenance.sh` — exige checksums fixados ou contratos locais/staged explícitos para cada PKGBUILD DINX;
- `scripts/check_dinx_feature_groups.sh` — valida o manifesto de grupos inspirado no Mocaccino contra o perfil Artix;
- `scripts/check_swayimg.sh`, `scripts/check_package_managers.sh`, `scripts/check_desktop_packages.sh`, `scripts/check_firewall_tools.sh`, `scripts/check_cyan_skillfish.sh` e `scripts/check_bc250_control_center.sh` — contratos de aplicativo fixado, gerenciamento de pacotes, scanner/firmware/Flatpak/editor de imagens, firewall, hardware e BC250 Control Center;
- `scripts/check_dinitui.sh` — contrato do pacote DinitUI, ações, limite de privilégios, perfis de serviços e integração Gaming direta sobre dinit;
- `scripts/check_dinxpanel.sh` — contrato do centro de controle DINXPanel, ponte fixa de GPU e instalador seguro de kernels;
- `scripts/check_gaming.sh` — launcher manual oculto, limite do grupo opcional, Vulkan base e exclusão do payload gaming da ISO;
- `scripts/check_alpha7_hardware_report.sh` e `scripts/check_dinx_hardware_evidence.sh` — o schema do relatório de hardware mantém o nome Alpha 7 por compatibilidade; os checks cobrem detecção BC250, limites manuais e evidência de release;
- `docs/pt-BR/alpha7-qualification.md` — matriz de evidências de hardware para três máquinas e limite de qualificação manual da release de sistema Alpha 12;
- `scripts/check_dinx_budget.sh` e `scripts/measure_dinx_session.sh` — tetos de payload/inicialização/binários nativos/janela de boot/ISO e observação de RSS/CPU em runtime;
- `scripts/gaming_p5_qualification.sh` — qualificação do retorno da sessão por fixture, limpeza do grupo de processos/restauração do perfil durante sinais e launch/exit real headless do Gamescope;
- `scripts/deetty_p2_qualification.sh` — matriz P2 determinística em ReleaseSafe para allocator/fairness, continuidade de PTY/sessão, ncurses e TUIs do sistema;
- `scripts/dintor_p3_qualification.sh` — matriz P3 determinística para core/índice/workers/estado/tarefas do Dintor, fixture de protocolo `clangd` real somente no builder, smoke GTK/X11 nativo claro/escuro e status/diff do Git;
- `scripts/smoke-iso.sh` — probe de boot em QEMU;
- `scripts/smoke-install.sh` — smoke de instalação persistente e TTY de recuperação em disco descartável;
- `scripts/check-installed-grub.sh` e `scripts/test_installed_grub.py` — validam as entradas Linux geradas no teste de instalação contra o kernel e UUID do disco alvo, rejeitam entradas do runner sem gerar ISO e cobrem o isolamento de `/run` do alvo;
- `scripts/dinitui_dinit_qualification.sh` — daemon Dinit temporário real, ciclo de vida do serviço e smoke GTK;
- `scripts/smoke_calamares_startup.sh` — smoke limitado de inicialização do Calamares contra a configuração enviada;
- `.github/workflows/p0-iso.yml` — build remoto em container Artix;
- `.github/workflows/release.yml` — publicação de pré-release por tag e montagem do pacote Windows para QEMU;
- `distro/packages/deetty/PKGBUILD` — pacote Zig nativo que instala Deetty e Dintor;
- `distro/iso/iso-profiles/dinx/root-overlay/etc/rediwm/dm.conf` — configuração versionada do rediwm-dm; ele apresenta o greeter embutido do RediWM no VT7, sem systemd nem UWSM;
- `distro/packages/dinitui/PKGBUILD` — frontend dinit nativo em Zig 0.17 com GTK4/libadwaita;
- `distro/packages/dinxpanel/PKGBUILD` — centro de controle inspirado no YaST, nativo em Zig 0.17 com GTK4/libadwaita;
- `distro/iso/iso-profiles/dinx/profile.yaml` — perfil de pacotes e serviços da fundação.
- `distro/iso/iso-profiles/dinx/feature-groups.json` — metadados dos grupos foundation, desktop, gaming, hardware e opcional; os grupos opcionais ficam fora da ISO base.

## Build remoto

O workflow separado `DINX contracts` executa checks de contrato/fixture e lint REUSE em todo pull request e push para `main`. Os workflows P0 e de contratos fazem checkout de `rufl/DEETTY` usando `DEETTY_SOURCE_READ_TOKEN` quando configurado e, caso contrário, `GITHUB_TOKEN`; o token precisa ter acesso ao repositório de fontes. O workflow de contratos pula somente os checks dependentes da fonte em PRs de forks externos que não podem receber secrets do repositório.

### Estado ao vivo e transferência de contexto

Resumos de conversa e o histórico deste documento são referências, não o estado atual do CI. Antes de informar o status de um PR/build ou iniciar/reiniciar o P0, consulte o GitHub:

```sh
gh pr view <number> --json state,mergedAt,mergeCommit,headRefOid,url
gh run list --workflow p0-iso.yml --branch main --limit 20 --json databaseId,status,conclusion,headSha,createdAt,url
gh run view <run-id> --json status,conclusion,headSha,event,url,updatedAt
```

Após um merge, reutilize um run de `main` disparado pelo push que esteja na fila/em execução para o mesmo workflow e commit; não dispare outro. O gatilho de push do P0 filtra caminhos; mudanças apenas em pacotes podem exigir um único `workflow_dispatch` explícito na `main` para qualificar o novo commit. Em caso de falha, inspecione os logs da etapa e os diagnósticos/capturas publicados antes de alterar código; corrija somente uma falha demonstrada por essas evidências.

Checkpoint do release com tag, 2026-12-28: a [Alpha 22 (`v0.1.0-alpha.22`)](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.22) foi reconstruída a partir de `d62120e1c462958ad4888892eb77e11014b558e4` no [workflow #52333371027](https://github.com/rufl/DINX/actions/runs/52333371027), com build, publicação e alias `alpha-latest` concluídos com sucesso. A [ISO direta publicada](https://github.com/rufl/DINX/releases/download/v0.1.0-alpha.22/dinx-0.1.0-alpha.22-x86_64.iso) tem 2.027.241.472 bytes (120.242.176 abaixo de 2 GiB); [arquivo SHA-512](https://github.com/rufl/DINX/releases/download/v0.1.0-alpha.22/dinx-0.1.0-alpha.22-x86_64.iso.sha512): `af81d180b3ae66b1baea21a121f93f350f019fced1eb54fad150441360b9c3bbffd8a74650ab548b7710cd11f24e76d20b80c9bad95c0b892fefbbcc481c47ba`. ISO e SHA-512 baixados passaram em `sha512sum -c`; metadados do build e `SHA256SUMS` também passaram. Repositório com chave de assinatura persistente, verificações de conteúdo/limites da ISO, boots QEMU VGA padrão/Virtio-VGA, instalação e recuperação BIOS/UEFI em discos descartáveis, SBOM e procedência passaram. O SBOM registra `pig 0.9.6-1` e `pragtical 3.16.0-1`, sem `pi`, `nodejs` ou `npm`. O alias direto `alpha-latest` tem o mesmo SHA-256 da ISO versionada e arquivo SHA-512 correspondente; assets antigos do alias foram removidos. Uso interativo dos aplicativos e boot direto no VirtualBox não foram verificados; o plugin Pragtical–PiG–Dintor não foi distribuído. Não presuma identidade byte a byte entre o artefato P0 de `a16860417343e14f49b05bbbf13ed74ce630a178` abaixo e esta reconstrução marcada.

Os checkpoints a seguir registram o estado conhecido em cada execução anterior; referências à ISO Alpha 21 como release publicado descrevem aquela data, não a versão atual.

Checkpoint, último estado consultado ao vivo em 2026-12-28: a [PR #164](https://github.com/rufl/DINX/pull/164) substituiu Pi pelo pacote nativo Go PiG 0.9.6 e removeu o Node.js explícito do ambiente de build na `main`, commit `a16860417343e14f49b05bbbf13ed74ce630a178`. O [P0 #52317338181](https://github.com/rufl/DINX/actions/runs/52317338181), disparado pelo push, passou. Seu [artefato](https://github.com/rufl/DINX/actions/runs/52317338181/artifacts/18064495883) foi baixado: `dinx-dinit-20261228-x86_64.iso` tem 2.027.237.376 bytes, 120.246.272 bytes abaixo de 2 GiB, com SHA-512 `3f0450102162cc76bd84fe86fed5dd5a368a7624e7cf52d949710ddc0a5d60f03d6939143f259832c91f4101bde5fd69dde4865c4837deff8ae9e65148fb20b0`. `sha512sum -c` e `scripts/check_build_metadata.sh` confirmaram digest, commit exato e entradas do repositório assinado. O workflow passou conteúdo/limites da ISO, boots QEMU VGA/Virtio-VGA, instalação e recuperação BIOS/UEFI em discos descartáveis, varredura de vulnerabilidades do filesystem, SBOM e atestação de procedência. O SBOM do rootfs inclui `pig 0.9.6-1`, sem `pi`, `nodejs` ou `npm`; a integração Pragtical–Pig–Dintor segue como plugin futuro, não incluído. O uso interativo do Pig e o VirtualBox não foram verificados. Este artefato qualificado da main não é um novo release com tag: a ISO Alpha 21 publicada ainda não inclui Pragtical nem Pig.

Checkpoint, último estado consultado ao vivo em 2026-12-28: a [PR #161](https://github.com/rufl/DINX/pull/161) adicionou o pacote nativo Pragtical 3.16.0 ao rootfs da `main` no commit `c2c019b9030c81007fecaf28a4527861ba3f9b45`. O [P0 #52300986364](https://github.com/rufl/DINX/actions/runs/52300986364), disparado pelo push, passou. Seu [artefato](https://github.com/rufl/DINX/actions/runs/52300986364/artifacts/18056305317) foi baixado: `dinx-dinit-20261228-x86_64.iso` tem 2.050.035.712 bytes, 97.447.936 bytes abaixo de 2 GiB, com SHA-512 `406545a5741effa3db14dc17f4068e7abeba12fda5c2a571619a441ef2831f35ff68cbd6d0abb680996869f7ba70d1bab84b6ef96f9b47421e28da8450df51e8`. `sha512sum -c` e `scripts/check_build_metadata.sh` confirmaram digest, commit exato e entradas do repositório assinado. O workflow passou conteúdo/limites (134/145 pacotes no rootfs), boots QEMU VGA/Virtio-VGA, instalação e recuperação BIOS/UEFI em discos descartáveis, varredura de vulnerabilidades do filesystem, SBOM e atestação de procedência. O build continha `rediwm-0.4.4-3`, já a versão mais recente publicada upstream; não foi preciso alterar o pin nem interromper o build. A renderização da GUI do Pragtical e o VirtualBox não foram verificados. Este artefato qualificado da main não é um novo release com tag: a ISO Alpha 21 publicada ainda não inclui Pragtical.

Checkpoint, último estado consultado ao vivo em 2026-12-28: a [PR #158](https://github.com/rufl/DINX/pull/158) adicionou pacotes nativos do HopToDesk 1.46.99, FormPortal 0.89.3 e Craft Launcher 0.21.3, além do Fastfetch 2.73.1 do Artix, ao rootfs da `main` em `e39b0cfd0544d4b68ab41edeb527be4529628b14`. O [P0 #52212864573](https://github.com/rufl/DINX/actions/runs/52212864573), disparado pelo push, passou. Seu [artefato](https://github.com/rufl/DINX/actions/runs/52212864573/artifacts/18017239612) foi baixado: `dinx-dinit-20261228-x86_64.iso` tem 2.045.747.200 bytes, 101.736.448 bytes abaixo de 2 GiB, com SHA-512 `d58e3cd6bab53fd3054563d7639c9112fa5eeb6f156f7680c219b094fb8b2a3484857b491d24bccda48ce7d698823efde138d3e56f55a5a7410ff0b6916ea534`. `sha512sum -c` e `scripts/check_build_metadata.sh` confirmaram digest, commit exato e entradas do repositório assinado. O workflow passou conteúdo/limites da ISO, boots QEMU VGA/Virtio-VGA, instalação e recuperação BIOS/UEFI em discos descartáveis, varredura de vulnerabilidades do filesystem, SBOM e atestação de procedência. A execução das GUIs e o VirtualBox não foram verificados. O [Alpha 21](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.21) foi recompilado neste commit pelo [run #52276579239](https://github.com/rufl/DINX/actions/runs/52276579239). A ISO publicada de 2.045.747.200 bytes, o SHA-512 correspondente `affaca1b38c1fc395e26dfebbdb0cbbbd76fd8e2d056efd6542d9dc351c51fbd6c34ce5b3c3a5371c3a8c67f14e282abbbdadd713ddfe538d95adbdd096074e7`, os pacotes assinados com chave de produção, os metadados do launcher Windows e o alias `alpha-latest` substituem os downloads anteriores do release apenas com wallpapers. O checksum da ISO publicada difere do artefato P0 da main acima, apesar do tamanho idêntico.

Checkpoint, último estado consultado ao vivo em 2026-12-28: a PR #156 instalou dez wallpapers DINX de 1920×1080 e removeu o padrão upstream do RediWM na `main`, commit `220725c462a5807422093b4f854b21e50cf989d6`. O [P0 #52197227300](https://github.com/rufl/DINX/actions/runs/52197227300), disparado pelo push, passou. Seu [artefato](https://github.com/rufl/DINX/actions/runs/52197227300/artifacts/18012984509) foi baixado: `dinx-dinit-20261228-x86_64.iso` tem 1.981.083.648 bytes, 166.400.000 bytes abaixo do limite de 2 GiB por arquivo de release do GitHub, com SHA-512 `525302ba2e1117f5174b1b549907f83c5bf00e8de50c9a28630ad05fd791ef815e07e99c441ccb861e4dce35fc22a222b13787312db13fd50ff85940e8652474`. `sha512sum -c` e `scripts/check_build_metadata.sh` confirmaram digest, commit, snapshot do repositório e metadados. O check de conteúdo encontrou wallpapers e configuração padrão no rootfs herdado pela imagem live e usado na instalação; as capturas QEMU VGA/Virtio-VGA da sessão live mostram `wallp1.jpg`. Passaram limites (129/145 pacotes no rootfs; 1.981.083.648/2.600.000.000 bytes), transações pacman assinadas, instalações descartáveis BIOS/UEFI, SBOM e atestação. A renderização do wallpaper após login no sistema instalado, VirtualBox e hardware físico não foram verificados. Este artefato da main não atualiza o release Alpha 20 publicado; o P0 usa chave CI efêmera.

Checkpoint histórico, consultado em 2026-12-27: a PR #154 atualizou 7zip 26.06, Greycard 0.15.0, Patchy 1.62, Pi 1.12.0, ibis Office 0.8.14 e OxyBrush 6.0.0 na `main` em `f9d8d39d9dc88ea8a642e7017accbae67388f523`. Os caminhos apenas de pacotes não dispararam o P0; o [P0 #52178514301](https://github.com/rufl/DINX/actions/runs/52178514301), iniciado explicitamente, passou. Seu [artefato](https://github.com/rufl/DINX/actions/runs/52178514301/artifacts/18004958807) foi baixado: `dinx-dinit-20261227-x86_64.iso` tem 1.977.909.248 bytes e SHA-512 `8139c1ea774a55b1ec81a1fb41ca7a6524ffbfe44c7c505ca009691a3ceacc381a40d733d7e79b7f11d3f106fb655f552179f5d8dffbd280a6026c9f3cb3a004`. `sha512sum -c` e `scripts/check_build_metadata.sh` confirmaram digest, commit, snapshot do repositório e metadados. Passaram conteúdo e limites da ISO (129/145 pacotes no rootfs; 1.977.909.248/2.600.000.000 bytes), boots QEMU VGA/Virtio-VGA, transações pacman assinadas, instalações descartáveis BIOS/UEFI, SBOM e atestação. Esta é uma qualificação da main, não uma atualização do release Alpha 20 publicado nem uma prova em VirtualBox/hardware físico. O P0 usa chave CI efêmera.

Checkpoint histórico, consultado em 2026-12-27: a PR #152 entrou na main pelo commit `02442e59c85ca4011432017603dba9f0b3f7283f` após merge administrativo autorizado pelo responsável. O [P0 #52151562358](https://github.com/rufl/DINX/actions/runs/52151562358), disparado pelo push, passou. Seu [artefato](https://github.com/rufl/DINX/actions/runs/52151562358/artifacts/17995310559) foi baixado: `dinx-dinit-20261227-x86_64.iso` tem 1.960.022.016 bytes e SHA-512 `17348e1ddbf4a938a9d8b743bb7489874ca153a0f5f35233ad03f2edc38d288bde9a5c60075da13fe8833d9309af912cd6974f85ffba272bfd76ce49f7d421ed`. `sha512sum -c` e `scripts/check_build_metadata.sh` confirmaram digest, commit, snapshot do repositório e metadados. Passaram conteúdo, limites, boots QEMU VGA/Virtio-VGA, transações pacman assinadas, instalações descartáveis BIOS/UEFI, SBOM e atestação. OBS Studio e WaveEdit não estão presentes; Tinycorder está instalado. O P0 usa chave CI efêmera; o [release Alpha 20 #52158462681](https://github.com/rufl/DINX/actions/runs/52158462681), recompilado separadamente, passou com assinatura persistente. QEMU não comprova VirtualBox nem hardware físico.

Checkpoint histórico, consultado em 2026-12-27: a PR #149 entrou na main pelo commit `71f53d0ce940d155008325f8f68e4e4aa8512fe7`. O P0 [run #52138916320](https://github.com/rufl/DINX/actions/runs/52138916320), disparado pelo push, **passou**. Seu [artefato](https://github.com/rufl/DINX/actions/runs/52138916320/artifacts/17991070219) foi baixado e inspecionado: `dinx-dinit-20261227-x86_64.iso` tem 2.094.006.272 bytes e SHA-512 `04fd35beff6464956fa335e56aed01542cd539a30070c31a61f77595d09822d5d3cd6dd8c94450af8ec3b0b3c3c4d094e8f9ef872e13cf91caabc274451dc2b5`. `sha512sum -c` e `scripts/check_build_metadata.sh` verificaram o digest, o tamanho, o commit e os metadados. Passaram os checks de conteúdo, registros de boot e limites da ISO (130/145 pacotes no rootfs; 2.094.006.272/2.600.000.000 bytes), o boot no QEMU com VGA padrão e Virtio-VGA e os testes de instalação descartável BIOS/UEFI. O repositório de pacotes contém `rediwm-0.4.4-2`. Isso valida o artefato P0 da main, mas não uma release por tag, o boot direto no VirtualBox, hardware físico nem uma instalação pela GUI do Calamares.

Um artefato P0 só está verificado após um P0 bem-sucedido, o download do artefato desse mesmo run, a verificação do checksum/metadados e a revisão das evidências de qualificação. Um release com tag reconstrói sua própria ISO: verifique o download publicado e seus metadados/checksum, sem presumir identidade byte a byte com o P0. Informe quais gates foram executados; sucesso no QEMU não comprova funcionamento no VirtualBox.

O workflow `P0 ISO foundation` é executado manualmente ou quando arquivos do perfil/build mudam. Ele:

1. faz checkout da DINX;
2. lê o commit fixado em `distro/packages/deetty/source.env`, faz checkout de `rufl/DEETTY`, gera o archive ignorado pelo Git para Deetty/Dintor e verifica o SHA-256 fixado;
3. instala QEMU, ferramentas de inspeção da ISO e os dados OCR de inglês do Tesseract no runner Ubuntu;
4. executa Artix em um container privilegiado;
5. instala `artools`, `iso-profiles`, Rust, gettext, go-md2man, Zig 0.17.0, `clang`/`clangd` somente no builder, Xvfb e VTE 2.91 (`vte3`) para os smokes headless do Deetty. O Blender mantém o Cycles, mas desativa sua integração opcional Open Shading Language para que `openshadinglanguage`, `clang`, `clang-libs` e `llvm` não se tornem dependências de runtime da ISO. O aplicativo Ghostty completo é instalado temporariamente somente no builder como fonte de extração do `ghostty-vt-runtime`; esse pacote contém a biblioteca VT, headers e licença. Depois, o aplicativo completo é removido antes de montar a ISO. O RediWM é compilado a partir do seu arquivo fonte fixado com o `wlroots 0.20` do sistema; o gatilho do P0 inclui `distro/packages/rediwm/**`, executa o contrato do RediWM antes da montagem e verifica que o repositório gerado contém a versão fixada do RediWM.
O archive exato do Zig 0.16.0 verificado pelo workflow é usado para os pacotes que o exigem (qhostty); os demais pacotes Zig nativos da DINX continuam no toolchain Zig 0.17.0 verificado.
6. compila os pacotes DINX fixados, incluindo paru, Octopi e `pacman-contrib`, além do BC250 Control Center v1.21.1 e do governor Cyan Skillfish; os pacotes específicos de hardware têm `iso:false` e ficam fora dos dois rootfs genéricos. Compila e instala Deetty/Dintor com o runtime somente VT antes da DINXPanel e do pacote RediWM compilado da fonte; depois compila o Octopi a partir do release upstream Qt6 fixado. Todos os caminhos DINX de execução de terminal usam Deetty quando o pacote está habilitado. O build do pacote Deetty executa os marcadores de smoke PTY/VT/sessão fixados, a qualificação com contabilização do allocator, compatibilidade de protocolo/Unicode, `scripts/deetty_p2_qualification.sh` e `scripts/dintor_p3_qualification.sh` em ReleaseSafe. A matriz P3 comprova o caminho nativo do editor nos dois esquemas empacotados, uma resposta real de símbolo do `clangd` somente no builder e marcadores limitados de status/diff do Git. Usa tmux real com shim determinístico de Zellij, Nano/Less/Dialog reais, top/watch/whiptail/fzf/SQLite, o monitor TUI somente do builder que `scripts/iso-builder/packages.txt` fornece para essa qualificação e que nunca entra na ISO, Bash/man/SFTP local e a qualificação de projeto/editor do Dintor.
O patch de identidade atualiza os smokes upstream de tarefas e LSP do `clangd` para executar o binário renomeado `zig-out/bin/dintor`; o contrato de integração verifica que nenhum dos dois smokes usa o caminho antigo do executável `nocted`.
7. executa o probe de pré-requisitos do host;
8. constrói a ISO com `buildiso`;
9. valida os payloads SquashFS do root e da sessão live, incluindo a regra tmpfiles dos logs Dinit no rootfs e as substituições de remontagem da raiz exclusivas do livefs;
10. gera o checksum SHA-512;
11. executa `scripts/qualify-iso.sh`: verifica metadados, checksum, payload e limites; inicializa/captura VGA padrão e Virtio-VGA no QEMU; depois simula instalações BIOS/UEFI usando o mesmo rootfs, verifica pacotes e serviços Dinit instalados e usa OCR no TTY 2 de recuperação. Essas simulações não executam a GUI nem os módulos de particionamento do Calamares de ponta a ponta;
12. cria atestações de artefato GitHub para a ISO e o checksum;
13. publica ISO, checksum, logs QEMU e capturas PPM como artefato temporário do workflow.

O builder Artix é uma imagem separada baseada no digest Artix fixado. `scripts/iso-builder/packages.txt` define as dependências; no CI, Buildx persiste as camadas com cache GitHub Actions, e a data UTC diária força a atualização periódica dos pacotes. O build local reutiliza as camadas Docker. O wrapper verifica labels, digest e identidade da imagem antes do container privilegiado.

Os logs incluem preparação de fontes, contratos, pré-requisitos do host, imagem do builder, cada pacote (cache hit/miss), repositório, montagem e qualificação pós-build. Localmente, ficam em `dist/local-iso-<UTC>-<pid>/dinx-build.log`; no P0, `dist/dinx-build.log` é publicado nos diagnósticos. Os caches GitHub Actions são separados em artifacts DINX assinados, fontes/Cargo/Zig de build e toolchains Zig baixados/extraídos. A chave externa usa o digest de arquivos rastreados; snapshots recebem chave por execução somente quando o marcador da categoria indica mudança, evitando republicar toolchains ao alterar apenas fontes de compilação. Os hits de pacotes são revalidados e assinados com a chave efêmera atual. Os três pacotes opcionais de hardware são compilados em paralelo à montagem e entram no banco assinado final. O primeiro build é frio; nenhuma redução de tempo foi medida ainda.

O repositório pacman temporário é assinado dentro do builder com uma chave CI efêmera. O workflow registra o snapshot do conteúdo dos pacotes, os checksums do banco/chave do repositório e o fingerprint da assinatura em `build-metadata.txt`, depois verifica todas as assinaturas e os caminhos duplicados dos archives antes de o `buildiso` consumir o repositório. Isso qualifica o contrato do build; não é a chave do repositório de produção nem um canal de atualização do sistema instalado.
Apenas a configuração pacman temporária do `buildiso` Artix define `DownloadUser = root`: o downloader `alpm` do pacman 7 não consegue gravar no diretório de staging do banco sync pertencente a root em uma nova rootfs basestrap. Isso não altera a configuração pacman do host nem a imagem instalada.
As instalações locais com `pacman -U` tentam até três vezes e atualizam os bancos do repositório entre as tentativas; instalações de repositório tentam novamente após uma sincronização completa do builder com `pacman -Syu`, impedindo atualização parcial das dependências da rolling release. Uma falha na atualização ou sincronização encerra a transação. `makepkg --clean` é omitido somente para DinitUI, DINXPanel, dinx-dock e dinx-first-run, pois essas receitas compilam a partir de árvores `src/` versionadas. `scripts/smoke_pacman_local_install.sh` cobre sucesso inicial, recuperação, falha após as tentativas e falha na atualização/sincronização.
O builder agora valida o ambiente da imagem fixada antes do `docker run` e novamente dentro do container, portanto a geração dos metadados não prossegue com a identidade da imagem ausente.
A verificação de pacotes do builder aceita pacotes instalados e expande grupos sync do pacman, como `artools`, para validar cada membro; `pacman -Q` não consulta nomes de grupos.
O wrapper de compactação impõe xz com BCJ x86 e os maiores blocos/dicionários SquashFS suportados pela ferramenta (1 MiB cada), excluindo fontes do kernel, caches pacman e logs do build. O `mksquashfs` não expõe uma opção de nível de compressão XZ, então seu padrão permanece. O workflow registra o schema de compactação e o checksum do wrapper em `build-metadata.txt`; `check_build_metadata.sh` os vincula ao wrapper versionado. As ferramentas SquashFS exclusivas do build ficam no builder e não são copiadas para o payload de runtime.
Como o `buildiso` do Artix pode chamar `/usr/bin/mksquashfs` diretamente, o workflow privilegiado preserva o binário real, instala o wrapper DINX nesse caminho absoluto, exporta o caminho do binário real e rejeita recursão para o próprio wrapper. Depois da montagem, `check-iso-content.sh` lê os superblocos das duas imagens SquashFS e verifica xz com blocos de 1 MiB, em vez de confiar apenas na intenção dos argumentos.

O smoke de instalação verifica no disco o banco pacman e os pacotes centrais, confirma que o ZLS opcional está ausente da imagem instalada, verifica as bibliotecas de DinitUI/DINXPanel/Seafoam e a ausência de WIZP/CUPS antes do boot. Depois verifica a saída real de boot de NetworkManager, elogind e `local.target` e usa OCR para confirmar o prompt de login no TTY de recuperação; não usa marcador sintético de primeiro boot nem afirma qualificação end-to-end do Calamares.

DinitUI, DINXPanel, dinx-dock e dinx-first-run usam Zig 0.17.0 com `-Dcpu=baseline` no target nativo x86_64 Linux para que os pacotes do cache compartilhado permaneçam compatíveis entre CPUs dos runners. DinitUI é compilado de `distro/packages/dinitui` contra GTK4/libadwaita; a DINXPanel é compilada de `distro/packages/dinxpanel`; ambos entram no repositório pacman temporário e são instalados pelo perfil DINX. Seus contratos validam a CPU genérica junto aos backends e à integração dos apps antes do build do container.
O relatório de upgrades da DINXPanel usa o caminho somente-leitura `checkupdates` mais `paru -Qu` e, opcionalmente, `fwupdmgr refresh`/`get-updates`; o painel também oferece o atalho de lançamento PaintFE e abre o Octopi para mudanças interativas de pacotes, e aplicar upgrades continua sendo uma ação explícita do Octopi ou do terminal.
`scripts/dinitui_dinit_qualification.sh` inicia um daemon Dinit de usuário temporário real, valida `list`/`status`/`stop` e executa o smoke GTK do DinitUI de produção contra esse socket. Exige binários Dinit e `xvfb-run`; fica separado de propósito do gate do container privilegiado da ISO. O pacote DinitUI e seu contrato direto de estado de perfis são verificados sem plugin de shell ou configuração privada de shell.
O perfil de serviços gaming preserva por padrão Bluetooth/controles e os serviços de firewall/política de processos; não troca segurança por ganho de benchmark não medido. O launcher standalone oculto `dinx-gaming` usa o backend DRM nativo do Gamescope. Gamescope, Steam, regras de dispositivos Steam, GameMode, MangoHud e bibliotecas de 32 bits pertencem ao grupo opcional `gaming` e ficam fora de rootfs/livefs; RADV e ferramentas Vulkan de 64 bits continuam na base. O usuário pode optar por instalar após a instalação do sistema usando a configuração Artix `[lib32]` em `docs/pt-BR/install.md`. O P0 instala Gamescope somente dentro do builder para qualificação headless; não habilita `[lib32]` nem adiciona repositórios Arch, e o launcher verifica Gamescope/Steam antes de alterar perfis. A DINXPanel é dona das ações visíveis de GPU e delega ao DinitUI a detecção fixa por `lspci -nnk` e planos por fabricante; seu instalador oferece somente `linux`, `linux-lts`, `linux-zen` e `linux-hardened` com headers correspondentes, nunca remove pacotes, protege o kernel em execução e exige reinicialização. `scripts/check_gaming.sh` roda antes do build do container e `scripts/gaming_p5_qualification.sh` continua sendo o gate local/runtime; seu fixture não autentica Steam nem declara jogo comercial, hardware de controle/áudio, saída DRM ou suspend/resume.
O smoke GTK isolado do Dintor renderiza os fallbacks de ícone para PNG com `rsvg-convert` e usa um tema `DintorSmoke` autossuficiente com apenas o fallback padrão `hicolor`: o GTK3 não precisa dos assets SVG herdados do Adwaita do container, de loaders XPM legados nem da configuração externa de loaders do tema. O container Artix instala explicitamente Glycin, bubblewrap e `shared-mime-info`, reconstrói o banco MIME e atualiza o cache do GdkPixbuf antes do build do pacote. A qualificação de build do Deetty desativa apenas o sandbox aninhado do Glycin porque já executa dentro do container privilegiado; o runtime empacotado mantém a dependência de bubblewrap e não herda essa configuração. Assim, o fixture não transforma essa diferença de empacotamento em uma falha falsa do release.

### Qualificação local P4/P5

Os gates locais passam o contrato do pacote DinitUI, um daemon Dinit de usuário temporário real com smoke GTK e o fixture da sessão gaming com lançamento/saída headless do Gamescope. O workflow marcado [41197618617](https://github.com/rufl/DINX/actions/runs/41197618617) publicou a Alpha 12 após passarem os contratos de pacote/perfil, build Artix, captura gráfica QEMU com VGA padrão, transações Calamares BIOS/UEFI/Btrfs, smokes de instalação/recuperação em discos BIOS/UEFI descartáveis, vínculo de metadados, atestação e publicação. Essa execução não exercitou VMware-SVGA nem VirtualBox VMSVGA. O qualificador compartilhado atual testa VGA padrão e Virtio-VGA; no QEMU 11.1.2/KVM, `vmware-svga` trava no udev inicial quando `vmwgfx` carrega e não representa evidência de VirtualBox. O boot direto no VBox continua sem qualificação. Os limites P5 de DRM real, Steam/jogos autenticados, controle/áudio e hardware físico continuam abertos.

A verificação de payload da Alpha 9 historicamente confirmou Gamescope, Steam e pacotes gráficos de 32 bits naquele artefato publicado; essas afirmações de presença não descrevem o novo perfil base. Os checks P0 atuais exigem o launcher/entrada gaming ocultos e rejeitam binários e metadata dos pacotes opcionais nas imagens rootfs e livefs. O contrato de armazenamento continua exigindo o serviço dinit do Pori em `/etc/dinit.d`, `ntfs3` para leitura/escrita live, `ntfs-3g` pós-instalação opcional, 7zip e GParted, enquanto rejeita Thunar, GVFS, Tumbler e KDE Partition Manager. Também confirma o agente PolicyKit independente e rejeita metadata/runtime do init systemd mantendo dinit.
A verificação de payload prova o binário e a entrada desktop do LibreWolf, além dos handlers padrão HTML/XHTML/HTTP/HTTPS, com o Firefox desativado no roster da DINX; as atualizações do navegador chegam pelas fontes de pacote revisadas do Artix.
O mesmo contrato comprova o payload desktop expandido: btop/nvtop/inxi, diagnóstico PCI/USB, Git/curl/less/jq/rsync, PaintFE para edição de imagem raster, EuroOffice para documentos, planilhas, apresentações e PDFs, Audionaut para edição e gravação de áudio multifaixa, Blender para criação 3D, QTFM como gerenciador de arquivos, Amberol, Cine, Kdenlive, Sessions e Video Trimmer como pacotes normais, Octopi e Atlas como gerenciadores gráficos de pacotes pacman/AUR, `pacman-contrib` pelo `checkupdates`, 7zip, pwvucontrol, BlueZ/Blueman/UPower, `nm-connection-editor`, `wl-clipboard`, `fwupdmgr`, o runtime Flatpak vazio e o Pixelorama. Exige o release oficial Linux x86_64 do Pixelorama com SHA-256 fixado, wrapper executável, launcher visível, ícone, licença MIT e registro MIME `.pxo`; o binário upstream não é modificado nem stripped. Também exige os AppImages fixados por checksum de PaintFE e Patchy reempacotados como árvores `/opt/<pkg>/` pré-extraídas cujos launchers `/usr/bin/<pkg>` executam `AppRun` (sem FUSE, sem extração em tmpfs por inicialização), cada um com launcher visível em `/usr/share/applications/<pkg>.desktop`, o AppImage fixado por checksum do Audionaut enviado como um único `/opt/audionaut/Audionaut.AppImage` cujo wrapper `/usr/bin/audionaut` o executa com `--appimage-extract-and-run` em vez de uma árvore pré-extraída, e o release lean do EuroOffice (metadata pacman, `opt/eurooffice/DesktopEditors`, `usr/bin/eurooffice`, entrada desktop). A mesma verificação de payload exige os textos de licença upstream de cada pacote (`LICENSE.md` no PaintFE e no Audionaut) e o ícone hicolor 256x256 do PaintFE. O EuroOffice é o handler padrão de `application/pdf` e OOXML. A ISO não carrega mais o payload aposentado de navegador, escritório, editor de imagem raster, estação de áudio e atualizador (OnlyOffice/Zrythm/Impasto/Floorp/Topgrade/ArtCraft): as entradas MIME rejeitam os launchers removidos e a verificação de conteúdo rejeita o metadata pacman desses pacotes nas duas imagens genéricas. Também rejeita binários, launchers e metadata do KolourPaint; e rejeita metadata de breeze-icons, Zathura, seu backend MuPDF e libmupdf no rootfs e livefs. A verificação de conteúdo também valida a sessão RediWM atual, os handlers MIME, o payload dos gerenciadores de pacotes e as exclusões dos aplicativos aposentados em rootfs e livefs.

O contrato de display não distribui nenhum daemon externo de display: a configuração de saída vive no próprio RediWM. O pacote oficial ZLS 0.16.0 com fonte fixada é compilado no repositório assinado, mas omitido da ISO base. Os pacotes Zig nativos da DINX são compilados com Zig 0.17.0; o pacote ZLS carrega apenas a árvore `lib/std` correspondente e seu shim somente de metadados, e o builder testa completion/navegação reais antes de publicar o pacote opcional.
O contrato da sessão compila o RediWM do archive upstream v0.4.1 fixado, verifica que `RediWM (DINX)` é a única entrada de sessão selecionável e prova o ciclo de vida direto sobre dinit: o `dinx-rediwm-session` detecta o perfil gráfico, aplica a política de renderização, seleciona o backend de seat e executa o RediWM, cujo helper de sessão pronta inicia o agente PolicyKit e o assistente de primeira execução no display pronto. O daemon opcional BC-250 inicia somente quando o usuário instala separadamente o pacote assinado após detectar PCI `1002:13fe`; esses pacotes não fazem parte da ISO genérica. A receita remove o payload upstream de `uwsm` e unidades systemd. Nenhum servidor, driver ou payload Plasma X11 legado de Xorg/XLibre é aceito na ISO runtime; XWayland e Xvfb exclusivo do builder continuam disponíveis.
O contrato de gerenciamento também prova `topgrade`, `paru` e Atlas. Topgrade usa um binário de release upstream fixado com a configuração pacman do Artix da DINX; paru é compilado a partir do release fonte fixado contra o ALPM do Artix; o Atlas delega para a configuração `pacman` do Artix. A receita do Atlas fica fixada em um release upstream imutável com checksum verificado; nenhuma branch móvel é usada. Os metadados não contêm dependência ou unidade `systemd`, nenhum repositório Arch é adicionado e toda receita AUR continua sujeita à revisão explícita do usuário. Eles continuam sendo executados pelo usuário; a ISO não executa upgrades automaticamente.

A receita do Paru mantém o Paru upstream 2.1.0 e fixa os crates Rust `openssl` 0.10.78 e `openssl-sys` 0.9.118, compatíveis com o OpenSSL 4.1 do builder Artix.
O contrato de hardware confirma que o firmware AMDGPU genérico, Mesa RADV e diagnósticos Vulkan continuam na ISO base. O governor Cyan Skillfish e o BC250 Control Center permanecem pacotes fixados e compiláveis no repositório DINX assinado, mas o grupo `hardware` usa `iso:false` e a verificação de conteúdo rejeita seus binários, serviços e metadata pacman nas duas imagens genéricas. Instale-os somente após confirmar o PCI `1002:13fe`; o comportamento em runtime continua sendo uma qualificação em hardware físico.
O contrato da ISO verifica Firewalld e firewall-config; o serviço Dinit do Firewalld inicia nos root filesystems live/instalado. A verificação de conteúdo rejeita Portmaster, suas dependências exclusivas, Gufw e UFW nas duas imagens genéricas.

A qualificação QEMU captura a sessão gráfica em VGA padrão e Virtio-VGA. No modo de sessão, o `scripts/check_dinx_qemu_session.sh` exige um marcador RediWM ou DINX de desktop e rejeita texto de greeter, seletores de usuário e prompts de login, consoles TTY, campos de senha/entrada, texto de falha, falhas visíveis do Dinit e qualquer barra de título terminando em `- Wayland` que não cite `rediwm`; o modo first-run lê o atalho `Install DINX` pertencente ao pacote na área de trabalho live. A checagem de desktop confirma o início da sessão; ela não prova a renderização de todos os aplicativos, boot no VirtualBox, rede, áudio ou saúde prolongada dos serviços.

Releases por tag reutilizam o mesmo artefato de build por meio de `.github/workflows/release.yml`. O job de release publica a ISO ou partes ordenadas abaixo de 2 GiB, o SHA-512 completo, as evidências do QEMU Linux e um pacote launcher Windows pequeno. O launcher baixa a URL HTTPS fixada nos metadados e, quando necessário, cada parte ordenada, verifica as partes e o SHA-512 completo e então executa `scripts/smoke-iso.ps1` com QEMU no Windows. Os metadados ZTASH apontam para o receptor registrado `ddjarin` sem embutir credenciais.

O pacote `dinx-live-autologin`, exclusivo do livefs, substitui `root-ro` e `early-root-rw.target` por no-ops para o overlay já gravável. Seu serviço de preparação define `dinxlive`, provisiona `/run/dinx-session`, concede à conta descartável `dinx` acesso ao `seatd` live e espera seu socket por até cinco segundos. A configuração live do `rediwm-dm` faz autologin de `dinx` diretamente na sessão RediWM; nenhum display manager externo participa do caminho live. O Calamares instala `rootfs.img`, portanto o sistema instalado mantém o serviço `rediwm-dm` de login manual com o greeter embutido do RediWM.
O `login.target` live do Artix ainda inicia agetty/autologin no tty1. O compositor live direto obtém seu VT pelo seatd em vez de disputar o tty1 ou depender da ativação de sessão do elogind.

A sessão live RediWM usa o perfil gráfico verificado e o daemon BC-250 opcional somente quando seu pacote assinado separado está instalado. QEMU `virtio_gpu` mantém o caminho GLES2 com efeitos reduzidos; sistemas sem render node acessível usam o fallback seguro. A validação direta no VirtualBox continua separada.

O perfil controla o contrato visual DINX em `/usr/share/dinx/theme/DINX.json`. `scripts/check_dinx_theme.sh` valida a paleta estática, o estado de primeira execução e as bridges GTK/Qt; `scripts/check-iso-content.sh` verifica esses arquivos e o payload RediWM/QTFM dentro do SquashFS do root.

Para capturas gráficas locais, instale QEMU, `socat`, `tesseract-ocr` e `tesseract-ocr-eng`; então defina `DINX_QEMU_BOOT_KEYS=down,down,ret`, `DINX_QEMU_SCREENSHOT` e, opcionalmente, `DINX_QEMU_SCREENSHOT_DELAY` antes de executar `scripts/smoke-iso.sh`. `DINX_QEMU_PLYMOUTH_SCREENSHOT` faz novas capturas por até `DINX_QEMU_PLYMOUTH_WAIT_SECONDS` (padrão 30); o OCR rejeita o menu GRUB antes de verificar os pixels centralizados do logo DINX. As esperas configuradas devem caber em `DINX_QEMU_TIMEOUT`; a qualificação usa uma janela QEMU de 120 segundos, captura o menu padrão temporizado e então pressiona `ret` para tornar determinístico o boot da entrada padrão.
Sem `DINX_QEMU_SCREENSHOT`, o smoke salva o quadro verificado ao lado do log QEMU como `<iso>.qemu.log.session.ppm`. `DINX_QEMU_OCR_LANG` seleciona outro modelo de idioma Tesseract instalado, se necessário.
Defina `DINX_QEMU_PLYMOUTH_SCREENSHOT` para validar e capturar o logo durante o boot; `DINX_QEMU_PLYMOUTH_WAIT_SECONDS` limita a espera após a captura do GRUB/teclas. A qualificação completa grava `dinx-plymouth-screen.ppm` e `dinx-virtio-vga-plymouth-screen.ppm` ao lado da ISO e verifica se o initramfs contém o tema DINX.

Para solicitar virgl no host em um smoke gráfico local com QEMU, o QEMU do host precisa ter suporte a GTK/OpenGL e virgl:

```sh
DINX_QEMU_DISPLAY=gtk,gl=on \
DINX_QEMU_VIDEO_DEVICE=virtio-vga-gl \
scripts/smoke-iso.sh /caminho/para/dinx.iso
```

Os drivers `vmwgfx`/`vboxvideo` do VirtualBox selecionam o perfil `cpu`: o RediWM usa GLES2 por software e Cairo por padrão no GTK4. O smoke Virtio-VGA do QEMU verifica outro caminho gráfico. O boot e a abertura dos aplicativos no VirtualBox ainda precisam ser testados diretamente com a ISO reconstruída.

A qualificação completa captura `dinx-boot-screen.ppm` três segundos após abrir o QEMU e, durante o boot automático, espera pelo logo Plymouth centralizado antes de gravar `dinx-plymouth-screen.ppm` (e a captura equivalente em Virtio-VGA). O validador rejeita OCR do menu GRUB e logos na posição de canto do GRUB. As capturas gráfica e pós-sessão continuam sendo evidências separadas do desktop.

O GRUB usa cores DINX de superfície, primeiro plano e seleção; o tema ativo exibe o novo símbolo DINX em gradiente no lugar do logo upstream, preserva ícones e fontes do pacote e desativa texturas opacas do menu. Assim, as telas de boot evitam referências visuais à marca Artix sem renomear o caminho interno exigido pelo pacote.

Na ISO baixada do Devario, o menu GRUB também é textual; o logo gráfico aparece após o handoff do kernel via Plymouth. A DINX mantém suas duas opções de boot live e o timeout visível de seis segundos, depois usa o Plymouth do Artix com o mesmo símbolo do GRUB. As opções do kernel incluem `quiet splash`, o hook mkinitcpio adiciona Plymouth após `udev` e um serviço Dinit encerra o splash ao atingir o limite do rediwm-dm—autologin live na imagem live, o greeter embutido do RediWM nos sistemas instalados. Nenhuma integração systemd/UWSM é adicionada.

O perfil também incorpora um caminho experimental offline do Calamares com branding DINX e módulos de serviço dinit; o Pori é a única interface gráfica de armazenamento e o QTFM é o gerenciador de arquivos padrão. A verificação de conteúdo confirma a configuração do instalador, os defaults estáticos de tema/paleta DINX, a superfície de login do greeter embutido do RediWM, a sessão RediWM e os payloads de recuperação. `scripts/smoke-install.sh` agora monta `rootfs.img` somente para leitura e o copia com as mesmas opções rsync do `unpackfs` do Calamares, depois testa boot e recuperação BIOS/UEFI em discos descartáveis de 16 GiB. Continua sendo um smoke de contrato do CI, não uma instalação end-to-end no VirtualBox.
O contrato de particionamento do Calamares é verificado antes do build do container: ESP recomendada de 1 GiB/mínima de 64 MiB, EFI FAT32 e root ext4/btrfs, particionamento manual explícito, LVM desabilitado, exceções de montagens live, remoção de pacotes offline, suporte de leitura/escrita pelo `ntfs3` do kernel, `ntfs-3g` opcional pós-instalação, suporte a `os-prober` e um plano Btrfs explícito de nível superior que não recria `@`/`@home` existentes. `scripts/smoke_calamares_partitioning.sh` faz round-trip das tabelas BIOS e UEFI, filesystems e fstab em discos descartáveis e reabre um volume Btrfs com subvolumes existentes. `scripts/smoke_calamares_windows.sh` preserva uma ESP FAT32/caminho Microsoft e partição NTFS de Windows existentes enquanto conclui transações DINX de root/GRUB em layouts side-by-side e manuais. São smokes transacionais dos layouts suportados, não uma alegação de que todos os caminhos de filesystem, criptografia, RAID, BitLocker, hibernação, firmware Windows ou firmware físico do Calamares estejam livres de bugs.

Para uma segunda captura diagnóstica após o boot, defina `DINX_QEMU_POST_SCREENSHOT` e, opcionalmente, `DINX_QEMU_POST_SCREENSHOT_DELAY`. Deixe `DINX_QEMU_POST_KEYS` sem definir no caminho normal de autologin. Um quadro posterior prova apenas que o QEMU renderizou outro ponto da sessão.


## Última execução de release publicada

A execução marcada [41197618617](https://github.com/rufl/DINX/actions/runs/41197618617) para `v0.1.0-alpha.12`, no commit `56a814575e33bfae6215993972784f11b7dae215`, concluiu com sucesso todas as etapas do workflow:

- contratos de pacote/perfil e first-party, incluindo apps nativos e procedência dos pacotes, passaram antes do build Artix;
- builds dos pacotes e `buildiso` compacto concluíram; conteúdo/tamanho da ISO e vínculo dos metadados/digest passaram;
- as transações de particionamento Calamares e o boot/captura gráfica no QEMU com dispositivo VGA padrão passaram; essa execução não exercitou VMware-SVGA nem VirtualBox VMSVGA;
- smokes de instalação persistente, primeiro boot e TTY de recuperação passaram em discos BIOS e UEFI descartáveis;
- repositório DINX assinado, preflight do release, SHA-512, atestação de procedência GitHub e publicação passaram;
- a ISO direta publicada tem 1.836.830.720 bytes e SHA-512 `ac1dbd237e484f8d61aab5438185218b13d9e23824ce671440ff67ed275ce7073b90dbcc14bc8d8f7008b2422d66e2756f1b3a88a0d5c21d8c7bbc67c9d60bf9`; snapshot do repositório assinado `37dfe99d5e4003e217e786ef82c8ea29562693db2d44b996a9624a68f31c490d`.

Isso encerra o caminho P4 DinitUI e de instalação/recuperação descartáveis para o gate do alpha de sistema. Não prova uso autenticado de Steam/jogo, saída gaming DRM real, hardware de controle/áudio, instalação física, firmware, atualização, rollback do filesystem, redimensionamento de Windows com BitLocker/hibernação nem saúde de hardware por longo prazo.

## Validação P0 histórica da main após a Alpha 10

A execução [40894570770](https://github.com/rufl/DINX/actions/runs/40894570770), no commit da main `bf773500965c843e014e3bc3ef8fea685e14b91b`, passou pelo workflow P0 completo: contratos de pacotes, build Artix, checks da ISO, boot gráfico no QEMU, transações Calamares, instalação persistente BIOS/UEFI, TTY de recuperação, metadados, atestação e upload do artefato. Foi uma validação anterior da main após a Alpha 10; não exercitou VMware-SVGA nem publicou/substituiu a Alpha 12 posterior da execução marcada [41197618617](https://github.com/rufl/DINX/actions/runs/41197618617).

## Build histórico da main antes da Alpha 10

A execução [40637700291](https://github.com/rufl/DINX/actions/runs/40637700291), no commit `f01f372cc9c93283bbc2a33de24c27aced1428bf`, passou o build da ISO, o QEMU e os smokes de instalação BIOS/UEFI descartável. A ISO tinha 2.065.172.480 bytes. Esta é uma evidência histórica de comparação; a qualificação da Alpha 10 está documentada na execução de release publicada acima.

## Validação pós-release anterior bem-sucedida da `main`

A execução [39934458077](https://github.com/rufl/DINX/actions/runs/39934458077), no commit da `main` `eb9a0c143c06d9c1939f9d88684d164d8e2384fb`, concluiu em 52m02s após passar pelos mesmos contratos de pacote/perfil, build da ISO compacta, boot e payload gráfico no QEMU, smokes de instalação persistente/TTY de recuperação em BIOS e UEFI, atestação de procedência e upload do artefato. Esta é apenas evidência de validação; não publicou um novo release.

## Execução bem-sucedida anterior observada

A execução [38471629482](https://github.com/rufl/DINX/actions/runs/38471629482), no commit `6224b58`, concluiu todas as etapas do workflow em 6m02s:

- artefato ISO: `artix-dinx-dinit-20261013-x86_64.iso`;
- tamanho: 1.497.237.504 bytes;
- SHA-512: `adcd6cba882b368725ffa02d33e8a2ae17c3be1b9ffaa17692dbd9eb895689bb0a686530f1012a11f6d262ef2d9ab859d27c2995393aa1ded4cd50d4af42433c`;
- janela de smoke no QEMU: 90 segundos, aprovada;
- verificação de payload: shell legado, ReGreet, greetd e payloads dinit presentes;
- captura gráfica: este quadro histórico, de uma sessão anterior ao River, mostrou o seletor de usuário/sessão do ReGreet, e o quadro após as teclas mostrou a sessão gráfica do usuário com a tela de boas-vindas do shell legado; esta evidência é anterior à troca para a sessão atual;
- artefato: `dinx-foundation-iso-6224b5859de814b1d5fe7e2fae982e1c9c49918f`, mantido por 7 dias.

O log serial gerado ficou vazio. As duas capturas VGA fornecem evidência da renderização do greeter e da transição bem-sucedida para a sessão gráfica do usuário; não provam rede, áudio ou saúde dos serviços em longo prazo.

## Execução P1 observada: instalação persistente

A execução [38628961983](https://github.com/rufl/DINX/actions/runs/38628961983), no commit `f5d13faa6387d35ecac8c0e674f7e98bf7ff037a`, passou o workflow P1 determinístico:

- smoke da instalação persistente: aprovado no disco BIOS/IDE descartável após copiar o rootfs da ISO, remover os pacotes exclusivos da sessão live, criar `dinx`/fstab, gerar initramfs e GRUB BIOS e inicializar pelo GRUB instalado;
- marcador do primeiro boot: `/var/lib/dinx/install-smoke.booted` foi verificado após a janela de boot de 180 segundos do QEMU;
- TTY de recuperação: `getty@tty2` foi habilitado e verificado no sistema instalado, e a captura de recuperação foi produzida;
- gates de release: verificação do payload da ISO, atestação e upload do artefato do workflow passaram.

## Extensão de mídia removível observada

A execução [38700095287](https://github.com/rufl/DINX/actions/runs/38700095287), no commit `f2acffbf77e7242fbf16848b58dff8ef8aa63bab`, passou com a stack de mídia removível, File Roller e Nano. A verificação do payload confirmou o File Roller pelo plugin de arquivos compactados do Thunar e o editor de recuperação Nano, rejeitou metadados/runtime de pacotes systemd instalados; o smoke da instalação persistente, a atestação e o upload do artefato também passaram.


## Host de desenvolvimento observado

O host de desenvolvimento é EndeavourOS x86_64. A toolchain `buildiso` do Artix roda somente no container com digest fixado; não instale pacotes de build do Artix nem `mkinitcpio` no host. O build local exige um Docker Engine rootful acessível, com suporte a containers privilegiados e dispositivos loop.

## Build local com Docker

Execute na raiz do checkout DINX:

```sh
bash scripts/build-iso-docker.sh
```

Se o archive ignorado de Deetty estiver ausente, o script o prepara a partir de um checkout no commit upstream fixado. Defina `DEETTY_SOURCE_CHECKOUT` para esse checkout; o commit e o SHA-256 do archive gerado são verificados.

```sh
DEETTY_SOURCE_CHECKOUT=/caminho/para/DEETTY bash scripts/build-iso-docker.sh
```

O build do pacote Deetty limpa a árvore de fontes em cache antes de aplicar patches. Uma tentativa com falha não deixa fontes modificadas que quebrem a próxima execução.

A criação local da imagem do builder tenta novamente no máximo duas vezes (três tentativas no total), somente para o erro transitório de gateway do BuildKit `forwarding Ping: no such job`, com três segundos entre tentativas. Outros erros encerram imediatamente.

Requisitos: Docker rootful acessível, suporte a `--privileged` e dispositivos loop, rede e espaço livre para o rootfs/ISO. Por padrão, o build local executa a qualificação completa usada pelo workflow P0. Isso também exige os comandos listados em `scripts/check-iso-qualification-host.sh full`, QEMU com o dispositivo `virtio-vga`, Tesseract com o modelo `eng`, firmware OVMF e `sudo` (ou root). Confira antes de começar:

```sh
scripts/check-iso-qualification-host.sh full
```

O builder local reutiliza artefatos verificados em `dist/.cache/dinx`: archives fixados dos toolchains Zig, archives pacman, fontes makepkg, registry Cargo, alvos Cargo por pacote, cache global Zig e archives DINX identificados pelo conteúdo. A chave interna de cada pacote cobre fontes declaradas, builder, implementação do cache, configuração/opções makepkg, pacotes instalados e ambiente explícito; saídas geradas são excluídas. Os archives são validados e assinados com a chave atual. Somente resultados `makepkg` bem-sucedidos são publicados atomicamente, e o cache retém no máximo uma chave de artefato por pacote; entradas históricas não são consultadas. O P0 restaura caches por prefixo e salva snapshots separados por categoria e execução somente quando marcadores indicam alteração, inclusive após build parcial; contratos não persistem caches. Rootfs, repositório final e ISO continuam sendo gerados e qualificados a cada execução.

O modo reduzido é explícito e **não** qualifica boot/instalação:

```sh
DINX_ISO_QUALIFICATION=static bash scripts/build-iso-docker.sh
scripts/qualify-iso.sh --static /caminho/para/dinx.iso
```

Somente para depuração do build, `DINX_SKIP_POSTBUILD_CHECKS=1` pula toda a qualificação da ISO. Esse artefato não está qualificado; execute `scripts/qualify-iso.sh` no modo completo antes de usá-lo ou publicá-lo.

Para executar novamente os mesmos gates completos sobre uma ISO com `build-metadata.txt` ao lado do arquivo:

```sh
DINX_EXPECTED_COMMIT=$(git rev-parse HEAD) scripts/qualify-iso.sh /caminho/para/dinx.iso
```

`DINX_LOCAL_BUILD_DIR` pode selecionar um diretório de saída novo e vazio dentro de `dist`; resultados existentes nunca são sobrescritos. `DINX_BUILD_CACHE_DIR` pode apontar para outro diretório de cache dentro de `dist`.

O builder emite `dinx-build-timing` para cada pacote, incluindo `cache=hit` ou `cache=miss`, a preparação do pacman do builder, a montagem da ISO e a duração total do container. Compare logs equivalentes antes de afirmar redução de tempo; hits quentes no cache de pacotes evitam recompilar pacotes DINX inalterados, enquanto os caches de downloads e Cargo reutilizam suas respectivas entradas/saídas. `scripts/qualify-iso.sh` local grava logs QEMU e capturas PPM ao lado da ISO.

Ao sair do container, o builder encerra o servidor temporário do repositório e restaura a propriedade do host nos diretórios montados da ISO, dos pacotes, da árvore de build e das fontes de pacotes. Assim, a etapa P0 de checksum e as verificações locais pós-build conseguem gravar nos diretórios de saída.

A validação local pós-build usa o commit e a árvore de fontes capturados antes de iniciar o Docker. Árvores makepkg, archives de pacotes e saídas de staging gerados são excluídos do fingerprint; alterações em fontes rastreadas ou não rastreadas continuam invalidando a validação.


## Sequência de aceitação

1. `scripts/check-iso-host.sh` termina com sucesso no container Artix.
2. `scripts/build-iso.sh -q` resolve o perfil `dinx` com `dinit`.
3. Um build limpo produz uma ISO e seus metadados de build.
4. A verificação gráfica encontra o compositor, shell, greeter, sessão, aplicativos próprios, Pori, QTFM, UDisks2, o módulo de kernel `ntfs3` e arquivos dinit.
5. O checksum SHA-512 é gerado junto da ISO.
6. `scripts/smoke-iso.sh` mantém o QEMU ativo durante a janela de boot.
7. A ISO inicializa na sessão de fundação e oferece uma TTY de recuperação.
8. Rede, PipeWire, D-Bus, portais e gráficos são verificados no sistema inicializado.
9. Somente depois desses passos os pacotes do desktop e dos aplicativos próprios entram como entradas de release.
