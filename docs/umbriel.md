# Umbriel

O módulo `modules/desktop/umbriel.nix` habilita `programs.umbriel` do NixOS.
O pacote e o portal vêm do nixpkgs fixado em `flake.lock`, sem patches locais.
A sessão fica disponível no ReGreet; a preferência da máquina continua Niri.

## Configuração editável

Edite `modules/desktop/_umbriel/config.toml`. Ele contém os atalhos, a
configuração de teclado e mouse e a inicialização do Noctalia.
Para consultar a versão escolhida pelo lock, sem depender de uma versão
copiada nesta documentação:

```sh
nix eval --raw --no-write-lock-file \
  path:.#nixosConfigurations.desktop.config.programs.umbriel.package.version
```

`config.backup.toml` guarda a configuração anterior, com a sintaxe de atalhos
do Umbriel antigo. Se voltar a uma geração que usa essa sintaxe, selecione o
backup explicitamente com `umbriel -c <caminho-para-config.backup.toml>`.
`config-v2.toml` é um link para `config.toml` para manter válidas as gerações
que ainda apontam para o nome anterior.

O Home Manager liga `~/.config/umbriel/config.toml` a esse arquivo por
`mkOutOfStoreSymlink`, como no Niri. O caminho do repositório vem de
`revachol.configDirectory`, normalmente `~/.revachol`.
O Umbriel também carrega `host.toml` e `stylix.toml` ao lado desse link. No
desktop, `modules/hosts/_desktop/umbriel.toml` define o modo, a escala e o VRR do
DP-1, além do destino da mesa digitalizadora. O Home Manager gera `stylix.toml`
com as cores, a fonte e o cursor do tema ativo. Alterações nesses dois arquivos
exigem aplicar a configuração do sistema.

Ao salvar, o Umbriel recarrega as opções que permitem recarga. Opções de
inicialização, como `general.autostart`, exigem sair e entrar na sessão.
Isso não exige rebuild. Confira a sintaxe da configuração com:

```sh
umbriel config validate -c ~/.config/umbriel/config.toml
```

Rebuilds preservam suas edições porque o conteúdo permanece no repositório,
fora da Nix store. O serviço também tem `restartIfChanged = false` e
`stopIfChanged = false`, preservando a sessão em rebuilds normais, como no Niri.
Atualizações do pacote passam a valer na próxima sessão.

## Painel e aplicativos dos atalhos

Umbriel e Niri usam o mesmo módulo do Noctalia, incluindo a paleta e os wallpapers
definidos no desktop. Cada compositor inicia o painel pela própria configuração
de sessão. O `autostart` do Umbriel entra em vigor no próximo login.

`Super+Espaço` abre o launcher, `Print` chama a captura de região e `Super+T`
ou `Super+Enter` abre o terminal padrão do inventário. Os atalhos de mídia,
volume, microfone e brilho usam `Super+Alt` no lugar do `Mod5` do Niri.

## nixpkgs ou flake oficial

Para esta configuração, o nixpkgs é a opção mais simples: fornece pacote,
sessão e portal juntos e acompanha o lock já usado pelo sistema. Atualizações
seguem o input `nixpkgs`.

O [flake oficial](https://docs.noctalia.dev/umbriel/installation/#nixos) é útil
para acompanhar correções e recursos upstream independentemente do nixpkgs.
Ele acrescenta um input e um ciclo de atualização próprio. O projeto oferece
cache binário e a branch `cachix`; para usar esse cache, sua documentação orienta
a manter o nixpkgs próprio do flake, sem `inputs.nixpkgs.follows`.

A configuração editável e a recarga são independentes da origem do pacote.
A documentação atual pode usar uma sintaxe mais nova que a versão fixada.
Consulte a revisão do código escolhida pelo pacote com:

```sh
nix eval --raw --no-write-lock-file \
  path:.#nixosConfigurations.desktop.config.programs.umbriel.package.src.rev
```

Use essa revisão no [repositório do Umbriel](https://github.com/noctalia-dev/umbriel)
para consultar a referência correspondente ao seu lock.

## Aplicação e verificação

A instalação e a alteração da integração NixOS exigem um rebuild:

```sh
sudo nixos-rebuild switch --no-write-lock-file --cores 6 --max-jobs 1 --flake path:.#desktop
```

Depois, escolha Umbriel no ReGreet. Edições posteriores no TOML dispensam rebuild.

Os checks validam o TOML e seus includes com o binário do pacote. Eles avaliam
o desktop e uma base gráfica com Umbriel e Noctalia:

```sh
nix build --no-write-lock-file --cores 6 --max-jobs 1 \
  path:.#checks.x86_64-linux.umbriel-desktop \
  path:.#checks.x86_64-linux.desktop-umbriel-minimal
```

Referências: [configuração e recarga](https://docs.noctalia.dev/umbriel/configuration/),
[instalação oficial](https://docs.noctalia.dev/umbriel/installation/).
