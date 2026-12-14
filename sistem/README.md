# sistem

FPGA'ya giden her şey burada: donanım (RTL), işlemcide çalışan C kodu, derlenmiş program ve bitstream.

| klasör / dosya | ne var |
|---|---|
| `rtl/` | Hornet işlemcisi ve kartın tepe modülü (Verilog) |
| `sw/` | Hornet'te çalışan C kodu: AES-128, UART, trigger |
| `firmware/` | `sw/`'nin derlenmiş hâli, bitstream'e gömülen `aes_sca.mem` |
| `fpga/` | pin dosyası (XDC), Vivado script'leri, bitstream |
| `blok_diyagramlari.md` | lab düzeni, donanım blokları, bellek haritası, derleme ve yazılım akışı |

Kısaca: `sw/` derlenir → `firmware/aes_sca.mem` çıkar → Vivado bunu `rtl/` ile birlikte sentezler → `fpga/hornet_aes.bit`. Bitstream karta yüklenince işlemci açılır ve AES programı kendiliğinden çalışmaya başlar.
