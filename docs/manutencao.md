# Manutenção do Revachol

## Atualizações

O `flake.lock` fixa as revisões dos inputs usadas para reconstruir a
configuração. Versione o lock junto das adaptações exigidas pela atualização.
Quando for reorganizar módulos, faça a atualização dos inputs em uma mudança
separada para facilitar a comparação.

`revacholctl update` atualiza os inputs informados e grava o lock. Os comandos
de formatação, avaliação, construção e ativação do `revacholctl` usam
`--no-write-lock-file`. Na raiz do repositório, a sequência abaixo atualiza o
Nixpkgs, o Home Manager e o Stylix e verifica o desktop.

```sh
revacholctl update nixpkgs home-manager stylix
nix flake check --no-build --no-write-lock-file --cores 6 --max-jobs 1 path:.
nix build --dry-run --no-write-lock-file --cores 6 --max-jobs 1 \
  path:.#nixosConfigurations.desktop.config.system.build.toplevel
revacholctl build --cores 6 --max-jobs 1
revacholctl diff --cores 6 --max-jobs 1
```

`check --no-build` valida a avaliação. `build --dry-run` estima as compilações
e os downloads. O build completo confirma a construção com o lock selecionado.
As opções `--cores 6 --max-jobs 1` disponibilizam até seis núcleos por
compilação e um job local por vez.

`build` e `diff` guardam o resultado em
`${XDG_STATE_HOME:-$HOME/.local/state}/revachol/<host>/system`. `diff` compara a
construção do host selecionado com `/run/current-system`, o sistema local.
Antes de ativar, confira se o lock e os arquivos que você pretende aplicar são
os mesmos da construção revisada.

## Verificações e primeira ativação

Os comandos abaixo funcionam na raiz do repositório, mesmo antes da instalação
do `revacholctl`. A referência `path:.` inclui os arquivos recém-criados do
checkout. Ao usar uma flake baseada em Git, adicione esses arquivos ao índice
para que o Nix os veja. Deixe imagens de disco, credenciais e outros dados
persistentes fora dessa árvore.

```sh
nix flake check --no-write-lock-file --cores 6 --max-jobs 1 path:.
nix build --no-write-lock-file --no-link --cores 6 --max-jobs 1 \
  path:.#nixosConfigurations.desktop.config.system.build.toplevel
```

As verificações avaliam as bases mínima, de servidor e pessoal, além das
composições gráficas com Niri e Umbriel. O check de servidor confere a ausência
de recursos pessoais, as portas fechadas por padrão e as restrições de SSH.
Os testes validam o KDL, o TOML, o `revacholctl`, as migrações do home e a
proteção dos arquivos do Pi. Os testes de arquivos usam dados temporários. A
avaliação de bases usa `boot.isContainer` para dispensar a configuração de
discos e bootloader. O build do desktop inclui ShellCheck para o comando
gerado. Para testar a inicialização, use a VM. [Laboratório da VM](homelab-vm.md)

`revacholctl boot` registra a geração para o próximo boot. `revacholctl switch`
aplica a configuração imediatamente. Na primeira troca de gerenciador de
login, prefira `boot` e reinicie quando puder testar o login. O ReGreet oferece
Niri, Umbriel e Plasma e memoriza a última sessão escolhida.

`REVACHOL_DIR` e `REVACHOL_HOST` permitem selecionar outra cópia ou host.
Os atalhos de shell `update`, `nix-rebuild` e `revachol` estão em
[system/shell.nix](../modules/system/shell.nix). `configuration.nix` abre o
host e `home.nix` abre `modules/hosts/user.nix`. Use `desligar-em-2h` para
programar o desligamento.

## Kernel e cache

O desktop usa CachyOS. A especialização `cachyos-lts` disponibiliza o
CachyOS LTS no menu do systemd-boot com os mesmos aplicativos, serviços
e discos. O input `nix-cachyos-kernel` acompanha a branch `release`.
O lock fixa esse input e o Nixpkgs usado pelo mantenedor para corresponder
aos builds do cache. Para atualizar só esse conjunto:

```sh
revacholctl update nix-cachyos-kernel
```

O desktop declara o cache assinado do mantenedor. Enquanto o daemon ainda
não conhece o cache, use as opções abaixo para a primeira construção.
Alterar a variante do kernel ou forçar o input a seguir o Nixpkgs principal
pode exigir compilação local.

```sh
sudo nix build --no-write-lock-file --no-link --cores 6 --max-jobs 1 \
  --option extra-substituters https://cache.lantian.pub/lantian \
  --option extra-trusted-public-keys 'lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ=' \
  path:.#nixosConfigurations.desktop.config.system.build.toplevel
```

