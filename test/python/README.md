# python

Kartla UART üzerinden konuşan script'ler (osiloskop yok, sadece kartın doğru şifreleme yaptığını kontrol eder).

| dosya | ne |
|---|---|
| `aes_collect.py` | kartı ping'ler (`v`), key gönderir (`k`), sonra N kez rastgele plaintext gönderip (`p`) ciphertext'i alır ve referans AES ile karşılaştırır |
| `aes_ref.py` | Python'da AES-128 (FIPS-197), karşılaştırma için |
| `loglar/` | çalıştırma logları |

```
pip install pyserial numpy
python test/python/aes_collect.py --port COM6 --n 1000
```
Seçenekler: `--key` (hex, varsayılan FIPS-197 key'i), `--baud`, `--out`, `--logdir`.

Her çalıştırmada `loglar/<tarih_saat>/` altına:
- `run.log`: ping, key, kaç iz, kaç hata, `SONUC: PASS/FAIL`
- `traces.csv`: her iz için plaintext, karttan gelen ciphertext, referans ciphertext, doğru mu

`loglar/cosim_...` klasöründeki log karttan değil, aynı RTL'in Verilator simülasyonundan (`test/simulasyon/cosim/`): 1000 iz, 0 hata. Karta bağlanınca aynı komutla gerçek kart logu alınacak.
