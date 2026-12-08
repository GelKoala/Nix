# Revachol

Configuração do NixOS e do Home Manager com `flake-parts` e `import-tree`.
O desktop usa Umbriel com Noctalia e login pelo ReGreet. A VM
serve para preparar o homelab que vai rodar no OptiPlex. As duas máquinas usam
o mesmo `flake.nix` e `flake.lock`.

## Onde alterar as escolhas principais

| Quero mudar | Onde editar |
| --- | --- |
| Paleta do desktop | [Tema](modules/desktop/appearance/theme.nix), `default` de `revachol.appearance.theme`. Use o nome de um [YAML de tema](modules/desktop/appearance/_themes) sem a extensão. |
| Fontes e cursor | [Tema](modules/desktop/appearance/theme.nix), `stylix.fonts` e `stylix.cursor`. |
| Navegador, leitor de PDF, terminal e outros apps padrão | [Usuário](modules/hosts/user.nix), bloco `apps`. Use o identificador da entrada `.desktop` de cada aplicativo. |
| Adicionar um app pessoal | [Lista de pacotes](modules/apps/packages.nix) para apps sem preferências declarativas. As preferências dos apps configurados ficam em [apps](modules/apps). |
| Atalhos e ajustes do Umbriel | [TOML editável](modules/desktop/_umbriel/config.toml). [Guia do Umbriel](docs/umbriel.md#configuração-editável) |
| Wallpapers e widgets desta máquina | [Noctalia do desktop](modules/hosts/_desktop/noctalia.toml). |
| Links para jogos, projetos, mídia e estudo | [Desktop](modules/hosts/desktop.nix), bloco `home.file`. |
| Local da cópia editável usada pelo Umbriel e pelo `revacholctl` | [Desktop](modules/hosts/desktop.nix), `configDirectory`. |
| Projeto de estudo do Pi | [Desktop](modules/hosts/desktop.nix), `revachol.pi.directory` no Home Manager. O projeto guarda registros em `Registro/` e visuais em `viz/`. |
| Relatórios do MangoHud | [Desktop](modules/hosts/desktop.nix), `programs.mangohud.settings.output_folder` no Home Manager. Use Shift esquerdo + F2 para iniciar ou encerrar a captura. |
| Destino e origens do backup | [Desktop](modules/hosts/desktop.nix), `revachol.backup`. `directory` é o destino, `mountPoint` é a montagem necessária e `extraPaths` lista as origens adicionais. |
| Disco persistente da VM | Variável `NIX_DISK_IMAGE` ao iniciar a VM. Por padrão, o disco fica em `${XDG_STATE_HOME:-$HOME/.local/state}/revachol/vm/server.qcow2`. [Guia da VM](docs/homelab-vm.md#iniciar) |

Mudar um caminho prepara o novo destino conforme o serviço. Se precisar levar
os dados existentes, mova ou restaure os arquivos separadamente. Confira as
origens protegidas antes de mudar o backup. [Guia de recuperação](docs/recovery.md#origens-essenciais-e-opcionais)

O Umbriel lê a configuração editável da cópia em `configDirectory` e
recarrega as opções compatíveis ao salvar. Cores geradas pelo Nix e
ajustes declarados no host entram por rebuild. Para recuperar uma versão dos
arquivos editáveis, use o Git ou o backup. [Sessões e dados locais](docs/manutencao.md#sessões-e-dados-locais)

### Aplicativos padrão

O inventário define Helium para `Mod+B` e links web, com LibreWolf como segunda
opção. Luciole abre pastas e atende a `Mod+E`. Foot fica em `Mod+T`, Swayimg
abre imagens e atende a `Mod+I`, e mpv abre áudio e vídeo e atende a `Mod+M`.
Sioyek abre PDFs e Zed abre texto simples e formatos comuns de código.
O comando `default-browser https://example.org` abre a URL no navegador padrão.
[Inventário](modules/hosts/user.nix) · [Atalhos e associações](modules/apps/default-apps.nix)

## Organização

```text
flake.nix e flake.lock        # Entradas da flake e suas revisões fixadas
modules/
├── flake/                   # Inventário, overlays, ambientes e verificações
├── hosts/                   # Desktop, VM e identidade compartilhada
├── system/                  # Bases, hardware e serviços NixOS
├── desktop/                 # Login, sessões e aparência
│   └── appearance/
│       ├── theme.nix        # Paleta, fontes e cursor do Stylix
│       └── noctalia.nix     # Paleta do Noctalia
└── apps/                    # Aplicativos e preferências do usuário
packages/                    # Receitas e correções de pacotes
tests/                       # Testes de scripts e migrações
docs/                        # Guias de uso, manutenção e recuperação
```

Os arquivos em `hosts/` escolhem a composição de cada máquina. Em
`system/base.nix` ficam as bases comum, pessoal e de servidor. O desktop usa
`desktop-base` para áudio, login, aparência e aplicativos. A VM usa
`serverbase` para firewall e SSH por chave. [Bases disponíveis](docs/manutencao.md#adicionar-uma-máquina)

O `import-tree` encontra os módulos de flake-parts em `modules/`. Pastas e
arquivos com prefixo `_` guardam recursos usados por caminho explícito. Vários
arquivos podem contribuir para um mesmo módulo. `desktop/noctalia.nix`
habilita o painel e `desktop/appearance/noctalia.nix` gera sua paleta.
[Padrão dendrítico](https://github.com/mightyiam/dendritic#file-path-independence)

Os agrupamentos seguem algumas escolhas já usadas em outras configurações
dendríticas. [Keenan Weaver](https://github.com/keenanweaver/nix-config/tree/dendritic/modules) · [tuxy](https://github.com/tuxy/nixos#project-structure)

## Uso diário

Com o `revacholctl` instalado, estes comandos funcionam de qualquer pasta.

```sh
revacholctl status
revacholctl fmt
revacholctl check --cores 6 --max-jobs 1
revacholctl build --cores 6 --max-jobs 1
revacholctl diff --cores 6 --max-jobs 1
```

`check` verifica a configuração. `build` constrói a geração e `diff` compara
esse resultado com o sistema local em execução. Use `REVACHOL_HOST` para
escolher uma máquina e `REVACHOL_DIR` para escolher outra cópia da configuração.
[Atualizações](docs/manutencao.md#atualizações) · [Primeira ativação](docs/manutencao.md#verificações-e-primeira-ativação)

## Reinstalar o desktop

No NixOS live em modo UEFI, monte a raiz em `/mnt`, a EFI em `/mnt/boot` e o
SSD de dados em `/mnt/storage`. A partir daí a instalação do repositório e a
preparação da conta são feitas com um comando:

```sh
sudo nix --extra-experimental-features 'nix-command flakes' run github:GelKoala/Nix#install-desktop
```

O instalador detecta os novos UUIDs, deixa a cópia editável em `~/.revachol`
e pede a senha da conta. Após reiniciar, use `revacholctl switch` para incluir
o hardware local nos próximos rebuilds.
[Montagens, links e recuperação de dados](docs/recovery.md#reinstalar-ou-migrar)

## Guias

- Atualizações, verificações, kernel, coleta e correções de pacotes. [Manutenção](docs/manutencao.md)
- Backups, restauração, instalação e rollback. [Recuperação](docs/recovery.md)
- Inicialização da VM e preparação do OptiPlex. [Laboratório](docs/homelab-vm.md)
- Sessão, configuração editável e atalhos do Umbriel. [Umbriel](docs/umbriel.md)
- Histórico da reorganização e validações registradas. [Refatoração](docs/refatoracao.md)
