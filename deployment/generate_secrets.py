#!/usr/bin/env python3

"""Copy secrets_template/*_template.txt into secrets/<name>.txt.

Usage: generate_secrets.py [source_dir] [target_dir]
- Default source: deployment/secrets_template
- Default target: deployment/secrets

Skip rule: an existing target file is preserved ONLY when it looks like a real
secret, meaning ALL of these are true:
  - file has non-empty content (surrounding whitespace ignored),
  - content differs from the template's content,
  - content is not the literal placeholder "changeme".
In every other case (missing, empty, equal to template, or "changeme") the
template is copied over so placeholders get refreshed.
"""

import shutil
import sys
from pathlib import Path


PLACEHOLDER = "changeme"


def read_normalized(path: Path) -> str:
    try:
        return path.read_text().strip()
    except OSError:
        return ""


def is_real_secret(target: Path, template: Path) -> bool:
    target_norm = read_normalized(target)
    if not target_norm:
        return False
    if target_norm == read_normalized(template):
        return False
    if target_norm == PLACEHOLDER:
        return False
    return True


def main() -> int:
    argv = sys.argv
    source_dir = Path(argv[1]) if len(argv) > 1 else Path("deployment/secrets_template")
    target_dir = Path(argv[2]) if len(argv) > 2 else Path("deployment/secrets")

    if not source_dir.is_dir():
        print(f"Error: {source_dir} does not exist.", file=sys.stderr)
        return 1

    target_dir.mkdir(parents=True, exist_ok=True)

    templates = sorted(source_dir.glob("*_template.txt"))
    if not templates:
        print(f"Warning: no *_template.txt files found in {source_dir}.")
        return 0

    ignored = sorted(
        p for p in source_dir.glob("*.txt") if not p.name.endswith("_template.txt")
    )
    if ignored:
        print(f"Ignored (do not match *_template.txt, will NOT be processed):")
        for p in ignored:
            print(f"  - {p}")
        print()

    created = 0
    preserved = 0
    overwritten = 0

    for tmpl in templates:
        target_name = tmpl.name.replace("_template", "")
        target = target_dir / target_name

        if not target.exists():
            shutil.copyfile(tmpl, target)
            print(f"Created:     {target}")
            created += 1
            continue

        if is_real_secret(target, tmpl):
            print(f"Preserved:   {target} (real value detected)")
            preserved += 1
        else:
            shutil.copyfile(tmpl, target)
            print(f"Overwritten: {target} (was empty/placeholder/template)")
            overwritten += 1

    print()
    print(f"Summary: created={created}  preserved={preserved}  overwritten={overwritten}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
