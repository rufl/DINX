# Contribuir com a DINX

A DINX é uma alpha pública. As contribuições devem manter documentação e afirmações alinhadas ao perfil real da ISO e às evidências de qualificação. Consulte primeiro [primeiros passos](getting-started.md), [problemas conhecidos](known-issues-alpha-22.md) e o [processo de release](release.md).

## Relatar um problema

Abra uma [issue no GitHub](https://github.com/rufl/DINX/issues) com:

- tag exata do release e SHA-512 da ISO (ou execução P0 e nome do artefato);
- modelo do hardware/GPU, modo de firmware e configuração de VM, se aplicável;
- comportamento esperado e observado, passos mínimos para reproduzir e frequência;
- saída relevante de `dinx-doctor`/sessão, removendo caminhos pessoais, redes e segredos.

Separe falhas observadas de hipóteses. Não descreva resultado do QEMU como qualificação do VirtualBox ou de hardware físico.

## Enviar uma alteração

1. Faça fork do repositório e crie uma branch focada a partir de `main`.
2. Explique no pull request a mudança visível ao usuário, o impacto real no perfil/pacotes e os limites de risco.
3. Baseie afirmações sobre pacotes em `distro/iso/iso-profiles/dinx/profile.yaml` e nas receitas relevantes. Atualize os documentos em inglês e português quando comportamento ou limites de release mudarem.
4. Nunca faça commit de credenciais, chaves privadas de assinatura, tokens, ISOs geradas ou binários baixados sem revisão. Preserve licenças upstream e metadados SPDX/REUSE.
5. Relacione uma issue ou descreva a evidência que motiva a mudança. Peça revisão antes de alterar afirmações de release/segurança.

## Testar alterações

Execute os checks mais específicos para os arquivos e comportamentos alterados. Contratos úteis do repositório:

```bash
scripts/check_rediwm.sh
scripts/check-iso-content.sh
scripts/smoke_dinx_doctor.sh
```

Para uma ISO compilada, execute o check de payload e a qualificação QEMU/instalação relevante do workflow P0. Um build local requer toolchain Artix, suporte root/loop/mount e espaço em disco; consulte a [fundação da ISO](../../distro/iso/README.pt-BR.md). Não declare testes que não executou. O CI é o gate de merge para build P0 privilegiado, boot, instalação e recuperação.

## Testar e compartilhar uma ISO

Distribua uma ISO somente após conferir metadados do build e SHA-512 contra o artefato exato e revisar os logs de qualificação. Sucesso no QEMU não implica qualificação no VirtualBox ou em hardware. Em relatos de hardware, registre dispositivo e passos sem divulgar números de série ou dados pessoais. Consulte [qualificação de hardware](alpha7-qualification.md).
