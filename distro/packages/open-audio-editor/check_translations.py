#!/usr/bin/env python3
"""Validate complete Qt TS coverage and placeholder preservation."""

import collections
import re
import sys
import xml.etree.ElementTree as ET


def messages(path):
    root = ET.parse(path).getroot()
    result = collections.Counter()
    for context in root.findall("context"):
        name = context.findtext("name", "")
        for message in context.findall("message"):
            source = message.findtext("source", "")
            translation = message.find("translation")
            translated = "" if translation is None else "".join(translation.itertext())
            if not source.strip():
                continue
            result[(name, source)] += 1
            yield name, source, translated


def placeholders(text):
    return collections.Counter(re.findall(r"%L?\d+", text))


def main(reference, catalogs):
    expected = collections.Counter((name, source) for name, source, _ in messages(reference))
    failed = False
    for catalog in catalogs:
        actual = collections.Counter()
        for name, source, translated in messages(catalog):
            actual[(name, source)] += 1
            if not translated.strip():
                print(f"{catalog}: unfinished {name}: {source}", file=sys.stderr)
                failed = True
            elif placeholders(source) != placeholders(translated):
                print(f"{catalog}: placeholder mismatch {name}: {source}", file=sys.stderr)
                failed = True
        missing, extra = expected - actual, actual - expected
        if missing:
            for name, source in missing:
                print(f"{catalog}: missing {name}: {source}", file=sys.stderr)
            failed = True
        if extra:
            for name, source in extra:
                print(f"{catalog}: unexpected {name}: {source}", file=sys.stderr)
            failed = True
        if not failed:
            print(f"{catalog}: {sum(actual.values())} translated messages; full coverage")
    return 1 if failed else 0


if __name__ == "__main__":
    if len(sys.argv) != 5:
        raise SystemExit("usage: check_translations.py reference.ts pt_BR.ts pt_PT.ts es.ts")
    raise SystemExit(main(sys.argv[1], sys.argv[2:]))
