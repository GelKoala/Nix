# Umbriel

O módulo `modules/desktop/umbriel.nix` habilita `programs.umbriel` do NixOS.
O pacote e o portal vêm do nixpkgs fixado em `flake.lock`, sem patches locais.
A sessão fica disponível no ReGreet; a preferência da máquina continua Niri.

## Configuração editável

Edite `modules/desktop/_umbriel/config-v2.toml`. O conteúdo foi baseado na
configuração original do pacote `0-unstable-2026-10-06`, com a sintaxe dos
atalhos adaptada para o pacote `0-unstable-2026-11-03` do lock atual.
Você pode personalizá-lo diretamente.

O arquivo anterior, `modules/desktop/_umbriel/config.toml`, permanece intacto
para a geração antiga. As duas versões do Umbriel usam sintaxes incompatíveis;
preservar os dois caminhos evita alterar a sessão atual ou quebrar seus atalhos
ao voltar de geração. Escolha o arquivo correspondente à geração usada.

O Home Manager liga `~/.config/umbriel/config.toml` a esse arquivo por
`mkOutOfStoreSymlink`, como no Niri. O caminho do repositório vem de
`revachol.configDirectory`, normalmente `~/.revachol`.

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

A configuração inicial do pacote contém atalhos para Kitty e Noctalia, mas
deixa o autostart a seu critério. As integrações de tema, shell e monitor podem
ser acrescentadas no TOML conforme sua preferência.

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
A documentação atual pode usar uma sintaxe mais nova que a versão fixada;
o [código fixado](https://github.com/noctalia-dev/umbriel/tree/e0da106317b10831e709618f52cc00bd7a9dc793)
é a referência para essa versão.

## Aplicação e verificação

A instalação e a alteração da integração NixOS exigem um rebuild:

```sh
sudo nixos-rebuild switch --flake path:.#desktop
```

Depois, escolha Umbriel no ReGreet. Edições posteriores no TOML dispensam rebuild.

Os checks validam o TOML com o binário do pacote e avaliam a composição completa
do desktop e uma base gráfica com Umbriel independente:

```sh
nix build path:.#checks.x86_64-linux.umbriel-desktop \
  path:.#checks.x86_64-linux.desktop-umbriel-minimal
```

Referências: [configuração e recarga](https://docs.noctalia.dev/umbriel/configuration/),
[instalação oficial](https://docs.noctalia.dev/umbriel/installation/).
