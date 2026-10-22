{ inputs, ... }:
{
  flake.modules.homeManager.study =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      workspace = config.revachol.study.directory;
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
        text = ''
          export PI_SKIP_VERSION_CHECK=1
          export PI_TELEMETRY=0
          export PATH=${
            lib.makeBinPath [
              pkgs.chromium
              pkgs.imagemagick
              pkgs.librsvg
              pkgs.mermaid-cli
              pkgs.tmux
            ]
          }:"$PATH"
          cd ${lib.escapeShellArg workspace}
          # Explicit CLI defaults avoid auth-based fallback to a paid provider.
          # Subagent model arguments come last and retain their own profile.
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
      options.revachol.study.directory = lib.mkOption {
        type = lib.types.str;
        default = "${config.xdg.userDirs.documents}/Estudo";
        description = "Diretório de estudo e do projeto de aprendizagem do Pi.";
      };

      config = {
        home.packages = [ pi ];

        programs.tmux = {
          enable = true;
          mouse = true;
          historyLimit = 50000;
        };

        home.activation.piLearningProject = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
          target=${lib.escapeShellArg "${workspace}/.pi"}

          if [[ -L "$target" ]]; then
            $DRY_RUN_CMD rm "$target"
          elif [[ -e "$target" && ! -d "$target" ]]; then
            echo "Pi: refusing to replace non-directory $target"
            exit 1
          fi

          $DRY_RUN_CMD mkdir -p ${lib.escapeShellArg workspace}
          $DRY_RUN_CMD mkdir -p "$target"

          if [[ -L "$target/settings.json" ]]; then
            $DRY_RUN_CMD rm "$target/settings.json"
          fi

          if [[ -L "$target/APPEND_SYSTEM.md" ]]; then
            $DRY_RUN_CMD rm "$target/APPEND_SYSTEM.md"
          fi

          $DRY_RUN_CMD install -m 0644 ${settings} "$target/settings.json"

          for resource in extensions skills agents; do
            resourceTarget="$target/$resource"

            if [[ -e "$resourceTarget" && ! -L "$resourceTarget" ]]; then
              echo "Pi: refusing to replace existing $resourceTarget"
              exit 1
            fi

            $DRY_RUN_CMD ln -sfnT "${resources}/$resource" "$resourceTarget"
          done

          $DRY_RUN_CMD mkdir -p ${lib.escapeShellArg "${workspace}/viz"}
        '';
      };
    };
}
