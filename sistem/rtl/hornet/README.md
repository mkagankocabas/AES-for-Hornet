# hornet

Hornet RV32IM işlemcisi, [GSTL-ITU/HORNET-RV32IM](https://github.com/GSTL-ITU/HORNET-RV32IM) reposundan alındı.
Tek değişiklik `memory_2rw_wb.v`'de: `MEM_INIT` parametresi eklendi, böylece program sentez sırasında belleğe yazılıyor. Diğer dosyalar orijinaliyle birebir aynı.

5 aşamalı boru hattı (IF, ID, EX, MEM, WB), RV32I + M (çarpma/bölme), Wishbone veri yolu.

| dosya | ne yapıyor |
|---|---|
| `core_wb.v` | çekirdeği Wishbone komut ve veri portlarına bağlayan sarmalayıcı |
| `core.v` | boru hattının kendisi, aşamalar arası kaydediciler |
| `control_unit.v` | komutu çözüp kontrol sinyallerini üretir |
| `imm_decoder.v` | komuttaki sabit (immediate) değeri çıkarır |
| `ALU.v` | toplama, çıkarma, mantık, kaydırma, karşılaştırma |
| `forwarding_unit.v` | sonuç henüz yazılmadan sonraki komuta aktarır (veri bağımlılığı) |
| `hazard_detection_unit.v` | gerektiğinde boru hattını durdurur |
| `load_store_unit.v` | bellek okuma/yazma, bayt ve yarım kelime hizalama |
| `csr_unit.v` | CSR kaydedicileri (mstatus, mie, mtvec...), kesmeler, `mret` |
| `MULDIV_top.v`, `MULDIV_ctrl.v`, `MULDIV_in.v`, `MULout.v`, `DIVout.v`, `multiplier_32.v`, `divider_32.v` | M eklentisi: çarpma ve bölme birimi |
| `memory_2rw_wb.v` | 2 portlu bellek (64 KB, BRAM). Port 0 komut, port 1 veri. Başlangıç içeriği `aes_sca.mem` |
| `uart_wb.v` | UART (115200 baud). +0 gönder, +1 gelen bayt, +2 durum |
| `gpio_wb.v` | tek bitlik çıkış, trigger olarak kullanılıyor |
| `mtime_registers_wb.v` | RISC-V zamanlayıcısı (bağlı ama programda kullanılmıyor) |
