#!/usr/bin/env python3
"""PreToolUse guardrail: Claude never changes or decrypts the sops secrets.

Blocks:
- file tools (Write, Edit, MultiEdit, NotebookEdit) on secrets/ or .sops.yaml;
- any Bash command that runs `sops` (it edits or decrypts secrets);
- any Bash command that names secrets/ or .sops.yaml, unless it is a plain
  read-only command (ls, cat, git status/log/diff, ...) with no redirection.

Exit 2 with a message on stderr blocks the tool call and tells Claude why.
"""

import json
import re
import shlex
import sys

PROTECTED = re.compile(r"(^|[\s/'\"=])(secrets/|\.sops\.ya?ml\b)")
READ_ONLY = {"ls", "cat", "head", "tail", "wc", "file", "stat", "grep", "rg", "bat"}
READ_ONLY_GIT = {"status", "log", "diff", "show", "ls-files", "blame"}
WRITE_MARKS = re.compile(r">|\btee\b|\bsed\s+-i|\bperl\s+-i|\btruncate\b|\bdd\b")
MESSAGE = (
    "protect_secrets: Claude does not edit or decrypt the sops secrets "
    "(secrets/, .sops.yaml). Show the user the change; they run `sops secrets/<file>` themselves."
)


def protected_path(path: str) -> bool:
    return bool(PROTECTED.search("/" + path))


def bash_allowed(command: str) -> bool:
    if re.search(r"(^|[\s;&|(`])sops(\s|$)", command):
        return False
    if not PROTECTED.search(command):
        return True
    if WRITE_MARKS.search(command) or re.search(r"[;&|`]|\$\(", command):
        return False
    try:
        words = shlex.split(command)
    except ValueError:
        return False
    if not words:
        return True
    if words[0] in READ_ONLY:
        return True
    return words[0] == "git" and len(words) > 1 and words[1] in READ_ONLY_GIT


def main() -> int:
    data = json.load(sys.stdin)
    tool = data.get("tool_name", "")
    params = data.get("tool_input", {})
    if tool in {"Write", "Edit", "MultiEdit", "NotebookEdit"}:
        path = params.get("file_path") or params.get("notebook_path") or ""
        if protected_path(path):
            print(MESSAGE, file=sys.stderr)
            return 2
    elif tool == "Bash":
        if not bash_allowed(params.get("command", "")):
            print(MESSAGE, file=sys.stderr)
            return 2
    return 0


if __name__ == "__main__":
    sys.exit(main())
