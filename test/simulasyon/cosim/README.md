# cosim

Kart yokken Python script'ini denemek için. Aynı RTL Verilator ile derlenip bir program hâline geliyor, UART'ı bilgisayarda sanal bir seri porta (`/dev/pts/...`) bağlanıyor. `aes_collect.py` bu porta karta bağlanır gibi bağlanıyor.

| dosya | ne |
|---|---|
| `run_cosim.py` | her şeyi yapan script: derler, simülasyonu başlatır, `aes_collect.py`'yi çalıştırır, logları toplar |
| `cosim.cpp` | simülasyonu süren C++ kodu: saat, reset, UART bitlerini seri porta çevirme, trigger ölçümü |
| `xilinx_stub.v` | Verilator Xilinx'in MMCM ve BUFG bloklarını tanımadığı için yerlerine basit modeller |

```
python3 test/simulasyon/cosim/run_cosim.py --n 1000
```
Linux ya da WSL, `verilator`, `pyserial`, `numpy` gerekli. Loglar `test/python/loglar/cosim_<tarih>/` altına gider:
`run.log` ve `traces.csv` Python'un, `cosim.log` simülasyonun çıktısı (trigger sayısı ve genişliği, trigger sırasında UART hareketi, `COSIM_RESULT`).

Saat 10 MHz kabul ediliyor, MMCM yerine saat doğrudan veriliyor, geri kalan her şey bitstream'deki RTL ile aynı.
