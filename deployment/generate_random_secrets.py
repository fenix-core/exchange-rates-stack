#!/usr/bin/env python3

"""Generate cryptographically strong random secrets directly into
deployment/secrets/<name>.txt (the directory Docker file-secrets mount from).

Interactive: presents a menu so the operator chooses which secret(s) to
(re)generate. If a target file already holds a real value (one that differs
from the template AND from the literal placeholder "changeme") the script
prompts before overwriting.

Generated files are written without a trailing newline and with mode 0644 — the
parent `secrets/` directory should be locked to 0700 so only the owner can
traverse into it, but the files themselves need to be world-readable for
Docker bind-mount file-secrets to work: the container's `appuser` typically
has a different UID than the host operator, so 0600 makes the file unreadable
once mounted at /run/secrets/<name>.

Usage:
  generate_random_secrets.py [target_dir] [templates_dir]

Defaults:
  target_dir    = deployment/secrets
  templates_dir = deployment/secrets_template
"""

import secrets
import string
import sys
from pathlib import Path


PLACEHOLDER = "changeme"

# (file_basename, kind, length, human description)
GENERATABLE = [
    ("postgres_password",             "alphanumeric", 32, "Embedded `postgres` cluster admin (profile db/postgres)"),
    ("postgres_migration_password",   "alphanumeric", 32, "Role exchange_rates_migration (DDL / DB owner)"),
    ("postgres_app_password",         "alphanumeric", 32, "Role exchange_rates_app (runtime CRUD)"),
    ("postgres_readonly_password",    "alphanumeric", 32, "Role exchange_rates_readonly (BI / reports)"),
    ("postgres_public_password",      "alphanumeric", 32, "Role exchange_rates_public (public tables only)"),
    ("redis_password",                "alphanumeric", 32, "Redis auth (embedded `redis`, profile db/cache)"),
    ("redis_commander_password",      "alphanumeric", 24, "Redis Commander HTTP login (profile db-tools)"),
    ("pgadmin_password",              "alphanumeric", 24, "pgAdmin login (profile db-tools)"),
    ("rest_api_jwt_secret",           "urlsafe",      64, "API JWT signing secret (HS256, >=256 bits)"),
    ("rest_api_webhook_signing_key",  "alphanumeric", 64, "API webhook master signing key (>=32 chars)"),
    ("rest_api_admin_api_token",      "alphanumeric", 48, "API break-glass admin bearer token (>=32 chars)"),
    ("web_internal_token",            "alphanumeric", 48, "Web SSR → BFF internal token (captcha bypass)"),
    ("web_session_password",          "alphanumeric", 48, "Web sealed human-session cookie (>=32 chars)"),
    ("frontend_session_password",     "alphanumeric", 48, "Management app sealed session cookie (>=32 chars)"),
]


def gen_urlsafe(n: int) -> str:
    return secrets.token_urlsafe(n * 2)[:n]


def gen_alphanumeric(n: int) -> str:
    alphabet = string.ascii_letters + string.digits
    return "".join(secrets.choice(alphabet) for _ in range(n))


GENERATORS = {
    "urlsafe": gen_urlsafe,
    "alphanumeric": gen_alphanumeric,
}


def read_norm(path: Path) -> str:
    try:
        return path.read_text().strip()
    except OSError:
        return ""


def needs_confirmation(target: Path, template: Path) -> bool:
    val = read_norm(target)
    if not val:
        return False
    if val == PLACEHOLDER:
        return False
    if template.exists() and val == read_norm(template):
        return False
    return True


def preview(value: str, head: int = 8, tail: int = 6) -> str:
    if len(value) <= head + tail + 3:
        return value
    return f"{value[:head]}...{value[-tail:]}"


def render_menu(target_dir: Path) -> None:
    print()
    print(f"Generate random secrets → {target_dir}/")
    print()
    name_w = max(len(name) for name, *_ in GENERATABLE)
    for i, (name, kind, length, desc) in enumerate(GENERATABLE, start=1):
        spec = f"{kind}, {length} chars"
        print(f"  [{i}] {name:<{name_w}}  {spec:<28}  {desc}")
    print("  [a] todos los auto-generables")
    print("  [q] salir sin generar")
    print()


def parse_selection(raw: str, total: int) -> list:
    raw = raw.strip().lower()
    if raw in ("", "a", "all"):
        return list(range(1, total + 1))
    if raw in ("q", "quit", "exit"):
        return []
    chosen = set()
    for chunk in raw.split(","):
        chunk = chunk.strip()
        if not chunk:
            continue
        if not chunk.isdigit():
            raise ValueError(f"Selección inválida: '{chunk}'")
        n = int(chunk)
        if not (1 <= n <= total):
            raise ValueError(f"Fuera de rango: {n} (válido: 1..{total})")
        chosen.add(n)
    return sorted(chosen)


def confirm_overwrite(target: Path, current_preview: str) -> bool:
    print(f"[!] {target} ya tiene un valor real distinto al template/'changeme'.")
    print(f"    Preview: {current_preview}")
    while True:
        try:
            ans = input("    Sobreescribir? [y/N]: ").strip().lower()
        except (EOFError, KeyboardInterrupt):
            print()
            return False
        if ans in ("", "n", "no"):
            return False
        if ans in ("y", "yes", "s", "si", "sí"):
            return True
        print("    Respuesta inválida. Esperado: y / n")


def main() -> int:
    argv = sys.argv
    target_dir = Path(argv[1]) if len(argv) > 1 else Path("deployment/secrets")
    templates_dir = Path(argv[2]) if len(argv) > 2 else Path("deployment/secrets_template")

    target_dir.mkdir(parents=True, exist_ok=True)

    render_menu(target_dir)

    try:
        raw = input("Selección [a]: ")
        selection = parse_selection(raw, len(GENERATABLE))
    except (EOFError, KeyboardInterrupt):
        print()
        print("Cancelado.")
        return 1
    except ValueError as e:
        print(f"Error: {e}", file=sys.stderr)
        return 2

    if not selection:
        print("Nada que generar.")
        return 0

    print()
    written = 0
    skipped = 0

    for idx in selection:
        name, kind, length, _ = GENERATABLE[idx - 1]
        target = target_dir / f"{name}.txt"
        template = templates_dir / f"{name}_template.txt"

        if needs_confirmation(target, template):
            cur = read_norm(target)
            if not confirm_overwrite(target, preview(cur)):
                print(f"Skipped:  {target} (mantengo valor existente)")
                skipped += 1
                continue

        value = GENERATORS[kind](length)
        target.write_text(value)
        try:
            # 0644 — readable by the container user (different UID than host operator).
            # The `secrets/` parent directory must stay 0700 to prevent traversal.
            target.chmod(0o644)
        except OSError:
            pass
        print(f"Wrote:    {target}")
        written += 1

    print()
    print(f"Summary: wrote={written}  skipped={skipped}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
