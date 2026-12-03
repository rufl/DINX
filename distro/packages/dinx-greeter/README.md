# DINX Greeter

Native Zig + Qt6/LayerShellQt Wayland login greeter for `greetd` on DINX Linux.
Runs inside River + KWM via `/usr/local/libexec/dinx-greeter-session`, speaks the
`greetd` UNIX-socket JSON IPC directly over `$GREETD_SOCK`, lists local users and
`/usr/share/wayland-sessions/*.desktop` sessions, and provides Reboot/Power off
actions via `loginctl`.
