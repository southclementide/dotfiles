"""Tests for protect_secrets.py. Run: python3 -m unittest discover -s .claude/hooks"""

import json
import subprocess
import sys
import unittest
from pathlib import Path

HOOK = Path(__file__).with_name("protect_secrets.py")


def run(tool, **params):
    data = json.dumps({"tool_name": tool, "tool_input": params})
    return subprocess.run([sys.executable, HOOK], input=data, text=True, capture_output=True).returncode


class FileTools(unittest.TestCase):
    def test_blocks_secrets(self):
        for p in ["secrets/secrets.yml", "/home/u/.config/home-manager/secrets/work_git_config.yml", ".sops.yaml", "./.sops.yaml"]:
            for tool in ["Write", "Edit", "MultiEdit"]:
                self.assertEqual(run(tool, file_path=p), 2, (tool, p))

    def test_allows_other_files(self):
        for p in ["modules/common/secrets.nix", "home.nix", "/home/u/.config/home-manager/AGENTS.md"]:
            self.assertEqual(run("Edit", file_path=p), 0, p)


class Bash(unittest.TestCase):
    def test_blocks(self):
        for c in [
            "sops secrets/secrets.yml",
            "sops -d secrets/secrets.yml",
            "SOPS_AGE_KEY_FILE=x sops -d secrets/secrets.yml",
            "nix run nixpkgs#sops -- secrets/secrets.yml",
            "echo x > secrets/secrets.yml",
            "sed -i s/a/b/ secrets/secrets.yml",
            "rm secrets/secrets.yml",
            "git checkout -- secrets/secrets.yml",
            "cp /tmp/x .sops.yaml",
            "cat secrets/secrets.yml | tee secrets/x.yml",
            "python3 -c 'open(\"secrets/secrets.yml\",\"w\")'",
        ]:
            self.assertEqual(run("Bash", command=c), 2, c)

    def test_allows(self):
        for c in [
            "ls secrets",
            "ls -la secrets/",
            "cat .sops.yaml",
            "git diff secrets/secrets.yml",
            "git log -- secrets/",
            "nh home switch -c personal .",
            "grep -rn secrets modules",
        ]:
            self.assertEqual(run("Bash", command=c), 0, c)


if __name__ == "__main__":
    unittest.main()
