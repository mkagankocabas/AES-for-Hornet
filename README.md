# AI-for-SCA

Hornet RISC-V işlemcisinde çalışan yazılım AES-128. Amaç, derin öğrenme tabanlı yan kanal analizi (SCA) için EM izi toplamak.

- **Kart:** Nexys 4 DDR (XC7A100T)
- **İşlemci:** [GSTL-ITU/HORNET-RV32IM](https://github.com/GSTL-ITU/HORNET-RV32IM), commit `2262638`, 10 MHz
- **Çalışma:** PC, UART'tan açık metni gönderir. Hornet şifreler ve şifreli metni geri yollar. Tetik pini (PMOD JA8) yalnızca şifreleme sırasında yüksektir.

## Ne nerede, ne için

| Yol | Ne için |
|---|---|
| `rtl/hornet/` | Hornet çekirdeği, bellek, UART, GPIO ve zamanlayıcı. GSTL'in orijinal dosyaları; tek değişiklik, `memory_2rw_wb.v`'ye programı belleğe yükleyen `MEM_INIT` parametresinin eklenmesi |
| `rtl/soc/hornet_aes_top.v` | Kart tepe modülü: saat, reset, adres haritası, tetik çıkışı. GSTL'in `fpga_top.v` dosyasından türetildi |
| `sw/aes_sca_main.c` | AES-128 ve UART komut döngüsü |
| `sw/uart.c`, `sw/hornet_io.h` | UART sürücüsü; UART ve tetik adresleri |
| `sw/crt0.S`, `sw/link.ld` | Başlangıç kodu ve bellek yerleşimi |
| `tb/tb_hornet_aes_top.sv` | Testbench: PC gibi UART komutu gönderir, şifreli metni ve tetiği kontrol eder |
| `test/aes_collect.py` | Kart testi: UART'tan şifreleme yaptırır, sonucu Python AES ile karşılaştırır, log yazar |
| `test/aes_ref.py`, `test/gen_vectors.py`, `test/vectors.mem` | Python AES referansı ve simülasyon vektörleri |
| `fpga/nexys4ddr.xdc` | Pin ve saat tanımları |
| `tools/` | `.bat` dosyalarının kullandığı derleme ve yükleme scriptleri |
| `firmware_image/` | Derlenmiş program: `.elf`, `.dump`, `.map` ve Hornet belleğine yüklenen `.mem` |
| `bitstream/hornet_aes.bit` | Karta yüklenmeye hazır bitstream (program içinde) |
| `logs/` | Simülasyon, sentez, zamanlama ve DRC sonuçları |

## Kullanım

Vivado 2026.1 ile derlendi. C kodu, Vivado/Vitis kurulumundaki RISC-V GCC 13.4 ile derlenir.

| Komut | İş |
|---|---|
| `program.bat` | Hazır bitstream'i karta yükler |
| `python test/aes_collect.py --port COMx --n 1000` | Kartı UART üzerinden test eder (`pip install pyserial` gerekir) |
| `run_sim.bat` | C kodunu derler ve tasarımı simüle eder |
| `build_bitstream.bat` | Simülasyon, sentez ve bitstream |

UART: 115200 8N1.

| PC → kart | Kart → PC |
|---|---|
| (açılış) | `R` self-test geçti, `X` kaldı |
| `v` | `H` |
| `k` + 16 bayt anahtar | `K` |
| `p` + 16 bayt açık metin | 16 bayt şifreli metin |
| diğer | `E` |

## Ne test edildi

| Test | Sonuç | Log |
|---|---|---|
| Kart tepe modülünün simülasyonu (xsim, 115200 baud): açılış self-test'i ve tüm UART komutları | PASS | `logs/sim/simulate.log` |
| AES doğruluğu: FIPS-197, SP800-38A ve 10 ek vektör | 12/12 doğru | `logs/sim/simulate.log` |
| Tetik: şifreleme başına bir darbe | 12 darbe, hepsi 505.7 µs | `logs/sim/simulate.log` |
| AES turlarının tetiğe göre zamanı | 1. tur S-box okumaları 28.4 - 41.9 µs | `logs/sim/tur_zamanlari.txt` |
| Sentez ve zamanlama | sağlandı: WNS +34.0 ns, WHS +0.04 ns; LUT %8, BRAM %12 | `logs/fpga/` |
| DRC | 0 hata; uyarılar çekirdeğin asenkron reset'li yazmaçlarından (REQP-1839) | `logs/fpga/drc.rpt` |

**Henüz yapılmadı:** kartta çalıştırma, `aes_collect.py` ile kart testi, EM izi toplama.
