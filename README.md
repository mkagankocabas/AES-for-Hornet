# AES-for-Hornet

Hornet RISC-V işlemcisinde (RV32IM, 10 MHz) çalışan yazılım AES-128, güç yan kanal ölçümü için. Kart: Nexys 4 DDR.

- `sistem/`: Hornet RTL'i, C kodu, derlenmiş program, FPGA dosyaları ve bitstream
  - blok diyagramları, bellek haritası, derleme akışı: [`sistem/blok_diyagramlari.md`](sistem/blok_diyagramlari.md)
- `test/`: simülasyon, FPGA raporları, Python ve MATLAB tarafı

Her klasörde içindeki dosyaları anlatan bir README var.


## Durum

- xsim: PASS, 12 şifreleme (FIPS-197 vektörleri dahil), trigger 505.7 µs
- Verilator cosim + `aes_collect.py`: 1000 iz, 0 hata (`test/python/loglar/`)
- `aes_capture.m` UART kısmı cosim'e karşı denendi (osiloskopsuz), osiloskop komutları lab'da denenecek
- Bitstream: zamanlama sağlanıyor (WNS +34 ns)
- Kartta henüz denenmedi

## Kaynaklar

- Hornet: [GSTL-ITU/HORNET-RV32IM](https://github.com/GSTL-ITU/HORNET-RV32IM). `memory_2rw_wb.v`'ye sadece `MEM_INIT` parametresi eklendi, diğer dosyalar aynı.
- AES-128: FIPS-197. C kodu tiny-AES-c ile aynı yapıda (tablo S-box, korumasız).
- Düzen: [google/scaaml](https://github.com/google/scaaml)'daki STM32F415 + TinyAES ölçümleri örnek alındı.
