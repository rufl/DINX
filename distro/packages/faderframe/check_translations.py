#!/usr/bin/env python3
"""Check FaderFrame UI catalogs against source literals and format templates."""
from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

# Rust string literals used as UI messages. The GTK patterns deliberately cover
# constructors, setters and builder properties, as well as explicit tr() calls.
STRING = r'r?"((?:\\.|[^"\\])*)"'
UI_CALL = re.compile(
    r"(?:gtk::(?:Label::new|Button::with_label|CheckButton::with_label|ToggleButton::with_label)"
    r"|\.set_(?:label|tooltip_text|placeholder_text|title|accessible_name|accessible_description)"
    r"|\.update_property|\.with_(?:label|title|subtitle)|\btr_format!|\btr)\s*\("
)
FORMAT = re.compile(r"\bformat!\s*\(")
# The start screen's heading/choice helpers receive literals before passing
# them to GTK; these are translated in the helpers, not at their call sites.
START_HELPERS = re.compile(
    rf'\bheading\(\s*({STRING})'
    rf'|\bchoice\(\s*({STRING})\s*,\s*({STRING})',
    re.DOTALL,
)
PLACEHOLDER = re.compile(r"\{(?:[A-Za-z_][A-Za-z0-9_]*|\d+)?(?:[^{}]*)\}|%(?:\d+\$)?[-+#0 '\\]*\d*(?:\.\d+)?[diuoxXfFeEgGcs]")


def decode_rust_string(value: str) -> str:
    escapes = {"n": "\n", "r": "\r", "t": "\t", "0": "\0", "\\": "\\", '"': '"'}
    return re.sub(r"\\([nrt0\\\"])", lambda match: escapes[match.group(1)], value)


def canonical_key(value: str) -> str:
    # Rust's escaped line continuations carry source indentation that is not
    # part of the compiled message or stable across source formatting.
    return re.sub(r"\\\n[ \t]*", "", value)


def first_string_argument(text: str, start: int) -> str | None:
    """Return a literal in the first argument, skipping strings/comments safely."""
    depth = 1
    i = start
    while i < len(text):
        if text.startswith("//", i):
            end = text.find("\n", i + 2)
            i = len(text) if end < 0 else end + 1
            continue
        if text.startswith("/*", i):
            i += 2
            nested = 1
            while i < len(text) and nested:
                if text.startswith("/*", i):
                    nested += 1
                    i += 2
                elif text.startswith("*/", i):
                    nested -= 1
                    i += 2
                else:
                    i += 1
            continue

        # Raw Rust strings may contain quotes and newlines; consume through
        # their matching closing delimiter before looking for another token.
        raw = re.match(r'r(#{0,16})"', text[i:])
        if raw:
            hashes = raw.group(1)
            content_start = i + raw.end()
            terminator = '"' + hashes
            end = text.find(terminator, content_start)
            if end < 0:
                return None
            if depth >= 1:
                return text[content_start:end] or None
            i = end + len(terminator)
            continue

        if text[i] == '"':
            match = re.match(r'"((?:\\.|[^"\\])*)"', text[i:], re.DOTALL)
            if match:
                return decode_rust_string(match.group(1)) or None
            return None

        char = text[i]
        if char in "([{":
            depth += 1
        elif char in ")]}":
            depth -= 1
            if depth == 0:
                return None
        elif char == "," and depth == 1:
            return None
        i += 1
    return None


def discover(source: Path) -> set[str]:
    keys: set[str] = set()
    for path in source.rglob("*.rs"):
        text = path.read_text(encoding="utf-8")
        for match in UI_CALL.finditer(text):
            value = first_string_argument(text, match.end())
            if value and not value.startswith(("app.", "gtk-", "document-", "window-", "user-", "view-")):
                keys.add(value)
        if path.name == "start.rs":
            for match in START_HELPERS.finditer(text):
                for value in (match.group(2), match.group(4), match.group(6)):
                    if value:
                        keys.add(decode_rust_string(value))
        # Dynamic format templates are discovered at their source UI call
        # site when wrapped in tr(), which is covered by UI_CALL above.
    return keys


def placeholders(text: str) -> list[str]:
    return sorted(PLACEHOLDER.findall(text))


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("source", type=Path, help="crates/faderframe-ui/src directory")
    parser.add_argument("catalogs", nargs=3, type=Path, metavar="CATALOG")
    args = parser.parse_args()
    keys = discover(args.source)
    failed = False
    for path in args.catalogs:
        try:
            data = json.loads(path.read_text(encoding="utf-8"))
        except (OSError, json.JSONDecodeError) as error:
            print(f"{path}: {error}", file=sys.stderr)
            failed = True
            continue
        if not isinstance(data, dict) or any(not isinstance(k, str) or not isinstance(v, str) for k, v in data.items()):
            print(f"{path}: catalog must be a JSON string-to-string object", file=sys.stderr)
            failed = True
            continue
        source_keys = {canonical_key(key) for key in keys}
        catalog = {canonical_key(key): value for key, value in data.items()}
        missing = sorted(source_keys - catalog.keys())
        extra = sorted(catalog.keys() - source_keys)
        empty = sorted(k for k, v in catalog.items() if not v.strip())
        mismatch = sorted(
            key for key in source_keys & catalog.keys()
            if placeholders(key) != placeholders(catalog[key])
        )
        print(f"{path}: discovered={len(source_keys)} catalog={len(catalog)} missing={len(missing)} extra={len(extra)} empty={len(empty)} placeholder_mismatch={len(mismatch)}")
        for label, values in (("missing", missing), ("extra", extra), ("empty", empty), ("placeholder mismatch", mismatch)):
            for key in values:
                print(f"  {label}: {key!r}")
        failed |= bool(missing or extra or empty or mismatch)
    return int(failed)


if __name__ == "__main__":
    raise SystemExit(main())
