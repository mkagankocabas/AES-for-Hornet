# simulasyon

| dosya | ne |
|---|---|
| `tb_hornet_aes_top.sv` | testbench. Tepe modülü olduğu gibi simüle eder, PC'yi taklit edip UART'tan komut gönderir |
| `vectors.mem` | testbench için 10 test vektörü, her satır `key | plaintext | beklenen ciphertext` (96 hex karakter) |
| `simulate.log` | Vivado xsim çıktısı: `SIM_RESULT: PASS` |
| `tur_zamanlari.txt` | AES turlarının trigger'a göre zamanları (µs) |
| `cosim/` | Verilator ile aynı RTL'i sanal seri porta bağlayan düzen (Python script'ini kartsız denemek için) |

## Testbench neyi kontrol ediyor

- açılışta `R` geliyor mu (işlemci kendi AES testini geçti mi)
- `v` → `H`, `k` → `K`, bilinmeyen komut → `E`
- FIPS-197 vektörleri ve `vectors.mem`'deki 10 vektör, toplam 12 şifreleme, ciphertext doğru mu
- her şifrelemede tam 1 trigger darbesi var mı, genişliği ne kadar (505.7 µs)
- trigger yüksekken UART hattında hareket var mı (olmamalı)
- JA1 ve JA8 aynı mı

Çalıştırmak için: `vivado -mode batch -source sistem/fpga/simulate.tcl`

## Tur zamanları

`tur_zamanlari.txt` her turda S-box ve tur anahtarı okumalarının trigger'dan kaç µs sonra olduğunu gösteriyor. Saldırıda genelde 1. turun S-box çıkışı kullanılır, o da trigger'dan sonra 28.4 – 41.9 µs arası. Osiloskopta sadece başı kaydedilecekse ~80 µs pencere yeterli.
