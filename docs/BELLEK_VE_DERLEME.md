# Hornet belleğine ne yükleniyor ve C kodu nasıl derleniyor

## 1. Derleme akışı

```
sw/examples/aes-uart-fpga/aes_sca_main.c   (AES-128 + UART protokolü + tetik)
sw/common/crt0.S, syscalls.c                (başlangıç kodu: gp/sp kur, .bss sıfırla, main'e atla)
sw/drivers/uart.c gpio.c timer.c irq.c      (çevre birimi sürücüleri)
          │
          │  riscv-none-elf-gcc -march=rv32im_zicsr_zifencei -mabi=ilp32 -O2
          │      -ffunction-sections -fdata-sections -nostartfiles -specs=nano.specs
          │      -T sw/common/link.ld -Wl,--gc-sections
          ▼
build/aes_sca.elf  (+ .map, .dump)
          │
          │  build.py içindeki ELF→hex çevirici (scripts/elf2hex.py ile aynı mantık):
          │  her PT_LOAD bölütü fiziksel adresine (p_paddr) yazılır,
          │  32-bit little-endian kelimeler, satır başına bir kelime
          ▼
build/aes_sca.imem.hex   16384 satır  → IMEM (0x0000_0000)
build/aes_sca.dmem.hex   16384 satır  → DMEM (0x1000_0000)
          │
          ├── Simülasyon: tb/soc_tb.sv  +imem=... +dmem=...           ($readmemh)
          └── FPGA:  fpga/build_bitstream.tcl bunları aes_sca_imem.mem / aes_sca_dmem.mem
                     olarak projeye ekler; hornet_soc IMEM_INIT/DMEM_INIT ile BRAM'in
                     başlangıç içeriği olur → firmware bitstream'in içine gömülür.
```

Tek komut: `python build.py` (Windows'ta `run_all.bat` derleme + xsim yapar).
ISA bilerek **rv32im** seçildi: AES'te kayan nokta yok; donanımda F (FPU) olsa da kullanılmaz.

## 2. Bellek haritası (`rtl/soc/hornet_soc.v`, `sw/drivers/hornet.h`)

| Adres | Birim | Boyut | Bu firmware'de |
|---|---|---|---|
| `0x0000_0000` | IMEM (BRAM) | 64 KB | `.text` (kod) + `.rodata` (S-box, sabitler) |
| `0x1000_0000` | DMEM (BRAM) | 64 KB | `.sdata`, `.bss` (RoundKey), yığın en üstte |
| `0x2000_0000` | Timer | | kullanılmıyor |
| `0x2001_0000` | UART | | PC ile haberleşme, 115200 8N1 |
| `0x2002_0000` | GPIO | | bit 24 = tetik (JA1), bit 0 = LED0 |
| `0x2003_0000` | Sistem kontrol | | `CLK_FREQ` (baud böleni için), `EXIT` (yalnız simülasyon) |
| `0x4000_0000` | Dış AXI4-Lite | | bu tasarımda bağlı değil |

Reset vektörü `0x0000_0000` (`_start`, `crt0.S`). Bootloader kullanılmıyor; program
doğrudan bitstream'deki BRAM içeriğinden çalışır.

## 3. Bu sürümün bellek içeriği (`firmware_image/`)

Repo içinde derlenmiş hali durur, böylece derleyici kurmadan da görülebilir:

| Dosya | İçerik |
|---|---|
| `firmware_image/aes_sca.imem.hex` | IMEM imajı (661 dolu kelime / 16384) |
| `firmware_image/aes_sca.dmem.hex` | DMEM imajı (1 dolu kelime: `uart0` yapısı) |
| `firmware_image/aes_sca.elf` | ELF (hata ayıklama bilgisiyle) |
| `firmware_image/aes_sca.dump` | Disassembly (`objdump -d`) |
| `firmware_image/aes_sca.map` | Linker haritası |
| `firmware_image/SHA256SUMS.txt` | Özetler |

Derleyici: xPack `riscv-none-elf-gcc` 14.2.0. Boyut: text 2644 B, data 4 B, bss 180 B.

Önemli semboller (`nm`):

| Sembol | Adres | Boyut | Bölüm |
|---|---|---|---|
| `main` | `0x0000_008c` | 444 B | IMEM |
| `aes_key_expansion` | `0x0000_0248` | 484 B | IMEM |
| `aes_encrypt` (tetik penceresi) | `0x0000_042c` | 676 B | IMEM |
| `sbox` | `0x0000_091c` | 256 B | IMEM (`.rodata`) |
| `ST_PT` / `ST_CT` / `POR_KEY` | `0x0000_08fc` / `0x08ec` / `0x090c` | 16 B | IMEM |
| `uart0` | `0x1000_0000` | 4 B | DMEM |
| `RoundKey` | `0x1000_0008` | 176 B | DMEM (`.bss`) |
| yığın tepesi | `0x1001_0000` | 4 KB | DMEM |

SCA açısından: S-box okumaları IMEM'in veri portundan (`.rodata`), tur anahtarı okumaları
DMEM'den yapılır. SubBytes bayt bayt tablo bakışıdır (STM32 yazılım AES'iyle aynı sızıntı tipi).

Not: Windows'ta farklı bir GCC sürümüyle yeniden derlenirse adresler ve tetik süresi
biraz değişebilir. Bitstream her zaman `build/aes_sca.elf`'ten üretilir; labda kullanılan
sürümün imajını ve `.dump`'ını bu klasöre kopyalayıp commit edin.
