@echo off
REM Firmware + simulasyon + sentez -> bitstream\hornet_aes.bit
setlocal
set RC=0
cd /d "%~dp0"
if not exist build mkdir build
call .\tools\find_tools.bat || goto :err
call .\tools\firmware.bat || goto :err
call "%VIVADO%" -mode batch -notrace -log build\vivado_bit.log -journal build\vivado_bit.jou -source tools/vivado.tcl -tclargs bit || goto :err
echo *** TAMAM: bitstream\hornet_aes.bit
goto :end
:err
echo *** HATA - ayrinti: build\vivado_bit.log
set RC=1
:end
if /i not "%~1"=="nopause" pause
exit /b %RC%
