#!/usr/bin/env python3
"""Apply FaderFrame's locale API and wrap GTK text call arguments."""
from pathlib import Path
import shutil
import sys

ROOT = Path(sys.argv[1])
PACKAGE = Path(__file__).resolve().parent


def insert_after(path, anchor, text):
    value = path.read_text()
    if text.strip() in value:
        return
    if anchor not in value:
        raise SystemExit(f"missing source anchor in {path}: {anchor}")
    path.write_text(value.replace(anchor, anchor + text, 1))


def call_end(text, opening):
    depth = 0
    quote = None
    escaped = False
    line_comment = False
    block_depth = 0
    i = opening
    while i < len(text):
        ch = text[i]
        pair = text[i : i + 2]
        if line_comment:
            if ch == "\n":
                line_comment = False
            i += 1
            continue
        if block_depth:
            if pair == "/*":
                block_depth += 1
                i += 2
                continue
            if pair == "*/":
                block_depth -= 1
                i += 2
                continue
            i += 1
            continue
        if quote:
            if escaped:
                escaped = False
            elif ch == "\\":
                escaped = True
            elif ch == quote:
                quote = None
            i += 1
            continue
        if pair == "//":
            line_comment = True
            i += 2
            continue
        if pair == "/*":
            block_depth = 1
            i += 2
            continue
        if ch in ('"', "'"):
            # Apostrophes in Rust lifetimes are not character literals.
            if ch == "'" and (i + 2 >= len(text) or text[i + 2] != "'"):
                i += 1
                continue
            quote = ch
            i += 1
            continue
        if ch == "(":
            depth += 1
        elif ch == ")":
            depth -= 1
            if depth == 0:
                return i
        i += 1
    raise SystemExit(f"unclosed Rust call beginning at byte {opening}")


def wrap_calls(text, marker, nested_some=False):
    out = []
    cursor = 0
    changed = 0
    while True:
        start = text.find(marker, cursor)
        if start < 0:
            out.append(text[cursor:])
            break
        open_pos = start + len(marker) - 1
        end = call_end(text, open_pos)
        if nested_some:
            inner = text.find("Some(", open_pos + 1, end)
            if inner < 0:
                out.append(text[cursor : end + 1])
                cursor = end + 1
                continue
            arg_open = inner + len("Some")
            arg_end = call_end(text, arg_open)
            arg_start = arg_open + 1
            arg = text[arg_start:arg_end]
            if "crate::i18n::tr(" not in arg and "crate::i18n::tr_format!(" not in arg:
                out.append(text[cursor:arg_start])
                out.append("crate::i18n::tr(&")
                out.append(arg)
                out.append(")")
                changed += 1
            else:
                out.append(text[cursor:arg_end])
            cursor = arg_end
        else:
            arg_start = open_pos + 1
            arg_end = end
            arg = text[arg_start:arg_end]
            if "crate::i18n::tr(" not in arg and "crate::i18n::tr_format!(" not in arg:
                out.append(text[cursor:arg_start])
                out.append("crate::i18n::tr(&")
                out.append(arg)
                out.append(")")
                changed += 1
            else:
                out.append(text[cursor:arg_end])
            cursor = arg_end
    return "".join(out), changed


def rewrite_formatted_calls(text):
    changed = 0
    for prefix in ("crate::i18n::tr(&format!(", "crate::i18n::tr(&&format!("):
        cursor = 0
        while True:
            start = text.find(prefix, cursor)
            if start < 0:
                break
            outer_open = start + prefix.index("(")
            outer_end = call_end(text, outer_open)
            format_start = text.find("format!(", outer_open, outer_end)
            if format_start < 0:
                cursor = outer_end + 1
                continue
            format_open = format_start + len("format!")
            format_end = call_end(text, format_open)
            args = text[format_open + 1 : format_end]
            replacement = "crate::i18n::tr_format!(" + args + ")"
            text = text[:start] + replacement + text[outer_end + 1 :]
            cursor = start + len(replacement)
            changed += 1
    return text, changed

def wrap_formatted_set_text(text):
    marker = ".set_text("
    cursor = 0
    changed = 0
    while True:
        start = text.find(marker, cursor)
        if start < 0:
            return text, changed
        opening = start + len(marker) - 1
        end = call_end(text, opening)
        argument = text[opening + 1 : end]
        if "format!(" in argument and "crate::i18n::tr(" not in argument and "crate::i18n::tr_format!(" not in argument:
            text = text[: opening + 1] + "crate::i18n::tr(&" + argument + ")" + text[end:]
            changed += 1
            cursor = start + len(marker) + len(argument) + len("crate::i18n::tr(&)")
        else:
            cursor = end + 1


def main():
    ui_manifest = ROOT / "crates/faderframe-ui/Cargo.toml"
    manifest_text = ui_manifest.read_text()
    if "[build-dependencies]" not in manifest_text:
        ui_manifest.write_text(manifest_text + "\n[build-dependencies]\nserde_json.workspace = true\n")
    shutil.copyfile(PACKAGE / "src/i18n.rs", ROOT / "crates/faderframe-ui/src/i18n.rs")
    shutil.copyfile(PACKAGE / "src/build.rs", ROOT / "crates/faderframe-ui/build.rs")
    ui_lib = ROOT / "crates/faderframe-ui/src/lib.rs"
    insert_after(ui_lib, "mod icons;\n", "pub mod i18n;\n")
    insert_after(ui_lib, "pub mod i18n;\n", 'include!(concat!(env!("OUT_DIR"), "/tr_format.rs"));\n')
    paths = list((ROOT / "crates/faderframe-ui/src").rglob("*.rs"))
    patterns = [
        ("gtk::Button::with_label(", False),
        ("gtk::CheckButton::with_label(", False),
        ("gtk::ToggleButton::with_label(", False),
        ("gtk::MenuButton::with_label(", False),
        ("gtk::Label::new(", True),
        (".title(", False),
        (".set_title(", False),
        (".set_label(", False),
        (".set_accessible_name(", False),
        (".set_accessible_description(", False),
        (".set_tooltip_text(", True),
        (".set_placeholder_text(", True),
        (".set_text(", True),
    ]
    total = 0
    formatted = 0
    for path in paths:
        source = path.read_text()
        for marker, nested in patterns:
            source, changed = wrap_calls(source, marker, nested)
            total += changed
        source, changed = wrap_formatted_set_text(source)
        total += changed
        source, changed = rewrite_formatted_calls(source)
        formatted += changed
        path.write_text(source)
    print(f"FaderFrame localization patch: wrapped {total} GTK text arguments and {formatted} formatted messages")
if __name__ == "__main__":
    main()
