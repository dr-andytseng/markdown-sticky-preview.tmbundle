#!/usr/bin/env python3
"""Spawn a command detached from the calling process tree.

Usage: spawn_detached.py <pidfile> <logfile> <cmd> [args...]

Why this exists: TextMate terminates a bundle command's whole
process tree when the command finishes. A plain `nohup ... &`
watcher spawned by a command therefore dies as soon as the
command ends (verified empirically during development).
Double-forking puts the watcher in its own session, reparented
to launchd, so it survives — which the sticky-follow feature
depends on.

The grandchild's pid (preserved across exec) is written to
<pidfile> so a later toggle can supersede/kill it. The child's
stdout+stderr append to <logfile>; stdin is /dev/null.
"""
import os
import sys


def main():
    if len(sys.argv) < 4:
        sys.stderr.write(
            "usage: spawn_detached.py <pidfile> <logfile> <cmd> [args...]\n"
        )
        return 2
    pidfile, logfile, cmd = sys.argv[1], sys.argv[2], sys.argv[3:]

    if os.fork() > 0:
        os._exit(0)
    os.setsid()
    if os.fork() > 0:
        os._exit(0)

    try:
        with open(pidfile, "w") as handle:
            handle.write(str(os.getpid()))
    except OSError:
        pass

    fd = os.open(logfile, os.O_WRONLY | os.O_CREAT | os.O_APPEND, 0o644)
    os.dup2(fd, 1)
    os.dup2(fd, 2)
    devnull = os.open(os.devnull, os.O_RDONLY)
    os.dup2(devnull, 0)
    os.execvp(cmd[0], cmd)
    return 127


if __name__ == "__main__":
    sys.exit(main())
