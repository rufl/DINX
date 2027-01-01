#!/bin/sh
# SPDX-FileCopyrightText: 2026 DINX Contributors
# SPDX-License-Identifier: Apache-2.0
set -eu
helper=$(CDPATH= cd -- "$(dirname -- "$0")/../../iso/iso-profiles/dinx/root-overlay/usr/local/libexec" && pwd)/dinx-octopi-notifier
HELPER=$helper python3 - <<'PY'
import os
import pathlib
import socket
import subprocess
import tempfile
import time

helper = os.environ['HELPER']


def until(predicate, message, seconds=4):
    deadline = time.monotonic() + seconds
    while time.monotonic() < deadline:
        if predicate():
            return
        time.sleep(0.05)
    raise AssertionError(message)


with tempfile.TemporaryDirectory(prefix='octopi-tray-') as tmp:
    root = pathlib.Path(tmp)
    runtime = root / 'runtime'
    binaries = root / 'bin'
    config = root / 'config'
    for directory in (runtime, binaries, config):
        directory.mkdir()
    host = root / 'host-ready'
    starts = root / 'starts'
    (binaries / 'dbus-send').write_text(
        '#!/bin/sh\n[ -f "$HOST_READY" ] || exit 1\n'
        "printf 'variant boolean true\\n'\n"
    )
    (binaries / 'octopi-notifier').write_text(
        '#!/bin/sh\nprintf "%s\\n" "$$" >> "$STARTS"\nexec sleep 60\n'
    )
    for name in ('dbus-send', 'octopi-notifier'):
        (binaries / name).chmod(0o755)
    env = dict(os.environ, PATH=f'{binaries}:{os.environ["PATH"]}',
               XDG_RUNTIME_DIR=str(runtime), XDG_CONFIG_HOME=str(config),
               HOME=str(root), XDG_CURRENT_DESKTOP='rediwm',
               XDG_SESSION_TYPE='wayland', WAYLAND_DISPLAY='wayland-0',
               HOST_READY=str(host), STARTS=str(starts))
    display = socket.socket(socket.AF_UNIX)
    display.bind(str(runtime / 'wayland-0'))
    display.listen(1)

    def invoke(action='start', context=env):
        subprocess.run([helper, action], env=context, check=True, timeout=2)

    def lines():
        return starts.read_text().splitlines() if starts.exists() else []

    pid_file = runtime / 'dinx-octopi-notifier' / 'pid'
    try:
        wrong_session = dict(env, XDG_CURRENT_DESKTOP='other')
        invoke(context=wrong_session)
        assert not lines(), 'started outside RediWM'
        invoke()
        time.sleep(0.2)
        assert not lines(), 'started before tray host registration'
        host.touch()
        until(lambda: len(lines()) == 1, 'did not start when tray host appeared')
        invoke()
        time.sleep(0.2)
        assert len(lines()) == 1, 'duplicate notifier started'

        host.unlink()
        notifier_pid = int(lines()[0])
        until(lambda: not pathlib.Path(f'/proc/{notifier_pid}').exists(),
              'notifier survived loss of tray host')
        until(lambda: not pid_file.exists(), 'supervisor survived loss of tray host')

        override = config / 'autostart' / 'octopi-notifier.desktop'
        override.parent.mkdir()
        override.write_text('[Desktop Entry]\nHidden=true\n')
        host.touch()
        invoke()
        time.sleep(0.2)
        assert len(lines()) == 1, 'ignored autostart opt-out'
        override.unlink()
        invoke()
        until(lambda: len(lines()) == 2, 'notifier failed to restart')
        invoke('stop')
        notifier_pid = int(lines()[1])
        until(lambda: not pathlib.Path(f'/proc/{notifier_pid}').exists(),
              'explicit stop did not terminate notifier')
    finally:
        invoke('stop')
        until(lambda: not pid_file.exists(), 'background supervisor survived test cleanup')
        # Never leave the fake notifier sleeping if an assertion fails.
        for value in lines():
            pid = int(value)
            command_line = pathlib.Path(f'/proc/{pid}/cmdline')
            try:
                args = command_line.read_bytes()
            except FileNotFoundError:
                continue
            if args.replace(b'\0', b' ').startswith(b'sleep 60 '):
                try:
                    os.kill(pid, 15)
                except ProcessLookupError:
                    pass
        display.close()
print('octopi notifier lifecycle: PASS')
PY
