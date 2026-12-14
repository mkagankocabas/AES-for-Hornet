# Kuru çalıştırma (kart yok)

Bu klasördeki `run.log` ve `traces.csv`, `test/aes_collect.py`'nin **sanal kart**
(`test/fake_board.py`, firmware protokolünün Python taklidi) ile çalıştırılmasından geldi
(14.12.2026, 200 iz, 0 hata). Python tarafının protokolünü, log ve kayıt formatını gösterir.

Kartın doğru şifrelediğinin kanıtı bu değil: o, `logs/hornet_sw_sim/` (xsim) ve
`logs/verilator/` (Verilator) simülasyonlarında, labda da `logs/python/<tarih>/` altında olacak.
