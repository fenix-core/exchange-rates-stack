#!/usr/bin/env python3
"""Check the AI context budget (ADR 0017) and the doc links of every repo.

    python3 .ai/tools/audit.py [REPO ...]   # default: this hub and its siblings

Exit 1 on any problem. Cross-repo links are checked against the sibling
working trees, so each one should be on an up-to-date branch.
"""
import re
import subprocess
import sys
from pathlib import Path

HUB = Path(__file__).resolve().parents[2]
SUFFIXES = ("stack", "api", "web", "frontend", "app")
BRIEF_MAX_BYTES, BRIEF_MAX_LINES = 6000, 100
AI_BRIEF_MAX_BYTES = 3500
DESCRIPTION_MAX_CHARS = 400
VENDORED = (".agents/", ".github/copilot-instructions.md")
LINK = re.compile(r"\]\(([^)\s]+)\)")
REPO_URL = re.compile(r"https://github\.com/fenix-core/(exchange-rates-[a-z]+)/(?:blob|tree)/main/([^#]*)")


def frontmatter(text):
    match = re.match(r"---\n(.*?)\n---", text, re.S)
    return match[1] if match else ""


def description(text):
    match = re.search(r"^description:\s*(.*?)(?=^[\w-]+:|\Z)", frontmatter(text), re.S | re.M)
    return match[1].strip() if match else ""


def budget_problems(repo):
    brief, claude = repo / "AGENTS.md", repo / "CLAUDE.md"
    if not brief.is_file():
        yield "AGENTS.md is missing"
    else:
        text = brief.read_text()
        size, lines = len(text.encode()), text.count("\n")
        if size > BRIEF_MAX_BYTES or lines > BRIEF_MAX_LINES:
            yield f"AGENTS.md has {size} B and {lines} lines (max {BRIEF_MAX_BYTES} B, {BRIEF_MAX_LINES} lines)"
    if not claude.is_file() or claude.read_text().strip() != "@AGENTS.md":
        yield "CLAUDE.md must only contain `@AGENTS.md`"
    ai_brief = repo / ".ai" / "CLAUDE.md"
    if ai_brief.is_file() and ai_brief.stat().st_size > AI_BRIEF_MAX_BYTES:
        yield f".ai/CLAUDE.md has {ai_brief.stat().st_size} B (max {AI_BRIEF_MAX_BYTES})"
    for rule in sorted((repo / ".claude" / "rules").glob("**/*.md")):
        if "paths:" not in frontmatter(rule.read_text()):
            yield f"{rule.relative_to(repo)} has no `paths:`, so it loads in every session"
    for skill in sorted((repo / ".claude" / "skills").glob("*/SKILL.md")):
        if skill.parent.is_symlink():  # installed with `npx skills`
            continue
        length = len(description(skill.read_text()))
        if not 0 < length <= DESCRIPTION_MAX_CHARS:
            yield f"{skill.relative_to(repo)} description has {length} chars (1 to {DESCRIPTION_MAX_CHARS})"


def link_problems(repo, files):
    for name in files:
        path = repo / name
        if not name.endswith(".md") or name.startswith(VENDORED) or not path.is_file():
            continue
        text = re.sub(r"^```.*?^```", "", path.read_text(), flags=re.S | re.M)
        for link in LINK.findall(text):
            remote = REPO_URL.match(link)
            if remote:
                sibling = HUB.parent / remote[1]
                if not sibling.is_dir():
                    continue
                target = sibling / remote[2]
            elif re.match(r"[a-z]+:|#", link):
                continue
            else:
                target = path.parent / link.split("#")[0]
            if not target.exists():
                yield f"{name}: broken link {link}"


def has_commits(repo):
    return subprocess.run(["git", "-C", str(repo), "rev-parse", "--verify", "-q", "HEAD"], capture_output=True).returncode == 0


def tracked_files(repo):
    command = ["git", "-C", str(repo), "ls-files", "--cached", "--others", "--exclude-standard"]
    return subprocess.run(command, capture_output=True, text=True, check=True).stdout.splitlines()


def main(arguments):
    repos = [Path(argument).resolve() for argument in arguments] or [HUB.parent / f"exchange-rates-{suffix}" for suffix in SUFFIXES]
    failed = False
    for repo in repos:
        files = tracked_files(repo) if repo.is_dir() and has_commits(repo) else []
        if not files:
            print(f"- {repo.name}: skipped (missing or without commits)")
            continue
        problems = [*budget_problems(repo), *link_problems(repo, files)]
        failed |= bool(problems)
        print(f"- {repo.name}: {'OK' if not problems else f'{len(problems)} problem(s)'}")
        for problem in problems:
            print(f"    {problem}")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
