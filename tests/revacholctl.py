"""Exercise command dispatch without building, updating or activating a system."""

import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest


SCRIPT = Path(sys.argv.pop(1)).resolve()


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
            "nix", ["fmt", "--", "--fail-on-change"], str(self.repo),
        ]])

    def test_build_keeps_result_outside_repository(self):
        result = self.run_command("build", "--offline")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertTrue((self.state / "revachol").is_dir())
        self.assertEqual(self.calls()[0][:2], ["nix", [
            "build", "--no-write-lock-file",
            f"path:{self.repo}#nixosConfigurations.notebook.config.system.build.toplevel",
            "--out-link", str(self.state / "revachol/system"), "--offline",
        ]])

    def test_diff_builds_before_comparing(self):
        result = self.run_command("diff")
        self.assertEqual(result.returncode, 0, result.stderr)
        calls = self.calls()
        self.assertEqual(calls[0][1][0], "build")
        self.assertEqual(calls[1][:2], ["nix", [
            "store", "diff-closures", "/run/current-system",
            str(self.state / "revachol/system"),
        ]])

    def test_activation_arguments_are_forwarded(self):
        for action in ("boot", "switch"):
            with self.subTest(action=action):
                result = self.run_command(action, "--show-trace")
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertEqual(self.calls()[-1][:2], ["sudo", [
                    "nixos-rebuild", action, "--flake",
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
