# Revachol

Configuração NixOS + Home Manager com `flake-parts` e `import-tree`, seguindo o
[padrão dendrítico](https://github.com/mightyiam/dendritic).

O desktop oferece Niri, Umbriel e Plasma Wayland, com login pelo greetd + ReGreet.
O ReGreet permite escolher a sessão e memoriza a última escolha de cada usuário.
A preferência NixOS da máquina permanece Niri.

A sessão Umbriel usa o pacote original do nixpkgs e sua configuração inicial
padrão, editável sem rebuild. Consulte [como configurar o Umbriel](docs/umbriel.md).
Depois de aplicar a configuração, escolha **Umbriel** no ReGreet.

## Organização

```text
flake.nix                      # inputs e entrada da flake
modules/
├── flake/                     # inventário, overlays, devshell e verificações
├── hosts/                     # máquinas e identidade compartilhada
│   ├── desktop.nix            # composição, discos, kernel e caminhos da máquina
│   ├── user.nix               # usuário, identidade Git e aplicativos preferidos
│   └── _desktop/              # hardware e ajustes locais de Niri e Noctalia
├── system/                    # base comum, Nix, shell, XDG e manutenção
│   ├── base.nix               # usuário do sistema e integração do Home Manager
│   ├── hardware/              # boot, GPU, áudio, dispositivos e armazenamento
│   ├── services/              # serviços, começando pelo backup
│   └── _scripts/              # implementação do revacholctl
├── desktop/                   # composição e funcionamento do ambiente gráfico
│   ├── workstation.nix        # composição comum de uma máquina de uso cotidiano
│   ├── session.nix            # integração das sessões e chaveiro
│   ├── login.nix              # greetd + ReGreet
│   ├── niri.nix               # compositor e ativação do Noctalia
│   ├── umbriel.nix            # sessão Umbriel e configuração editável
│   ├── noctalia.nix           # shell e utilitários usados pelo Niri
│   ├── plasma.nix             # sessão Plasma
│   ├── _niri/                 # KDL editável: layout, atalhos e regras de janelas
│   ├── _umbriel/              # TOML editável com o ponto de partida upstream
│   └── appearance/            # todas as integrações de tema e seus recursos
│       ├── theme.nix          # Stylix, fontes e cursor
│       ├── niri.nix           # cores do compositor
│       ├── noctalia.nix       # paleta e preferências da interface
│       ├── apps.nix           # Kitty, Sidemark e apresentação do MangoHud
│       ├── _themes/           # paletas Base16
│       └── _noctalia/         # preferências TOML do painel e widgets
└── apps/                      # aplicativos e atividades do usuário
    ├── common.nix             # apps comuns, Kitty e associações MIME
    ├── git.nix                # preferências Git compartilhadas também com a base
    ├── development.nix        # linguagens, ferramentas, agentes e direnv
    ├── containers.nix         # engine e CLI reutilizáveis também no homelab
    ├── gaming.nix             # jogos e medição de desempenho
    ├── media.nix              # aplicativos de mídia
    └── study/                 # leitura, anotações, Pi e recursos em _pi/
packages/                      # receitas, patches e overrides
tests/                         # comportamento dos comandos de manutenção
docs/recovery.md               # backup, restauração e retorno de geração
```

A árvore tem cinco ramos principais. Hardware e serviços são partes do sistema;
aparência é parte do ambiente gráfico; ferramentas, estudo e lazer são partes
do uso dos aplicativos. Cada ramo agrupa assuntos relacionados antes de abrir
subpastas. Preferências curtas e usadas juntas compartilham um arquivo:
`apps/common.nix` reúne instalação e associações dos apps comuns;
`apps/development.nix` reúne ferramentas e agentes. `study/` tem uma subpasta
porque o Pi precisa de módulos, extensões e documentos auxiliares.

Essa organização adapta os agrupamentos de
[Keenan Weaver](https://github.com/keenanweaver/nix-config/tree/dendritic/modules)
e a hierarquia `features/desktop` e `features/system` de
[tuxy](https://github.com/tuxy/nixos#project-structure) ao tamanho desta configuração.
O [padrão dendrítico original](https://github.com/mightyiam/dendritic#file-path-independence)
permite mover os módulos e dividi-los conforme crescem. A quantidade de pastas
é uma escolha de navegação do projeto.

Cada arquivo Nix descoberto em `modules/` é um módulo de flake-parts. Arquivos e
diretórios iniciados por `_` são helpers ou recursos importados explicitamente.
As receitas em `packages/` usam `callPackage` e overlays normalmente.

Os arquivos são separados por responsabilidade, mas podem contribuir para o
mesmo módulo: `system/base.nix`, `system/nix.nix` e `system/shell.nix` formam
`nixos.base`; `desktop/niri.nix` e `desktop/appearance/niri.nix` contribuem
para o recurso `niri`.
Criar um arquivo que contribui para um recurso já selecionado amplia esse
recurso. Criar outro nome de módulo exige selecioná-lo explicitamente.

A pasta define onde procurar uma configuração; o nome do módulo define quando
ela é aplicada. As personalizações em `desktop/appearance/apps.nix` contribuem para
`applications`, `study` e `gaming`, respectivamente. Selecionar a aparência
compartilhada não instala esses aplicativos nem ativa sessões adicionais.
Helpers e recursos ficam dentro da área à qual pertencem, com prefixo `_`.

A composição comum fica em `desktop/workstation.nix`: base, áudio, dispositivos,
armazenamento, infraestrutura gráfica, aplicativos, aparência e ReGreet.
O host mantém as escolhas locais, como GPU, periféricos específicos, sessões,
kernel, discos e caminhos. O módulo `desktop` cuida da integração das sessões,
com NetworkManager, GNOME Keyring e serviços de configuração gráfica.

A seleção NixOS de um recurso conecta sua parte Home Manager por
`home-manager.sharedModules`. O host escolhe Niri, Plasma, desenvolvimento,
jogos e backup uma vez. Estudo é um recurso Home Manager selecionado no host.
A base também configura Home Manager para o usuário compartilhado.

## Responsabilidades

| Área | Onde configurar |
| --- | --- |
| Máquina, discos e recursos selecionados | `modules/hosts/desktop.nix` |
| Identidade e aplicativos preferidos | `modules/hosts/user.nix` |
| Git e Zsh | `modules/apps/git.nix` e `modules/system/shell.nix` |
| Base para qualquer máquina | `modules/system/`, módulo `base` |
| Áudio, entrada, energia e discos | `modules/system/hardware/`, módulos `audio`, `devices` e `storage` |
| Infraestrutura das sessões | `modules/desktop/session.nix`, módulo `desktop` |
| Login | `modules/desktop/login.nix`, módulo `regreet` |
| Funcionamento de Niri e Noctalia | `modules/desktop/niri.nix`, módulo `niri` |
| Sessão Umbriel e configuração editável | `modules/desktop/umbriel.nix` e `modules/desktop/_umbriel/config.toml` |
| Plasma e integração do cofre de senhas | `modules/desktop/plasma.nix` |
| Tema, fontes e cursor | `modules/desktop/appearance/theme.nix`, módulo `appearance` |
| Integrações visuais das sessões e apps | `modules/desktop/appearance/` |
| Aplicativos comuns, Kitty e MIME | `modules/apps/common.nix`, módulo `applications` |
| Ferramentas e agentes | `modules/apps/development.nix`, módulo `development` |
| Engine e CLI de containers | `modules/apps/containers.nix`, módulo `containers` |
| Estudo e Pi | `modules/apps/study/`, módulo Home Manager `study` |
| Jogos e MangoHud | `modules/apps/gaming.nix`, módulo `gaming` |
| Backup e suas fontes adicionais | `modules/system/services/backups.nix` e o host |

O Niri continua usando o arquivo editável
`modules/desktop/_niri/config.kdl`, ligado fora da store. O caminho do repositório
vem de `revachol.inventory.hosts.<máquina>.configDirectory`; o padrão é
`<home do usuário>/.revachol`. Mantenha essa cópia disponível para a recarga do Niri.

O arquivo compartilhado carrega `~/.config/niri/host.kdl`, gerado pelo Home Manager.
No desktop, seu conteúdo vem de `hosts/_desktop/niri.kdl`; a configuração comum
fornece um arquivo vazio para outras máquinas. Os ajustes locais do Noctalia vêm
de `hosts/_desktop/noctalia.toml`: brilho do monitor, posições de widgets e caminhos
dos wallpapers. Preferências gerais da interface continuam em `desktop/appearance/`.

O tema central fornece as cores; as integrações visuais de Niri, Noctalia, Kitty,
Sidemark e MangoHud ficam em `desktop/appearance/`, mantendo a seleção do recurso que
as utiliza. Atalhos, inicialização e regras de janelas ficam com o compositor;
pacotes, comportamento dos apps e associações de arquivos ficam em suas áreas.
Preferências pequenas de vários aplicativos compartilham `desktop/appearance/apps.nix`.
Niri e Plasma compartilham o GNOME Keyring. O greetd usa a pilha PAM de login
para desbloqueá-lo.

## Home e dados

O módulo `home-layout.nix` declara os caminhos XDG: configurações em
`~/.config`, cache em `~/.cache`, dados em `~/.local/share` e estado em
`~/.local/state`. As pastas pessoais existentes em inglês são preservadas.
Sua criação automática só acompanha o ambiente gráfico.

O Git usa `~/.config/git/config`, com o nome e email declarados em `hosts/user.nix`.
O Zsh usa `~/.config/zsh`, mantendo o prompt e a inicialização de completions do
NixOS. O pequeno `~/.zshenv` gerado pelo Home Manager encaminha o shell para essa
pasta. Aliases de manutenção continuam declarados em `system/shell.nix`.

O npm usa `~/.cache/npm`. Python 3.13 ou superior usa
`~/.local/state/python/history`; o Zsh usa `~/.local/state/zsh/history`.
Os históricos antigos são copiados uma vez, se o destino ainda não existir, e
os originais permanecem disponíveis. As mudanças valem nas novas sessões após
ativar a geração.

Na ativação, arquivos regulares antigos `~/.gitconfig` e `~/.zshrc` são movidos para
`~/.local/state/revachol/legacy/`, com backups numerados em caso de repetição.
Links existentes são preservados. Os demais diretórios legados, como `~/.npm`,
continuam disponíveis para uma revisão individual.

Configurações declarativas ficam no repositório; dados mutáveis dos apps e
credenciais permanecem fora da Nix store. Diretórios de estudo e backup
específicos da máquina são definidos no host.

## Uso diário

Depois de ativar esta configuração, `revacholctl` funciona de qualquer pasta:

```sh
revacholctl fmt
revacholctl check
revacholctl build
revacholctl diff
revacholctl boot
revacholctl switch
revacholctl update nixpkgs home-manager stylix
revacholctl status
```

`build` e `diff` guardam o resultado em `~/.local/state/revachol/system`.
`boot` prepara a geração para a próxima inicialização; `switch` aplica agora.
Para a primeira troca de gerenciador de login, prefira `boot` e reinicie quando
puder testar o login. A sessão gráfica atual permanece em uso até então.

`REVACHOL_DIR` e `REVACHOL_HOST` permitem usar outra cópia ou construir outro
host. Os aliases `update`, `nix-rebuild` e `revachol` continuam disponíveis.
`configuration.nix` abre o host; `home.nix` abre `modules/hosts/user.nix`.
`sleep` volta a ser o comando normal do shell; o desligamento agendado usa
`desligar-em-2h`.

Os inputs continuam fixados pelo mesmo `flake.lock`. Atualize-os em uma mudança
separada da reorganização dos módulos. A manutenção faz GC semanal com retenção
de gerações de 30 dias e otimização semanal da store.

## Validação antes da primeira ativação

Arquivos novos precisam estar conhecidos pelo Git para entrar numa flake
baseada em Git. Durante uma edição ainda não adicionada, use `path:.`:

```sh
nix fmt
nix flake check path:.
nix build path:.#nixosConfigurations.desktop.config.system.build.toplevel
sudo nixos-rebuild boot --flake path:.#desktop
```

`nix flake check` e `revacholctl check` avaliam o desktop e duas composições de teste:
uma base sem interface e uma workstation com Niri/ReGreet, sem Plasma, jogos,
estudo ou desenvolvimento. Os checks validam o KDL das duas configurações gráficas,
a migração de preferências e históricos em dados de teste e os comandos do
`revacholctl`. O build do sistema inclui ShellCheck no comando gerado pelo Nix.
Use `revacholctl check --no-build` quando quiser somente avaliar.

## Outra máquina

Adicione seu inventário e `nixosConfiguration` em `hosts/`, reutilizando o
usuário. Escolha `workstation` para uma máquina gráfica ou `base` para uma base
sem interface, e importe os recursos desejados. Declare hardware, boot, discos,
kernel e parâmetros locais no host. Os diretórios `_desktop` e futuros
`_<máquina>` guardam o hardware gerado e os trechos locais necessários.
Para Niri e Noctalia, use as mesmas opções Home Manager mostradas no desktop;
os módulos compartilhados não pressupõem `/storage` nem um monitor específico.

Cada host define `system.stateVersion` e o `home.stateVersion` do usuário.
No desktop ambos permanecem em `25.11`: são versões de compatibilidade dos
dados e defaults, não o canal de pacotes.

Para adicionar um notebook, configure energia e hardware conforme o equipamento
real. Para o homelab, componha a base com containers e serviços necessários.
A base não seleciona AMD, sessões gráficas, apps de estudo ou jogos.

O procedimento de backup e recuperação está em [docs/recovery.md](docs/recovery.md).
