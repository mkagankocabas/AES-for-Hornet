# Lab akışı: laba gitmeden önce ve labda

## A. Laba gitmeden önce (kendi bilgisayarında, Windows + Vivado)

| # | Komut | Ne üretir | Durum |
|---|---|---|---|
| 1 | `run_all.bat` | Firmware derleme + Hornet xsim, `reports/RESULT.txt` | yapıldı (10.12), PASS |
| 2 | `./sim_verilator.sh` (Linux/WSL) | İkinci simülatör: SoC + kart tepe modülü, `logs/verilator/` | yapıldı (14.12), PASS |
| 3 | `build_bitstream.bat` | Kart tepe modülü xsim + sentez + `output/hornet_aes_sw.bit` | **yapılmalı** |
| 4 | `program.bat` | Bitstream'i karta yükler | kart gerektirir |
| 5 | `python test/aes_collect.py --port COMx --n 1000` | Kartta UART + ciphertext kontrolü, `logs/python/<tarih>/` | kart gerektirir |

3. adım logları ve raporları kendiliğinden `logs/hornet_fpga/` altına kopyalar. Sonra commit et:
`git add output/hornet_aes_sw.bit logs/hornet_fpga && git commit -m "Hornet bitstream" && git push`.
Kart elindeyse 4–5. adımları da yap ve `logs/python/` klasörünü commit et.

Kart yoksa Python tarafını kuru çalıştırmayla deneyebilirsin (Linux/WSL):
```
python3 test/fake_board.py          # /dev/pts/N yazar
python3 test/aes_collect.py --port /dev/pts/N --n 200
```
Bunun örnek çıktısı `logs/python_dryrun/` içinde. Bu yalnız Python tarafını gösterir,
kartın doğruluğunu göstermez.

## B. Labda (yalnız ölçüm)

1. `git clone https://github.com/mkagankocabas/AI-for-SCA` ve `program.bat` (veya Vivado Hardware Manager → `output/hornet_aes_sw.bit`).
2. Kartı USB'den tak; COM portunu Aygıt Yöneticisi'nden bul.
3. Hızlı kontrol (osiloskopsuz, MATLAB kapalı): `python test/aes_collect.py --port COMx --n 100` → `SONUC: PASS`.
4. Kablolama:
   - Tetik: **PMOD JA1** (üst sıra pin 1) → osiloskop AUX/EXT trigger; GND: JA5 veya JA11.
   - EM prob → osiloskop kanalı.
   - Laba ait Hornet bitstream'i kullanılırsa tetik JA8 olabilir: [HORNET_KAYNAGI.md](HORNET_KAYNAGI.md).
5. Osiloskop: tetik kaynağı AUX, yükselen kenar, 3.3 V lojik için eşik ~1.5 V, single/sequence modu.
   Kayıt penceresi tetik genişliğini kapsamalı: **~202 µs** (Verilator ölçümü, 25 MHz). LED0 tetikle birlikte yanıp söner.
6. Toplama: `matlab/aes_capture.m` (önce `scope_*` fonksiyonlarını labın mevcut MATLAB koduyla doldur, `USE_SCOPE = true`).
   Her iz için sıra: osiloskobu kur → `'p'`+açık metin gönder → 16 B ciphertext oku → referansla kontrol → dalga formunu oku.
   Ciphertext geldiğinde AES bitmiş ve tetik inmiş olur; bu yüzden dalga formu okuması ct'den sonra güvenlidir.
7. Çıktılar: `.mat` (pts, cts, KEY, traces, ok) + `_log.csv`.

## Senkronizasyon mantığı

- Tetik penceresinde **yalnız** `aes_encrypt()` çalışır: açık metin önceden okunmuş, UART
  gönderimi sonra yapılır, kesme kapalıdır. Bu yüzden iz içinde UART gürültüsü yoktur.
- Anahtar genişletme `'k'` komutunda bir kez yapılır, tetiklenmez.
- Her `'p'` tam olarak bir tetik ve 16 B cevap üretir. Cevap gelmezse (zaman aşımı) iz atılır.
- Kayıtlarda plaintext / ciphertext / referans yan yana tutulur; `ok = 0` olan izler veri setinden çıkarılır.
