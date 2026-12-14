#!/usr/bin/env python3
import os, random, sys
D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D)
from aes_ref import aes128_encrypt
rnd = random.Random(20261214)
with open(os.path.join(D, "vectors.mem"), "w", newline="\n") as f:
    for i in range(10):
        if i % 5 == 0:
            key = rnd.getrandbits(128)
        pt = rnd.getrandbits(128)
        if i == 0:
            pt = (pt & ~0xff) | 0x2d
        f.write("%032x%032x%032x\n" % (key, pt, aes128_encrypt(key, pt)))
