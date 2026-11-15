# Laboratório do servidor

A VM é o ambiente para preparar os serviços antes de aplicá-los ao OptiPlex.
Ela usa o mesmo `flake.nix`, `flake.lock` e `serverbase`, sem Home Manager,
aplicativos, ambiente gráfico, overlays pessoais ou kernel CachyOS do desktop.
CouchDB, Pi-hole, Tailscale e backups dos serviços ainda serão configurados.

## Iniciar

Na raiz do repositório, execute como seu usuário normal:

```sh
nix run --no-write-lock-file --cores 0 --max-jobs auto path:.#vm
```

O Nix constrói o necessário e inicia QEMU no terminal, com 2 vCPUs e 2 GiB de RAM.
É necessário acesso a `/dev/kvm`. O console entra como `vmadmin`, com `sudo` sem
senha, exclusivamente nesta VM de laboratório. Não se define senha no repositório.
Esse acesso local não deve ser levado para o servidor físico.

Para desligar a VM de forma limpa, execute **dentro dela**:

```sh
sudo poweroff
```

O disco fica em `${XDG_STATE_HOME:-$HOME/.local/state}/revachol/vm/server.qcow2`.
Sua capacidade virtual é 16 GiB; o arquivo cresce conforme o uso. `/home`, `/var`
e o estado dos serviços persistem ao desligar e iniciar novamente. Não execute
duas instâncias usando o mesmo disco. É possível escolher outro disco:

```sh
NIX_DISK_IMAGE=/caminho/absoluto/outro-disco.qcow2 \
  nix run --no-write-lock-file --cores 0 --max-jobs auto path:.#vm
```

Mantenha esses discos fora do repositório: uma flake `path:` pode copiá-los para
a Nix Store mesmo que estejam no `.gitignore`. Para copiar o disco como backup,
primeiro desligue a VM. A cópia do disco não substitui um backup dos dados dos
serviços com restauração verificada.

## Configurar e testar

Edite os módulos no computador principal, construa e inicie novamente a VM.
Não é preciso aplicar a configuração ao desktop:

```sh
nix build --no-write-lock-file --cores 0 --max-jobs auto --out-link result-vm \
  path:.#nixosConfigurations.vm.config.system.build.vm
nix run --no-write-lock-file --cores 0 --max-jobs auto path:.#vm
```

Desligue a instância anterior antes de iniciar a nova. O comando usa o sistema
construído a partir dos módulos atuais e mantém os dados no mesmo disco.
Alterações feitas manualmente no guest não são incorporadas ao repositório.

Para inspecionar a VM, use seu terminal:

```sh
systemctl --failed
systemctl status sshd
ip address
findmnt /
```

A rede usa NAT do QEMU. A VM consegue acessar a internet, mas nenhuma porta é
encaminhada para o host ou a LAN. SSH permanece restrito a chave, sem login de
root, sem chave cadastrada e sem abertura da porta no firewall. O acesso inicial
é pelo console. Ao configurar serviços, adicione os encaminhamentos necessários
explicitamente, começando por endereços locais no host.

Pi-hole deverá ser testado com consultas direcionadas à VM, antes de alterar o
DNS do roteador. Endereços e interfaces do OptiPlex serão definidos separadamente.

## Levar ao servidor físico

Os serviços serão módulos nomeados em `flake.modules.nixos`, selecionados pelo
host `vm` e pelo futuro host `optiplex`. Os ajustes do QEMU, autologin, usuário
`vmadmin` e sudo sem senha ficam somente em `modules/hosts/vm.nix`.

No OptiPlex, será necessário levantar hardware, discos, rede e chaves de acesso.
A configuração dos serviços será reutilizada; os dados persistentes e segredos
precisarão de migração ou restauração própria.

Esta VM inicia diretamente pelo kernel, usando a Store do host em modo somente
leitura com uma camada gravável no disco virtual. Ela permite testar serviços e
persistência, mas não valida o bootloader, os discos físicos ou o menu de rollback
do OptiPlex. Testes de atualização e rollback completos exigem uma etapa própria.

## Validação da base

Foram executados o build e duas inicializações com KVM no mesmo disco temporário.
O sistema chegou ao estado `running`, sem unidades em falha, com SSH e firewall
ativos, endereço obtido por DHCP e resolução de DNS funcionando. Arquivos em
`/home` e `/var/lib` foram preservados após desligar e iniciar novamente.
A configuração efetiva do SSH foi conferida: senha, autenticação interativa e
login de root desabilitados. Os serviços do homelab ainda não foram testados,
pois ainda não estão configurados.

Referência: [máquinas virtuais NixOS no nix.dev](https://nix.dev/tutorials/nixos/nixos-configuration-on-vm).
