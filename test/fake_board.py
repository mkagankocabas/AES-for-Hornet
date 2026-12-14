#!/usr/bin/env python3
"""fake_board.py - kart OLMADAN Python toplama scriptini denemek icin sanal Hornet.

Firmware'in UART protokolunu (aes_sca_main.c) birebir taklit eder ve bir sanal
seri port (pty) acar. AES'i test/aes_ref.py ile hesaplar. Yalnizca Linux/macOS.

    python3 test/fake_board.py            # ekrana /dev/pts/N yazar
    python3 test/aes_collect.py --port /dev/pts/N --n 200

Bu bir KURU CALISTIRMA (dry run) aracidir: Python tarafinin protokolu, loglari ve
.npz cikisini dogrular. Kartin dogrulugunu gostermez; o is xsim/Verilator
simulasyonlari ve labdaki gercek calistirmanin isidir.
"""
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
    os.write(master, b"R")              # acilis self-test gecti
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
