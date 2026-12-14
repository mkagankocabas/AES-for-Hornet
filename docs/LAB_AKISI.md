# Labda yapılacaklar

Lab PC'si internetsizse repo zip'ini kopyala. Bitstream hazır; labda derleme gerekmez.

1. **Kartı yükle:** Nexys 4 DDR'ı USB'den tak, `program.bat` (Vivado yoksa Hardware Manager / Adept ile `bitstream/hornet_aes.bit`).
2. **Osiloskopsuz kontrol** (MATLAB kapalıyken): `pip install pyserial`, sonra
   `python test/aes_collect.py --port COMx --n 1000`. `SONUC: PASS` beklenir, log `logs/python/<tarih>/` altına yazılır.
3. **Kablolar:**
   - Tetik: **PMOD JA8** → osiloskop **AUX In**. GND: JA5 veya JA11. (JA1'de aynı sinyal var.)
   - EM prob → **CH4**.
   - Tetik: AUX, yükselen kenar, 1.5 V.
4. **Toplama:** labın MATLAB kodu (`yusuf-aes`). UART protokolü aynı.

## Yusuf'un düzeneğinden farkı: saat

| | Yusuf (RV32IMF) | Bu tasarım |
|---|---|---|
| İşlemci saati | 25 MHz | **10 MHz** |
| Şifreleme süresi | labın kılavuzuna bakın | **505.7 µs** (simülasyon) |
| Tur başına | | yaklaşık 50 µs |

Kılavuzdaki 40 µs'lik pencere (500 MS/s, 20 000 örnek) burada 1. turun tamamını kapsamaz.
1. tur için pencereyi en az 60 µs yapın (500 MS/s'de 30 000 örnek) ya da örnekleme hızını düşürün.

## Labda teyit edilecekler

- "Eski Hornet" bu repo mu? ([HORNET_KAYNAGI.md](HORNET_KAYNAGI.md))
- Ölçüm kablosu JA8'de mi?
- İz sayısı ve kaç farklı anahtar gerektiği.
