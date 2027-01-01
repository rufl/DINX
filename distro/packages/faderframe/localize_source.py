#!/usr/bin/env python3
"""Apply FaderFrame's locale API and wrap GTK text call arguments."""
from pathlib import Path
import re
import shutil
import sys

PACKAGE = Path(__file__).resolve().parent


def insert_after(path, anchor, text):
    value = path.read_text()
    if text.strip() in value:
        return
    if anchor not in value:
        raise SystemExit(f"missing source anchor in {path}: {anchor}")
    path.write_text(value.replace(anchor, anchor + text, 1))


def replace_once(path, original, localized):
    source = path.read_text()
    if localized in source:
        return
    if source.count(original) != 1:
        raise SystemExit(f"expected exactly one source anchor in {path}: {original}")
    path.write_text(source.replace(original, localized, 1))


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


STRING = r'(?:r(?P<hash>#+)"[\s\S]*?"(?P=hash)|r"[^"]*"|"(?:\\.|[^"\\])*")'
LITERAL = re.compile(r'^' + STRING + r'$')
BRANCH = re.compile(r'(?:=>|else\s*\{|\{)\s*(' + STRING + r')(?=\s*(?:[,.}]|\.into\(|\.to_string\())')
NAME = re.compile(r'[a-zA-Z_][a-zA-Z_0-9]*')


def format_names(template):
    # Rust's implicit captures belong to the format! call site, not to the
    # expansion of tr_format! in another module.
    names = []
    i = 0
    while i < len(template):
        if template[i:i + 2] in ("{{", "}}"):
            i += 2
            continue
        if template[i] != "{":
            i += 1
            continue
        end = template.find("}", i + 1)
        if end < 0:
            break
        field = template[i + 1:end]
        match = NAME.match(field)
        if match and (match.end() == len(field) or field[match.end()] == ":"):
            names.append(match.group())
        if ":" in field:
            names.extend(re.findall(r'\b([a-zA-Z_][a-zA-Z_0-9]*)\$', field.split(":", 1)[1]))
        i = end + 1
    return dict.fromkeys(names)


def rewrite_formats(argument):
    # Transform from right to left so a format! nested in another format!'s
    # argument is translated as well, without touching generated tr_format!.
    matches = list(re.finditer(r'(?<![\w:])format!\(', argument))
    count = 0
    for match in reversed(matches):
        opening = match.end() - 1
        end = call_end(argument, opening)
        args = argument[opening + 1:end]
        leading = len(args) - len(args.lstrip())
        literal = re.match(STRING, args[leading:])
        if not literal:
            continue
        template = literal.group()
        tail = args[leading + literal.end():]
        explicit = set(re.findall(r'(?:^|,)\s*([a-zA-Z_][a-zA-Z_0-9]*)\s*=', tail))
        extra = "".join(f", {name} = {name}" for name in format_names(template) if name not in explicit)
        trailing_comma = re.search(r',\s*$', args)
        if extra and trailing_comma:
            args = args[:trailing_comma.start()] + extra + args[trailing_comma.start():]
        else:
            args += extra
        argument = argument[:match.start()] + "crate::i18n::tr_format!(" + args + ")" + argument[end + 1:]
        count += 1
    return argument, count


def localize_argument(argument, optional):
    stripped = argument.strip()
    if optional and stripped.startswith("Some(") and call_end(stripped, 4) == len(stripped) - 1:
        inner, count = localize_argument(stripped[5:-1], False)
        return argument.replace(stripped, f"Some({inner})", 1), count
    if optional and stripped == "None":
        return argument, 0
    formatted, count = rewrite_formats(argument)
    stripped = formatted.strip()
    borrowed = stripped.startswith("&")
    expression = stripped[1:].strip() if borrowed else stripped
    if LITERAL.fullmatch(expression):
        replacement = f"crate::i18n::tr({expression})"
        return formatted.replace(stripped, replacement, 1), count + 1
    if "match " in formatted or re.search(r'\bif\b', formatted):
        formatted, branch_count = BRANCH.subn(
            lambda m: m.group().replace(m.group(1), f"crate::i18n::tr({m.group(1)})", 1),
            formatted,
        )
        count += branch_count
    return formatted, count


def wrap_calls(text, marker, optional=False):
    cursor = 0
    changed = 0
    while (start := text.find(marker, cursor)) >= 0:
        opening = start + len(marker) - 1
        end = call_end(text, opening)
        argument = text[opening + 1:end]
        replacement, count = localize_argument(argument, optional)
        text = text[:opening + 1] + replacement + text[end:]
        changed += count
        cursor = opening + 1 + len(replacement) + 1
    return text, changed


def localize_start_helpers(path):
    # The start window routes most of its visible text through these helpers,
    # rather than passing literals directly to GTK constructors.
    for original, localized in (
        ("gtk::Label::new(Some(text));", "gtk::Label::new(Some(crate::i18n::tr(text)));"),
        ("gtk::Label::new(Some(title));", "gtk::Label::new(Some(crate::i18n::tr(title)));"),
        ("gtk::Label::new(Some(detail));", "gtk::Label::new(Some(crate::i18n::tr(detail)));"),
        (
            '"New Project starts here".to_string()',
            'crate::i18n::tr("New Project starts here").to_string()',
        ),
        (
            '"Tracks, routing and devices".to_string()',
            'crate::i18n::tr("Tracks, routing and devices").to_string()',
        ),
        (
            'format!("New Project starts here · saved {ago}")',
            'crate::i18n::tr_format!("New Project starts here · saved {ago}", ago = ago)',
        ),
        (
            'format!("Saved {ago}")',
            'crate::i18n::tr_format!("Saved {ago}", ago = ago)',
        ),
    ):
        replace_once(path, original, localized)


def main():
    root = Path(sys.argv[1])
    ui_manifest = root / "crates/faderframe-ui/Cargo.toml"
    manifest_text = ui_manifest.read_text()
    if "[build-dependencies]" not in manifest_text:
        ui_manifest.write_text(manifest_text + "\n[build-dependencies]\nserde_json.workspace = true\n")
    shutil.copyfile(PACKAGE / "src/i18n.rs", root / "crates/faderframe-ui/src/i18n.rs")
    shutil.copyfile(PACKAGE / "src/build.rs", root / "crates/faderframe-ui/build.rs")
    ui_lib = root / "crates/faderframe-ui/src/lib.rs"
    insert_after(ui_lib, "mod icons;\n", "pub mod i18n;\n")
    ui_lib_text = ui_lib.read_text()
    generated_include = 'include!(concat!(env!("OUT_DIR"), "/tr_format.rs"));'
    if generated_include not in ui_lib_text:
        ui_lib.write_text(ui_lib_text + "\n" + generated_include + "\n")
    paths = list((root / "crates/faderframe-ui/src").rglob("*.rs"))
    patterns = [
        ("gtk::Button::with_label(", False),
        ("gtk::CheckButton::with_label(", False),
        ("gtk::ToggleButton::with_label(", False),
        ("gtk::MenuButton::with_label(", False),
        ("gtk::Label::new(", True),
        (".title(", False),
        (".set_title(", True),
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
        original = path.read_text()
        source = original
        for marker, optional in patterns:
            source, changed = wrap_calls(source, marker, optional)
            total += changed
        formatted += source.count("crate::i18n::tr_format!(")
        if source != original:
            path.write_text(source)
    localize_start_helpers(root / "crates/faderframe-ui/src/start.rs")
    print(f"FaderFrame localization patch: localized {total} GTK text expressions; {formatted} formatted messages present")
if __name__ == "__main__":
    main()
