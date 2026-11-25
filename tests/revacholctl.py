"""Confere os comandos enviados sem construir, atualizar ou ativar o sistema."""

import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest


SCRIPT = Path(sys.argv.pop(1)).resolve()
BUILD_RESULT = "/nix/store/test-nixos-system-notebook"


class ManagementCommands(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.repo = self.root / "repo with spaces"
        self.repo.mkdir()
        self.bin = self.root / "bin"
        self.bin.mkdir()
        self.log = self.root / "calls.jsonl"
        self.state = self.root / "state with spaces"
        fake = (
            f"#!{sys.executable}\n"
            "import json, os, sys\n"
            "from pathlib import Path\n"
            "with open(os.environ['CALL_LOG'], 'a') as log:\n"
            "    log.write(json.dumps([Path(sys.argv[0]).name, sys.argv[1:], os.getcwd()]) + '\\n')\n"
            "if sys.argv[1:2] == ['build'] and '--print-out-paths' in sys.argv and '--dry-run' not in sys.argv:\n"
            f"    print({BUILD_RESULT!r})\n"
        )
        for command in ("nix", "sudo", "git"):
            executable = self.bin / command
            executable.write_text(fake)
            executable.chmod(0o755)
        self.env = {
            **os.environ,
            "PATH": f"{self.bin}:{os.environ['PATH']}",
            "CALL_LOG": str(self.log),
            "REVACHOL_DIR": str(self.repo),
            "REVACHOL_HOST": "notebook",
            "XDG_STATE_HOME": str(self.state),
        }

    def run_command(self, *arguments):
        return subprocess.run(
            ["bash", str(SCRIPT), *arguments],
            env=self.env,
            cwd=self.root,
            capture_output=True,
            text=True,
        )

    def calls(self):
        if not self.log.exists():
            return []
        return [json.loads(line) for line in self.log.read_text().splitlines()]

    def test_check_works_outside_repository(self):
        result = self.run_command("check", "--show-trace")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.calls()[0][:2], ["nix", [
            "flake", "check", "--no-write-lock-file",
            f"path:{self.repo}", "--show-trace",
        ]])

    def test_formatter_uses_repository_directory(self):
        result = self.run_command("fmt", "--fail-on-change")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.calls(), [[
            "nix", ["fmt", "--no-write-lock-file", "--", "--fail-on-change"], str(self.repo),
        ]])

    def test_build_keeps_result_outside_repository(self):
        result = self.run_command("build", "--cores", "6", "--max-jobs", "1")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertTrue((self.state / "revachol/notebook").is_dir())
        self.assertEqual(self.calls()[0][:2], ["nix", [
            "build", "--no-write-lock-file",
            f"path:{self.repo}#nixosConfigurations.notebook.config.system.build.toplevel",
            "--out-link", str(self.state / "revachol/notebook/system"),
            "--cores", "6", "--max-jobs", "1",
        ]])

    def test_build_keeps_existing_file_at_result_path(self):
        link_path = self.state / "revachol/notebook/system"
        link_path.parent.mkdir(parents=True)
        link_path.write_text("arquivo local")
        result = self.run_command("build")
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(link_path.read_text(), "arquivo local")
        self.assertEqual(self.calls(), [])

    def test_diff_uses_fresh_build_output_even_without_link(self):
        result = self.run_command("diff", "--no-link")
        self.assertEqual(result.returncode, 0, result.stderr)
        calls = self.calls()
        self.assertEqual(calls[0][1][0], "build")
        self.assertIn("--print-out-paths", calls[0][1])
        self.assertEqual(calls[1][:2], ["nix", [
            "store", "diff-closures", "/run/current-system",
            BUILD_RESULT,
        ]])
        self.assertIn("notebook", result.stderr)

    def test_diff_dry_run_does_not_compare_stale_build(self):
        result = self.run_command("diff", "--dry-run")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual([call[1][0] for call in self.calls()], ["build"])

    def test_activation_arguments_are_forwarded(self):
        for action in ("boot", "switch"):
            with self.subTest(action=action):
                result = self.run_command(action, "--show-trace")
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertEqual(self.calls()[-1][:2], ["sudo", [
                    "nixos-rebuild", action, "--no-write-lock-file", "--flake",
                    f"path:{self.repo}#notebook", "--show-trace",
                ]])

    def test_update_preserves_selected_inputs(self):
        result = self.run_command("update", "nixpkgs", "home-manager")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.calls()[0][:2], ["nix", [
            "flake", "update", "--flake", str(self.repo), "nixpkgs", "home-manager",
        ]])

    def test_help_and_unknown_command_have_no_side_effects(self):
        self.assertEqual(self.run_command().returncode, 0)
        self.assertEqual(self.run_command("unknown").returncode, 2)
        self.assertEqual(self.calls(), [])
        self.assertFalse(self.state.exists())


if __name__ == "__main__":
    unittest.main()
