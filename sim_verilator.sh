#!/usr/bin/env bash
# sim_verilator.sh - Vivado'suz ikinci bagimsiz simulasyon (Linux/WSL, Verilator >= 5)
#
#   1) build.py ile firmware'i derler (RISC-V GCC PATH'te olmali)
#   2) tb/soc_tb.sv          : Hornet SoC + firmware, UART girdisi test/uart_in.bin,
#                              cikti test/expected.txt ile karsilastirilir
#   3) fpga/tb_hornet_nexys4ddr_top.sv : kart tepe modulu, 100 MHz giris, gercek 115200 baud,
#                              JA1 tetik kontrolu ve tetik genisligi olcumu
# Loglar: logs/verilator/
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"
OUT="$ROOT/logs/verilator"
WORK="$(mktemp -d)"
mkdir -p "$OUT"
VFLAGS="--binary -j 4 --timing -Wno-fatal -Wno-lint -Wno-style -Irtl/core -Irtl/soc -Irtl/fpu"
RTL="rtl/core/*.v rtl/soc/*.v rtl/fpu/*.v"

python3 build.py
GCC="$(command -v riscv-none-elf-gcc || command -v riscv64-unknown-elf-gcc || command -v riscv32-unknown-elf-gcc || true)"
{ verilator --version; [ -n "$GCC" ] && "$GCC" --version | head -1; } > "$OUT/tools.txt" 2>&1 || true

# ---- 1) SoC testbench
verilator $VFLAGS --top-module soc_tb tb/soc_tb.sv $RTL -Mdir "$WORK/soc" -o soc_tb > "$WORK/build_soc_tb.txt" 2>&1
"$WORK/soc/soc_tb" +imem=build/aes_sca.imem.hex +dmem=build/aes_sca.dmem.hex \
    +uart_in=test/uart_in.bin +uart_in_block=35 +uart_in_wait=1 +uart_hex +timeout=200000 \
    > "$OUT/sim_soc_tb.log" 2>&1 || true
GOT=$(grep "UART byte" "$OUT/sim_soc_tb.log" | awk '{printf "%s ",$3}' | sed 's/ $//')
EXP=$(tr -s ' \n' ' ' < test/expected.txt | sed 's/ $//')
{
  echo "Beklenen: $EXP"
  echo "Alinan  : $GOT"
  if [ "$GOT" = "$EXP" ]; then echo "SIM_RESULT: PASS"; else echo "SIM_RESULT: FAIL"; fi
  echo "Not: sondaki 'TIMEOUT' satiri normaldir; firmware sonsuz dongude yeni komut bekler, tb +timeout ile durur."
} | tee "$OUT/RESULT_soc_tb.txt"

# ---- 2) Kart tepe modulu (BUFG icin davranissal model)
mkdir -p "$WORK/top/run"
printf 'module BUFG(input I, output O); assign O = I; endmodule\n' > "$WORK/BUFG.v"
sed 's|always @(posedge ja\[0\]) trig_seen = 1.b1;|realtime t_r;\n    always @(posedge ja[0]) begin trig_seen = 1; t_r = $realtime; end\n    always @(negedge ja[0]) $display("  JA1 tetik genisligi = %0.1f us", ($realtime - t_r)/1000.0);|' \
    fpga/tb_hornet_nexys4ddr_top.sv > "$WORK/tb_top.sv"
verilator $VFLAGS --top-module tb_hornet_nexys4ddr_top "$WORK/tb_top.sv" fpga/hornet_nexys4ddr_top.v "$WORK/BUFG.v" $RTL \
    -Mdir "$WORK/top" -o tb_top > "$WORK/build_tb_top.txt" 2>&1
cp build/aes_sca.imem.hex "$WORK/top/run/aes_sca_imem.mem"
cp build/aes_sca.dmem.hex "$WORK/top/run/aes_sca_dmem.mem"
( cd "$WORK/top/run" && "$WORK/top/tb_top" ) | tee "$OUT/sim_fpga_top.log"

rm -rf "$WORK"
echo "Loglar: $OUT"
