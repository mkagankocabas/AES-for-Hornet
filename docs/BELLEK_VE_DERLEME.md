# Hornet belleğine ne yükleniyor, C kodu nasıl derleniyor

```
sw/crt0.S  sw/aes_sca_main.c  sw/uart.c
      │  riscv64-unknown-elf-gcc -march=rv32im_zicsr -mabi=ilp32 -O2 -T sw/link.ld   (tools/firmware.bat)
      ▼
firmware_image/aes_sca.elf   (+ .map, .dump)
      │  tools/elf2mem.tcl: 32 bit kelimeler, satır başına bir kelime
      ▼
firmware_image/aes_sca.mem   16384 satır = 64 KB
      │  $readmemh  (rtl/hornet/memory_2rw_wb.v, MEM_INIT)
      ▼
BRAM başlangıç içeriği → simülasyonda da bitstream'de de aynı dosya
```

Derleyici Vivado/Vitis kurulumunun içindekidir (GCC 13.4.0), ayrıca kurulum gerekmez.
GCC bulunamazsa repodaki hazır `.mem` kullanılır.

## Bellek haritası

| Adres | Birim | Kullanım |
|---|---|---|
| `0x1000_0000` | Bellek (BRAM, 64 KB, komut ve veri ortak) | kod, S-box, `RoundKey`, yığın (en üstte) |
| `0x2000_8000` | `mtime` / `mtimecmp` | kullanılmıyor |
| `0x2000_8010` | UART | 115200 8N1; alım hızlı kesme 0 ile |
| `0x2000_8020` | GPIO | bit 0 = tetik |

Reset vektörü `0x1000_0000` (`_start`, `sw/crt0.S`). Sembol adresleri `firmware_image/aes_sca.map`
ve `aes_sca.dump` içindedir. Boyut: kod + sabitler 2296 bayt civarı, veri 248 bayt.

`SubBytes` bayt bayt tablo bakışıdır; STM32 yazılım AES'iyle aynı sızıntı tipi (S-box çıkışı).
