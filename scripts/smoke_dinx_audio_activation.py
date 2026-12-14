#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 DINX Contributors
# SPDX-License-Identifier: Apache-2.0
"""Real, isolated Dinit/PipeWire/Pulse activation test (Linux, about ten seconds).

Requires python3, cc, dbus-daemon, pipewire, wireplumber, pw-cli, pw-cat,
pactl and pacat. DINIT_BIN and DINITCTL_BIN may name an extracted toolchain;
DINX_AUDIO_ACTIVATE may name a prebuilt helper (otherwise built temporarily).
No host user-manager commands or host audio sockets are used.
"""

import concurrent.futures
import os
from pathlib import Path
import re
import shutil
import signal
import stat
import struct
import subprocess
import tempfile
import time


ROOT = Path(__file__).resolve().parents[1]
UNITS = ROOT / "distro/iso/iso-profiles/dinx/root-overlay/etc/dinit.d/user"
SOURCE = ROOT / "distro/packages/dinx-boot-services/dinx-audio-activate.c"
TIMEOUT = 5


def executable(name):
    found = shutil.which(name)
    if not found:
        raise RuntimeError(f"missing executable: {name}")
    return str(Path(found).resolve())


def run(args, env, check=True):
    return subprocess.run(args, env=env, text=True, capture_output=True,
                          timeout=TIMEOUT, check=check)


def eventually(predicate, description):
    deadline = time.monotonic() + TIMEOUT
    while time.monotonic() < deadline:
        result = predicate()
        if result:
            return result
        time.sleep(0.02)
    raise AssertionError(f"timed out: {description}")


def process_exe(pid):
    try:
        return os.readlink(f"/proc/{pid}/exe")
    except FileNotFoundError:
        return ""


def memfds(pid):
    shared = set()
    try:
        for entry in Path(f"/proc/{pid}/fd").iterdir():
            try:
                if "memfd:" in os.readlink(entry):
                    metadata = entry.stat()
                    shared.add((metadata.st_dev, metadata.st_ino))
            except FileNotFoundError:
                pass
        # A receiver can close a received memfd after mapping it. Its mapping
        # retains the same device/inode identity and still proves FD transfer.
        for line in Path(f"/proc/{pid}/maps").read_text().splitlines():
            fields = line.split(None, 5)
            if len(fields) == 6 and "memfd:" in fields[5]:
                major, minor = (int(value, 16) for value in fields[3].split(":"))
                shared.add((os.makedev(major, minor), int(fields[4])))
    except FileNotFoundError:
        pass
    return shared


