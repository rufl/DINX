#!/usr/bin/env python3
"""Exercise the packaged application, not a separately linked translation test."""

import os
from pathlib import Path
import subprocess
import sys
import xml.etree.ElementTree as ET


ROOT = Path(__file__).resolve().parent
SOURCE = "Audio files to open"


def expected(locale):
    root = ET.parse(ROOT / f"open-audio-editor_{locale}.ts").getroot()
    for context in root.findall("context"):
        if context.findtext("name") == "OpenAudioEditor":
            for message in context.findall("message"):
                if message.findtext("source") == SOURCE:
                    translation = message.findtext("translation")
                    assert translation and translation != SOURCE
                    return translation
    raise AssertionError(f"missing {locale} help translation")


def help_text(executable, **variables):
    environment = os.environ.copy()
    environment.update({
        "LANG": "en_US.UTF-8", "LANGUAGE": "en_US",
        "QT_QPA_PLATFORM": "offscreen", "QT_QPA_PLATFORMTHEME": "generic",
        "QT_STYLE_OVERRIDE": "Fusion",
    })
    environment.pop("LC_ALL", None)
    environment.pop("DINX_FIRST_RUN_LANGUAGE", None)
    environment.update(variables)
    return subprocess.run(
        [str(executable), "--help"], env=environment, check=True,
        capture_output=True, text=True, timeout=15,
    ).stdout


def main(package_root):
    package_root = Path(package_root)
    executable = package_root / "usr/bin/OpenAudioEditor"
    launcher = package_root / "usr/bin/open-audio-editor"
    desktop = package_root / "usr/share/applications/open-audio-editor.desktop"
    assert executable.is_file() and os.access(executable, os.X_OK), executable
    assert launcher.is_file() and os.access(launcher, os.X_OK), launcher
    assert "exec /usr/bin/OpenAudioEditor \"$@\"" in launcher.read_text()
    assert "Exec=/usr/bin/open-audio-editor %F" in desktop.read_text()

    for requested, catalog in (("pt-BR", "pt_BR"), ("pt-PT", "pt_PT"),
                               ("es-ES", "es"), ("es-MX", "es")):
        output = help_text(executable, DINX_FIRST_RUN_LANGUAGE=requested)
        translation = expected(catalog)
        assert translation in output and SOURCE not in output, (requested, output)
        print(f"{requested}: installed app displays {translation!r}")

    output = help_text(executable, LANGUAGE="pt_PT", DINX_FIRST_RUN_LANGUAGE="fr-FR")
    assert expected("pt_PT") in output and SOURCE not in output, output
    print("pt_PT: system UI language fallback works")

    output = help_text(executable)
    assert SOURCE in output, output
    print("en_US: untranslated fallback works")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        raise SystemExit("usage: test_installed_translations.py package-root")
    main(sys.argv[1])
