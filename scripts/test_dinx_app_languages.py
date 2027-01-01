#!/usr/bin/env python3
"""Exercise wizard selections through session activation and native gettext."""
import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
OVERLAY = ROOT / "distro/iso/iso-profiles/dinx/root-overlay"
HELPER = OVERLAY / "usr/local/libexec/dinx-app-env"
GLUE = OVERLAY / "usr/local/libexec/dinx-desktop-first-run"
PROFILE = OVERLAY / "etc/profile.d/dinx.sh"
CASES = (("pt-BR", "pt_BR.UTF-8", "pt_BR", "pt_BR:pt:pt_PT:en", "Abrir brasileiro"),
         ("pt-PT", "pt_PT.UTF-8", "pt", "pt_PT:pt:pt_BR:en", "Abrir português"),
         ("es", "es_ES.UTF-8", "es", "es:en", "Abrir español"))


def run(command, env):
    return subprocess.check_output(command, env=env, text=True, stderr=subprocess.PIPE)


class ApplicationLanguages(unittest.TestCase):
    def test_wizard_selection_reaches_activation_shell_and_gettext(self):
        with tempfile.TemporaryDirectory() as temporary:
            work = Path(temporary)
            config = work / "config"
            (config / "dinx").mkdir(parents=True)
            runtime = work / "runtime"
            runtime.mkdir()
            tools = work / "bin"
            tools.mkdir()
            activation = tools / "dbus-update-activation-environment"
            activation.write_text('#!/bin/sh\nenv > "$ACTIVATION_CAPTURE"\n')
            activation.chmod(0o755)
            # Native gettext, not a catalog-name/launcher-label assertion.
            probe = work / "gettext.py"
            probe.write_text('''import ctypes, locale, os
locale.setlocale(locale.LC_ALL, "")
lib = ctypes.CDLL(None)
lib.bindtextdomain.argtypes = [ctypes.c_char_p, ctypes.c_char_p]
lib.dgettext.argtypes = [ctypes.c_char_p, ctypes.c_char_p]
lib.dgettext.restype = ctypes.c_char_p
lib.bindtextdomain(b"dinx-test", os.fsencode(os.environ["CATALOGS"]))
print(lib.dgettext(b"dinx-test", b"Open").decode())
''')
            catalogs = work / "locale"
            locale_path = work / "compiled"
            locale_path.mkdir()
            for language, name, catalog, gettext_language, translated in CASES:
                with self.subTest(language=language):
                    subprocess.run(["localedef", "--no-archive", "-i", name.split(".")[0],
                                    "-f", "UTF-8", str(locale_path / name)], check=True,
                                   stdout=subprocess.PIPE, stderr=subprocess.PIPE)
                    messages = catalogs / catalog / "LC_MESSAGES"
                    messages.mkdir(parents=True, exist_ok=True)
                    po = work / "messages.po"
                    po.write_text('msgid ""\nmsgstr ""\n"Content-Type: text/plain; charset=UTF-8\\n"\n\n'
                                  'msgid "Open"\nmsgstr ' + json.dumps(translated, ensure_ascii=False) + '\n')
                    subprocess.run(["msgfmt", "-o", str(messages / "dinx-test.mo"), str(po)], check=True)
                    (config / "dinx/appearance.json").write_text(json.dumps({
                        "language": language, "locale": name, "timezone": "Europe/Lisbon", "keyboard": "pt"}))
                    env = dict(os.environ, HOME=str(work), XDG_CONFIG_HOME=str(config),
                               XDG_STATE_HOME=str(work / "state"), XDG_RUNTIME_DIR=str(runtime),
                               LOCPATH=str(locale_path), LANG="en_US.UTF-8", LC_ALL="en_US.UTF-8",
                               LC_MESSAGES="en_US.UTF-8", LANGUAGE="en", CATALOGS=str(catalogs),
                               ACTIVATION_CAPTURE=str(work / "activation"),
                               DINX_FIRST_RUN_COMMAND="/bin/true", DINX_THEME_SYNC_HELPER="/bin/true",
                               PATH=str(tools) + ":" + os.environ["PATH"])
                    run(["sh", str(GLUE)], env)
                    activated = dict(line.split("=", 1) for line in (work / "activation").read_text().splitlines() if "=" in line)
                    self.assertEqual(activated["LANG"], name)
                    self.assertEqual(activated["LANGUAGE"], gettext_language)
                    self.assertEqual(activated["DINX_APP_LANGUAGE"], language)
                    self.assertEqual(activated["LC_ALL"], name)
                    command = '. "$1"; . "$2"; python3 "$3"'
                    output = run(["sh", "-c", command, "sh", str(HELPER), str(PROFILE), str(probe)], env)
                    self.assertEqual(output.strip(), translated)
                    # Session environment must survive login-shell initialization too.
                    output = run(["sh", "-c", '. "$1"; . "$2"; printf "%s|%s" "$LANG" "$LANGUAGE"',
                                  "sh", str(runtime / "dinx-session.env"), str(PROFILE)], env)
                    self.assertEqual(output, name + "|" + gettext_language)


if __name__ == "__main__":
    unittest.main()