def scenario(base, helper, dinit, ctl_bin, first):
    base.mkdir(mode=0o700)
    runtime = base / "run"
    runtime.mkdir(mode=0o700)
    (runtime / "pulse").mkdir(mode=0o700)
    services = base / "services"
    services.mkdir()
    env = {key: value for key, value in os.environ.items()
           if not key.startswith(("PIPEWIRE_", "PULSE_", "DBUS_", "DINIT_",
                                  "LISTEN_", "XDG_", "WIREPLUMBER_"))}
    for key, directory in (("HOME", "home"), ("XDG_CONFIG_HOME", "config"),
                           ("XDG_CACHE_HOME", "cache"), ("XDG_DATA_HOME", "data"),
                           ("XDG_STATE_HOME", "state")):
        path = base / directory
        path.mkdir(mode=0o700)
        env[key] = str(path)
    env.update(XDG_RUNTIME_DIR=str(runtime), PIPEWIRE_RUNTIME_DIR=str(runtime),
               PULSE_SERVER=f"unix:{runtime}/pulse/native",
               DBUS_SESSION_BUS_ADDRESS=f"unix:path={runtime}/bus",
               DBUS_SYSTEM_BUS_ADDRESS=f"unix:path={runtime}/no-system-bus",
               DINIT_SOCKET_PATH=str(runtime / "dinitctl"), LC_ALL="C",
               GIO_USE_VFS="local", GSETTINGS_BACKEND="memory")
    # The helper resolves dinitctl through PATH, including extracted toolchains.
    bindir = base / "bin"
    bindir.mkdir()
    (bindir / "dinitctl").symlink_to(ctl_bin)
    env["PATH"] = str(bindir) + os.pathsep + env.get("PATH", os.defpath)
    for name in ("pipewire", "pipewire-pulse", "wireplumber"):
        text = (UNITS / name).read_text()
        text = text.replace("/usr/local/libexec/dinx-audio-activate", str(helper))
        (services / name).write_text(text)
    # A real private session bus, without the distro-specific dbus launch script.
    (services / "dbus").write_text(
        "type = process\n"
        f"command = {executable('dbus-daemon')} --session --nofork --nopidfile "
        f"--address=unix:path={runtime}/bus --print-address=4\n"
        "ready-notification = pipefd:4\nlog-type = buffer\nlog-buffer-size = 16384\n")
    (services / "boot").write_text(
        "type = internal\ndepends-on = pipewire\ndepends-on = pipewire-pulse\n")
    clients = []
    manager = None

    def ctl(*args, check=True):
        return run([ctl_bin, "--user", *args], env, check=check)

    def pid(name):
        result = ctl("status", name, check=False)
        match = re.search(r"Process ID: (\d+)", result.stdout)
        return int(match[1]) if match else None

    def concurrent_clients(command):
        with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
            futures = [pool.submit(run, command, env) for _ in range(4)]
            for future in futures:
                future.result()

    def streaming_client(command, label, server_pid):
        client = subprocess.Popen(command, env=env, stdin=subprocess.DEVNULL,
                                  stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)
        clients.append(client)

        def shared_memory():
            if client.poll() is not None:
                raise AssertionError(f"{label} exited: {client.stderr.read().decode()}")
            return memfds(client.pid) & memfds(server_pid)

        eventually(shared_memory, f"{label} received shared-memory FD over native socket")

    def pulse_roundtrip():
        # The Pulse compatibility protocol does not negotiate memfd transport.
        # Verify actual samples through its virtual sink/monitor instead.
        samples = base / "samples.pcm"
        capture = base / "capture.pcm"
        samples.write_bytes((struct.pack("<ff", 0.125, 0.125) * 128
                             + struct.pack("<ff", -0.125, -0.125) * 128) * 384)
        options = ["--raw", "--rate=48000", "--channels=2",
                   "--format=float32le", "--latency-msec=20"]
        with capture.open("wb") as output:
            recorder = subprocess.Popen(
                [executable("pacat"), "--record", "--device=dinx_activation_test.monitor", *options],
                env=env, stdin=subprocess.DEVNULL, stdout=output, stderr=subprocess.PIPE)
            clients.append(recorder)
            eventually(lambda: capture.stat().st_size >= 1024, "Pulse monitor recording")
            player = subprocess.Popen(
                [executable("pacat"), "--playback", "--device=dinx_activation_test",
                 *options, str(samples)],
                env=env, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)
            clients.append(player)

            def signal_received():
                if recorder.poll() is not None:
                    raise AssertionError(f"Pulse recording exited: {recorder.stderr.read().decode()}")
                data = capture.read_bytes()
                values = [value[0] for value in struct.iter_unpack("<f", data[:len(data) // 4 * 4])]
                return values and min(values) < -0.05 and max(values) > 0.05

            eventually(signal_received, "Pulse playback samples reached its monitor")

    with (base / "manager.log").open("w+") as manager_log:
        try:
            manager = subprocess.Popen([dinit, "--user", "--services-dir", str(services),
                                        "--socket-path", str(runtime / "dinitctl"), "boot"],
                                       env=env, stdout=manager_log, stderr=manager_log,
                                       start_new_session=True)
            eventually(lambda: (runtime / "dinitctl").exists(), "private Dinit control socket")
            # Starting listeners must complete without either server or a client.
            ctl("start", "boot")
            native_pid = eventually(lambda: pid("pipewire"), "native helper PID")
            pulse_pid = eventually(lambda: pid("pipewire-pulse"), "Pulse helper PID")
            time.sleep(0.15)
            for name, service_pid, path in (
                ("pipewire", native_pid, runtime / "pipewire-0"),
                ("pipewire-pulse", pulse_pid, runtime / "pulse/native"),
            ):
                assert process_exe(service_pid) == str(helper), f"{name} eagerly started"
                assert stat.S_ISSOCK(path.stat().st_mode), f"not a socket: {path}"
                assert stat.S_IMODE(path.stat().st_mode) == 0o600, f"permissions: {path}"
            assert not pid("wireplumber"), "WirePlumber eagerly started"
            manager_socket = runtime / "pipewire-0-manager"
            eventually(lambda: manager_socket.exists(), "manager activation socket")
            assert stat.S_IMODE(manager_socket.stat().st_mode) == 0o600, "manager permissions"

            native = [executable("pw-cli"), "info", "0"]
            pulse = [executable("pactl"), "info"]
            manager_client = [executable("pw-cli"), "--remote=pipewire-0-manager", "info", "0"]
            native_daemon = executable("pipewire")
            pulse_daemon = executable("pipewire-pulse")
            wp_daemon = executable("wireplumber")
            concurrent_clients({"native": native, "pulse": pulse, "manager": manager_client}[first])
            eventually(lambda: process_exe(native_pid) == native_daemon,
                       "native helper exec preserved PID")
            wp_pid = eventually(lambda: pid("wireplumber"), "demand-started WirePlumber")
            eventually(lambda: process_exe(wp_pid) == wp_daemon, "WirePlumber exec")
            if first != "pulse":
                assert process_exe(pulse_pid) == str(helper), "native demand woke Pulse"
                concurrent_clients(pulse)
            else:
                concurrent_clients(native)
            eventually(lambda: process_exe(pulse_pid) == pulse_daemon,
                       "Pulse helper exec preserved PID")

            if first == "native":
                # A virtual sink avoids sending test samples to physical speakers.
                run([executable("pactl"), "load-module", "module-null-sink",
                     "sink_name=dinx_activation_test"], env)
                streaming_client([executable("pw-cat"), "--playback", "--raw", "--target=dinx_activation_test",
                                  "--rate=48000", "--channels=2", "--format=f32", "/dev/zero"],
                                 "PipeWire client", native_pid)
                pulse_roundtrip()
                for client in clients:
                    client.terminate()
                    client.communicate(timeout=TIMEOUT)
                clients.clear()
                # Kill real daemons: supervision must recover without manual restart.
                for name, old_pid, daemon in (
                    ("wireplumber", wp_pid, wp_daemon),
                    ("pipewire-pulse", pulse_pid, pulse_daemon),
                    ("pipewire", native_pid, native_daemon),
                ):
                    os.kill(old_pid, signal.SIGKILL)
                    replacement = eventually(lambda: (new if (new := pid(name)) and new != old_pid else None),
                                             f"{name} supervised restart")
                    if name == "pipewire-pulse":
                        assert process_exe(replacement) == str(helper), "Pulse restart bypassed demand wait"
                    concurrent_clients(pulse if name == "pipewire-pulse" else native)
                    eventually(lambda: process_exe(replacement) == daemon, f"{name} usable after restart")
                run(pulse, env)
                eventually(lambda: (current if (current := pid("wireplumber")) and
                                     process_exe(current) == wp_daemon else None),
                           "WirePlumber recovered after PipeWire failure")
            run(manager_client, env)
            print(f"audio_activation: PASS {first}-first idle, concurrency, same-PID exec"
                  + (", native shared-memory FDs, Pulse sample roundtrip, supervised recovery" if first == "native" else ""))
        except Exception:
            if manager and manager.poll() is None:
                for name in ("dbus", "pipewire", "pipewire-pulse", "wireplumber"):
                    result = ctl("catlog", name, check=False)
                    print(f"--- {name} ---\n{result.stdout}{result.stderr}", flush=True)
            manager_log.flush()
            manager_log.seek(0)
            print(manager_log.read(), flush=True)
            raise
        finally:
            for client in clients:
                if client.poll() is None:
                    client.kill()
                client.communicate(timeout=TIMEOUT)
            if manager and manager.poll() is None:
                # Capture only this private manager's children for emergency cleanup.
                child_file = Path(f"/proc/{manager.pid}/task/{manager.pid}/children")
                children = child_file.read_text().split() if child_file.exists() else []
                try:
                    ctl("shutdown", check=False)
                    manager.wait(timeout=TIMEOUT)
                finally:
                    if manager.poll() is None:
                        for child in children:
                            try:
                                os.kill(int(child), signal.SIGKILL)
                            except ProcessLookupError:
                                pass
                        manager.kill()
                        manager.wait(timeout=TIMEOUT)


def main():
    dinit = executable(os.environ.get("DINIT_BIN", "dinit"))
    ctl = executable(os.environ.get("DINITCTL_BIN", str(Path(dinit).with_name("dinitctl"))))
    for tool in ("dbus-daemon", "pw-cli", "pw-cat", "pactl", "pacat"):
        executable(tool)
    for daemon in ("pipewire", "pipewire-pulse", "wireplumber"):
        if not os.access(f"/usr/bin/{daemon}", os.X_OK):
            raise RuntimeError(f"missing /usr/bin/{daemon}")
    # Keep paths short enough for sockaddr_un, even with a long TMPDIR.
    with tempfile.TemporaryDirectory(prefix="dinx-audio-", dir="/tmp") as temporary:
        base = Path(temporary)
        if "DINX_AUDIO_ACTIVATE" in os.environ:
            helper = Path(executable(os.environ["DINX_AUDIO_ACTIVATE"]))
        else:
            helper = base / "dinx-audio-activate"
            subprocess.run([executable("cc"), "-O2", "-std=c11", "-Wall", "-Wextra", "-Werror",
                            str(SOURCE), "-o", str(helper)], check=True, timeout=TIMEOUT)
        malformed = dict(os.environ, LISTEN_FDS="2", LISTEN_PID="invalid")
        rejected = run([str(helper), "pipewire"], malformed, check=False)
        assert rejected.returncode == 1, "bad activation environment was not rejected cleanly"
        for first in ("native", "pulse", "manager"):
            scenario(base / first, helper, dinit, ctl, first)


if __name__ == "__main__":
    main()
