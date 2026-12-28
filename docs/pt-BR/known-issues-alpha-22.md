# DINX Alpha 22: problemas conhecidos e limites

Aplica-se à [v0.1.0-alpha.22](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.22). A [ISO direta](https://github.com/rufl/DINX/releases/download/v0.1.0-alpha.22/dinx-0.1.0-alpha.22-x86_64.iso) tem 2.027.241.472 bytes (120.242.176 abaixo de 2 GiB); confira o [arquivo SHA-512](https://github.com/rufl/DINX/releases/download/v0.1.0-alpha.22/dinx-0.1.0-alpha.22-x86_64.iso.sha512), digest `af81d180b3ae66b1baea21a121f93f350f019fced1eb54fad150441360b9c3bbffd8a74650ab548b7710cd11f24e76d20b80c9bad95c0b892fefbbcc481c47ba`. Este é um snapshot de validação, não um release de produção. Faça backup de todos os discos antes de usar o instalador experimental.

## Boot e firmware

- **Secure Boot não é suportado.** A ISO não oferece um caminho de bootloader assinado. Desative Secure Boot para este teste.
- **VirtualBox não está qualificado.** Um relato anterior chegou ao desktop, mas não comprovou qual imagem/checksum foi usada nem renderização confiável das superfícies dos aplicativos. O workflow marcado da Alpha 22 passou boots QEMU em VGA padrão e Virtio-VGA; VMware-SVGA no QEMU não substitui um teste direto no VirtualBox.
- **A cobertura de hardware é limitada.** A Alpha 22 é x86_64. Os primeiros relatos manuais de boot live cobrem um notebook Intel N4000, um HP Pavilion dm1 com AMD E-350 e um Lenovo Core Ultra 9 285H / Intel Arc 140. São smokes de boot/usabilidade de máquinas anteriores, não uma matriz de dispositivos suportados nem uma qualificação física da ISO Alpha 22.
- A aceleração gráfica depende da GPU, do driver do kernel e do firmware. Modos safe-graphics/renderização por software podem ajudar a diagnosticar falhas de vídeo, mas podem reduzir ou desativar a aceleração.

## Instalação e upgrades

- A instalação pelo Calamares é experimental. O CI da Alpha 22 cobriu contratos de instalação e recuperação em discos BIOS/UEFI descartáveis, não discos físicos arbitrários ou todos os layouts. Revise cuidadosamente o destino e o resumo das partições.
- Não existe procedimento suportado para upgrade da ISO instalada ou rollback de filesystem. Não trate `pacman -Syu` como upgrade de versão do sistema. Faça backup antes de atualizações de pacotes e esteja preparado para reinstalar a partir de mídia verificada.
- Windows/NTFS, BitLocker, hibernação e layouts de boot existentes têm limites específicos; siga o [guia de instalação](install.md) e não presuma preservação de dados.

## Aplicativos e dispositivos

- Pragtical e PiG nativo estão no rootfs (SBOM: `pragtical 3.16.0-1`, `pig 0.9.6-1`; sem `pi`, `nodejs` ou `npm`). O plugin de integração Pragtical–PiG–Dintor não é distribuído. O CI verificou o conteúdo da ISO, mas não o uso interativo nem a renderização das interfaces desses aplicativos.
- Wi-Fi, Bluetooth, áudio, suspensão/retomada, teclas de brilho, recuperação de GPU e saúde de longo prazo não foram qualificados em todo o hardware. O resultado depende da combinação de dispositivo, driver e firmware.
- Boot bem-sucedido no QEMU não comprova suporte a VirtualBox ou hardware físico. A presença de um aplicativo na ISO não garante compatibilidade ponta a ponta.

## Relatos e alternativas

Registre a tag Alpha, SHA-512 da ISO, hardware/GPU, modo de firmware, opção de boot e sintomas exatos. Em uma sessão live ou instalada, `dinx-doctor` coleta evidências somente de leitura sobre sessão, dinit, armazenamento, display e pacotes; `dinx-doctor --logs` inclui logs recentes da sessão. Revise a saída para remover dados privados antes de compartilhar.

Consulte o [índice de solução de problemas](troubleshooting.md), o [guia de instalação/recuperação](install.md) e o [contrato de compatibilidade](compatibility.md). Relate problemas reproduzíveis em [GitHub Issues](https://github.com/rufl/DINX/issues).
