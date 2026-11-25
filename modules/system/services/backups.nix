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

      # Destino — dados criptografados e chave ficam fora da Nix Store.
      repository = "${cfg.directory}/repository";
      keyDirectory = "${cfg.directory}/.keys";
      passwordFile = "${keyDirectory}/restic";

      # Origens essenciais — sua ausência deve interromper o backup.
      requiredPaths = lib.unique (
        [
          config.revachol.host.configDirectory
          "${user.homeDirectory}/.config"
          "${user.homeDirectory}/.local/state"
          "${user.homeDirectory}/Documents"
          "${user.homeDirectory}/Projects"
        ]
        ++ cfg.extraPaths
      );

      # Origens opcionais — dependem dos aplicativos usados e de configurações legadas.
      optionalPaths = [
        "${user.homeDirectory}/.local/share/keyrings"
        "${user.homeDirectory}/.local/share/kwalletd"
        "${user.homeDirectory}/.ssh"
        "${user.homeDirectory}/.gitconfig"
        "${user.homeDirectory}/.zshrc"
        "${user.homeDirectory}/.codex/config.toml"
        "${user.homeDirectory}/.claude/settings.json"
        "${user.homeDirectory}/.pi/agent/settings.json"
      ];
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
          description = "Origens essenciais adicionais desta máquina; o backup falha se alguma estiver ausente.";
        };
      };

      config = {
        services.restic.backups.revachol = {
          # Destino e acesso pelo comando restic-revachol.
          inherit repository passwordFile;
          initialize = true;
          createWrapper = true;

          # Origens — lista nativa para as essenciais; seleção dinâmica só das opcionais.
          paths = requiredPaths;
          dynamicFilesFrom = ''
            #!${pkgs.runtimeShell}
            set -euo pipefail
            for candidate in ${lib.escapeShellArgs optionalPaths}; do
              if [[ -e "$candidate" ]]; then
                printf '%s\n' "$candidate"
              fi
            done
          '';

          # Exclusões — caches e dependências que podem ser reconstruídos.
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

          # Agenda — execução diária, inclusive após perder o horário com o PC desligado.
          timerConfig = {
            OnCalendar = "daily";
            Persistent = true;
            RandomizedDelaySec = "15m";
          };

          # Retenção — preserva snapshots dos últimos períodos que contêm backups.
          pruneOpts = [
            "--keep-daily 7"
            "--keep-weekly 4"
            "--keep-monthly 6"
          ];

          # Verificação estrutural após o backup e a retenção; não lê todos os dados.
          # O teste completo e a restauração de um arquivo estão em docs/recovery.md.
          runCheck = true;

          # Preparação — valida as origens antes de criar diretórios ou preparar a chave.
          # Guarde uma cópia separada de .keys/restic para recuperar este repositório.
          backupPrepareCommand = ''
            #!${pkgs.runtimeShell}
            set -euo pipefail
            ${pkgs.util-linux}/bin/mountpoint -q -- ${lib.escapeShellArg cfg.mountPoint}
            for candidate in ${lib.escapeShellArgs config.services.restic.backups.revachol.paths}; do
              if [[ ! -e "$candidate" ]]; then
                printf 'Restic: origem essencial ausente ou inacessível: %s\n' "$candidate" >&2
                exit 1
              fi
            done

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
        };

        # Montagem obrigatória — evita gravar o backup no disco do sistema por engano.
        systemd.services.restic-backups-revachol.unitConfig = {
          RequiresMountsFor = cfg.mountPoint;
          ConditionPathIsMountPoint = cfg.mountPoint;
        };
      };
    };
}
