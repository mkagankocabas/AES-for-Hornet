#!/usr/bin/env python3
import os, pty, sys, tty
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from aes_ref import aes128_encrypt

POR_KEY = bytes.fromhex("2b7e151628aed2a6abf7158809cf4f3c")


def main():
    master, slave = pty.openpty()
    tty.setraw(slave)
    print(os.ttyname(slave), flush=True)

    def rd(n):
        b = b""
        while len(b) < n:
            b += os.read(master, n - len(b))
        return b

    key = POR_KEY
    os.write(master, b"R")
    while True:
        cmd = rd(1)
        if cmd == b"v":
            os.write(master, b"H")
        elif cmd == b"k":
            key = rd(16)
            os.write(master, b"K")
        elif cmd == b"p":
            pt = rd(16)
            ct = aes128_encrypt(int.from_bytes(key, "big"), int.from_bytes(pt, "big"))
            os.write(master, ct.to_bytes(16, "big"))
        else:
            os.write(master, b"E")


if __name__ == "__main__":
    main()
