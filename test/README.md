# test

Sistemin doğru çalıştığını gösteren her şey ve lab'da ölçüm alan script'ler.

| klasör | ne var |
|---|---|
| `simulasyon/` | xsim testbench'i ve PASS logu, AES tur zamanları, Verilator cosim |
| `fpga/` | Vivado sentez/yerleştirme logları ve raporları (zamanlama, kaynak, DRC) |
| `python/` | kartla UART üzerinden konuşan `aes_collect.py`, referans AES, loglar |
| `matlab/` | osiloskop + UART ile iz toplayan `aes_capture.m` |

Sıra: önce simülasyon (kod doğru mu) → FPGA raporları (donanım sığıyor ve zamanlama tutuyor mu) → Python (kart cevap veriyor mu) → MATLAB (ölçüm).
