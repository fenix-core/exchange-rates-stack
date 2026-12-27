#!/usr/bin/env python3
"""Recompute the progress totals of the checklists from their checkboxes.

    python3 .ai/tools/totals.py           # rewrite the totals
    python3 .ai/tools/totals.py --check   # exit 1 if any total is stale

Canonical checkboxes live in checklists/fase-*.md and cross-cutting.md. Each
task belongs to exactly one vertical (VERTICALS), so both views add up.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LISTS = ROOT / "checklists"
CACHE_TASK = re.compile(r"- \[.\] \[[^\]]*\] (~~)?Cache —")


def count(text):
    return len(re.findall(r"^- \[x\]", text, re.M)), len(re.findall(r"^- \[ \]", text, re.M))


def cells(done, pending):
    total = done + pending
    return f"{total} | {done} | {pending} | {round(100 * done / total) if total else 0}%"


def state(done, pending):
    if not pending:
        return "✅ Completa"
    return "🟡 En progreso" if done else "🔲 Por iniciar"


def section(text, heading):
    match = re.search(rf"^## {re.escape(heading)}.*?(?=^## |\Z)", text, re.M | re.S)
    if not match:
        sys.exit(f"section not found: {heading}")
    return match[0]


def replace_once(pattern, new, text, where):
    text, hits = re.subn(pattern, lambda match: match[1] + new, text, flags=re.M)
    if hits != 1:
        sys.exit(f"{where}: expected one totals row, found {hits}")
    return text


phases = {path: path.read_text() for path in [*sorted(LISTS.glob("fase-*.md")), LISTS / "cross-cutting.md"]}


def phase(number):
    return next(text for path, text in phases.items() if path.name.startswith(f"fase-{number}-"))


cross = phases[LISTS / "cross-cutting.md"]
wishlist = section(cross, "Scheduler abstraction")
foundation = section(phase(1), "Tarea 1.1").split("\n")
cache = "\n".join(line for line in foundation if CACHE_TASK.match(line))
persistence = "\n".join(line for line in foundation if not CACHE_TASK.match(line))
VERTICALS = {
    1: [section(phase(1), "Tarea 1.0"), persistence, section(phase(1), "Tarea 1.3"), section(phase(1), "Tarea 1.4")],
    2: [cache, section(phase(1), "Tarea 1.2"), section(phase(1), "Tarea 1.5"), wishlist],
    3: [phase(4)],
    4: [phase(5), phase(6)],
    5: [phase(7), section(phase(8), "Sub-tarea 8.2")],
    6: [section(phase(1), "Tarea 1.6"), section(phase(8), "Sub-tarea 8.3")],
    7: [phase(2), phase(3), section(phase(8), "Sub-tarea 8.1")],
    8: [section(phase(8), "Sub-tarea 8.4"), cross.replace(wishlist, "")],
}

result = {}


def set_header(path, done, pending):
    row = f"| {cells(done, pending)} | {state(done, pending)} |"
    pattern = r"(<!-- resumen-totales:start -->\n.*\n\|[-|]+\|\n)\|.*\|$"
    result[path] = replace_once(pattern, row, path.read_text(), path.name)


index, vertical_index = ROOT / "checklist.md", ROOT / "checklist-vertical.md"
index_text, vertical_text = index.read_text(), vertical_index.read_text()
totals, vertical_totals = [0, 0], [0, 0]
for path, text in phases.items():
    done, pending = count(text)
    totals = [totals[0] + done, totals[1] + pending]
    set_header(path, done, pending)
    row = rf"(\(checklists/{re.escape(path.name)}\) \| )\d+ \| \d+ \| \d+ \| \d+%"
    index_text = replace_once(row, cells(done, pending), index_text, index.name)
    row = rf"(\(checklists/{re.escape(path.name)}\) \|(?:[^|\n]*\|){{5}} )[^|\n]*(?= \|$)"
    index_text = replace_once(row, state(done, pending), index_text, index.name)
bold = " | ".join(f"**{cell}**" for cell in cells(*totals).split(" | "))
index_text = replace_once(r"(^\| \*\*TOTAL\*\* \| \| \| )\*\*\d+\*\* \| \*\*\d+\*\* \| \*\*\d+\*\* \| \*\*\d+%\*\*", bold, index_text, index.name)

for number, parts in VERTICALS.items():
    done, pending = count("\n".join(parts))
    vertical_totals = [vertical_totals[0] + done, vertical_totals[1] + pending]
    set_header(next(LISTS.glob(f"vertical-{number}-*.md")), done, pending)
    row = f"{cells(done, pending)} | {state(done, pending)} |"
    vertical_text = replace_once(rf"(^\| {number} \|(?:[^|\n]*\|){{3}} ).*$", row, vertical_text, vertical_index.name)
if totals != vertical_totals:
    sys.exit(f"phases {totals} and verticals {vertical_totals} differ: fix VERTICALS")
vertical_text = replace_once(r"(la suma \()\d+(?=\) coincide)", str(sum(totals)), vertical_text, vertical_index.name)
result[index], result[vertical_index] = index_text, vertical_text

stale = [path for path, text in result.items() if path.read_text() != text]
for path in stale:
    print("stale:" if "--check" in sys.argv else "updated:", path.relative_to(ROOT))
    if "--check" not in sys.argv:
        path.write_text(result[path])
print(f"{totals[0]} done, {totals[1]} pending")
sys.exit(1 if stale and "--check" in sys.argv else 0)
