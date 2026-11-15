# Backup e recuperação

## Destino e agenda

O desktop usa o diretório existente `/storage/Backup`, com uma área própria:

```text
/storage/Backup/NixOS/desktop/
├── repository/       # repositório Restic criptografado
└── .keys/restic      # chave local de recuperação, acessível ao root
```

O serviço cria a estrutura e a chave na primeira execução. A chave nunca entra
na Nix store ou no Git. Ela fica junto do backup local para permitir a recuperação
após reinstalar o sistema; guarde também uma cópia separada dessa chave.
O diretório da máquina usa modo `0700` e o arquivo da chave usa `0600`.

O backup roda diariamente, com atraso aleatório de até 15 minutos, e recupera
agendamentos perdidos. Preserva snapshots diários por 7 dias, semanais por
4 semanas e mensais por 6 meses. Ao concluir, o Restic verifica a estrutura do
repositório. A montagem `/storage` é obrigatória: sua ausência impede o serviço
de gravar no diretório vazio do disco do sistema.

As fontes incluem o repositório NixOS, configurações e estado em `.config` e
`.local/state`, chaveiros, SSH, configurações legadas de Git/Zsh, configurações
conhecidas dos agentes, `Documents`, `Projects`, `/storage/Estudo` e
`/storage/Projetos`. Caminhos opcionais ausentes são ignorados. Caches conhecidos,
`node_modules`, `.direnv`, `.venv` e `__pycache__` são excluídos.

Arquivos que o Home Manager gera como links para a Nix store são recriados pelo
rebuild. O Restic preserva esses links; o repositório contém suas fontes.
Bibliotecas de jogos e mídia ficam fora das fontes selecionadas. Para acrescentar
outro dado, ajuste `revachol.backup.extraPaths` no host.

## Executar e verificar

Após ativar a configuração:

```sh
sudo systemctl start restic-backups-revachol.service
systemctl status restic-backups-revachol.service
systemctl list-timers restic-backups-revachol.timer
journalctl -u restic-backups-revachol.service -n 100
sudo restic-revachol snapshots
sudo restic-revachol check
```

Esses comandos usam o wrapper com o repositório e a chave desta máquina.
Verifique a primeira execução e restaure um arquivo de teste antes de depender
do backup. Uma verificação completa dos dados pode ser feita com
`sudo restic-revachol check --read-data`.

## Restaurar arquivos

Restaure primeiro em um diretório separado e confira o resultado:

```sh
sudo restic-revachol snapshots
sudo restic-revachol restore latest --target /tmp/restauracao-revachol
```

Para recuperar uma versão anterior, substitua `latest` pelo ID do snapshot.
A árvore restaurada conserva os caminhos originais dentro do destino.
Escolha os arquivos desejados, feche os aplicativos envolvidos e copie os dados
preservando suas permissões e proprietário. Os originais só devem ser
substituídos depois da conferência.

## Reinstalar ou migrar

1. Instale o NixOS, monte o disco de backup e recupere a cópia do repositório.
2. Confira o hardware gerado e os UUIDs. Uma máquina ou disco novo recebe suas
   próprias definições em `hosts/`; preserve as versões de compatibilidade dos
   dados restaurados.
3. Confirme `configDirectory`, o diretório de estudo e o destino do backup no host.
4. Avalie e construa a configuração antes de ativar:

   ```sh
   nix flake check path:.
   nix build path:.#nixosConfigurations.desktop.config.system.build.toplevel
   sudo nixos-rebuild boot --flake path:.#desktop
   ```

5. Após reiniciar e testar o login, restaure documentos e dados dos aplicativos.
   O primeiro login pelo ReGreet permite escolher Niri ou Plasma e grava a escolha.

Caso o wrapper ainda não esteja instalado, use o Restic diretamente com os
caminhos de `repository` e `.keys/restic`, acessíveis ao root. O repositório local
e sua chave precisam continuar disponíveis na montagem de backup.

## Voltar a uma geração

No boot, selecione uma geração anterior no menu do systemd-boot. Num sistema
ainda acessível, também é possível usar:

```sh
sudo nixos-rebuild switch --rollback
```

O rollback do sistema reutiliza a configuração anterior; os dados dos
aplicativos são recuperados pelos snapshots Restic quando necessário.

### Falha do kernel durante a inicialização

Se aparecer `Kernel panic` após uma atualização, reinicie e selecione uma geração
anterior no systemd-boot. Preserve essa geração enquanto testa a correção.
O desktop usa CachyOS por padrão e oferece a especialização `cachyos-lts` no
menu de boot. Teste essa alternativa se o kernel padrão falhar, ou selecione uma
geração anterior que você já tenha iniciado com sucesso. Ambos os kernels são
fixados pelo input `nix-cachyos-kernel` no lock; uma construção bem-sucedida
não confirma o boot no hardware. O Zen 7.3.4-zen1 causava um panic em
`bh_worker` antes do login; o problema
está documentado em [NixOS/nixpkgs#587387](https://github.com/NixOS/nixpkgs/issues/587387).

Após iniciar uma geração funcional, construa a configuração corrigida:

```sh
revacholctl build --cores 0 --max-jobs auto
```

Depois de revisar o resultado, prepare a geração para testar no próximo boot:

```sh
revacholctl boot --cores 0 --max-jobs auto
```

Esse último comando altera a configuração de boot e deve ser executado
conscientemente pelo administrador. Reinicie quando puder testar e confira
`uname -r`, o login gráfico e os dispositivos. O build valida a construção da
imagem, mas não comprova que ela inicializa neste hardware; esse teste exige
reiniciar. Se falhar, selecione novamente a geração anterior.

Se voltar a uma geração anterior à migração de Git e Zsh para XDG, as cópias dos
arquivos antigos ficam em `~/.local/state/revachol/legacy/`. Os históricos originais
também permanecem no home. Restaure essas preferências se a geração antiga ainda
depender dos caminhos anteriores.

O KDL editável do Niri fica fora da store e acompanha a versão do repositório.
Para voltar também seus atalhos e regras, recupere a versão correspondente pelo
Git ou pelo backup. O include dos ajustes de máquina é opcional para permitir
carregar o arquivo mesmo em gerações anteriores que ainda não geravam `host.kdl`.
