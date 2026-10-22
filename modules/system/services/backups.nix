{ ... }:
{
  flake.modules.nixos.backups =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.revachol.backup;
      user = config.revachol.user;
      repository = "${cfg.directory}/repository";
      keyDirectory = "${cfg.directory}/.keys";
      passwordFile = "${keyDirectory}/restic";
      paths = lib.unique (
        [
          config.revachol.host.configDirectory
          "${user.homeDirectory}/.config"
          "${user.homeDirectory}/.local/state"
          "${user.homeDirectory}/.local/share/keyrings"
          "${user.homeDirectory}/.local/share/kwalletd"
          "${user.homeDirectory}/.ssh"
          "${user.homeDirectory}/.gitconfig"
          "${user.homeDirectory}/.zshrc"
          "${user.homeDirectory}/.codex/config.toml"
          "${user.homeDirectory}/.claude/settings.json"
          "${user.homeDirectory}/.pi/agent/settings.json"
          "${user.homeDirectory}/Documents"
          "${user.homeDirectory}/Projects"
        ]
        ++ cfg.extraPaths
      );
    in
    {
      options.revachol.backup = {
        directory = lib.mkOption {
          type = lib.types.strMatching "/.*";
          description = "Diretório de backup desta máquina no disco de destino.";
        };
        mountPoint = lib.mkOption {
          type = lib.types.strMatching "/.*";
          description = "Montagem que deve estar disponível para executar o backup.";
        };
        extraPaths = lib.mkOption {
          type = lib.types.listOf (lib.types.strMatching "/.*");
          default = [ ];
          description = "Documentos e dados adicionais específicos desta máquina.";
        };
      };

      config = {
        services.restic.backups.revachol = {
          inherit repository passwordFile;
          initialize = true;
          createWrapper = true;
          runCheck = true;
          extraBackupArgs = [ "--exclude-caches" ];
          exclude = [
            "**/.cache"
            "**/Cache"
            "**/Code Cache"
            "**/GPUCache"
            "**/CacheStorage"
            "**/node_modules"
            "**/.direnv"
            "**/.venv"
            "**/__pycache__"
          ];
          pruneOpts = [
            "--keep-daily 7"
            "--keep-weekly 4"
            "--keep-monthly 6"
          ];
          timerConfig = {
            OnCalendar = "daily";
            Persistent = true;
            RandomizedDelaySec = "15m";
          };

          # Keep the recovery key with the local backup, outside the Nix store.
          # Export a separate copy of .keys/restic before relying on this backup.
          backupPrepareCommand = ''
            #!${pkgs.runtimeShell}
            set -euo pipefail
            ${pkgs.util-linux}/bin/mountpoint -q -- ${lib.escapeShellArg cfg.mountPoint}
            ${pkgs.coreutils}/bin/install -d -m 0700 \
              ${lib.escapeShellArg cfg.directory} ${lib.escapeShellArg keyDirectory}

            if [[ ! -e ${lib.escapeShellArg passwordFile} ]]; then
              if [[ -e ${lib.escapeShellArg "${repository}/config"} ]]; then
                echo 'Restic: repositório existente sem a chave de recuperação.' >&2
                exit 1
              fi
              key_tmp=$(${pkgs.coreutils}/bin/mktemp ${lib.escapeShellArg "${keyDirectory}/.restic.XXXXXX"})
              trap '${pkgs.coreutils}/bin/rm -f -- "$key_tmp"' EXIT
              ${pkgs.openssl}/bin/openssl rand -base64 48 > "$key_tmp"
              ${pkgs.coreutils}/bin/mv -T -- "$key_tmp" ${lib.escapeShellArg passwordFile}
              trap - EXIT
            fi
            ${pkgs.coreutils}/bin/chmod 0600 ${lib.escapeShellArg passwordFile}
          '';

          dynamicFilesFrom = ''
            #!${pkgs.runtimeShell}
            set -euo pipefail
            for candidate in ${lib.escapeShellArgs paths}; do
              if [[ -e "$candidate" ]]; then
                printf '%s\n' "$candidate"
              fi
            done
          '';
        };

        systemd.services.restic-backups-revachol.unitConfig = {
          RequiresMountsFor = cfg.mountPoint;
          ConditionPathIsMountPoint = cfg.mountPoint;
        };
      };
    };
}
