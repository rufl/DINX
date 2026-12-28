# Primeiros passos com a DINX Alpha 21

A DINX é uma ISO live experimental para x86_64. Faça backup dos dados importantes; o instalador pode apagar ou reparticionar discos. Leia o [guia de instalação](install.md) antes de instalar.

## 1. Baixe, verifique e inicialize

Use o [release Alpha 21](https://github.com/rufl/DINX/releases/tag/v0.1.0-alpha.21) e baixe a ISO e seu arquivo `.iso.sha512`. No diretório dos arquivos, verifique a imagem:

```bash
sha512sum -c dinx-0.1.0-alpha.21-x86_64.iso.sha512
```

Grave somente uma ISO verificada no pendrive, selecionando o dispositivo inteiro, não uma partição. Inicialize em UEFI ou BIOS legado. Secure Boot não é suportado. A imagem live entra diretamente na conta descartável `dinx` e abre o desktop RediWM, sem pedir credenciais.

## 2. Conecte ao Wi-Fi

Use o controle de rede do RediWM no painel, se disponível. Também é possível usar o NetworkManager no RediTerm:

```bash
nmcli radio wifi on
nmcli device wifi list
nmcli --ask device wifi connect "SEU_SSID"
```

`--ask` solicita a senha quando a rede exige autenticação. Para abrir o editor gráfico de conexões, escolha **Conexões de rede** no launcher ou execute `nm-connection-editor`.

## 3. Abra aplicativos e arquivos

Abra o menu RediWM no painel e escolha um aplicativo. O RediWM inclui o terminal RediTerm e o gerenciador RediWM Files. Dê duplo clique em um arquivo no RediWM Files para abri-lo no aplicativo padrão registrado. A ISO Alpha 21 inclui várias ferramentas criativas; nem todos os aplicativos e dispositivos foram qualificados individualmente.

## 4. Instale somente após revisar o plano de disco

No desktop live, abra **Instalar DINX** e revise o disco de destino, modo de firmware, partições e resumo antes de confirmar. O instalador é experimental e pode causar perda de dados. Consulte as [instruções completas de instalação e recuperação](install.md).

## 5. Atualizações

A ISO de release e as atualizações de pacotes instalados são coisas separadas. Se o sistema instalado tiver o repositório DINX assinado e a chave configurados, consulte e aplique atualizações pelo Octopi ou:

```bash
checkupdates
paru -Qu
pkexec pacman -Syu
```

Não desative a verificação de assinaturas para contornar erros. A DINX não oferece atualmente upgrade in-place da ISO instalada nem rollback de filesystem. Faça backup dos dados antes de alterações de pacotes; para seguir o fluxo documentado de instalação, reinstale a partir de uma ISO mais nova verificada.

## Precisa de ajuda?

- [Índice de solução de problemas](troubleshooting.md)
- [Problemas conhecidos da Alpha 21](known-issues-alpha-21.md)
- [Limites de compatibilidade](compatibility.md)
- [Política de release e atualização](release.md)
