{
  inputs,
  lib,
  pkgs,
  studyWorkflow,
  reviewer,
}:
pkgs.runCommand "pi-learning-resources" { } ''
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

  # Mantenha o formato de transcrição upstream e grave os estudos em Registro.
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

''
