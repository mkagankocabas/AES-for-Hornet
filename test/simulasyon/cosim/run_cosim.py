#!/usr/bin/env python3
# Kart yokken aes_collect.py'yi gercek RTL'e karsi calistirir.
# Verilator ile hornet_aes_top derlenir, UART sanal seri porta (pty) baglanir,
# aes_collect.py o porta baglanip normal sekilde calisir. Linux/WSL gerekir.
#
#   python3 test/simulasyon/cosim/run_cosim.py --n 1000

import argparse, glob, os, shutil, subprocess, sys, time

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
OBJ = os.path.join(HERE, "obj_dir")
EXE = os.path.join(OBJ, "cosim")


def build():
    mem = os.path.join(ROOT, "sistem", "firmware", "aes_sca.mem")
    src = [os.path.join(HERE, "xilinx_stub.v"),
           os.path.join(ROOT, "sistem", "rtl", "hornet_aes_top.v")]
    src += sorted(glob.glob(os.path.join(ROOT, "sistem", "rtl", "hornet", "*.v")))
    cmd = ["verilator", "--cc", "--exe", "--build", "-O3", "-j", "2",
           "-Wno-fatal", "-Wno-lint", "-Wno-style", "--top-module", "hornet_aes_top",
           '-GMEM_INIT="%s"' % mem, "--Mdir", OBJ, "-o", "cosim"]
    cmd += src + [os.path.join(HERE, "cosim.cpp")]
    print("verilator derleniyor...")
    r = subprocess.run(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE, text=True)
    if r.returncode != 0:
        print(r.stderr); sys.exit(1)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--n", type=int, default=1000)
    ap.add_argument("--key", default=None)
    ap.add_argument("--logdir", default=None)
    ap.add_argument("--rebuild", action="store_true")
    a = ap.parse_args()

    if a.rebuild or not os.path.exists(EXE):
        build()

    logdir = a.logdir or os.path.join("test", "python", "loglar",
                                      "cosim_" + time.strftime("%Y%m%d_%H%M%S"))
    logdir = os.path.relpath(os.path.abspath(logdir), ROOT)
    os.chdir(ROOT)
    os.makedirs(logdir, exist_ok=True)
    pty_file = os.path.join(logdir, ".pty")
    cosim_log = os.path.join(logdir, "cosim.log")

    sim = subprocess.Popen([EXE, "--log", cosim_log, "--pty-file", pty_file, "--max-sec", "1800"],
                           stdout=subprocess.DEVNULL)
    for _ in range(50):
        if os.path.exists(pty_file):
            break
        time.sleep(0.1)
    port = open(pty_file).read().strip()
    os.remove(pty_file)
    print("simulasyon portu:", port)

    cmd = [sys.executable, os.path.join("test", "python", "aes_collect.py"),
           "--port", port, "--n", str(a.n), "--logdir", logdir,
           "--out", os.path.join(logdir, "dataset.npz")]
    if a.key:
        cmd += ["--key", a.key]
    rc = subprocess.call(cmd)

    sim.terminate()
    sim.wait(timeout=10)
    print()
    print(open(cosim_log).read())
    sys.exit(rc)


if __name__ == "__main__":
    main()
