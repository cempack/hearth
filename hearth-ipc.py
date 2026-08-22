#!/usr/bin/env python3
import socket
import sys


def main():
    if len(sys.argv) != 3:
        sys.exit(2)
    path = sys.argv[1]
    payload = sys.argv[2]
    if path == "" or ".." in path or path.startswith("-") or "\0" in path or "\n" in path:
        sys.exit(2)
    data = payload.encode("utf-8")
    if not data.endswith(b"\n"):
        data += b"\n"
    sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    sock.settimeout(1.5)
    try:
        sock.connect(path)
        sock.sendall(data)
        try:
            sock.recv(4096)
        except socket.timeout:
            pass
    except OSError:
        sys.exit(1)
    finally:
        sock.close()


if __name__ == "__main__":
    main()
