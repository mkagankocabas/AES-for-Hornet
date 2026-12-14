# firmware

`../sw/` klasöründeki kodun derlenmiş hâli (`make` ile üretildi).

| dosya | ne |
|---|---|
| `aes_sca.elf` | derlenmiş program |
| `aes_sca.dump` | assembly dökümü (`objdump -d`), hangi fonksiyon hangi adreste görmek için |
| `aes_sca.map` | linker haritası, bölümlerin yeri ve boyutu |
| `aes_sca.mem` | belleğin başlangıç içeriği (64 KB, 32 bit kelimeler). Vivado bunu `$readmemh` ile BRAM'e yazar |

Program boyutu: `.text` 1988 B, `.rodata` 316 B, `.bss` 248 B. Başlangıç adresi `0x1000_0000` (`_start`).

`.mem` bitstream'in içine gömülü. Bu yüzden karta ayrıca program yüklenmiyor, bitstream yüklemek yeterli.
