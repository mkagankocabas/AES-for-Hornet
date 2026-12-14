@echo off
REM C kodu -> firmware_image\aes_sca.elf / .dump / .map / .mem
if not defined GBIN ( echo GCC yok: hazir firmware_image\aes_sca.mem kullaniliyor. & exit /b 0 )
if not exist logs\sim mkdir logs\sim
"%GBIN%gcc.exe" --version > logs\sim\firmware_build.log
"%GBIN%gcc.exe" -march=rv32im_zicsr -mabi=ilp32 -O2 -g -Wall -ffreestanding -mstrict-align -fno-tree-loop-distribute-patterns -nostdlib -nostartfiles -T sw/link.ld -Wl,-Map=firmware_image/aes_sca.map -Wl,--build-id=none sw/crt0.S sw/aes_sca_main.c sw/uart.c -lgcc -o firmware_image/aes_sca.elf >> logs\sim\firmware_build.log 2>&1
if errorlevel 1 ( type logs\sim\firmware_build.log & exit /b 1 )
"%GBIN%objdump.exe" -d firmware_image/aes_sca.elf > firmware_image\aes_sca.dump
"%GBIN%size.exe" firmware_image/aes_sca.elf >> logs\sim\firmware_build.log
call "%VIVADO%" -mode batch -nolog -nojournal -notrace -source tools/elf2mem.tcl -tclargs firmware_image/aes_sca.elf firmware_image/aes_sca.mem
exit /b %errorlevel%
