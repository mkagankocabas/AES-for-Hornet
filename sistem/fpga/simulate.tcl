# xsim davranissal simulasyon (tb_hornet_aes_top), log test/simulasyon/simulate.log
#   vivado -mode batch -source sistem/fpga/simulate.tcl
source [file join [file dirname [info script]] create_project.tcl]
update_compile_order -fileset sources_1
update_compile_order -fileset sim_1

launch_simulation -simset sim_1 -mode behavioral
close_sim -force

set log $root/vivado/hornet_aes.sim/sim_1/behav/xsim/simulate.log
file copy -force $log $root/test/simulasyon/simulate.log
set fh [open $log r]; set txt [read $fh]; close $fh
if {[string first "SIM_RESULT: PASS" $txt] < 0} { error "simulasyon basarisiz: test/simulasyon/simulate.log" }
puts "### SIMULASYON PASS"
