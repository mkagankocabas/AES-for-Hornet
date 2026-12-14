# matlab

Lab'da ölçüm alan kısım. UART ve osiloskop aynı döngüde, böylece her iz bir plaintext'e denk geliyor.

| dosya | ne |
|---|---|
| `aes_capture.m` | ana script. Ayarlar en üstte |
| `osk.m` | osiloskop komutları (kur, arm, bekle, oku). Keysight ve Tektronix için |
| `aes128_sifrele.m` | MATLAB'da AES-128, ciphertext kontrolü için |
| `logla.m` | ekrana ve log dosyasına aynı anda yazar |

## Bir iz nasıl alınıyor

1. osiloskop tek çekime kurulur, trigger beklemeye geçtiği görülene kadar beklenir
2. karta `p` + 16 bayt rastgele plaintext gönderilir
3. kart trigger'ı kaldırır, AES'i çalıştırır, trigger'ı indirir; osiloskop bu sırada kaydeder
4. karttan 16 bayt ciphertext okunur, `aes128_sifrele` ile kontrol edilir
5. osiloskoptan dalga formu okunur, volta çevrilip saklanır

## Ayarlar

- `cfg.port`: kartın COM portu
- `cfg.n`: iz sayısı
- `cfg.key`, `cfg.key_her`: sabit key, ya da her N izde yeni rastgele key (model eğitimi için farklı key'li veri gerekirse)
- `cfg.osk_adres`: `visadevlist` ile bulunur
- `cfg.osk_tip`: `keysight` ya da `tektronix`
- `cfg.osk_kanal`, `cfg.osk_nokta`: güç probunun kanalı, iz başına örnek sayısı
- `cfg.osk_kullan = false`: osiloskopsuz sadece UART + AES kontrolü

Osiloskobun kanal ölçeği, zaman ekseni ve trigger'ı ön panelden ayarlanır: trigger JA1'in bağlı olduğu giriş, yükselen kenar, ~1.6 V. Tüm AES için ≥ 520 µs, sadece 1. tur için ~80 µs pencere.

## Çıktı

`loglar/<tarih_saat>/` altında `run.log`, `traces.csv` (key, plaintext, ciphertext, referans, doğru mu) ve `izler.mat` (`izler`, `pt`, `ct`, `key`, `ok`, `cfg`). `izler.mat` her 1000 izde bir ara kayıt olarak da yazılıyor.

## Durum

UART ve AES kısmı Verilator simülasyonuna karşı denendi (300 iz, 3 farklı key, hepsi doğru). Osiloskop komutları lab'daki modelde denenmeli, gerekirse `osk.m` düzeltilir. MATLAB R2021a+ ve Instrument Control Toolbox gerekli.
