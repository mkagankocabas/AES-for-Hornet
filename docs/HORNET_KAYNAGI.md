# Hornet RTL'in kaynağı

Bu repodaki işlemci, GSTL'in herkese açık **eski** Hornet'idir (RV32IM, Wishbone):
[GSTL-ITU/HORNET-RV32IM](https://github.com/GSTL-ITU/HORNET-RV32IM), commit
`226263872718bf2f1f511186cb3fe93b82d77155` (25.03.2026), `Vivado/src/`. README'si MIT lisansı belirtiyor.

> **Varsayım:** toplantıda "eski olan kullanılacak" denen Hornet'in bu repo olduğu kabul edildi
> (yeni olan: gizli `HORNET-RV32IMF`). Labda teyit edilmeli.

## `rtl/hornet/`: orijinal dosyalar

20 dosya olduğu gibi kopyalandı. **Tek değişiklik** `memory_2rw_wb.v` içinde: `MEM_INIT` parametresi
eklendi, program imajı `$readmemh` ile bitstream'e gömülüyor.

## `rtl/soc/hornet_aes_top.v`: kart tepe modülü

Orijinal `fpga_top.v` temel alındı. Adres haritası ve tetik pini (JA8) aynı. Farklar:

| | Orijinal `fpga_top.v` | Burada | Neden |
|---|---|---|---|
| `loader_wb` (UART bootloader) | var | **yok** | UART'ta art arda `0x2d`, `0x70` (`-p`) görünce işlemciyi resetler. Açık metnin son baytı `0x2d` olup ardından yeni `p` komutu gelirse (yaklaşık 256 izde 1) toplama ortasında reset olurdu. Program zaten gömülü. |
| Saat | Clocking Wizard IP | `MMCME2_BASE`, yine 10 MHz | IP üretme adımı gerekmesin |
| RX, reset | doğrudan | senkronizörlü | asenkron girişler |
| Bellek | 512 KB | 64 KB | AES için yeterli |
| JA1 | 10 MHz saat çıkışı | tetiğin aynası | saat pini EM gürültüsü olur |

## Eski sürüm (AXI-lite + FPU'lu Hornet)

Reponun önceki hali silinmedi: `yedek-2026-12-14` (dokunulmamış hali) ve `axi-hornet-yedek`
(aynı çekirdek, FPU kapalı, hazır bitstream ve loglarla; 25 MHz, tetik JA1) dallarında duruyor.
Donanım AES (`aes_sca_hw/`) da oradadır.
