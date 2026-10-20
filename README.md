# Revachol

Configuração NixOS + Home Manager organizada por recursos com `flake-parts` e
`import-tree`, seguindo o [padrão dendrítico](https://github.com/mightyiam/dendritic).
A máquina `desktop` usa Niri por padrão e também oferece Plasma em Wayland.

## Organização

```text
flake.nix                      # inputs e entrada da flake
modules/
├── flake/                     # infraestrutura, esquema do inventário e overlays
├── hosts/desktop.nix           # dados da máquina, discos extras e montagem do sistema
├── hosts/_desktop/            # hardware gerado pelo NixOS
├── users/gelkola.nix           # identidade e aplicativos preferidos
├── profiles/workstation.nix    # seleção explícita dos recursos NixOS e Home Manager
├── system/                    # identidade, boot, Nix, shell, GPU e armazenamento
├── desktop/                   # sessão, áudio, dispositivos, Niri e aplicativos
│   ├── _niri/                 # configuração KDL e ajustes do Noctalia
│   └── appearance/            # tema, fontes e integração visual
├── development/               # ferramentas, containers, estudo e agentes
│   └── agents/_pi/            # textos e adaptação das extensões do Pi
└── leisure/                   # jogos e mídia
packages/                      # receitas locais e overrides de pacotes
```

Cada `.nix` descoberto em `modules/` é um módulo de flake-parts. Um recurso pode
contribuir para `flake.modules.nixos.<nome>` e
`flake.modules.homeManager.<nome>` no mesmo arquivo. O perfil `workstation`
importa os recursos usados; criar um arquivo não ativa automaticamente seu módulo
NixOS ou Home Manager.

Arquivos e diretórios iniciados por `_` ficam fora da descoberta do `import-tree`.
São dados ou helpers importados explicitamente. `packages/` também fica fora da
árvore de módulos: suas receitas e overlays usam as interfaces normais do nixpkgs.

Organize por responsabilidade, não por quantidade de linhas. Mantenha juntos os
ajustes pequenos do mesmo assunto; separe uma função quando ela tiver configuração
própria. Textos longos, patches e recursos estáticos devem ficar junto do recurso
que os usa, fora do corpo do módulo. Não é necessário criar uma opção `enable`
própria para cada recurso: a lista de imports do perfil já faz essa seleção.

## Onde mudar

- **Aplicativos preferidos e MIME:** `modules/users/gelkola.nix` e
  `modules/desktop/defaults.nix`.
- **Pacotes instalados:** módulos do assunto correspondente; listas gerais de
  aplicativos ficam em `desktop/daily-apps.nix`.
- **Niri e inicialização de aplicativos:** `desktop/_niri/config.kdl`. Esse arquivo
  continua ligado fora da store para permitir edição e recarga direta.
- **Serviços gráficos:** `desktop/session.nix`, `audio.nix` e `devices.nix`.
  O OpenTabletDriver aguarda `graphical-session.target`, servindo tanto Niri
  quanto Plasma. Dependências de inicialização são declaradas por serviço.
- **Tema e fontes:** `desktop/appearance/appearance.nix`; integrações ficam nos
  arquivos vizinhos. A paleta e as preferências do Noctalia são explícitas, por
  isso seu target automático do Stylix está desativado.
- **Pacotes modificados:** `packages/overrides/`. O Vivaldi mantém a versão fixada
  e os argumentos de integração com Wayland e GNOME Keyring. Gear Lever,
  LibOrbisPkg e qimgv mantêm as correções locais.
- **Nova máquina:** declare seu inventário e `nixosConfiguration` em `hosts/`,
  reutilizando um perfil e colocando seu hardware em um diretório `_`.

## Inputs e atualização

`nixpkgs` aponta para `nixos-unstable`; Home Manager e Stylix acompanham `master`.
Os pacotes da configuração usam `pkgs` diretamente, sem um segundo conjunto
`pkgs.unstable`. Inputs externos podem manter dependências próprias no lock.
`flake.lock` fixa as revisões exatas usadas em cada build.

```sh
# Atualizar apenas a base e os módulos que a acompanham
nix flake update nixpkgs home-manager stylix

# Ou atualizar todos os inputs
nix flake update

# Formatar e avaliar
nix fmt
nix flake check --no-build

# Construir o sistema sem ativá-lo
nix build .#nixosConfigurations.desktop.config.system.build.toplevel

# Aplicar a configuração validada
sudo nixos-rebuild switch --flake .#desktop
```

Arquivos novos precisam estar conhecidos pelo Git para participar de uma flake
local baseada em Git. Use `git add` nos arquivos que deseja incluir; para validar
uma árvore ainda não adicionada, use `path:.` como referência da flake.

`system.stateVersion` e `home.stateVersion` permanecem em `25.11`: são versões de
compatibilidade dos dados e defaults, não o canal dos pacotes. A migração para
unstable não exige alterá-las.

A base unstable atual removeu `kwin-x11`; Plasma é oferecido em Wayland.