As opções do cache valem para essa construção. Após revisar o resultado,
`revacholctl boot --cores 6 --max-jobs 1` registra as duas variantes para o
próximo boot. O kernel muda ao reiniciar. [Recuperação após falha do kernel](recovery.md#falha-do-kernel-durante-a-inicialização)

## Coleta e espaço da Store

`modules/system/nix.nix` agenda a coleta e a otimização semanais. Os timers
persistentes recuperam uma execução perdida quando são ativados. A otimização
compartilha arquivos idênticos com hard links. A coleta remove caminhos sem
raízes que os protejam.

A política do desktop fica em `modules/hosts/desktop.nix`. Antes da coleta,
ela preserva as dez gerações mais recentes até a selecionada em
`/nix/var/nix/profiles/system`. Após um rollback, preserva também as gerações
posteriores à selecionada. A política vale para o perfil do sistema após a
ativação. A base da VM usa uma retenção de 30 dias. A opção
`configurationLimit = 10` do systemd-boot limita as entradas visíveis no
menu. A coleta processa as gerações e a Store em sua própria agenda.

Um link de resultado de build é uma raiz de coleta. Isso inclui links em
`/tmp` e no caminho legado `~/.local/state/revachol/system`. Use `--no-link`
para builds descartáveis ou o resultado de `revacholctl build` para guardar
um build até a ativação. Ao remover um link, caminhos que perderem sua
última raiz ficam disponíveis para a próxima coleta.

Os comandos abaixo consultam a manutenção e o espaço do disco.

```sh
systemctl list-timers nix-gc.timer nix-optimise.timer
journalctl -u nix-gc.service -u nix-optimise.service -n 40
sudo nix-env --profile /nix/var/nix/profiles/system --list-generations
nix-store --gc --print-roots
df -h /nix
```

`nix-collect-garbage` coleta caminhos sem raízes. As variantes `-d` e
`--delete-older-than` também removem gerações e reduzem as opções de rollback.
Como as gerações compartilham pacotes, o espaço real liberado depende das
referências que sobraram.

## Correções locais dos pacotes

O Codex CLI usa `pkgs.codex` do Nixpkgs. O input `codex-desktop-linux` fornece a
aplicação gráfica e tem manutenção independente. Ao avaliar um input separado
para o CLI, verifique se ele oferece uma vantagem concreta, como um binário
mantido que poupe uma compilação local cara. Registre sua revisão no lock.

O `programs.vivaldi` usa o pacote do Nixpkgs fixado pelo lock. Os
`commandLineArgs` do módulo selecionam `gnome-libsecret` para usar o GNOME
Keyring no Niri e no Plasma. A base gráfica habilita esse chaveiro, o login o
desbloqueia via PAM e o Plasma configura a interface Secret Service para que
o chaveiro compartilhado seja usado. [Módulo do Vivaldi](../modules/apps/vivaldi.nix)

Os overrides em `packages/overrides/` partem da versão e da fonte no Nixpkgs
fixado. Confira a condição de retirada ao atualizar um pacote corrigido.

| Arquivo | Correção local e condição para retirada |
| --- | --- |
| [dwarfs.nix](../packages/overrides/dwarfs.nix) | Encerramento da thread no caminho de erro da extração. Reveja com a correção upstream e os testes que falhavam. |
| [gearlever.nix](../packages/overrides/gearlever.nix) | Helper de offset e metadados alternativos para AppImages. Reveja quando a receita e o extrator cobrirem ambos. |
| [github-desktop.nix](../packages/overrides/github-desktop.nix) | URLs de protocolo no Linux e templates do Git integrado. Revise cada parte separadamente. |
| [liborbispkg.nix](../packages/overrides/liborbispkg.nix) | Leitura completa de setores comprimidos. Reveja quando a fonte garantir o preenchimento do setor. |
| [qimgv.nix](../packages/overrides/qimgv.nix) | Identificador Qt sem a extensão `.desktop`. Reveja quando a fonte trouxer a correção. |

O DwarFS condiciona a correção à versão `0.15.8` em `x86_64-linux`. Nesse
pacote, `ctest --parallel 1` serializa somente os testes. As demais correções
precisam de revisão caso a fonte ou a receita mude. Se `--replace-fail` ou um
patch falhar, leia o trecho atualizado e repita o teste relacionado antes de
retirar o override.

## Adicionar uma máquina

Cada host declara a identidade, plataforma e recursos que usa em
`modules/hosts/`. Os módulos compartilhados ficam em
[system/base.nix](../modules/system/base.nix) e
[desktop/base.nix](../modules/desktop/base.nix).

| Base | O que configura |
| --- | --- |
| `base` | Nome da máquina, localização, teclado e manutenção do Nix. |
| `personalbase` | Importa `base` e acrescenta usuário, Home Manager, ferramentas de terminal, shell, Git e overlays pessoais. |
| `desktop-base` | Importa `personalbase` e acrescenta áudio, login, aparência e aplicativos gráficos. |
| `serverbase` | Importa `base` e acrescenta firewall e SSH por chave. Cada host declara suas chaves públicas e a interface administrativa. |

Defina o hardware, o boot, o kernel, os discos e os ajustes locais no host.
Os diretórios como `hosts/_desktop/` guardam os trechos específicos da
máquina. Cada host fornece `system.stateVersion` e os hosts com Home Manager
também fornecem `home.stateVersion`. Esses valores controlam a compatibilidade
de dados e defaults. O desktop usa `25.11` em ambos.

`flake/inventory.nix` define os campos e tipos do inventário. Os valores
ficam em `hosts/<máquina>.nix` e `hosts/user.nix`. A base pessoal recebe
`revachol.user` e usa `revachol.host.configDirectory` para localizar a cópia
editável. A base do servidor precisa da identidade da máquina. Os serviços
são escolhidos no host. [VM e OptiPlex](homelab-vm.md#levar-ao-servidor-físico)

## Sessões e dados locais

O Niri liga `modules/desktop/_niri/config.kdl` à configuração editável.
No desktop, o Home Manager gera `niri/host.kdl` a partir de
`modules/hosts/_desktop/niri.kdl`. A configuração comum oferece um arquivo
vazio para outros hosts. O Noctalia lê ajustes locais de
`modules/hosts/_desktop/noctalia.toml`. Seu módulo de aparência usa a paleta
do Stylix e `programs.noctalia.customPalettes` para gerar a paleta do painel.
`pure_black_dark` mantém os fundos pretos. A paleta é escolhida
separadamente das fontes, do cursor e dos wallpapers.

`default-browser`, `default-terminal`, `default-filemanager`,
`default-musicplayer`, `default-imageviewer` e `default-pdf` recebem arquivos
e URLs aceitos pela entrada `.desktop`. Para opções da CLI, use o executável
do aplicativo. Os nomes `niri-*` também são oferecidos para compatibilidade
com os atalhos editáveis e as gerações anteriores. O Home Manager gera
`mimeapps.list` a partir das escolhas em `hosts/user.nix` e pode substituir
uma cópia local na ativação. Use o inventário para mudanças permanentes,
inclusive se alterar um padrão pela interface do Plasma.
[Aplicativos padrão](../modules/apps/default-apps.nix)

O módulo `home-layout.nix` define `~/.config`, `~/.cache`, `~/.local/share`
e `~/.local/state` como caminhos XDG. O desktop cria as pastas pessoais.
O Git usa `~/.config/git/config` e o Zsh usa `~/.config/zsh` por meio do
`~/.zshenv` gerado pelo Home Manager. O npm usa `~/.cache/npm`.
Os históricos do Zsh e de Python 3.13 ou superior ficam em
`~/.local/state/zsh/history` e `~/.local/state/python/history`. A migração
copia os históricos antigos quando o destino ainda está livre e guarda
cópias numeradas dos arquivos regulares de configuração de Git e Zsh em
`~/.local/state/revachol/legacy/`. [Recuperação de legados](recovery.md#voltar-a-uma-geração)

O Pi grava suas preferências na pasta `.pi` do projeto. Ele preserva
`settings.json.backup` e versões numeradas quando substitui configurações.
Links substituídos também ficam com `.backup`. Se um diretório local ocupar
um caminho necessário, a preparação indica o caminho e para. O backup
diário do desktop inclui `~/.local/state`, onde fica o disco padrão da VM.
Para incluir os relatórios do MangoHud, adicione a pasta às origens do
backup. [Origens protegidas e restauração](recovery.md)

## Manter a configuração dos aplicativos

Use `home.packages` para instalar pacotes pessoais. Quando houver um
módulo Home Manager adequado, habilite `programs.<app>` e reúna as
preferências próximas do aplicativo. Drivers, integração do Steam,
GameMode e suporte a AppImages pertencem à configuração NixOS. Para instalar
Podman em servidor, selecione `nixos.containers`. A seleção
`homeManager.containers` instala os clientes e o Podman Desktop.

Alguns ajustes locais têm finalidades específicas.

| Ajuste | Finalidade |
| --- | --- |
| JamesDSP | O autostart chama o executável instalado com `--tray`. |
| Vesktop | Um wrapper passa o argumento de volume do microfone via WebRTC. |
| Plasma | `qt.kde.settings` ajusta a interface Secret Service do KWallet. Os ajustes de inicialização incluem Baloo e DrKonqi. |
| Niri | `niri-session` importa o PATH da sessão de login. A configuração preserva a sessão durante a ativação. |
| LACT | `services.lact.enable` habilita o serviço. As preferências ficam editáveis no aplicativo. |
| Pi | `homeManager.pi` habilita o agente e a sessão tmux. `runtimeInputs` fornece as ferramentas do comando. `homeManager.study` seleciona separadamente os aplicativos de leitura e estudo. |
