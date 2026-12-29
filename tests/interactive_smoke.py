"""A06. After cargo build, run python3 tests/interactive_smoke.py on macOS or Linux."""

import fcntl
import os
from pathlib import Path
import pty
import select
import struct
import subprocess
import tempfile
import termios
import time


def wait_for(fd, text):
    deadline = time.monotonic() + 5
    output = bytearray()
    while time.monotonic() < deadline:
        if select.select([fd], [], [], 0.1)[0]:
            output.extend(os.read(fd, 8192))
            if text in output:
                return
    raise AssertionError(f"Expected {text!r} in terminal output {output!r}")


def smoke_test():
    binary = Path(__file__).resolve().parents[1] / "target/debug/diskard"
    with tempfile.TemporaryDirectory() as home:
        fixture = Path(home) / ".npm" / "entry"
        fixture.parent.mkdir()
        fixture.write_bytes(b"fixture")
        env = dict(os.environ, HOME=home, XDG_CONFIG_HOME=home, TERM="xterm-256color")
        def cli(*args):
            return subprocess.run([binary, *args], cwd=home, env=env, capture_output=True)
        assert cli("config", "init").returncode == 0
        config = Path(cli("config", "path").stdout.decode().strip())
        assert Path(home).resolve() in config.resolve().parents
        original = config.read_bytes() + b"\n# retained\n"
        config.write_bytes(original)
        assert cli("config", "init").returncode != 0
        assert config.read_bytes() == original
        for args in [("-i", "clean", "--dry-run"), ("clean", "--dry-run", "--format", "json")]:
            assert cli(*args).returncode != 0
        master, slave = pty.openpty()
        initial = termios.tcgetattr(slave)
        try:
            fcntl.ioctl(slave, termios.TIOCSWINSZ, struct.pack("HHHH", 36, 128, 0, 0))
            with subprocess.Popen(
                [binary, "interactive", "--category", "node"],
                cwd=home, env=env, stdin=slave, stdout=slave, stderr=slave
            ) as process:
                try:
                    wait_for(master, b"Estimated size")
                    # Toggle the fixture, open the confirmation, cancel and quit.
                    os.write(master, b" \r")
                    wait_for(master, b"Move to Trash")
                    os.write(master, b"nq")
                    assert process.wait(timeout=5) == 0
                    assert termios.tcgetattr(slave) == initial
                    assert fixture.read_bytes() == b"fixture"
                finally:
                    if process.poll() is None:
                        process.kill()
        finally:
            os.close(slave)
            os.close(master)


if __name__ == "__main__":
    smoke_test()
