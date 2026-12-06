# Revachol

Configuração NixOS + Home Manager com `flake-parts` e `import-tree`, seguindo o
[padrão dendrítico](https://github.com/mightyiam/dendritic).

O desktop oferece Niri, Umbriel e Plasma Wayland, com login pelo greetd + ReGreet.
O ReGreet permite escolher a sessão e memoriza a última escolha de cada usuário.
A preferência NixOS da máquina permanece Niri.

O [registro da refatoração](docs/refatoracao.md) reúne as mudanças, a validação
e as sugestões para continuar o projeto.

## Onde alterar as escolhas principais

| Escolha | Onde editar | Alcance |
| --- | --- | --- |
| Paleta do desktop | [`modules/hosts/desktop.nix`](modules/hosts/desktop.nix), `revachol.appearance.theme` | Nome de um YAML em `desktop/appearance/_themes`, sem a extensão; fornece as cores às integrações do tema. |
| Aplicativos padrão | [`modules/hosts/user.nix`](modules/hosts/user.nix), `apps` | Atalhos `default-*` e associações de arquivos; a instalação continua em `modules/apps/`. |
| Cópia editável do repositório | [`modules/hosts/desktop.nix`](modules/hosts/desktop.nix), `configDirectory` | Caminho usado pelo `revacholctl`, Niri e Umbriel. |
| Projeto de estudo do Pi | [`modules/hosts/desktop.nix`](modules/hosts/desktop.nix), `revachol.pi.directory` no Home Manager | Projeto, registros em `Registro/` e visuais em `viz/`. |
| Relatórios do MangoHud | [`modules/hosts/desktop.nix`](modules/hosts/desktop.nix), `programs.mangohud.settings.output_folder` no Home Manager | Pasta criada a partir dessa mesma opção; Shift esquerdo + F2 inicia ou encerra a captura. |
| Destino e fontes do backup | [`modules/hosts/desktop.nix`](modules/hosts/desktop.nix), `revachol.backup` | `directory`: destino; `mountPoint`: montagem necessária; `extraPaths`: dados adicionais. |
| Wallpapers desta máquina | [`modules/hosts/_desktop/noctalia.toml`](modules/hosts/_desktop/noctalia.toml), `[wallpaper]` | Diretório de imagens e escolhas por monitor. |
| Disco persistente da VM | Variável `NIX_DISK_IMAGE` ao [iniciar a VM](docs/homelab-vm.md) | Padrão: `${XDG_STATE_HOME:-$HOME/.local/state}/revachol/vm/server.qcow2`. |

Trocar um caminho não move os dados existentes. No Pi, a ativação prepara o novo
projeto; no backup, mudar o destino pode iniciar outro repositório. A configuração
atual inclui `~/.local/state` no backup, abrangendo o disco padrão da VM, e não
inclui `~/Relatorios/MangoHud`.

A paleta central não muda fontes, cursor ou wallpapers. Há exceções atuais:
Noctalia usa fundos pretos com `pure_black_dark`, e as integrações Stylix de
Chromium, Firefox e Zen estão desativadas.

Os arquivos de Niri e Umbriel permanecem editáveis fora da Nix Store por escolha:
isso permite ajustar as sessões sem rebuild. As integrações geradas pelo Nix,
como a paleta, continuam exigindo rebuild. O Git versiona os arquivos editáveis;
voltar uma geração NixOS não restaura o conteúdo deles.

## Sessões e kernel

A sessão Umbriel usa o pacote do nixpkgs, com atalhos inspirados no Niri e a
mesma integração com Noctalia e Stylix. Consulte [como configurar o Umbriel](docs/umbriel.md).
Depois de aplicar a configuração, escolha **Umbriel** no ReGreet.

O desktop usa o CachyOS como kernel padrão. A especialização `cachyos-lts`
oferece o CachyOS LTS como alternativa no menu do systemd-boot; os aplicativos,
serviços e discos são compartilhados entre as duas opções.

O input `nix-cachyos-kernel` acompanha a branch `release` e permanece fixado no
`flake.lock`, incluindo seu próprio Nixpkgs para corresponder aos builds do
cache. Para atualizar apenas esse conjunto, use
`revacholctl update nix-cachyos-kernel`. O cache assinado do mantenedor é
configurado somente no desktop. Alterar a variante ou forçar esse input a seguir
o Nixpkgs principal pode exigir uma compilação local do kernel.

Na primeira construção, enquanto o daemon ainda não conhece esse cache, execute
na raiz do repositório:

```sh
sudo nix build --no-write-lock-file --no-link --cores 6 --max-jobs 1 \
  --option extra-substituters https://cache.lantian.pub/lantian \
  --option extra-trusted-public-keys 'lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ=' \
  path:.#nixosConfigurations.desktop.config.system.build.toplevel
```

Esse comando autoriza o cache assinado somente para a construção. Após ela
terminar, `revacholctl boot --cores 6 --max-jobs 1` registra as duas opções
para o próximo boot. O kernel em execução só muda após reiniciar. Depois de
iniciar a nova geração, o daemon usará o cache declarado no desktop.

## Organização

```text
flake.nix                      # inputs e entrada da flake
modules/
├── flake/                     # inventário, overlays, devshell e verificações
├── hosts/                     # máquinas e identidade compartilhada
│   ├── desktop.nix            # composição, discos, kernel e caminhos da máquina
│   ├── vm.nix                 # laboratório do servidor em QEMU, sem desktop
│   ├── user.nix               # usuário, identidade Git e aplicativos preferidos
│   └── _desktop/              # hardware e ajustes locais de Niri e Noctalia
├── system/                    # base comum, Nix, shell, XDG e manutenção
│   ├── base.nix               # bases comum, pessoal e de servidor
│   ├── hardware/              # boot, GPU, áudio, dispositivos e armazenamento
│   ├── services/              # serviços, começando pelo backup
│   └── _scripts/              # implementação do revacholctl
├── desktop/                   # composição e funcionamento do ambiente gráfico
│   ├── base.nix               # base gráfica: sistema e preferências do usuário
│   ├── login.nix              # greetd + ReGreet
│   ├── niri.nix               # compositor; o KDL compartilhado usa Noctalia
│   ├── umbriel.nix            # sessão Umbriel e configuração editável
│   ├── noctalia.nix           # shell e utilitários usados pelo Niri
│   ├── plasma.nix             # sessão Plasma
│   ├── _niri/                 # KDL editável: layout, atalhos e regras de janelas
│   ├── _umbriel/              # configuração editável e backup da sintaxe antiga
│   └── appearance/            # tema global e integrações das sessões
│       ├── theme.nix          # Stylix, fontes e cursor
│       ├── niri.nix           # cores do compositor
│       ├── noctalia.nix       # paleta e preferências da interface
│       ├── _themes/           # paletas Base16
│       └── _noctalia/         # preferências TOML do painel e widgets
└── apps/                      # aplicativos e atividades do usuário
    ├── applications.nix       # integração NixOS e conexão com o Home Manager
    ├── packages.nix           # lista coletiva de aplicativos pessoais
    ├── default-apps.nix       # aplicativos preferidos e associações de arquivos
    ├── kitty.nix              # comportamento e aparência do terminal
    ├── jamesdsp.nix           # JamesDSP e sua inicialização automática
    ├── vesktop.nix            # Vesktop e ajuste do volume do microfone
    ├── vivaldi.nix            # Vivaldi do nixpkgs e chaveiro compartilhado
    ├── git.nix                # preferências Git da base pessoal
    ├── development.nix        # linguagens, ferramentas, agentes e direnv
    ├── containers.nix         # engine e CLI reutilizáveis também no homelab
    ├── gaming.nix             # jogos e medição de desempenho
    ├── media.nix              # aplicativos de mídia
    └── study/                 # apps.nix (leitura) e pi.nix (agente opcional)
packages/                      # receitas, patches e overrides
tests/                         # comportamento dos comandos de manutenção
docs/recovery.md               # backup, restauração e retorno de geração
```

`flake/inventory.nix` define o formato dos dados, como nome da máquina, plataforma
e aplicativos preferidos. Os valores são preenchidos em `hosts/user.nix` e nos
hosts; os tipos verificam se faltou algum campo. Esse inventário não instala
aplicativos. `flake/checks.nix` reúne verificações executadas por `nix flake check`,
para detectar se uma base passou a trazer recursos indevidos ou gerar arquivos inválidos.

A árvore tem cinco ramos principais. Hardware e serviços são partes do sistema;
aparência é parte do ambiente gráfico; ferramentas, estudo e lazer são partes
do uso dos aplicativos. Cada ramo agrupa assuntos relacionados antes de abrir
subpastas. Aplicativos sem configuração própria compartilham `apps/packages.nix`.
Kitty, JamesDSP e Vesktop têm arquivos identificados pelo nome, com instalação,
preferências e integrações relacionadas. `apps/development.nix` reúne ferramentas
e agentes. `study/` tem uma subpasta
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
mesmo módulo: `system/base.nix` e `system/nix.nix` formam `nixos.base`;
`system/shell.nix` contribui para `nixos.personalbase`;
`desktop/niri.nix` e `desktop/appearance/niri.nix` contribuem
para o recurso `niri`.
Criar um arquivo que contribui para um recurso já selecionado amplia esse
recurso. Criar outro nome de módulo exige selecioná-lo explicitamente.

A pasta define onde procurar uma configuração; o nome do módulo define quando
ela é aplicada. `apps/packages.nix`, `apps/kitty.nix`, `apps/default-apps.nix`,
`apps/jamesdsp.nix`, `apps/vesktop.nix` e `apps/vivaldi.nix` contribuem para o mesmo módulo Home Manager
`applications`. O host continua selecionando `nixos.applications`, que conecta
essa parte do usuário e habilita o suporte de sistema a AppImages. Não há uma
nova seleção por aplicativo no host.
Helpers e recursos ficam dentro da área à qual pertencem, com prefixo `_`.

Para apenas instalar outro aplicativo pessoal, acrescente-o a `apps/packages.nix`.
Para configurar um aplicativo, use seu módulo `programs.<nome>` do Home Manager
quando disponível; muitos desses módulos já instalam o pacote ao habilitá-lo,
como no Kitty. Um arquivo próprio faz sentido quando há preferências ou
integrações que merecem um lugar identificável. Use blocos nomeados por finalidade,
como comportamento, aparência e integração; listas pequenas podem continuar juntas.

Os aplicativos padrão são escolhidos em `hosts/user.nix`, no bloco `apps`.
`apps/default-apps.nix` usa a mesma escolha nas associações MIME e nos comandos
`default-browser`, `default-terminal`, `default-filemanager`, `default-musicplayer`,
`default-imageviewer` e `default-pdf`. Esses comandos abrem a entrada `.desktop`
instalada usando `gtk-launch`, sem depender do compositor. O aplicativo precisa
estar instalado e sua entrada disponível na sessão gráfica do usuário.
O campo `desktop` é o identificador real fornecido pelo pacote: por exemplo,
`vivaldi-stable.desktop`; ele não é necessariamente igual ao nome do pacote Nix.

Por exemplo, `default-browser https://example.org` abre a URL no navegador
declarado. Os argumentos aceitos são arquivos/URLs compatíveis com a entrada
`.desktop`; opções específicas, como `default-terminal -e htop`, não são
encaminhadas como na CLI do aplicativo. Mudar o padrão pela interface do Plasma
não modifica essa escolha declarativa no Nix.

Os nomes `niri-browser`, `niri-terminal`, `niri-filemanager`, `niri-musicplayer`
e `niri-imageviewer` permanecem como aliases de compatibilidade dos mesmos
launchers. O KDL editável ainda os utiliza, permitindo preparar esta mudança sem
quebrar a sessão atual ou seus atalhos ao iniciar uma geração anterior. Novos
atalhos e scripts podem usar os nomes compartilhados `default-*` após a ativação.

A composição comum fica em `desktop/base.nix`, no módulo `desktop-base`: base
pessoal, áudio, dispositivos, armazenamento, aplicativos, aparência e ReGreet.
O mesmo arquivo mostra em blocos distintos a infraestrutura NixOS — rede,
chaveiro e serviços de configuração — e as preferências Home Manager, como
diretórios pessoais. O host mantém as escolhas locais: GPU, periféricos, sessões,
atividades, kernel, discos e caminhos. Os antigos `workstation.nix` e
`session.nix` foram reunidos ali; não há dois agregadores com nomes sobrepostos.

Recursos pessoais como Niri, Plasma, desenvolvimento e jogos conectam sua parte
Home Manager por `home-manager.sharedModules`. Containers têm duas seleções
explícitas: `nixos.containers` habilita somente o Podman; `homeManager.containers`
instala os clientes e o Podman Desktop. Assim, um servidor pode usar a engine sem
importar Home Manager ou aplicativos gráficos.

No host, `homeManager.study` seleciona leitores e aplicativos de estudo;
`homeManager.pi` seleciona o agente, o tmux e seu projeto. O diretório desse projeto
fica em `revachol.pi.directory`. Selecionar os aplicativos de estudo não ativa o Pi.
A base pessoal configura Home Manager para o usuário compartilhado.

## Bases compartilhadas

As três bases NixOS são declaradas no mesmo `system/base.nix`, com contribuições
dos arquivos existentes. As bases pessoal e de servidor compartilham `base`:

| Módulo | Responsabilidade |
| --- | --- |
| `base` | Identidade da máquina, localização, teclado e manutenção do Nix |
| `personalbase` | Importa `base`; acrescenta usuário pessoal, Home Manager, ferramentas de terminal, aliases e overlays pessoais |
| `serverbase` | Importa `base`; acrescenta firewall e SSH por chave, sem login de root ou abertura automática de portas |

`base` e `serverbase` não exigem identidade pessoal, Home Manager, cópia editável
do repositório ou overlays de aplicativos. Não selecionam ambiente gráfico,
desenvolvimento, containers ou serviços do homelab. O `configDirectory` do
inventário continua disponível para quem usa o ambiente pessoal, mas não é
necessário para avaliar as bases mínima e de servidor.

`personalbase` permanece utilizável sem interface gráfica; `desktop-base` a
seleciona junto dos recursos gráficos. A parte Home Manager de Git, Zsh e XDG
também se chama `personalbase` e é conectada pela base NixOS pessoal.

Cada host fornece `revachol.host` com `hostname`, `timezone` e `locale`, além da
plataforma e do `system.stateVersion`. A base pessoal recebe também
`revachol.user`, `revachol.host.configDirectory`, `revachol.host.flakeName` e o
`home.stateVersion` do usuário, como no desktop existente.

O host `vm` usa `serverbase` para o [laboratório do homelab](docs/homelab-vm.md),
sem importar o desktop. O host físico OptiPlex ainda depende do levantamento de
hardware. Para acesso SSH, cada host deverá declarar uma conta administrativa
com chave pública e liberar a porta apenas na rede ou interface de administração
escolhida. A VM começa com acesso pelo console local e nenhuma porta encaminhada.
Tailscale, CouchDB, Pi-hole, HTTPS, segredos e backup dos serviços serão recursos
selecionados explicitamente nas etapas seguintes.

## Responsabilidades

| Área | Onde configurar |
| --- | --- |
| Máquina, discos e recursos selecionados | `modules/hosts/desktop.nix` |
| Identidade e aplicativos preferidos | `modules/hosts/user.nix` |
| Git e Zsh | `modules/apps/git.nix` e `modules/system/shell.nix` |
| Base para qualquer máquina | `modules/system/`, módulo `base` |
| Ambiente pessoal e Home Manager | `modules/system/base.nix`, módulo `personalbase`, com contribuições de Nix, shell, Git e XDG |
| Base administrativa de servidor | `modules/system/base.nix`, módulo `serverbase` |
| Áudio, entrada, energia e discos | `modules/system/hardware/`, módulos `audio`, `devices` e `storage` |
| Base e infraestrutura gráfica compartilhada | `modules/desktop/base.nix`, módulo `desktop-base` |
| Login | `modules/desktop/login.nix`, módulo `regreet` |
| Funcionamento do Niri | `modules/desktop/niri.nix`, módulo `niri`; importa Noctalia porque o KDL o utiliza |
| Painel e utilitários do Noctalia | `modules/desktop/noctalia.nix`, módulo `noctalia` |
| Sessão Umbriel e configuração editável | `modules/desktop/umbriel.nix` e `modules/desktop/_umbriel/config.toml` |
| Plasma e integração do cofre de senhas | `modules/desktop/plasma.nix` |
| Tema, fontes e cursor | `modules/desktop/appearance/theme.nix`, módulo `appearance` |
| Integrações visuais das sessões | `modules/desktop/appearance/` |
| Instalação de aplicativos pessoais | `modules/apps/packages.nix`, módulo Home Manager `applications` |
| Comportamento e aparência do Kitty | `modules/apps/kitty.nix` |
| Aplicativos preferidos e associações MIME | `modules/apps/default-apps.nix` |
| Inicialização do JamesDSP e ajuste do Vesktop | `modules/apps/jamesdsp.nix` e `modules/apps/vesktop.nix` |
| Ferramentas e agentes | `modules/apps/development.nix`, módulo `development` |
| Engine e CLI de containers | `modules/apps/containers.nix`, módulo `containers` |
| Leitura e aplicativos de estudo | `modules/apps/study/apps.nix`, módulo Home Manager `study` |
| Pi, tmux e projeto de aprendizagem | `modules/apps/study/pi.nix`, módulo Home Manager `pi` |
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

O tema central fornece as cores. As integrações visuais de Niri e Noctalia ficam
em `desktop/appearance/`. A aparência do Kitty fica em `apps/kitty.nix`, a do
Sidemark em `apps/study/apps.nix` e a do MangoHud em `apps/gaming.nix`, em blocos
identificados junto da configuração de cada recurso. Atalhos, inicialização e
regras de janelas ficam com o compositor.

No Noctalia, `programs.noctalia.customPalettes` gera o arquivo da paleta a partir
das cores do Stylix. O mapeamento está em `desktop/appearance/noctalia.nix`, em
bloco separado das preferências do painel. A integração automática do Stylix
permanece desativada porque usaria outras cores, fonte e preferências; a seleção
central do tema continua controlando a paleta declarada aqui.

Os aplicativos pessoais desse conjunto são instalados pelo Home Manager, incluindo
Discord, Geeqie, Kate, os launchers de jogos e ferramentas como ProtonUp-Qt. Drivers,
integração do Steam, GameMode, suporte a AppImages e ajustes de kernel permanecem
no NixOS.

Os helpers de terminal Xfce/Exo foram removidos: eram usados na época do Thunar,
e Thunar, Exo e `xfce4-settings` não estão na composição atual do desktop.
Os comandos `default-*`, os aliases `niri-*` e as associações MIME continuam
usando os aplicativos escolhidos em `hosts/user.nix`.

O Home Manager continua gerenciando `mimeapps.list` com substituição de um arquivo
local existente na ativação. O autostart do JamesDSP usa o executável do pacote
instalado com `--tray`. O wrapper do Vesktop mantém o argumento do microfone,
pois o módulo Home Manager fixado no lock não oferece `commandLineArgs`;
ele não fixa uma versão própria do aplicativo.

Niri e Plasma compartilham o GNOME Keyring. O greetd usa a pilha PAM de login
para desbloqueá-lo.

## Opções nativas e adaptações locais

Procure primeiro uma opção do NixOS ou Home Manager na versão fixada pelo lock.
Use `programs.<app>.enable`, `settings` e `commandLineArgs` quando expressarem o
comportamento desejado. Uma lista `home.packages` continua adequada para apps
sem preferências declarativas; habilitar outro módulo apenas para instalar um
pacote pode passar a gerenciar arquivos que antes eram editados pelo aplicativo.

Na base atual, o LACT usa `services.lact.enable`; sua configuração continua
editável pelo aplicativo, pois não declaramos `services.lact.settings`. O Plasma
usa `qt.kde.settings` para desabilitar apenas a interface Secret Service do
KWallet, preservando as outras chaves do arquivo. O Home Manager também solicita
a recarga das preferências KDE por DBus, quando a sessão estiver disponível.

O Niri usa o PATH que `niri-session` importa do ambiente de login. O módulo
NixOS fixado já preserva esse ambiente e impede reinícios do compositor durante
rebuilds. O PATH manual com dependências enumeradas foi removido; uma nova
sessão deve ser verificada após a ativação. O Pi usa `runtimeInputs` para declarar
as ferramentas necessárias ao seu comando, mantendo o projeto e os modelos atuais.

Algumas adaptações continuam com uma finalidade específica:

| Trecho | Motivo para manter |
| --- | --- |
| JamesDSP | Autostart aponta para o executável da versão instalada |
| Vesktop | A opção de volume do WebRTC exige argumento de execução sem equivalente no módulo HM fixado |
| Associações MIME | `mimeapps.list` declarativo mantém os padrões escolhidos no inventário; `force` permite substituir uma cópia local |
| Plasma: Baloo e DrKonqi | Ajustes de inicialização existentes; desativar outro serviço não reproduz o mesmo efeito |
| Pi | Projeto, recursos e sessão tmux locais diferem da configuração global oferecida pelo módulo HM |
| Backup | Verificação das origens essenciais, proteção da montagem e preparação da chave |
| Migração XDG | Copia históricos e guarda arquivos legados com backups numerados |
| Overrides de pacotes | Correções específicas ainda presentes nas receitas fixadas; exigem revisão ao atualizar |

Essa separação permite rever cada exceção sem misturá-la com a configuração
normal do aplicativo. Aparência e comportamento podem compartilhar um arquivo
quando os blocos estiverem identificados, como no Kitty e no MangoHud.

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
Links existentes são preservados, inclusive quando o destino de um link de
histórico está indisponível. Os demais diretórios legados, como `~/.npm`,
continuam disponíveis para uma revisão individual.

O Pi aplica as preferências declaradas em `modules/apps/study/pi.nix` à pasta
`.pi` do projeto. Se substituir um `settings.json` alterado, guarda o anterior
como `settings.json.backup` e numera versões anteriores. Links substituídos
também ficam como `.backup`. Se um recurso como `.pi/skills` estiver ocupado por
um diretório local, a preparação do projeto para com uma mensagem indicando
o caminho.

Configurações declarativas ficam no repositório; dados mutáveis dos apps e
credenciais permanecem fora da Nix store. Diretórios de estudo e backup
específicos da máquina são definidos no host.

## Uso diário

Depois de ativar esta configuração, `revacholctl` funciona de qualquer pasta:

```sh
revacholctl fmt
revacholctl check --cores 6 --max-jobs 1
revacholctl build --cores 6 --max-jobs 1
revacholctl diff --cores 6 --max-jobs 1
revacholctl update nixpkgs home-manager stylix
revacholctl status
```

`build` e `diff` guardam o resultado em `~/.local/state/revachol/<host>/system`
por padrão, com um link por máquina. O caminho usa `XDG_STATE_HOME` quando
definido. `diff` mostra a diferença entre o sistema local em execução e o
resultado recém-construído para o host selecionado.
Os argumentos `--cores 6 --max-jobs 1` solicitam seis núcleos por compilação
e um job local por vez para aquele comando.

`revacholctl boot` prepara a geração para a próxima inicialização.
`revacholctl switch` aplica a configuração imediatamente.
Para a primeira troca de gerenciador de login, prefira `boot` e reinicie quando
puder testar o login. A sessão gráfica atual permanece em uso até então.

`REVACHOL_DIR` e `REVACHOL_HOST` permitem usar outra cópia ou construir outro
host. Os aliases `update`, `nix-rebuild` e `revachol` continuam disponíveis.
`configuration.nix` abre o host; `home.nix` abre `modules/hosts/user.nix`.
`sleep` volta a ser o comando normal do shell; o desligamento agendado usa
`desligar-em-2h`.

O comando `update` grava alterações em `flake.lock`. Avaliação, formatação,
build e ativação usam `--no-write-lock-file`. Atualize os inputs em uma mudança
separada da reorganização dos módulos.

## Manutenção e espaço da Store

`modules/system/nix.nix` agenda coleta e otimização semanais. Os timers nativos
são persistentes: se o computador estiver desligado no horário, recuperam a
execução perdida ao serem ativados. A otimização compartilha arquivos idênticos
por hard links; a coleta remove caminhos que nenhuma raiz protege.

O desktop escolhe sua retenção em `modules/hosts/desktop.nix`: antes da coleta,
o Nix mantém as dez gerações mais recentes até a geração selecionada no perfil
do sistema. Se você fizer rollback, as gerações posteriores à selecionada também
são preservadas; nesse caso, podem restar mais de dez. A limpeza é semanal, não
acontece a cada rebuild. A nova política só vale depois de ativar a configuração.

Essa política substitui a exclusão por idade no desktop e atua apenas em
`/nix/var/nix/profiles/system`. Não apaga gerações de outros perfis do usuário.
A base das outras máquinas, incluindo a VM, continua usando 30 dias.
O `configurationLimit = 10` do systemd-boot limita apenas as entradas do menu;
ele não faz essa limpeza do perfil nem da Store.

Links de resultados de builds também protegem seus sistemas e dependências,
mesmo quando estão em `/tmp`. Use `--no-link` em builds descartáveis; quando
precisar conservar um resultado para aplicação, `revacholctl build` e `diff`
reutilizam `~/.local/state/revachol/<host>/system`. Um link no caminho antigo
`~/.local/state/revachol/system` continua valendo como raiz. Remover um link só
permite que uma coleta posterior remova os caminhos sem outras raízes.

Para conferir a manutenção, sem executar limpeza:

```sh
systemctl list-timers nix-gc.timer nix-optimise.timer
journalctl -u nix-gc.service -u nix-optimise.service -n 40
sudo nix-env --profile /nix/var/nix/profiles/system --list-generations
nix-store --gc --print-roots
df -h /nix
```

`nix-collect-garbage` sem `-d` ou `--delete-older-than` coleta caminhos sem raízes
sem excluir gerações. Já remover gerações reduz as opções de rollback. O espaço
liberado não equivale à soma dos tamanhos dos sistemas: eles compartilham pacotes.

## Atualizações e correções de pacotes

O `flake.lock` fixa as versões de todos os inputs para permitir reconstrução e
rollback. Manter esse arquivo é necessário; evite buscar versões "latest" durante
a avaliação ou adicionar caminhos absolutos da Nix store à configuração.
Versione o lock e as mudanças de configuração correspondentes juntos: voltar
apenas o lock pode reintroduzir uma receita antiga cujo override já foi removido.

O Codex CLI usa `pkgs.codex` do Nixpkgs. O input `codex-desktop-linux` fornece a
aplicação gráfica e tem manutenção independente. Um flake adicional para o CLI
só faz sentido se oferecer uma vantagem verificada, como um binário mantido que
evite uma compilação local cara. Ele também precisa permanecer fixado no lock.

O Vivaldi usa a versão, fonte e hash do Nixpkgs fixado no lock. O arquivo
`modules/apps/vivaldi.nix` habilita o módulo nativo `programs.vivaldi` do Home
Manager e configura `commandLineArgs`: mantém as opções gráficas existentes e
seleciona `gnome-libsecret` para usar o GNOME Keyring tanto no Niri quanto no
Plasma. O módulo instala o pacote configurado; o launcher compartilhado abre a
entrada `.desktop` dessa instalação. Não há overlay próprio nem uma versão local
fixada fora do lock.
A base gráfica habilita o chaveiro e a integração do Plasma evita que o KWallet
assuma a mesma interface Secret Service. Essa configuração não migra nem apaga
dados de perfis ou de chaveiros existentes.

Correções locais ficam em `packages/overrides/`. Todos os cinco overrides usam
a versão e a fonte do pacote no nixpkgs fixado pelo lock; não são versões
independentes dos aplicativos. Os comentários indicam a versão investigada,
o problema tratado e quando revisar a correção.

| Arquivo | Correção local e condição para retirada |
| --- | --- |
| `dwarfs.nix` | Encerramento da thread no caminho de erro da extração; revisar com uma correção upstream e os testes que falhavam |
| `gearlever.nix` | Helper de offset e metadados alternativos para AppImages; retirar quando a receita e o extrator cobrirem ambos |
| `github-desktop.nix` | URLs de protocolo no Linux e templates do Git integrado; revisar as duas partes independentemente |
| `liborbispkg.nix` | Leitura completa de setores comprimidos; retirar quando o código upstream garantir o preenchimento do setor |
| `qimgv.nix` | Identificador Qt sem a extensão `.desktop`; retirar quando a fonte trouxer essa correção |

Somente o DwarFS possui uma condição explícita de versão e arquitetura:
`0.15.8` em `x86_64-linux`. Nas outras receitas, a correção continua sendo
aplicada após atualizar o lock e precisa ser revisada. Não condicione uma
correção a commits sem relação com o pacote afetado. Ao atualizar qualquer um
desses pacotes, confira novamente a fonte e a receita antes de retirar o override.

As substituições literais usam `--replace-fail`: se o trecho esperado mudar ou
desaparecer, o build para e solicita revisão. Patches também podem falhar quando
o código mudar; isso não prova sozinho que o problema foi resolvido. O qimgv
antes usava `--replace`, que apenas avisava quando não encontrava o trecho.

No DwarFS, `ctest --parallel 1` serializa apenas os testes do pacote. A compilação
e os demais builds seguem as opções de recursos do Nix. Os testes existentes
continuam habilitados; este lote não migra sua execução para outro hook.

Valide uma atualização em etapas, usando sempre o mesmo lock e o mesmo host:

```sh
revacholctl update nixpkgs home-manager stylix
nix flake check --no-build --no-write-lock-file --cores 6 --max-jobs 1 path:.
nix build --dry-run --no-write-lock-file --cores 6 --max-jobs 1 \
  path:.#nixosConfigurations.desktop.config.system.build.toplevel
revacholctl build --cores 6 --max-jobs 1
revacholctl diff --cores 6 --max-jobs 1
```

O `--dry-run` mostra o trabalho previsto sem construir; `check --no-build` valida
a avaliação, mas nenhum deles substitui o build. `build` mantém o resultado em
`~/.local/state/revachol/<host>/system`, evitando perder uma construção concluída numa
coleta de lixo. Antes de ativar, confirme que o lock e a configuração ainda são
os mesmos que foram construídos. `switch` aplica as alterações ao sistema.

## Validação antes da primeira ativação

Arquivos novos precisam estar conhecidos pelo Git para entrar numa flake
baseada em Git. Durante uma edição ainda não adicionada, use `path:.`:

```sh
nix flake check --no-write-lock-file --cores 6 --max-jobs 1 path:.
nix build --no-write-lock-file --cores 6 --max-jobs 1 \
  path:.#nixosConfigurations.desktop.config.system.build.toplevel
```

`nix flake check` e `revacholctl check` avaliam o desktop, a base mínima, a base de
servidor, a base pessoal sem interface e bases gráficas com Niri ou Umbriel. As bases
mínima e de servidor são verificadas sem usuário pessoal ou Home Manager, sem
overlays pessoais, ferramentas pessoais, sessões gráficas, jogos ou Podman. O
check do servidor também impede abertura automática das portas de administração
e autenticação SSH por senha ou como root.

Os checks validam o KDL do Niri, o TOML do Umbriel, a migração de preferências e
históricos, a proteção das configurações do Pi e os comandos do `revacholctl`.
Os testes de arquivos usam dados temporários. O build do sistema
inclui ShellCheck no comando gerado pelo Nix. As composições de base usam
`boot.isContainer` apenas para avaliar sem inventar discos ou bootloader; não são
testes de inicialização de VM. Use `revacholctl check --no-build` quando quiser
somente avaliar.

## Outra máquina

Adicione seu inventário e `nixosConfiguration` em `modules/hosts/`. Escolha
`desktop-base` para uma máquina gráfica, `personalbase` para seu ambiente pessoal
sem interface, `serverbase` para um servidor ou `base` para o sistema comum mínimo.
Importe os demais recursos desejados. Declare hardware, boot, discos,
kernel e parâmetros locais no host. Os diretórios `_desktop` e futuros
`_<máquina>` guardam o hardware gerado e os trechos locais necessários.
Para Niri e Noctalia, use as mesmas opções Home Manager mostradas no desktop;
os módulos compartilhados não pressupõem `/storage` nem um monitor específico.

Cada host define `system.stateVersion`; quem usa Home Manager também define
o `home.stateVersion` do usuário.
No desktop ambos permanecem em `25.11`: são versões de compatibilidade dos
dados e defaults, não o canal de pacotes.

Para adicionar um notebook, configure energia e hardware conforme o equipamento
real. Para o homelab, componha `serverbase` com os serviços nativos necessários.
A base do servidor não seleciona containers, AMD, sessões gráficas, apps de
estudo ou jogos. Os hosts VM e OptiPlex reutilizarão os módulos de serviços,
mantendo hardware, rede, armazenamento e credenciais próprios.

O procedimento de backup e recuperação está em [docs/recovery.md](docs/recovery.md).
