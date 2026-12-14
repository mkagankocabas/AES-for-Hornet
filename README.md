# AI-for-SCA

Hornet RISC-V işlemcisinde (RV32IM, 10 MHz) çalışan yazılım AES-128, güç yan kanal ölçümü için. Kart: Nexys 4 DDR.

- `sistem/`: Hornet RTL'i, C kodu, derlenmiş program, FPGA dosyaları ve bitstream
  - blok diyagramları, bellek haritası, derleme akışı: [`sistem/blok_diyagramlari.md`](sistem/blok_diyagramlari.md)
- `test/`: simülasyon, FPGA raporları, Python ve MATLAB tarafı

Her klasörde içindeki dosyaları anlatan bir README var.

## Lab'da

1. Repoyu klonla.
2. Bitstream'i yükle: `vivado -mode batch -source sistem/fpga/program.tcl`
   (ya da Hardware Manager → Program Device → `sistem/fpga/hornet_aes.bit`)
3. Kartı kontrol et: `python test/python/aes_collect.py --port COM6 --n 100` → `SONUC: PASS`
4. Ölçüm: `test/matlab/aes_capture.m` içindeki ayarları (COM portu, osiloskop adresi/tipi, kanal) düzelt, çalıştır.
   Çıktılar `test/matlab/loglar/<tarih>/` altına: `run.log`, `traces.csv`, `izler.mat`.

Osiloskop: trigger JA1 (C17), yükselen kenar. Trigger süresi 505.7 µs (tüm AES). 1. tur S-box okumaları trigger'dan sonra 28.4 – 41.9 µs arası (`test/simulasyon/tur_zamanlari.txt`).

UART protokolü (115200 8N1): açılışta `R` (self-test geçti), `v` → `H`, `k` + 16 bayt key → `K`, `p` + 16 bayt plaintext → 16 bayt ciphertext (trigger sadece şifreleme süresince yüksek).

## Yeniden üretmek

| | komut |
|---|---|
| program (`.elf`, `.mem`) | `cd sistem/sw && make` (riscv64-unknown-elf-gcc) |
| xsim simülasyonu | `vivado -mode batch -source sistem/fpga/simulate.tcl` |
| bitstream + raporlar | `vivado -mode batch -source sistem/fpga/build.tcl` |
| kartsız Python testi | `python3 test/simulasyon/cosim/run_cosim.py --n 1000` (Linux/WSL, Verilator) |

Program bitstream'in içine gömülü, C kodu değişirse önce `make` sonra `build.tcl`.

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
