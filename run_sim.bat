@echo off
REM Firmware derleme + Vivado xsim. Sonuc: logs\sim\simulate.log
setlocal
set RC=0
cd /d "%~dp0"
if not exist build mkdir build
call .\tools\find_tools.bat || goto :err
call .\tools\firmware.bat || goto :err
call "%VIVADO%" -mode batch -notrace -log build\vivado_sim.log -journal build\vivado_sim.jou -source tools/vivado.tcl -tclargs sim || goto :err
echo *** TAMAM: logs\sim\simulate.log (SIM_RESULT: PASS)
goto :end
:err
echo *** HATA - ayrinti: build\vivado_sim.log
set RC=1
:end
if /i not "%~1"=="nopause" pause
exit /b %RC%
