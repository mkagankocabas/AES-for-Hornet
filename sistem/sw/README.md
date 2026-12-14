# sw

Hornet'te çalışan program (C ve assembly).

| dosya | ne yapıyor |
|---|---|
| `aes_sca_main.c` | AES-128 ve komut döngüsü. Açılışta FIPS-197 vektörüyle kendini test eder (`R` = doğru, `X` = yanlış), sonra UART'tan komut bekler |
| `uart.c` | UART gönderme ve alma. Gelen baytlar kesmeyle 64 baytlık kuyruğa alınır |
| `hornet_io.h` | UART ve GPIO adresleri, `trig_high()` / `trig_low()`, kesme aç/kapa |
| `crt0.S` | başlangıç kodu: gp ve sp'yi kurar, kesme tablosunu (`mtvec`) ayarlar, `.bss`'i sıfırlar, `main`'i çağırır |
| `link.ld` | bellek yerleşimi: program `0x1000_0000`'dan başlar, 64 KB, stack en sonda |
| `Makefile` | derleme: `make` → `../firmware/` altına `.elf`, `.dump`, `.map`, `.mem` |

## Komutlar (UART, 115200 8N1)

| gelen | yapılan | cevap |
|---|---|---|
| `v` | ping | `H` |
| `k` + 16 bayt | key'i alır, key expansion yapar | `K` |
| `p` + 16 bayt | kesmeleri kapatır, trigger = 1, AES şifreleme, trigger = 0, kesmeleri açar | 16 bayt ciphertext |
| diğer | | `E` |

## AES nasıl yazıldı

- AES-128, FIPS-197'ye göre. Yapı tiny-AES-c ile aynı: tablo S-box, `xtime` ile MixColumns.
- Korumasız (maskeleme yok), çünkü amaç sızıntıyı ölçmek.
- Key expansion `k` komutunda bir kez yapılıyor, trigger penceresinde sadece şifreleme var.
- Şifreleme sırasında kesme yok, UART sessiz, böylece iz temiz kalıyor.
- Veriye bağlı dallanma yok, her şifreleme aynı sürede bitiyor (505.7 µs).

## Derleme

```
make            # CROSS=riscv64-unknown-elf- varsayılan
```
Bayraklar: `-march=rv32im_zicsr -mabi=ilp32 -O2`. Kod değişirse bitstream de yeniden üretilmeli (`../fpga/build.tcl`).
