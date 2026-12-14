# vivado.tcl - GSTL HORNET-RV32IM + yazilim AES
#   vivado -mode batch -source tools/vivado.tcl -tclargs sim   -> yalniz simulasyon
#   vivado -mode batch -source tools/vivado.tcl -tclargs bit   -> simulasyon + sentez + bitstream
# Girdi: firmware_image/aes_sca.mem (tools/firmware.bat uretir)
set mode [lindex $argv 0]
set root [file normalize [file join [file dirname [info script]] ..]]
cd $root
set top hornet_aes_top
create_project -force hornet_aes $root/vivado -part xc7a100tcsg324-1
add_files -norecurse [concat [glob $root/rtl/hornet/*.v] [glob $root/rtl/soc/*.v] $root/firmware_image/aes_sca.mem]
set_property top $top [get_filesets sources_1]
add_files -fileset constrs_1 -norecurse $root/fpga/nexys4ddr.xdc
add_files -fileset sim_1 -norecurse [list $root/tb/tb_hornet_aes_top.sv $root/test/vectors.mem]
set_property top tb_hornet_aes_top [get_filesets sim_1]
set_property -name xsim.simulate.runtime -value all -objects [get_filesets sim_1]
update_compile_order -fileset sources_1
update_compile_order -fileset sim_1

proc run_ok {run} {
    if {[get_property PROGRESS [get_runs $run]] ne "100%"} {
        error "$run basarisiz: [get_property DIRECTORY [get_runs $run]]/runme.log"
    }
}

# ---- simulasyon (tetik genisligi dahil)
file mkdir $root/logs/sim
launch_simulation -simset sim_1 -mode behavioral
close_sim -force
set log $root/vivado/hornet_aes.sim/sim_1/behav/xsim/simulate.log
file copy -force $log $root/logs/sim/simulate.log
set fh [open $log r]; set txt [read $fh]; close $fh
if {[string first "SIM_RESULT: PASS" $txt] < 0} { error "Simulasyon basarisiz: logs/sim/simulate.log" }
puts "### SIMULASYON PASS"
if {$mode ne "bit"} { return }

# ---- sentez + implementasyon + bitstream
launch_runs synth_1 -jobs 4
wait_on_run synth_1
run_ok synth_1
launch_runs impl_1 -to_step write_bitstream -jobs 4
wait_on_run impl_1
run_ok impl_1
open_run impl_1
file mkdir $root/logs/fpga $root/bitstream
report_timing_summary -max_paths 10 -file $root/logs/fpga/timing_summary.rpt
report_utilization -file $root/logs/fpga/utilization.rpt
report_drc -file $root/logs/fpga/drc.rpt
report_io -file $root/logs/fpga/io.rpt
report_power -file $root/logs/fpga/power.rpt
file copy -force [get_property DIRECTORY [get_runs synth_1]]/runme.log $root/logs/fpga/synth_runme.log
file copy -force [get_property DIRECTORY [get_runs impl_1]]/runme.log $root/logs/fpga/impl_runme.log
set wns [get_property SLACK [get_timing_paths -max_paths 1 -nworst 1 -setup]]
set whs [get_property SLACK [get_timing_paths -max_paths 1 -nworst 1 -hold]]
file copy -force [get_property DIRECTORY [get_runs impl_1]]/$top.bit $root/bitstream/hornet_aes.bit
set fh [open $root/logs/fpga/RESULT.txt w]
puts $fh "bitstream : bitstream/hornet_aes.bit"
puts $fh "WNS setup : $wns ns"
puts $fh "WHS hold  : $whs ns"
puts $fh "Vivado    : [version -short]"
puts $fh "tarih     : [clock format [clock seconds] -format {%Y-%m-%d %H:%M}]"
close $fh
puts "### TAMAM WNS=$wns WHS=$whs"
if {$wns < 0 || $whs < 0} { error "zamanlama saglanmadi" }
