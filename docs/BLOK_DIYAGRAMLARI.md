# Blok diyagramları

GitHub bu diyagramları (Mermaid) doğrudan çizer. Adresler `rtl/soc/hornet_soc.v` ve
`sw/drivers/hornet.h`, pinler `fpga/hornet_nexys4ddr.xdc` dosyasından alınmıştır.
Sunum/rapor için SVG kopyaları: [`docs/img/`](img/) (1-lab_duzeni, 2-kart_tepe_modulu, 3-hornet_soc, 4-yazilim_akisi).

## 1. Lab düzeni (ölçüm zinciri)

```mermaid
flowchart LR
    subgraph PC["PC"]
        PY["Python<br/>test/aes_collect.py<br/>(veya MATLAB)"]
        ML["MATLAB<br/>osiloskop okuma + kayıt"]
    end
    subgraph BOARD["Nexys 4 DDR (XC7A100T)"]
        FT["FT2232 USB-UART<br/>C4 / D4"]
        SOC["Hornet SoC<br/>yazılım AES-128"]
        JA1["PMOD JA1<br/>(gpio[24])"]
        LED0["LED0<br/>(gpio[0], ayna)"]
    end
    SCOPE["Osiloskop<br/>CH: EM prob<br/>AUX/EXT: tetik"]
    PROBE["EM prob<br/>(FPGA üstünde)"]

    PY -- "USB: 'k'+anahtar, 'p'+açık metin" --> FT
    FT -- "16 B şifreli metin" --> PY
    FT <--> SOC
    SOC --> JA1
    SOC --> LED0
    JA1 -- "tetik (yükselen kenar)" --> SCOPE
    PROBE --> SCOPE
    SCOPE -- "USB/LAN: dalga formu" --> ML
```

## 2. Kart tepe modülü (`fpga/hornet_nexys4ddr_top.v`)

```mermaid
flowchart LR
    CLK["CLK100MHZ (E3)"] --> DIV["÷4 sayaç + BUFG<br/>25 MHz"]
    RST["CPU_RESETN (C12)"] --> SYNC["4 kademeli<br/>reset senkronlayıcı"]
    DIV --> SOC
    SYNC --> SOC
    RX["UART_TXD_IN (C4)<br/>PC → FPGA"] --> SOC
    SOC["hornet_soc<br/>IMEM 64 KB / DMEM 64 KB<br/>RV32IMF, BAUD 115200"] --> TX["UART_RXD_OUT (D4)<br/>FPGA → PC"]
    SOC -- "gpio_o[31:24]" --> JA["PMOD JA[7:0]<br/>JA1 = gpio[24] = TETİK"]
    SOC -- "gpio_o[15:0]" --> LED["LED[15:0]"]
    MEM["aes_sca_imem.mem<br/>aes_sca_dmem.mem<br/>(bitstream'e gömülü)"] -. "$readmemh" .-> SOC
```

## 3. Hornet SoC iç yapısı (`rtl/soc/hornet_soc.v`)

```mermaid
flowchart TB
    subgraph CORE["hornet_core (5 kademe: IF-ID-EX-MEM-WB)"]
        IF["IF"] --> ID["ID"] --> EX["EX<br/>ALU, bölücü, FPU"] --> MEMS["MEM<br/>çarpıcı"] --> WB["WB"]
        CSR["CSR birimi<br/>mcycle, minstret"]
    end
    IF -- "komut portu" --> IMEM["IMEM (BRAM, çift port)<br/>0x0000_0000, 64 KB<br/>kod + sabitler (S-box)"]
    MEMS -- "veri portu" --> DR["data_router"]
    DR --> IMEM
    DR --> DMEM["DMEM (BRAM)<br/>0x1000_0000, 64 KB<br/>RoundKey, bss, yığın"]
    DR --> BR["obi_axil_bridge"] --> XB["axil_xbar"]
    XB --> TMR["axil_timer<br/>0x2000_0000"]
    XB --> UART["axil_uart<br/>0x2001_0000"]
    XB --> GPIO["axil_gpio<br/>0x2002_0000"]
    XB --> SYS["axil_sysctl<br/>0x2003_0000<br/>CLK_FREQ, EXIT"]
    XB --> EXT["dış AXI4-Lite<br/>0x4000_0000 (bu tasarımda boş)"]
    XB --> ERR["axil_error_slave"]
```

## 4. Yazılım akışı ve tetik zamanlaması (`aes_sca_main.c`)

```mermaid
sequenceDiagram
    participant PC as PC (Python / MATLAB)
    participant FW as Hornet firmware
    participant TR as JA1 tetik
    participant SC as Osiloskop
    FW->>PC: 'R' (açılış self-test, FIPS-197 vektörü)
    PC->>FW: 'v'
    FW->>PC: 'H'
    PC->>FW: 'k' + 16 B anahtar
    Note over FW: aes_key_expansion() (tetik YOK)
    FW->>PC: 'K'
    PC->>SC: osiloskobu kur (single / armed)
    PC->>FW: 'p' + 16 B açık metin
    FW->>TR: trig_high()  ↑
    TR->>SC: tetik, kayıt başlar
    Note over FW: aes_encrypt()  ≈ 202 µs @ 25 MHz<br/>(UART ve kesme yok)
    FW->>TR: trig_low()  ↓
    FW->>PC: 16 B şifreli metin
    SC->>PC: dalga formu (MATLAB okur)
    Note over PC: ct == aes_ref(key, pt) ise kaydet, değilse at
```

Tetik genişliği Verilator kart simülasyonunda ölçüldü: **202.3 µs** (GCC 14.2, `-O2`, 25 MHz).
Derleyici sürümü değişirse bu süre birkaç on µs oynayabilir; labda osiloskopta tekrar ölçün.
