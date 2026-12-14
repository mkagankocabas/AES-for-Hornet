# fpga

Vivado tarafı. Kart: Nexys 4 DDR (xc7a100tcsg324-1). Komutlar repo kök klasöründen çalıştırılır.

| dosya | ne yapıyor | nasıl |
|---|---|---|
| `hornet_aes.bit` | hazır bitstream (program gömülü) | karta yüklenir |
| `nexys4ddr.xdc` | pinler ve saat | |
| `create_project.tcl` | Vivado projesini `vivado/` klasöründe oluşturur | diğer script'ler bunu çağırır |
| `build.tcl` | sentez, yerleştirme, bitstream; raporları `test/fpga/`'ya kopyalar | `vivado -mode batch -source sistem/fpga/build.tcl` |
| `simulate.tcl` | xsim simülasyonu, logu `test/simulasyon/simulate.log`'a yazar | `vivado -mode batch -source sistem/fpga/simulate.tcl` |
| `program.tcl` | bitstream'i karta yükler | `vivado -mode batch -source sistem/fpga/program.tcl` |

Bitstream'i GUI'den de yükleyebilirsin: Hardware Manager → Open Target → Auto Connect → Program Device → `hornet_aes.bit`.

## Pinler

| sinyal | pin | kartta |
|---|---|---|
| `M100_clk_i` | E3 | 100 MHz saat |
| `rst_ni` | C12 | CPU_RESET butonu |
| `rx_i` | C4 | USB-UART (PC → kart) |
| `tx_o` | D4 | USB-UART (kart → PC) |
| `trigger_ja1` | C17 | Pmod JA1, osiloskoba |
| `trigger` | E17 | Pmod JA8 |
| `led0` | H17 | LD0, trigger yanınca yanar |
