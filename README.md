# AI-for-SCA

Hornet RISC-V işlemcisinde çalışan **yazılım AES-128**; derin öğrenme tabanlı yan kanal analizi için EM izi toplama hedefi.
Kart: Nexys 4 DDR (XC7A100T). İşlemci: GSTL'in açık kaynak [HORNET-RV32IM](docs/HORNET_KAYNAGI.md)'i, 10 MHz.

## Kullanım

| Komut | İş |
|---|---|
| `program.bat` | Hazır `bitstream/hornet_aes.bit` dosyasını karta yükler |
| `python test/aes_collect.py --port COMx --n 1000` | Kartı osiloskopsuz kontrol eder, log yazar |
| `run_sim.bat` | Firmware'i derler, xsim ile doğrular |
| `build_bitstream.bat` | Simülasyon + sentez + bitstream |

Labda izlenecek adımlar: [docs/LAB_AKISI.md](docs/LAB_AKISI.md)

## UART protokolü (115200 8N1)

| PC → kart | Kart → PC |
|---|---|
| (açılış) | `R` self-test geçti, `X` kaldı |
| `v` | `H` |
| `k` + 16 bayt anahtar | `K` |
| `p` + 16 bayt açık metin | 16 bayt şifreli metin |
| diğer | `E` |

Tetik **PMOD JA8**'dedir (JA1 ve LED0 ayna) ve yalnızca `aes_encrypt()` çalışırken yüksektir; bu sırada UART ve kesme yoktur.

## Klasörler

| Klasör | İçerik |
|---|---|
| `rtl/hornet/` | GSTL Hornet çekirdeği ve çevre birimleri |
| `rtl/soc/` | Kart tepe modülü |
| `sw/` | C kodu: AES, UART sürücüsü, başlangıç kodu, linker script |
| `firmware_image/` | Belleğe yüklenen imaj: ELF, dump, map, mem |
| `tb/`, `test/` | Testbench, test vektörleri, Python AES referansı ve kart kontrol scripti |
| `fpga/`, `tools/` | Pin dosyası, derleme scriptleri |
| `bitstream/`, `logs/` | Hazır bitstream; simülasyon, sentez ve zamanlama logları |
| `docs/` | [Blok diyagramları](docs/BLOK_DIYAGRAMLARI.md), [bellek ve derleme](docs/BELLEK_VE_DERLEME.md), [Hornet kaynağı](docs/HORNET_KAYNAGI.md), [lab adımları](docs/LAB_AKISI.md) |

## Durum

| | |
|---|---|
| Simülasyon (xsim, gerçek 115200 baud) | **PASS**: 12 şifreleme, 12 tetik, 505.7 µs sabit genişlik (`logs/sim/simulate.log`) |
| Bitstream | hazır, zamanlama sağlandı: WNS +34.0 ns, WHS +0.04 ns; LUT %8, BRAM %12 (`logs/fpga/`). DRC'de 0 hata. Uyarılar tek türden (REQP-1839, çekirdeğin asenkron reset'li yazmaçları; rapor ilk 20'sini listeler). Bu riske karşı reset üst modülde saate senkron |
| Kartta test | **yapılmadı** |
| EM izi | **0**, labda toplanacak |
