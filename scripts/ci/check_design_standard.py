#!/usr/bin/env python3
"""Check that Inra's tracked design standard has not drifted from the code.

This is intentionally a structural check, not a visual judge:
  * required normative documents and the AGENTS.md entry point exist;
  * every symbol listed as an approved component/token still exists;
  * raw color/font debt has not increased outside the token files.

Run from any directory: python3 scripts/ci/check_design_standard.py
No third-party dependencies.
"""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MANIFEST_PATH = ROOT / "scripts" / "ci" / "design_standard_manifest.json"


def main() -> int:
    manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
    errors: list[str] = []
    notes: list[str] = []

    print(
        f"Inra design standard {manifest['standard_version']} "
        f"(effective {manifest['effective_date']})"
    )

    for relative in manifest["documents"]:
        path = ROOT / relative
        if not path.is_file():
            errors.append(f"missing normative document: {relative}")
        elif len(path.read_text(encoding="utf-8").strip()) < 200:
            errors.append(f"normative document looks empty/truncated: {relative}")
    print(f"  documents checked: {len(manifest['documents'])}")

    instructions = manifest["instructions"]
    instructions_path = ROOT / instructions["path"]
    if not instructions_path.is_file():
        errors.append(f"missing agent instruction entry: {instructions['path']}")
    else:
        text = instructions_path.read_text(encoding="utf-8")
        for phrase in instructions["required_phrases"]:
            if phrase not in text:
                errors.append(f"agent instructions no longer reference {phrase}")
    print(f"  AGENTS.md references checked: {len(instructions['required_phrases'])}")

    pattern_by_kind = {
        "type": r"(?m)^\s*(?:(?:public|private|fileprivate|internal|open)\s+)?(?:final\s+)?(?:struct|enum|class|actor|protocol)\s+{name}\b",
        "func": r"(?m)^\s*(?:(?:public|private|fileprivate|internal|open)\s+)?(?:static\s+)?func\s+{name}\s*\(",
        "color_token": r"\bstatic\s+(?:let|var)\s+{name}\b",
    }
    for symbol in manifest["symbols"]:
        kind = symbol["kind"]
        if kind not in pattern_by_kind:
            errors.append(f"unknown symbol kind in manifest: {kind}")
            continue
        path = ROOT / symbol["path"]
        if not path.is_file():
            errors.append(f"symbol {symbol['name']}: source file missing: {symbol['path']}")
            continue
        pattern = pattern_by_kind[kind].format(name=re.escape(symbol["name"]))
        if not re.search(pattern, path.read_text(encoding="utf-8")):
            errors.append(
                f"catalog symbol missing in source: {symbol['name']} ({symbol['path']}, {kind})"
            )
    print(f"  approved symbols checked: {len(manifest['symbols'])}")

    debt = manifest["legacy_debt_budget"]
    exempt = {Path(p).as_posix() for p in debt["exempt_token_files"]}
    actual = {name: 0 for name in debt["patterns"]}
    by_file: dict[str, dict[str, int]] = {}
    for path in sorted((ROOT / "Inra").rglob("*.swift")):
        relative = path.relative_to(ROOT).as_posix()
        if relative in exempt:
            continue
        text = path.read_text(encoding="utf-8")
        counts = {
            name: len(re.findall(pattern, text))
            for name, pattern in debt["patterns"].items()
        }
        if any(counts.values()):
            by_file[relative] = counts
        for name, count in counts.items():
            actual[name] += count

    for name, maximum in debt["maximum"].items():
        current = actual.get(name, 0)
        print(f"  debt {name}: {current} / ceiling {maximum}")
        if current > maximum:
            contributors = sorted(
                (
                    (values.get(name, 0), file)
                    for file, values in by_file.items()
                    if values.get(name, 0)
                ),
                reverse=True,
            )
            detail = ", ".join(f"{file}={count}" for count, file in contributors[:8])
            errors.append(
                f"design debt increased: {name} is {current}, ceiling is {maximum}"
                + (f" (top: {detail})" if detail else "")
            )
        elif current < maximum:
            notes.append(
                f"{name} debt decreased ({current} < ceiling {maximum}); "
                "tighten the ceiling in scripts/ci/design_standard_manifest.json"
            )

    for note in notes:
        print(f"NOTE: {note}")
    if errors:
        print("DESIGN STANDARD CHECK FAILED")
        for error in errors:
            print(f"  - {error}")
        return 1
    print("DESIGN STANDARD CHECK PASSED")
    print("  This checks structure and debt only; real-device design acceptance is still required.")
    return 0


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    raise SystemExit(main())
