{ config, lib, ... }:
let
  inherit (lib) mkOption types;

  # Formato dos dados compartilhados. Os valores ficam em hosts/user.nix
  # e hosts/<máquina>.nix; estes tipos detectam campos ausentes ou inválidos.
  appType = types.submodule {
    options = {
      package = mkOption { type = types.str; };
      desktop = mkOption { type = types.str; };
    };
  };

  hostType = types.submodule {
    options = {
      flakeName = mkOption { type = types.str; };
      system = mkOption { type = types.str; };
      hostname = mkOption { type = types.str; };
      timezone = mkOption { type = types.str; };
      locale = mkOption { type = types.str; };
      configDirectory = mkOption {
        type = types.strMatching "/.*";
        default = "${config.revachol.inventory.user.homeDirectory}/.revachol";
        description = "Caminho da cópia editável da configuração nesta máquina.";
      };
    };
  };

  userType = types.submodule (
    { config, ... }: {
      options = {
        username = mkOption { type = types.str; };
        name = mkOption { type = types.str; };
        homeDirectory = mkOption {
          type = types.str;
          default = "/home/${config.username}";
        };
        apps = mkOption { type = types.attrsOf appType; };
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
