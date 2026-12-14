# Blok diyagramları

## 1. Lab düzeni

```mermaid
flowchart LR
    PC["PC<br/>MATLAB yusuf-aes (toplama)<br/>veya test/aes_collect.py (kontrol)"]
    subgraph BOARD["Nexys 4 DDR"]
        FT["USB-UART<br/>C4 / D4"] <--> SOC["Hornet RV32IM<br/>yazılım AES-128"]
        SOC --> JA8["PMOD JA8<br/>tetik"]
    end
    PROBE["EM prob"] -- "CH4" --> SCOPE["Osiloskop"]
    PC <-- "USB, 115200 8N1" --> FT
    JA8 -- "AUX In" --> SCOPE
    SCOPE -- "GPIB: dalga formu" --> PC
```

## 2. SoC (`rtl/soc/hornet_aes_top.v`)

```mermaid
flowchart LR
    CLK["100 MHz (E3)"] --> MMCM["MMCM<br/>10 MHz"]
    subgraph SOC["10 MHz saat bölgesi"]
        CORE["core_wb<br/>Hornet RV32IM<br/>IF-ID-EX-MEM-WB"]
        MEM["memory_2rw_wb<br/>64 KB BRAM<br/>0x1000_0000"]
        UART["uart_wb<br/>0x2000_8010"]
        GPIO["gpio_wb<br/>0x2000_8020"]
        MT["mtime<br/>0x2000_8000"]
        CORE -- "komut portu" --> MEM
        CORE -- "veri (Wishbone)" --> MEM
        CORE --> UART
        CORE --> GPIO
        CORE --> MT
        UART -- "RX kesmesi" --> CORE
    end
    MMCM --> SOC
    IMG["firmware_image/aes_sca.mem"] -. "$readmemh, bitstream'e gömülü" .-> MEM
    GPIO --> TRIG["tetik: JA8<br/>ayna: JA1, LED0"]
```

## 3. Bir iz

```mermaid
sequenceDiagram
    participant PC
    participant FW as Hornet
    participant SC as Osiloskop
    PC->>SC: kur (arm)
    PC->>FW: 'p' + 16 bayt açık metin
    Note over FW: kesmeler kapatılır
    FW->>SC: tetik ↑ (JA8)
    Note over FW: yalnız aes_encrypt(), 505.7 µs
    FW->>SC: tetik ↓
    FW->>PC: 16 bayt şifreli metin
    SC->>PC: dalga formu
```
