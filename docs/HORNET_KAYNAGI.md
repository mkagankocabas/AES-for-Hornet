# Hornet RTL'in kaynağı

> **Durum: AÇIK SORU, laba gitmeden netleştirilmeli.**
> Bu repodaki `rtl/` klasörü, GSTL'in herkese açık Hornet reposuyla **aynı değil**.
> Hocanın "labın Hornet'i" dediği tasarımın hangisi olduğu teyit edilmeli.

## Karşılaştırma (14.12.2026)

Referans: [GSTL-ITU/HORNET-RV32IM](https://github.com/GSTL-ITU/HORNET-RV32IM),
commit `226263872718bf2f1f511186cb3fe93b82d77155` (25.03.2026).

| | Bu repo (`rtl/`) | GSTL-ITU/HORNET-RV32IM (`Vivado/src/`) |
|---|---|---|
| Çekirdek dosyaları | `hornet_core.v` + ayrı kademe modülleri (`if_stage.v` … `wb_stage.v`) | `core.v` / `core_wb.v` |
| ISA | RV32IM + **F (FPU, `rtl/fpu/`)** | RV32IM |
| Veri yolu | OBI benzeri istek/onay portları → AXI4-Lite (`axil_xbar`) | Wishbone |
| Bellek | Ayrı IMEM (`0x0000_0000`) + DMEM (`0x1000_0000`) | Tek bellek `memory_2rw_wb`, reset vektörü `0x1000_0000` |
| Çevre birimleri | `axil_uart` `0x2001_0000`, `axil_gpio` `0x2002_0000`, timer, sysctl | `uart_wb`, `gpio_wb` (`0x2000_8xxx`), `mtime`, `loader_wb`, debug |
| Tetik | GPIO bit 24 → PMOD **JA1** (C17) | `gpio_wb.trigger_o` → PMOD **JA8** (E17) |
| Saat | 100 MHz ÷ 4 = 25 MHz (sayaç + BUFG) | Clocking Wizard, 10 MHz (20 MHz de test edilmiş) |
| Program yükleme | Bitstream'e gömülü BRAM (`$readmemh`) | `memory_init.mem` + UART `loader_wb` |

Birebir aynı olan dosyalar yalnızca `ALU.v` ve `imm_decoder.v`. `control_unit.v` ve
`csr_unit.v` farklı, geri kalan modüllerin karşılığı yok. Yani bu repodaki Hornet,
GSTL çekirdeğinden türetilmiş/yeniden düzenlenmiş başka bir sürüm.

GSTL reposunun `Vivado/README.md` dosyası ayrıca labda daha önce `aes_main` adlı bir AES
testinin implementasyonda denendiğini söylüyor; bu kodun yeri sorulmaya değer.

## Yapılacak

1. Hocaya/laba sor: ölçümde hangi Hornet kullanılacak?
   - **Bu repodaki SoC** kabul edilirse: bu dosyaya kaynağını (kimden, hangi repo/commit,
     ne değiştirildi) yaz.
   - **GSTL-ITU/HORNET-RV32IM** isteniyorsa: firmware'in yalnızca donanıma bağlı kısmı
     değişir (UART/GPIO adresleri, tetik = `gpio_wb` bit 0, reset vektörü `0x1000_0000`,
     linker script, 10 MHz için baud böleni). AES çekirdek kodu (`aes_encrypt`) aynı kalır.
2. Tetik pinini ölçüm düzeneğindeki kabloya göre kesinleştir (JA1 mi JA8 mi).
