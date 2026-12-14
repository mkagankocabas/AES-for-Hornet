CROSS ?= riscv64-unknown-elf-
CFLAGS = -march=rv32im_zicsr -mabi=ilp32 -O2 -g -Wall -ffreestanding -mstrict-align -fno-tree-loop-distribute-patterns -nostdlib -nostartfiles
OUT = ../firmware/aes_sca

all: $(OUT).mem $(OUT).dump

$(OUT).elf: crt0.S aes_sca_main.c uart.c hornet_io.h link.ld
	$(CROSS)gcc $(CFLAGS) -T link.ld -Wl,-Map=$(OUT).map -Wl,--build-id=none crt0.S aes_sca_main.c uart.c -lgcc -o $@

$(OUT).dump: $(OUT).elf
	$(CROSS)objdump -d $< > $@

$(OUT).mem: $(OUT).elf
	$(CROSS)objcopy -O binary --gap-fill=0 --pad-to=0x10010000 $< $(OUT).bin
	$(CROSS)objcopy -I binary -O verilog --verilog-data-width=4 --reverse-bytes=4 $(OUT).bin $@
