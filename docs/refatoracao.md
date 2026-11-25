# Refatoração do Revachol

Este registro descreve a revisão concluída em 18/11/2026. O
[README](../README.md) continua sendo o mapa de onde editar cada escolha.

## O que mudou

| Área | Resultado | Onde conferir |
| --- | --- | --- |
| Composição | Desktop e VM compartilham o flake e o lock. Cada máquina seleciona os módulos de que precisa. A VM usa a base de servidor sem Home Manager, apps pessoais ou ambiente gráfico. | [Bases](../modules/system/base.nix), [desktop](../modules/hosts/desktop.nix) e [VM](../modules/hosts/vm.nix) |
| Escolhas da máquina | Tema, cópia editável, projeto do Pi, relatórios do MangoHud e origens/destino do backup ficaram explícitos no host. A identidade e os apps preferidos ficam no inventário do usuário. | [Desktop](../modules/hosts/desktop.nix) e [usuário](../modules/hosts/user.nix) |
| Aplicativos | Instalação e preferências pessoais ficam em Home Manager. Os atalhos e associações usam as escolhas do usuário. O Vivaldi usa o módulo nativo com GNOME Keyring. Os helpers Xfce/Exo que sobraram do Thunar foram removidos. | [Apps preferidos](../modules/apps/default-apps.nix) e [Vivaldi](../modules/apps/vivaldi.nix) |
| Aparência e sessões | Stylix fornece paleta, fontes e cursor. O Noctalia usa sua opção nativa de paletas. O alvo Stylix do Rofi foi desligado porque o Rofi não está habilitado. Niri e Umbriel mantêm os arquivos editáveis fora da Store. | [Tema](../modules/desktop/appearance/theme.nix), [Noctalia](../modules/desktop/appearance/noctalia.nix) e [Umbriel](umbriel.md) |
| Login e serviços gráficos | A configuração explica o que cabe ao ReGreet, aos portais e ao chaveiro. O Plasma usa a opção nativa para bloquear o serviço específico do DrKonqi que recolhe relatórios pendentes. | [Login](../modules/desktop/login.nix) e [Plasma](../modules/desktop/plasma.nix) |
| Manutenção | O desktop prepara a retenção semanal de dez gerações até a selecionada, com as posteriores preservadas em caso de rollback. O `revacholctl` guarda resultados por host, compara a saída atual do build e protege o lock nos comandos de rotina. | [Manutenção no README](../README.md#manutenção-e-espaço-da-store) e [revacholctl](../modules/system/_scripts/revacholctl.sh) |
| Dados pessoais e Pi | Históricos XDG são copiados sem substituir destinos existentes. Configurações legadas e entradas do Pi substituídas têm cópias numeradas. A preparação do Pi checa conflitos no projeto antes de mover arquivos. | [Migração XDG](../modules/system/home-layout.nix) e [Pi](../modules/apps/study/pi.nix) |
| Backups | O Restic usa a lista nativa de origens essenciais e indica qual delas falta. Origens opcionais entram quando existem. O guia mostra como conferir os dados e recuperar um arquivo em outro diretório. | [Módulo de backup](../modules/system/services/backups.nix) e [recuperação](recovery.md) |
| Correções de pacotes | Os cinco overrides foram revisados contra as versões fixadas. O arquivo do Gear Lever passou a ter o nome do pacote e o qimgv sinaliza quando a substituição precisa ser revista. | [Overrides e condições de retirada](../README.md#atualizações-e-correções-de-pacotes) |

## Uso dos scripts

`revacholctl build` e `revacholctl diff` usam
`~/.local/state/revachol/<host>/system` por padrão. `diff` compara o resultado
construído para esse host com `/run/current-system`, que é o sistema local.
Para escolher outro host, use `REVACHOL_HOST`. O disco da VM continua em
`~/.local/state/revachol/vm/server.qcow2` por padrão.

Quando a configuração declarada substituir preferências locais do Pi, procure
o arquivo `settings.json.backup` dentro da pasta `.pi` do projeto. Versões
anteriores recebem o sufixo `.~N~`. A migração de Git e Zsh guarda os arquivos
regulares antigos em `~/.local/state/revachol/legacy/`.

## Validação

- `nix flake check` passou com dez checks avaliados. A validação incluiu a
  composição sem desktop, a sintaxe das sessões e os testes de preservação
  de arquivos no XDG e no Pi.
- O build completo do desktop e o build do lançador da VM passaram com
  `--cores 6 --max-jobs 1`. O desktop em execução permaneceu na mesma geração.
- Um repositório Restic temporário passou por `check --read-data` e pela
  restauração verificada de um único arquivo. O [guia de recuperação](recovery.md)
  descreve o mesmo procedimento para um snapshot real.

Para repetir a validação do desktop na raiz do repositório:

```sh
nix flake check --no-write-lock-file --cores 6 --max-jobs 1 path:.
nix build --no-write-lock-file --no-link --cores 6 --max-jobs 1 \
  path:.#nixosConfigurations.desktop.config.system.build.toplevel
```

O build permite inspecionar a configuração gerada. Login nas três sessões,
desbloqueio do chaveiro e restauração de um snapshot real ficam para testes
em uso. A base da VM já tem um procedimento de [inicialização e
verificação](homelab-vm.md). CouchDB, Pi-hole, Tailscale e instalação do
OptiPlex são a etapa de serviços do homelab.

## Ferramentas que fazem sentido a seguir

1. **Acompanhar builds com `nix-output-monitor`.** O comando `nom` mostra
   a atividade de downloads e compilação. O pacote já existe no nixpkgs
   fixado deste repositório e pode ser experimentado separadamente.
   [Projeto oficial](https://github.com/maralorn/nix-output-monitor)
2. **Adicionar `sops-nix` no primeiro serviço com segredos.** Use arquivos
   criptografados versionados e chaves do host para entregar credenciais
   ao CouchDB e a outros serviços em tempo de ativação.
   [Documentação do sops-nix](https://github.com/Mic92/sops-nix)
3. **Testar cada serviço com as VMs nativas do NixOS.** Comece pelo serviço
   que precisa provar um comportamento, como autenticação e persistência de
   dados no CouchDB. O nixpkgs já oferece o mecanismo de testes.
   [Testes de integração no nix.dev](https://nix.dev/tutorials/nixos/integration-testing-using-virtual-machines)
4. **Considerar `treefmt-nix` se a formatação se espalhar por linguagens.**
   Ele integra formatadores e uma verificação ao flake-parts. Para a
   formatação Nix atual, já há `nixfmt-tree`.
   [Integração com flake-parts](https://github.com/numtide/treefmt-nix#flake-parts)
