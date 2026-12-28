# DINX Alpha 21: problemas conhecidos e limites

Aplica-se à [v0.1.0-alpha.21](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.21). Este é um snapshot de validação, não um release de produção. Faça backup de todos os discos antes de usar o instalador experimental.

## Boot e firmware

- **Secure Boot não é suportado.** A ISO não oferece um caminho de bootloader assinado. Desative Secure Boot para este teste.
- **VirtualBox não está qualificado.** Um relato anterior chegou ao desktop, mas não comprovou qual imagem/checksum foi usada nem renderização confiável das superfícies dos aplicativos. O gate P0 atual no QEMU testa VGA padrão e Virtio-VGA; VMware-SVGA no QEMU não substitui VirtualBox.
- **A cobertura de hardware é limitada.** A Alpha 21 é x86_64. Os primeiros relatos manuais de boot live cobrem um notebook Intel N4000, um HP Pavilion dm1 com AMD E-350 e um Lenovo Core Ultra 9 285H / Intel Arc 140. São smokes de boot/usabilidade, não uma matriz de dispositivos suportados.
- A aceleração gráfica depende da GPU, do driver do kernel e do firmware. Modos safe-graphics/renderização por software podem ajudar a diagnosticar falhas de vídeo, mas podem reduzir ou desativar a aceleração.

## Instalação e upgrades

- A instalação pelo Calamares é experimental. O CI cobre contratos de instalação e recuperação em discos BIOS/UEFI descartáveis, não discos físicos arbitrários ou todos os layouts. Revise cuidadosamente o destino e o resumo das partições.
- Não existe procedimento suportado para upgrade da ISO instalada ou rollback de filesystem. Não trate `pacman -Syu` como upgrade de versão do sistema. Faça backup antes de atualizações de pacotes e esteja preparado para reinstalar a partir de mídia verificada.
- Windows/NTFS, BitLocker, hibernação e layouts de boot existentes têm limites específicos; siga o [guia de instalação](install.md) e não presuma preservação de dados.

## Suporte a dispositivos

- Wi-Fi, Bluetooth, áudio, suspensão/retomada, teclas de brilho, recuperação de GPU e saúde de longo prazo não foram qualificados em todo o hardware. O resultado depende da combinação de dispositivo, driver e firmware.
- Boot bem-sucedido no QEMU não comprova suporte a VirtualBox ou hardware físico. A presença de um aplicativo na ISO não garante compatibilidade ponta a ponta.

## Relatos e alternativas

Registre a tag Alpha, SHA-512 da ISO, hardware/GPU, modo de firmware, opção de boot e sintomas exatos. Em uma sessão live ou instalada, `dinx-doctor` coleta evidências somente de leitura sobre sessão, dinit, armazenamento, display e pacotes; `dinx-doctor --logs` inclui logs recentes da sessão. Revise a saída para remover dados privados antes de compartilhar.

Consulte o [índice de solução de problemas](troubleshooting.md), o [guia de instalação/recuperação](install.md) e o [contrato de compatibilidade](compatibility.md). Relate problemas reproduzíveis em [GitHub Issues](https://github.com/rufl/DINX/issues).
