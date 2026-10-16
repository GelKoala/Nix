{ inputs, ... }:
{
  flake.modules.homeManager.pi =
    { lib, pkgs, ... }:
    let
      workspace = "/storage/Estudo/Revachol/2. Estudo/Aprendizado";
      json = pkgs.formats.json { };

      studyWorkflow = pkgs.writeText "pi-study-workflow.md" ''

        ## Caderno de estudos — Registro e Resumo

        Este workspace é um caderno do Obsidian. Preserve o fluxo probe → plan →
        teach e os princípios acima. Use português nas notas. Os caminhos abaixo
        são relativos à raiz do workspace, não à pasta desta skill.

        ### Modelos e orçamento da assinatura

        - Use somente o provedor openai-codex neste fluxo. Não troque para
          OpenRouter ou API paga quando faltar acesso, login ou limite; informe
          o problema ao usuário.
        - Teach usa GPT-5.6 Sol em medium. Quando uma análise realmente exigir
          high, oriente o usuário a selecionar esse nível no Pi e a voltar a
          medium depois. Uma instrução em prosa não altera o nível configurado.
        - Researcher usa GPT-5.6 Luna em medium; Mermaid usa Luna em low;
          SVG usa GPT-5.6 Terra em medium. Preserve os modelos de cada perfil.
        - O agente reviewer-planner usa GPT-6 Astra em low e é excepcional:
          acione somente para um impasse conceitual ou de planejamento que
          permaneça após a análise do Teach, ou a pedido explícito do usuário.
          Explique o motivo e envie apenas a dúvida, evidências e trecho
          relevante. No máximo uma revisão por impasse, sem ciclos automáticos.
          Não o inclua como etapa obrigatória de toda aula ou resumo.

        ### Registro: a sessão completa

        - Guarde a conversa, diagnóstico, perguntas, respostas, correções, plano
          e explicações em `Registro/`, usando a extensão md-log existente.
        - Ao iniciar uma aula, oriente o usuário a executar
          `/md-log AAAA-MM-DD - Tema - Topico.md` com a data local e o assunto
          reais. O comando cria o arquivo em `Registro/` e recupera o histórico
          da sessão atual. Para separar aulas, comece uma nova sessão do Pi.
        - Não tente executar comandos slash via bash nem reescrever o arquivo
          que md-log está acompanhando. Se já houver um registro ativo para a
          aula, continue usando-o. `/md-unlog` encerra o acompanhamento.
        - O registro guarda também as evidências de aprendizagem, dificuldades
          recorrentes e próximos passos. Não confunda conteúdo apresentado com
          compreensão demonstrada pelo usuário.

        ### Resumo: um miniensaio por tópico estudado

        - Depois de ensinar e verificar um tópico, ou quando o usuário pedir
          para resumir ou encerrar a aula, use read/write/edit para criar ou
          atualizar `Resumo/Tema - Topico.md`. Faça isso antes de anunciar que
          salvou o resumo. Informe o caminho ao concluir.
        - Leia a nota existente antes de editar. Consolide o novo aprendizado
          na mesma nota, preservando contribuições do usuário e conteúdo válido
          anterior; evite duplicatas por sessão e repetições de parágrafos.
        - Escreva um miniensaio autossuficiente, em prosa conectada, explicando
          o problema, as definições, os fundamentos e como as conclusões são
          derivadas. Preserve o estilo de descoberta motivada do Teach.
        - Cubra tudo que foi efetivamente estudado naquele tópico: teoria,
          relações entre conceitos, fórmulas com significado dos símbolos,
          hipóteses e limites de aplicação, e exemplos resolvidos relevantes.
          Não transforme o resumo em transcrição nem acrescente capítulos do
          plano que ainda não foram ensinados. Não copie alternativas erradas
          como fatos: explique a correção quando ela for pedagogicamente útil.
        - Use o título `# Tema — Tópico` e uma tag de área sem espaços, como
          `#geometria-plana`. Exemplo de arquivo:
          `Resumo/Geometria plana - Angulos.md`, título
          `# Geometria plana — Ângulos`, tag `#geometria-plana`.
          Reutilize os nomes e tags já existentes no caderno.
        - Use LaTeX nativo do Obsidian: `$...$` inline e `$$` em linhas próprias
          para equações destacadas. Use blocos mermaid para mapas pequenos de
          dependências quando ajudarem. Para ilustrações, siga visualize e os
          agentes mermaid-maker/svg-maker já disponíveis; não use diagramas
          ASCII. Os arquivos visuais ficam em `viz/`; como as notas estão em
          subpastas, os links Markdown para eles usam `../viz/arquivo.svg`.
        - Inclua ao final links Obsidian para os registros usados, por exemplo
          `[[Registro/AAAA-MM-DD - Geometria plana - Angulos]]`, e as fontes
          realmente consultadas. Só crie links para arquivos que existem.
        - Se a aula parar antes de confirmar a compreensão, resuma apenas o
          conteúdo já trabalhado e indique brevemente o que falta consolidar.
          Não declare domínio sem evidência e não gere um ensaio se só houve
          diagnóstico ou planejamento, sem conteúdo ensinado.
        - Ao retomar o assunto, consulte o resumo e os registros relevantes
          para adaptar o diagnóstico e continuar de onde o estudo parou.
          Mantenha a consolidação proporcional ao tópico; não dispare ciclos
          automáticos de pesquisa ou revisão apenas para expandir a nota.
      '';

      reviewer = pkgs.writeText "reviewer-planner.md" ''
        ---
        name: reviewer-planner
        description: Revisão conceitual ou planejamento excepcional para impasses específicos; não usar em aulas e resumos rotineiros.
        tools: read, web_search, web_fetch
        model: openai-codex/gpt-6-astra
        thinking: low
        system-prompt: append
        auto-exit: true
        ---

        Você é o revisor excepcional do Teach, não o professor principal.
        Analise somente o impasse apresentado, com os trechos e fontes recebidos.
        Identifique erros conceituais, premissas ausentes e o menor ajuste no
        plano que permita continuar. Distinga evidências de hipóteses; consulte
        fontes quando necessário e devolva uma recomendação curta, fundamentada,
        em português. Não escreva arquivos nem gere a aula inteira. Faça uma
        única revisão, sem delegar ou iniciar novos ciclos de revisão.
        O padrão é low; medium é reservado a uma seleção explícita e excepcional
        do usuário. Não alegue ter alterado o reasoning através do prompt.
      '';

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

      resources = pkgs.runCommand "pi-learning-resources" { } ''
        mkdir -p $out/extensions $out/skills $out/agents

        cp -r ${inputs.pi-learning}/extensions/. $out/extensions/
        cp -r ${inputs.pi-learning}/skills/. $out/skills/
        cp -r ${inputs.pi-learning}/agents/. $out/agents/
        cp -r ${inputs.pi-interactive-subagents}/pi-extension/subagents \
          $out/extensions/interactive-subagents
        cp ${inputs.pi-interactive-subagents}/config.json.example $out/
        chmod -R u+w $out

        cat ${studyWorkflow} >> $out/skills/teach/SKILL.md
        cp ${reviewer} $out/agents/reviewer-planner.md

        substituteInPlace $out/extensions/ask-user-question.ts \
          --replace-fail '@mariozechner/pi-coding-agent' '@earendil-works/pi-coding-agent' \
          --replace-fail '@mariozechner/pi-tui' '@earendil-works/pi-tui' \
          --replace-fail '@sinclair/typebox' 'typebox'

        substituteInPlace $out/extensions/quiz.ts \
          --replace-fail '@mariozechner/pi-coding-agent' '@earendil-works/pi-coding-agent' \
          --replace-fail '@mariozechner/pi-tui' '@earendil-works/pi-tui' \
          --replace-fail '@sinclair/typebox' 'typebox'

        substituteInPlace $out/extensions/md-log.ts \
          --replace-fail '@mariozechner/pi-coding-agent' '@earendil-works/pi-coding-agent'

        # Keep the upstream transcript format; place study logs in Registro.
        substituteInPlace $out/extensions/md-log.ts \
          --replace-fail 'const resolved = path.isAbsolute(filepath) ? filepath : path.resolve(ctx.cwd, filepath);' \
          'const root = path.resolve(ctx.cwd, "Registro");
            const resolved = path.isAbsolute(filepath)
              ? path.resolve(filepath)
              : path.resolve(filepath.startsWith("Registro/") ? ctx.cwd : root, filepath);
            const relative = path.relative(root, resolved);
            if (!relative || relative === ".." || relative.startsWith("../") || path.isAbsolute(relative) || path.extname(resolved) !== ".md") {
              ctx.ui.notify("Use a .md file inside Registro: /md-log Aula.md", "error");
              return;
            }
            try {
              fs.mkdirSync(path.dirname(resolved), { recursive: true });
              if (!fs.existsSync(resolved)) fs.closeSync(fs.openSync(resolved, "wx"));
            } catch (error) {
              ctx.ui.notify("Cannot create study log: " + String(error), "error");
              return;
            }' \
          --replace-fail 'Mirror the session to a markdown file (backfills history)' \
                         'Mirror the session to Registro/<name>.md (creates file, backfills history)' \
          --replace-fail '// The file must already exist — /md-log links into an existing note,' \
                         '// Study logs are created in Registro; validate the target before linking.' \
          --replace-fail '// it never creates one. This avoids silently scattering new files' "" \
          --replace-fail "// (and parent directories) around the vault from a typo'd path." ""

        substituteInPlace \
          $out/extensions/visual-tools/tools/mermaid_tools.ts \
          $out/extensions/visual-tools/tools/svg_tools.ts \
          --replace-fail '@sinclair/typebox' 'typebox'

        substituteInPlace \
          $out/extensions/interactive-subagents/index.ts \
          $out/extensions/interactive-subagents/subagent-done.ts \
          $out/extensions/interactive-subagents/tools/safe-bash.ts \
          --replace-warn '@mariozechner/pi-coding-agent' '@earendil-works/pi-coding-agent' \
          --replace-warn '@mariozechner/pi-tui' '@earendil-works/pi-tui' \
          --replace-warn '@sinclair/typebox' 'typebox'

        substituteInPlace $out/extensions/visual-tools/tools/mermaid_tools.ts \
          --replace-fail 'const MMDC_BIN = join(EXTENSION_DIR, "node_modules", ".bin", "mmdc")' \
                         'const MMDC_BIN = "${lib.getExe pkgs.mermaid-cli}"'

        substituteInPlace $out/extensions/visual-tools/tools/_common.ts \
          --replace-fail 'export const CHROME_CANDIDATES = [' \
                         'export const CHROME_CANDIDATES = ["${lib.getExe pkgs.chromium}",'

        substituteInPlace $out/agents/researcher.md \
          --replace-fail 'tools: web_search, web_fetch, safe_bash' \
                         'tools: web_search, web_fetch' \
          --replace-fail 'model: openrouter/z-ai/glm-5.3' \
                         'model: openai-codex/gpt-5.6-luna'

        substituteInPlace $out/agents/mermaid-maker.md \
          --replace-fail 'model: anthropic/claude-sonnet-5' \
                         'model: openai-codex/gpt-5.6-luna' \
          --replace-fail 'thinking: medium' \
                         'thinking: low'

        substituteInPlace $out/agents/svg-maker.md \
          --replace-fail 'model: anthropic/claude-sonnet-5' \
                         'model: openai-codex/gpt-5.6-terra'

      '';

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
          exec ${lib.getExe pkgs.unstable.pi-coding-agent} \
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
}
