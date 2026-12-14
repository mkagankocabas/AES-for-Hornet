@echo off
REM bitstream\hornet_aes.bit -> Nexys 4 DDR
setlocal
cd /d "%~dp0"
if not exist build mkdir build
call .\tools\find_tools.bat || goto :end
call "%VIVADO%" -mode batch -notrace -log build\vivado_prog.log -journal build\vivado_prog.jou -source tools/program.tcl
:end
if /i not "%~1"=="nopause" pause
