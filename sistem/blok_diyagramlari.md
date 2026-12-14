# Blok diyagramları

## 1. Lab düzeni

```mermaid
flowchart LR
    PC["Lab bilgisayarı<br/>Vivado: bitstream yükleme<br/>Python: aes_collect.py<br/>MATLAB: aes_capture.m"]
    FPGA["Nexys 4 DDR (Artix-7 XC7A100T)<br/>Hornet RV32IM, 10 MHz<br/>yazılım AES-128"]
    SCOPE["Osiloskop"]

    PC -- "USB (JTAG + UART, COM portu)<br/>115200 baud" --> FPGA
    FPGA -- "trigger: JA1 (C17)" --> SCOPE
    FPGA -- "güç ölçüm probu" --> SCOPE
    SCOPE -- "USB / LAN (VISA)" --> PC
```

Aynı USB kablo hem programlama (JTAG) hem UART için kullanılıyor. Trigger ayrıca JA8 (E17) ve LD0 LED'inde de var.

## 2. FPGA tepe modülü (`hornet_aes_top.v`)

```mermaid
flowchart LR
    CLK["E3: 100 MHz"] --> MMCM["MMCME2_BASE<br/>÷10"] --> BUFG --> C10(("10 MHz"))
    BTN["C12: CPU_RESETN"] --> RST["reset senkronlayıcı<br/>(3 FF, MMCM locked ile)"]

    subgraph SOC["Hornet SoC (Wishbone)"]
        CORE["Hornet RV32IM<br/>core_wb"]
        DEC["adres çözücü"]
        MEM["memory_2rw_wb<br/>64 KB, 2 port<br/>başlangıç: aes_sca.mem"]
        MTIME["mtime_registers_wb"]
        UART["uart_wb<br/>115200 baud"]
        GPIO["gpio_wb<br/>trigger"]

        CORE -- "komut portu" --> MEM
        CORE -- "veri portu" --> DEC
        DEC -- "0x1000_0000" --> MEM
        DEC -- "0x2000_8000" --> MTIME
        DEC -- "0x2000_8010" --> UART
        DEC -- "0x2000_8020" --> GPIO
        UART -- "rx_irq → fast_irq[0]" --> CORE
        MTIME -- "mtip" --> CORE
    end

    C10 -- "saat" --> SOC
    RST -- "reset" --> SOC
    RX["C4: UART RX"] --> SYNC["2 FF senkronlayıcı"] --> UART
    UART --> TX["D4: UART TX"]
    GPIO --> JA1["C17: JA1"]
    GPIO --> JA8["E17: JA8"]
    GPIO --> LED["H17: LD0"]
```

Hornet çekirdeği ve çevre birimleri [GSTL-ITU/HORNET-RV32IM](https://github.com/GSTL-ITU/HORNET-RV32IM) reposundan. `memory_2rw_wb.v` dosyasına sadece `MEM_INIT` parametresi eklendi (program sentezde belleğe gömülsün diye). Diğer dosyalar orijinaliyle aynı.

### Bellek haritası

| Adres | Birim | Not |
|---|---|---|
| `0x1000_0000` – `0x1000_FFFF` | memory_2rw_wb | program + veri + stack, reset vektörü `0x1000_0000` |
| `0x2000_8000` – `0x2000_800F` | mtime / mtimecmp | kullanılmıyor |
| `0x2000_8010` | UART | +0 gönderilecek bayt, +1 alınan bayt, +2 durum (bit1 = TX meşgul) |
| `0x2000_8020` | GPIO | bit0 = trigger |

Programın kapladığı yer: `.text` 1988 B, `.rodata` 316 B, `.bss` 248 B. Stack belleğin sonundan (`0x1001_0000`) aşağı doğru büyüyor.

## 3. Derleme: C kodundan bitstream'e

```mermaid
flowchart LR
    SRC["crt0.S<br/>aes_sca_main.c<br/>uart.c<br/>link.ld"] -- "riscv64-unknown-elf-gcc<br/>-march=rv32im_zicsr -O2" --> ELF["aes_sca.elf"]
    ELF -- "objcopy -O binary<br/>(64 KB'a doldurulur)" --> BIN["aes_sca.bin"]
    BIN -- "objcopy -O verilog<br/>32 bit kelime" --> MEM["aes_sca.mem"]
    MEM -- "$readmemh (memory_2rw_wb)" --> SYN["Vivado sentez<br/>BRAM başlangıç değeri"]
    RTL["Hornet RTL<br/>hornet_aes_top.v<br/>nexys4ddr.xdc"] --> SYN
    SYN --> BIT["hornet_aes.bit"]
```

Program bitstream'in içinde. Bitstream karta yüklenince işlemci reset'ten çıkıp doğrudan AES programını çalıştırıyor, ayrıca yazılım yüklemek gerekmiyor. C kodu değişirse `make` ile `.mem` yeniden üretilip bitstream yeniden alınmalı.

## 4. Yazılım akışı (`aes_sca_main.c`)

```mermaid
flowchart TD
    A["reset → crt0.S<br/>gp, sp, mtvec (vectored), .bss sıfırla"] --> B["main()<br/>trigger = 0<br/>UART RX kesmesini aç"]
    B --> C["açılış testi<br/>FIPS-197 vektörü ile AES"]
    C --> D{"sonuç doğru mu?"}
    D -- evet --> R["'R' gönder"]
    D -- hayır --> X["'X' gönder"]
    R --> L["komut bekle (uart_getc)"]
    X --> L
    L --> V{"komut"}
    V -- "'v'" --> H["'H' gönder"] --> L
    V -- "'k' + 16 bayt" --> K["key expansion<br/>'K' gönder"] --> L
    V -- "'p' + 16 bayt" --> P["kesmeleri kapat<br/>trigger = 1<br/>aes_encrypt()<br/>trigger = 0<br/>kesmeleri aç"] --> CT["16 bayt ciphertext gönder"] --> L
    V -- "diğer" --> E["'E' gönder"] --> L
```

UART'tan gelen baytlar kesme ile 64 baytlık bir kuyruğa alınıyor (`uart.c`). Key expansion `'k'` komutunda bir kez yapılıyor, bu yüzden trigger penceresinde sadece şifreleme var.

## 5. Bir iz nasıl alınıyor

```mermaid
sequenceDiagram
    participant PC as MATLAB / Python
    participant S as Osiloskop
    participant H as Hornet (FPGA)

    PC->>H: 'k' + 16 bayt key (bir kez)
    H-->>PC: 'K'
    loop her iz
        PC->>S: tek çekim için kur (single)
        PC->>H: 'p' + 16 bayt plaintext
        Note over H: trigger = 1
        H->>S: trigger yükselen kenar
        Note over H: AES-128 (505.7 µs)
        Note over H: trigger = 0
        H-->>PC: 16 bayt ciphertext
        S-->>PC: dalga formu
        Note over PC: ciphertext'i referans AES ile kontrol et, kaydet
    end
```

Trigger penceresinde UART hattı tamamen sessiz: plaintext'in son baytı geldikten sonra trigger kalkıyor, ciphertext trigger indikten sonra gönderiliyor. Bu hem xsim testbench'inde hem Verilator cosim'de kontrol ediliyor.

Turların trigger'a göre zamanları `test/simulasyon/tur_zamanlari.txt` dosyasında. 1. turun S-box okumaları trigger'dan sonra 28.4 – 41.9 µs arasında.
