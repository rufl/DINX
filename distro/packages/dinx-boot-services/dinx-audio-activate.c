// SPDX-FileCopyrightText: 2026 DINX Contributors
// SPDX-License-Identifier: Apache-2.0
#define _POSIX_C_SOURCE 200809L
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/file.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/un.h>
#include <sys/wait.h>
#include <unistd.h>

static int fail(const char *operation)
{
    perror(operation);
    return EXIT_FAILURE;
}

/* Dinit owns fd 3; only the additional manager socket belongs to this helper.
 * The private lock survives exec, so a crashed server's stale socket can be
 * reclaimed without deleting a live helper/server's listener. PipeWire uses
 * a separate .lock file itself, including for activated sockets. */
static int manager_listener(const struct sockaddr_un *primary, int *lock_fd)
{
    struct sockaddr_un manager = { .sun_family = AF_UNIX };
    size_t size = strnlen(primary->sun_path, sizeof(primary->sun_path));
    if (primary->sun_path[0] != '/' || size + sizeof("-manager") > sizeof(manager.sun_path)) {
        errno = ENAMETOOLONG;
        return -1;
    }
    memcpy(manager.sun_path, primary->sun_path, size);
    memcpy(manager.sun_path + size, "-manager", sizeof("-manager"));
    /* Dinit may hand the service an inherited fd at 4 (its pipe/log fd);
       PipeWire activation needs the manager listener exactly at fd 4, so
       park any occupant at >= 10 with CLOEXEC (closed at exec) first. */
    if (fcntl(4, F_GETFD) != -1) {
        int spare = fcntl(4, F_DUPFD_CLOEXEC, 10);
        if (spare == -1)
            return -1;
        close(4);
        (void)spare;
    } else if (errno != EBADF) {
        return -1;
    }
    int fd = socket(AF_UNIX, SOCK_STREAM | SOCK_NONBLOCK, 0);
    if (fd == -1)
        return -1;
    if (fd != 4) {
        close(fd);
        errno = EINVAL;
        return -1;
    }
    char lock_path[sizeof(manager.sun_path) + sizeof(".dinx-lock")];
    snprintf(lock_path, sizeof(lock_path), "%s.dinx-lock", manager.sun_path);
    int lock = open(lock_path, O_CREAT | O_RDWR | O_NOFOLLOW, 0600);
    int bound = 0;
    int server_lock = -1;
    if (lock == -1)
        goto error;
    struct stat metadata;
    if (fstat(lock, &metadata) == -1)
        goto error;
    if (!S_ISREG(metadata.st_mode) || metadata.st_uid != geteuid()) {
        errno = EPERM;
        goto error;
    }
    if (flock(lock, LOCK_EX | LOCK_NB) == -1)
        goto error;
    /* Exclude normal PipeWire while reclaiming stale state. Its conventional
     * lock closes at exec; PipeWire then takes that lock itself. */
    char server_lock_path[sizeof(manager.sun_path) + sizeof(".lock")];
    snprintf(server_lock_path, sizeof(server_lock_path), "%s.lock", manager.sun_path);
    server_lock = open(server_lock_path, O_CREAT | O_RDWR | O_NOFOLLOW | O_CLOEXEC, 0600);
    if (server_lock == -1 || fstat(server_lock, &metadata) == -1)
        goto error;
    if (!S_ISREG(metadata.st_mode) || metadata.st_uid != geteuid()) {
        errno = EPERM;
        goto error;
    }
    if (flock(server_lock, LOCK_EX | LOCK_NB) == -1)
        goto error;
    if (lstat(manager.sun_path, &metadata) == 0) {
        if (!S_ISSOCK(metadata.st_mode) || metadata.st_uid != geteuid()) {
            errno = EPERM;
            goto error;
        }
        int probe = socket(AF_UNIX, SOCK_STREAM | SOCK_NONBLOCK | SOCK_CLOEXEC, 0);
        if (probe == -1)
            goto error;
        int result = connect(probe, (struct sockaddr *)&manager, sizeof(manager));
        int refused = result == -1 && errno == ECONNREFUSED;
        close(probe);
        if (!refused) {
            errno = EADDRINUSE;
            goto error;
        }
        struct stat current;
        if (lstat(manager.sun_path, &current) == -1)
            goto error;
        if (current.st_dev != metadata.st_dev || current.st_ino != metadata.st_ino) {
            errno = EBUSY;
            goto error;
        }
        if (unlink(manager.sun_path) == -1)
            goto error;
    } else if (errno != ENOENT) {
        goto error;
    }
    mode_t mask = umask(0077);
    int result = bind(fd, (struct sockaddr *)&manager, sizeof(manager));
    int saved = errno;
    umask(mask);
    errno = saved;
    if (result == -1)
        goto error;
    bound = 1;
    if (chmod(manager.sun_path, 0600) == -1 || listen(fd, 128) == -1)
        goto error;
    *lock_fd = lock;
    return fd;
error:
    {
        int saved_error = errno;
        if (bound)
            unlink(manager.sun_path);
        if (lock != -1)
            close(lock);
        if (server_lock != -1)
            close(server_lock);
        close(fd);
        errno = saved_error;
        return -1;
    }
}

