#!/usr/bin/env python3
"""Runs a program in a terminal of its own and prints what it writes there, then "PROCESSES <what is left of it>".
  terminal.py read|close|still <program> ...    close: the window is gone after one second. still: it is there, but nobody reads it"""
import os, pty, select, subprocess, sys, time

mode, pid, terminal = sys.argv[1], *pty.fork()
if pid == 0:
    os.execvp(sys.argv[2], sys.argv[2:])
said, end = b"", time.time() + 25
while time.time() < end:
    if mode == "close" and terminal is not None and time.time() > end - 24:
        os.close(terminal); terminal = None
    if mode == "read" and select.select([terminal], [], [], 0.1)[0]:
        try: said += os.read(terminal, 4096)
        except OSError: pass
    if mode != "read": time.sleep(0.1)
    if os.waitpid(pid, os.WNOHANG)[0]: break
else:
    print("IT HANGS")
if mode == "read":
    while select.select([terminal], [], [], 0)[0]:
        try: said += os.read(terminal, 4096)
        except OSError: break
print(said.decode(errors="replace"))
print("PROCESSES", subprocess.run(["ps", "-o", "args=", "-s", str(pid)], capture_output=True, text=True).stdout.strip())
