{ inputs, ... }:
{
  flake.modules.homeManager.pi =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      inherit (config.revachol.pi) mountPoint;
      workspace = config.revachol.pi.directory;
      json = pkgs.formats.json { };

      studyWorkflow = ./_pi/study-workflow.md;

      reviewer = ./_pi/reviewer-planner.md;

      settings = json.generate "pi-learning-settings.json" {
        defaultProvider = "openai-codex";
        defaultModel = "gpt-5.6-sol";
        defaultThinkingLevel = "medium";
        modelThinkingLevels = {
          "openai-codex/gpt-5.6-sol" = "medium";
          "openai-codex/gpt-5.6-luna" = "low";
          "openai-codex/gpt-5.6-terra" = "medium";
          "openai-codex/gpt-6-astra" = "low";
        };

        extensions = [
          "./extensions/ask-user-question.ts"
          "./extensions/quiz.ts"
          "./extensions/md-log.ts"
          "./extensions/visual-tools/index.ts"
          "./extensions/interactive-subagents/index.ts"
        ];
        skills = [
          "./skills/teach"
          "./skills/visualize"
        ];
        enableSkillCommands = true;
      };

      resources = import ./_pi/resources.nix {
        inherit
          inputs
          lib
          pkgs
          studyWorkflow
          reviewer
          ;
      };

      piRuntime = pkgs.writeShellApplication {
        name = "pi-runtime";
        runtimeInputs = [
          pkgs.chromium
          pkgs.imagemagick
          pkgs.librsvg
          pkgs.mermaid-cli
          pkgs.tmux
        ];
        text = ''
          export PI_SKIP_VERSION_CHECK=1
          export PI_TELEMETRY=0
          cd ${lib.escapeShellArg workspace}
          # Defaults explícitos evitam fallback por autenticação para outro provedor.
          # Argumentos dos subagentes vêm por último e mantêm o próprio perfil.
          exec ${lib.getExe pkgs.pi-coding-agent} \
            --provider openai-codex \
            --model gpt-5.6-sol:medium \
            "$@"
        '';
      };

      pi = pkgs.writeShellApplication {
        name = "pi";
        runtimeInputs = [ pkgs.tmux ];
        text = ''
          if [[ -n "''${TMUX:-}" ]]; then
            exec ${lib.getExe piRuntime} "$@"
          fi

          printf -v piCommand '%q ' ${lib.getExe piRuntime} "$@"
          exec tmux new-session -A \
            -s pi-learning \
            -c ${lib.escapeShellArg workspace} \
            "$piCommand"
        '';
      };
    in
    {
      options.revachol.pi = {
        directory = lib.mkOption {
          type = lib.types.str;
          default = "${config.xdg.userDirs.documents}/Estudo";
          description = "Diretório de estudo e do projeto de aprendizagem do Pi.";
        };
        mountPoint = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          description = "Montagem que deve estar disponível para preparar o projeto de estudo.";
        };
      };

      config = {
        home.packages = [ pi ];

        programs.tmux = {
          enable = true;
          mouse = true;
          historyLimit = 50000;
        };

        home.activation.piLearningProject = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
          ${lib.optionalString (mountPoint != null) ''
            if ${lib.getExe' pkgs.util-linux "mountpoint"} -q -- ${lib.escapeShellArg mountPoint}; then
          ''}
          workspace=${lib.escapeShellArg workspace}
          target="$workspace/.pi"

          # Valide todos os conflitos antes de criar diretórios ou mover arquivos.
          for directory in "$workspace" "$workspace/viz"; do
            if [[ ( -e "$directory" || -L "$directory" ) && ! -d "$directory" ]]; then
              echo "Pi: o caminho precisa ser um diretório: $directory" >&2
              exit 1
            fi
          done

          if [[ ! -L "$target" ]]; then
            if [[ -e "$target" && ! -d "$target" ]]; then
              echo "Pi: o caminho precisa ser um diretório: $target" >&2
              exit 1
            fi

            if [[ -e "$target/settings.json" && ! -L "$target/settings.json" && ! -f "$target/settings.json" ]]; then
              echo "Pi: settings.json precisa ser um arquivo: $target/settings.json" >&2
              exit 1
            fi

            for resource in extensions skills agents; do
              resourceTarget="$target/$resource"
              if [[ -e "$resourceTarget" && ! -L "$resourceTarget" ]]; then
                echo "Pi: recurso local precisa ser preservado manualmente: $resourceTarget" >&2
                exit 1
              fi
            done
          fi

          # Guarde também links legados: seus destinos podem conter dados locais.
          # -T impede que um diretório de backup seja interpretado como destino;
          # --backup=numbered conserva todas as versões anteriores.
          piBackupEntry() {
            run mv -T --backup=numbered -- "$1" "$1.backup"
          }

          if [[ -L "$target" ]]; then
            piBackupEntry "$target"
          fi
          run mkdir -p -- "$target" "$workspace/viz"

          if [[ -L "$target/settings.json" ]] || ! cmp -s -- ${settings} "$target/settings.json"; then
            if [[ -L "$target/settings.json" || -f "$target/settings.json" ]]; then
              piBackupEntry "$target/settings.json"
            fi
            run install -m 0644 -- ${settings} "$target/settings.json"
          fi

          if [[ -L "$target/APPEND_SYSTEM.md" ]]; then
            piBackupEntry "$target/APPEND_SYSTEM.md"
          fi

          for resource in extensions skills agents; do
            resourceTarget="$target/$resource"
            if [[ -L "$resourceTarget" ]]; then
              if [[ "$(readlink -- "$resourceTarget")" == "${resources}/$resource" ]]; then
                continue
              fi
              piBackupEntry "$resourceTarget"
            fi
            run ln -sT -- "${resources}/$resource" "$resourceTarget"
          done
          unset -f piBackupEntry
          ${lib.optionalString (mountPoint != null) "fi"}
        '';
      };
    };
}
