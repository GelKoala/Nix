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
agendamentos perdidos. Mantém snapshots dos últimos 7 dias, 4 semanas e 6 meses
que contêm backups; essas regras se combinam e não equivalem a uma expiração
fixa por idade. Ao concluir, o Restic verifica a estrutura do
repositório. A montagem `/storage` é obrigatória: sua ausência impede o serviço
de gravar no diretório vazio do disco do sistema.

## Origens essenciais e opcionais

As origens essenciais são o repositório NixOS, `.config`, `.local/state`,
`Documents`, `Projects` e os caminhos de `revachol.backup.extraPaths` no host
(atualmente `/storage/Estudo` e `/storage/Projetos`). A lista usa a opção nativa
`services.restic.backups.revachol.paths`. Se uma origem estiver ausente, o serviço
falha com uma mensagem indicando o caminho, antes de iniciar o backup ou a retenção.
Isso evita registrar como sucesso um backup que deixou de incluir uma pasta importante.

Chaveiros, `.ssh`, configurações legadas de Git/Zsh e os arquivos de configuração
dos agentes são opcionais: entram quando existem. A ausência desses caminhos não
interrompe o serviço. Caches conhecidos, `node_modules`, `.direnv`, `.venv` e
`__pycache__` são excluídos.

Arquivos que o Home Manager gera como links para a Nix store são recriados pelo
rebuild. O Restic preserva esses links; o repositório contém suas fontes.
Bibliotecas de jogos e mídia ficam fora das fontes selecionadas. Para acrescentar
outro dado essencial, ajuste `revachol.backup.extraPaths` no host. Alterar a lista
pode mudar o agrupamento de snapshots usado pela retenção do Restic; snapshots
antigos continuam sujeitos às regras de seus grupos, sem migração automática.

O backup local e os originais em `/storage/Estudo` e `/storage/Projetos` estão no
mesmo disco. Essa cópia permite recuperar versões anteriores, mas não protege
essas pastas da falha física desse disco. Uma segunda cópia em outro dispositivo
ou destino é uma etapa separada; a chave de recuperação também precisa de uma
cópia independente.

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
O `check` normal verifica a estrutura; não lê integralmente os dados armazenados.
Para verificar também esses dados, execute `sudo restic-revachol check --read-data`.
Essa leitura pode demorar e não substitui o teste de restauração abaixo.

Se o serviço indicar uma origem essencial ausente, confira a pasta e a montagem
antes de executá-lo novamente. Se você mudou o local dos dados intencionalmente,
atualize o caminho na configuração; não crie uma pasta vazia apenas para passar
pela checagem.

## Testar a restauração de um arquivo

Escolha um snapshot e um arquivo não sensível que conste nele. O exemplo usa o
README deste repositório. Substitua `ID_DO_SNAPSHOT` pelo ID escolhido:

```sh
sudo restic-revachol snapshots
sudo restic-revachol ls ID_DO_SNAPSHOT /home/gelkola/.revachol/README.md
restore_dir=$(mktemp -d /tmp/revachol-restauracao.XXXXXXXX)
sudo restic-revachol restore ID_DO_SNAPSHOT \
  --include '/home/gelkola/.revachol/README.md' \
  --target "$restore_dir" --verify
sudo ls -l "$restore_dir/home/gelkola/.revachol/README.md"
```

Confira o conteúdo do arquivo restaurado e a saída da verificação. O destino é
um diretório novo, sem sobrescrever o original. O conteúdo pode diferir do README
atual porque representa a versão salva no snapshot. Esse teste valida apenas o
arquivo escolhido. Estes comandos são um procedimento documentado; não indicam
que o teste já foi executado no repositório real.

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

### Instalação nova a partir do GitHub

Depois de preparar os discos, inicie o NixOS live em UEFI e monte a raiz em
`/mnt`, a partição EFI em FAT em `/mnt/boot` e o disco de dados em
`/mnt/storage`. Use as partições montadas para conferir se escolheu os três
destinos antes de executar:

```sh
sudo nix --extra-experimental-features 'nix-command flakes' run github:GelKoala/Nix#install-desktop
```

O instalador usa a revisão publicada no GitHub, gera
`modules/hosts/_desktop/hardware.local.nix` com os discos montados e instala o
desktop. Ele cria `Jogos`, `Projetos`, `Media` e `Estudo` no disco de dados
quando essas pastas ainda não existem. Informe a senha da conta `gelkola`
quando solicitada. A cópia editável fica em `~/.revachol`.

O arquivo `hardware.local.nix` fica fora do Git. Depois do primeiro boot, use
`revacholctl switch` ou uma referência `path:` para a cópia editável, que inclui
o arquivo com os UUIDs novos. O Home Manager cria estes links:

| Caminho no home | Destino |
| --- | --- |
| `~/Games/Storage` | `/storage/Jogos` |
| `~/Games/Steam/Local` | `~/.local/share/Steam/steamapps` |
| `~/Games/Steam/Storage` | `/storage/Jogos/Steam/steamapps` |
| `~/Projects/Storage` | `/storage/Projetos` |
| `~/Media/Storage` | `/storage/Media` |
| `~/Estudo/Storage` | `/storage/Estudo` |

Reponha os dados pessoais a partir da sua cópia, inclusive as bibliotecas
de jogos e os wallpapers em `/storage/Media/Wallpapers`. Os links do Steam
passam a abrir quando as bibliotecas correspondentes estiverem no lugar.

### Sistema já instalado ou restauração manual

1. Monte o disco de backup e recupere a cópia do repositório.
2. Confira o hardware gerado e os UUIDs. Para os discos montados no sistema
   novo, use `nixos-generate-config --show-hardware-config` para obter o
   conteúdo de `modules/hosts/_desktop/hardware.local.nix`.
3. Confirme `configDirectory`, o diretório de estudo e o destino do backup no host.
4. Avalie e construa a configuração antes de ativar:

   ```sh
   nix flake check --no-write-lock-file --cores 6 --max-jobs 1 path:.
   nix build --no-write-lock-file --cores 6 --max-jobs 1 \
     path:.#nixosConfigurations.desktop.config.system.build.toplevel
   sudo nixos-rebuild boot --no-write-lock-file --cores 6 --max-jobs 1 --flake path:.#desktop
   ```

5. Após reiniciar e testar o login, restaure documentos e dados dos aplicativos.
   Escolha Umbriel no ReGreet se for preciso selecionar uma sessão.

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
revacholctl build --cores 6 --max-jobs 1
```

Depois de revisar o resultado, prepare a geração para testar no próximo boot:

```sh
revacholctl boot --cores 6 --max-jobs 1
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
