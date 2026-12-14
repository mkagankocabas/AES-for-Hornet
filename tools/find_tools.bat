@echo off
REM GCC ve VIVADO degiskenlerini ayarlar (Vivado/Vitis kurulumu icindekiler yeterli)
set "VIVADO="
set "GBIN="
for /d %%D in ("C:\AMDDesignTools\*" "C:\Xilinx\Vitis\*" "C:\Xilinx\*") do if exist "%%~D\gnu\riscv\nt\bin\riscv64-unknown-elf-gcc.exe" set "GBIN=%%~D\gnu\riscv\nt\bin\riscv64-unknown-elf-"
for /d %%D in ("C:\Xilinx\Vivado\*") do if exist "%%~D\bin\vivado.bat" set "VIVADO=%%~D\bin\vivado.bat"
for /d %%D in ("C:\AMDDesignTools\*" "C:\Xilinx\*") do if exist "%%~D\Vivado\bin\vivado.bat" set "VIVADO=%%~D\Vivado\bin\vivado.bat"
if not defined VIVADO for /f "delims=" %%V in ('where vivado.bat 2^>nul') do set "VIVADO=%%V"
if not defined VIVADO ( echo HATA: Vivado bulunamadi. & exit /b 1 )
exit /b 0
