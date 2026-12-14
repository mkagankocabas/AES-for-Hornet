# fpga

`hornet_aes.bit` üretilirken Vivado'nun çıkardığı loglar ve raporlar (Vivado 2026.1).

| dosya | ne | sonuç |
|---|---|---|
| `synth.log` | sentez logu | 0 hata, `aes_sca.mem` okundu |
| `impl.log` | yerleştirme, yönlendirme, bitstream logu | 0 hata |
| `timing_summary.rpt` | zamanlama | sağlanıyor, WNS +34.0 ns, WHS +0.038 ns (10 MHz) |
| `utilization.rpt` | kaynak kullanımı | 5012 LUT (%7.9), 2590 FF (%2), 16 BRAM (%11.9) |
| `drc.rpt` | tasarım kuralı kontrolü | 0 hata, 21 uyarı |

DRC uyarıları `REQP-1839`: BRAM'in adres girişlerini çekirdeğin asenkron reset'li kaydedicileri sürüyor (Hornet'in orijinal kodu böyle). Sadece reset anında önemli, normal çalışmayı etkilemiyor.

Yeniden üretmek için: `vivado -mode batch -source sistem/fpga/build.tcl`
