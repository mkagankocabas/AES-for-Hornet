# Labda yapılacaklar

Lab PC'si internetsizse repo zip'ini kopyala. Bitstream hazır; labda derleme gerekmez.

1. **Kartı yükle:** Nexys 4 DDR'ı USB'den tak, `program.bat`. Ekranda `### YUKLENDI` görünmeli. (Vivado yoksa Hardware Manager / Adept ile `bitstream/hornet_aes.bit`.)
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
| 1. tur S-box okumaları | | tetikten **28.4 - 41.9 µs** sonra |
| 1. turun sonu | | tetikten **76.4 µs** sonra |

Kılavuzdaki 40 µs'lik pencere (500 MS/s, 20 000 örnek) burada yetmez: 1. turun son üç S-box okuması dışarıda kalır.
Pencereyi tetikten itibaren **en az 80 µs** yapın (500 MS/s'de 40 000 örnek). Bu, 1. turun tamamını kapsar.
Süreler simülasyonda ölçüldü (`logs/sim/tur_zamanlari.txt`); kartta osiloskopla doğrulanmalı.

## Labda teyit edilecekler

- "Eski Hornet" bu repo mu? ([HORNET_KAYNAGI.md](HORNET_KAYNAGI.md))
- Ölçüm kablosu JA8'de mi?
- İz sayısı ve kaç farklı anahtar gerektiği.
