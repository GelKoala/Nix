{ config, lib, ... }:
let
  inherit (lib) mkOption types;

  # Formato dos dados compartilhados. Os valores ficam em hosts/user.nix
  # e hosts/<máquina>.nix; estes tipos detectam campos ausentes ou inválidos.
  hostType = types.submodule {
    options = {
      flakeName = mkOption {
        type = types.str;
        description = "Nome da configuração nos comandos Nix, por exemplo desktop em .#desktop.";
      };
      system = mkOption {
        type = types.str;
        description = "Arquitetura Nix da máquina, por exemplo x86_64-linux; também define os outputs por sistema.";
      };
      hostname = mkOption {
        type = types.str;
        description = "Nome de rede da máquina, aplicado a networking.hostName.";
      };
      timezone = mkOption {
        type = types.str;
        description = "Fuso horário aplicado a time.timeZone, por exemplo America/Sao_Paulo.";
      };
      locale = mkOption {
        type = types.str;
        description = "Localidade padrão aplicada a i18n.defaultLocale, por exemplo pt_BR.UTF-8.";
      };
      configDirectory = mkOption {
        type = types.strMatching "/.*";
        default = "${config.revachol.inventory.user.homeDirectory}/.revachol";
          description = "Cópia editável do repositório usada pelo Umbriel e pelo revacholctl; mudar o caminho não move os arquivos.";
      };
    };
  };

  userType = types.submodule (
    { config, ... }: {
      options = {
        username = mkOption { type = types.str; };
        name = mkOption { type = types.str; };
        homeDirectory = mkOption {
          type = types.strMatching "/.*";
          default = "/home/${config.username}";
          description = "Diretório pessoal compartilhado pelo NixOS e pelo Home Manager; não migra dados existentes.";
        };
        apps = mkOption {
          type = types.attrsOf types.str;
          description = "Identificadores .desktop dos aplicativos preferidos para atalhos e associações de arquivos.";
        };
        git.name = mkOption { type = types.str; };
        git.email = mkOption { type = types.str; };
      };
    }
  );
in
{
  options.revachol.inventory = {
    hosts = mkOption { type = types.attrsOf hostType; };
    user = mkOption { type = userType; };
  };

  # Gera os outputs por arquitetura, sem repetir x86_64-linux por máquina.
  config.systems = lib.unique (
    map (host: host.system) (lib.attrValues config.revachol.inventory.hosts)
  );
}
