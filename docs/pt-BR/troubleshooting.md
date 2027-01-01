# Índice de solução de problemas da DINX

Comece pela versão exata do release e pelo sintoma. Não repita ações destrutivas em disco antes de revisar o destino e preservar os logs.

| Sintoma | Primeiros passos |
|---|---|
| USB ou ISO não inicializa | Siga as etapas de checksum e boot no guia de instalação; confira UEFI/BIOS e use a entrada de compatibilidade em hardware antigo. |
| Tela preta, vídeo travado ou desktop ausente | Use a entrada safe-graphics para diagnóstico; anote a última mensagem visível do boot. Veja os [limites gráficos da Alpha 21](known-issues-alpha-21.md#boot-e-firmware). |
| Wi-Fi, áudio, Bluetooth ou brilho indisponível | Confirme se o dispositivo é detectado e se há status de serviço; esses recursos dependem do hardware e não foram qualificados universalmente. Consulte o [contrato de compatibilidade](compatibility.md). |
| Instalação falha ou disco errado foi selecionado | Pare antes de confirmar outra gravação. Revise as instruções de instalação e recuperação no guia de instalação. |
| Desktop instalado não inicia | Mude para a TTY de recuperação com `Ctrl+Alt+F2`; verifique o serviço e os logs abaixo. |
| Atualização de pacote falha | Não contorne a verificação de assinaturas do pacman. Confirme a chave e o repositório assinado no guia de release. |

## TTY de recuperação e diagnóstico somente de leitura

A seção de recuperação do guia de instalação documenta `Ctrl+Alt+F2` e o login do usuário instalado. Comece pela coleta somente leitura:

```bash
dinx-doctor
dinx-doctor --logs
```

Para incluir a lista de serviços Dinit do usuário, habilite a consulta explicitamente:

```bash
DINX_DOCTOR_QUERY_DINIT=1 dinx-doctor
```

`dinx-doctor` não inicia serviços, monta dispositivos, executa transações de pacotes nem acessa a rede. Revise caminhos privados, nomes de usuário, redes e outros dados sensíveis antes de publicar a saída.

## Procedimentos de recuperação existentes

- [Solução de problemas da instalação](install.md)
- [Problemas conhecidos da Alpha 21](known-issues-alpha-21.md)
- [Qualificação e limites de hardware](alpha7-qualification.md)
- [Evidências de qualificação P0](p0-build.md)

Ao relatar um problema, inclua tag do release, checksum exato da ISO, hardware, modo de firmware, passos para reproduzir e logs relevantes. Não anexe credenciais, chaves privadas ou dados pessoais sem remoção. Abra uma [issue no GitHub](https://github.com/rufl/DINX/issues).
