# rtl

Donanım tarafı.

| dosya | ne yapıyor |
|---|---|
| `hornet_aes_top.v` | kartın tepe modülü. 100 MHz saati 10 MHz'e indirir (MMCM), reset'i senkronlar, Hornet'i bellek, UART, zamanlayıcı ve GPIO'ya bağlar, trigger'ı JA1 / JA8 / LD0'a çıkarır |
| `hornet/` | Hornet RV32IM işlemcisi ve çevre birimleri |

Tepe modüldeki adres çözücü veri portunu adrese göre yönlendirir:
`0x1000_0000` bellek, `0x2000_8000` mtime, `0x2000_8010` UART, `0x2000_8020` GPIO (trigger).
Komut portu her zaman belleğe gider. UART'tan bayt gelince kesme (`fast_irq[0]`) oluşur.

Ayrıntılı çizim: [`../blok_diyagramlari.md`](../blok_diyagramlari.md)