static int start_wireplumber(int lock_fd)
{
    pid_t child = fork();
    if (child == -1)
        return fail("dinx-audio-activate: fork dinitctl");
    if (child == 0) {
        /* Only the audio server may inherit the activation listener. */
        close(3);
        close(4);
        close(lock_fd);
        unsetenv("LISTEN_FDS");
        unsetenv("LISTEN_PID");
        unsetenv("LISTEN_FDNAMES");
        execlp("dinitctl", "dinitctl", "--user", "--no-wait", "start",
               "wireplumber", (char *)NULL);
        perror("dinx-audio-activate: exec dinitctl");
        _exit(EXIT_FAILURE);
    }
    int status;
    while (waitpid(child, &status, 0) == -1) {
        if (errno != EINTR)
            return fail("dinx-audio-activate: waitpid dinitctl");
    }
    if (!WIFEXITED(status) || WEXITSTATUS(status) != 0) {
        fputs("dinx-audio-activate: dinitctl could not start wireplumber\n", stderr);
        return EXIT_FAILURE;
    }
    return EXIT_SUCCESS;
}

int main(int argc, char **argv)
{
    const char *server;
    int native;
    if (argc == 2 && strcmp(argv[1], "pipewire") == 0) {
        server = "/usr/bin/pipewire";
        native = 1;
    } else if (argc == 2 && strcmp(argv[1], "pipewire-pulse") == 0) {
        server = "/usr/bin/pipewire-pulse";
        native = 0;
    } else {
        fputs("usage: dinx-audio-activate {pipewire|pipewire-pulse}\n", stderr);
        return EXIT_FAILURE;
    }

    char pid[32];
    snprintf(pid, sizeof(pid), "%ld", (long)getpid());
    const char *listen_pid = getenv("LISTEN_PID");
    const char *listen_fds = getenv("LISTEN_FDS");
    if (!listen_pid || strcmp(listen_pid, pid) != 0 ||
        !listen_fds || strcmp(listen_fds, "1") != 0) {
        fputs("dinx-audio-activate: expected Dinit LISTEN_PID=self and LISTEN_FDS=1\n", stderr);
        return EXIT_FAILURE;
    }

    struct sockaddr_un address = {0};
    socklen_t length = sizeof(address);
    int type, listening;
    socklen_t option_length = sizeof(type);
    if (getsockname(3, (struct sockaddr *)&address, &length) == -1 ||
        getsockopt(3, SOL_SOCKET, SO_TYPE, &type, &option_length) == -1)
        return fail("dinx-audio-activate: inspect fd 3");
    option_length = sizeof(listening);
    if (getsockopt(3, SOL_SOCKET, SO_ACCEPTCONN, &listening, &option_length) == -1)
        return fail("dinx-audio-activate: inspect listener");
    if (address.sun_family != AF_UNIX || type != SOCK_STREAM || !listening) {
        fputs("dinx-audio-activate: fd 3 must be a listening Unix stream socket\n", stderr);
        return EXIT_FAILURE;
    }
    int flags = fcntl(3, F_GETFD);
    if (flags == -1 || fcntl(3, F_SETFD, flags & ~FD_CLOEXEC) == -1)
        return fail("dinx-audio-activate: preserve fd 3");

    int lock_fd = -1;
    struct pollfd listeners[2] = {
        { .fd = 3, .events = POLLIN },
        { .fd = -1, .events = POLLIN }
    };
    if (native) {
        listeners[1].fd = manager_listener(&address, &lock_fd);
        if (listeners[1].fd == -1)
            return fail("dinx-audio-activate: manager listener");
        if (setenv("LISTEN_FDS", "2", 1) == -1)
            return fail("dinx-audio-activate: manager activation environment");
    }
    /* Leave every queued connection and its ancillary data to the real server. */
    for (;;) {
        if (poll(listeners, native ? 2 : 1, -1) == -1) {
            if (errno == EINTR)
                continue;
            return fail("dinx-audio-activate: poll");
        }
        short events = listeners[0].revents | listeners[1].revents;
        if (events & (POLLERR | POLLHUP | POLLNVAL)) {
            fputs("dinx-audio-activate: activation listener failed\n", stderr);
            return EXIT_FAILURE;
        }
        if (events & POLLIN)
            break;
    }
    if (native && start_wireplumber(lock_fd) != EXIT_SUCCESS)
        return EXIT_FAILURE;
    /* Keep this PID and listeners intact for PipeWire's native FD passing. */
    execl(server, server, (char *)NULL);
    return fail("dinx-audio-activate: exec audio server");
}
