# Bitstream uretir, raporlari test/fpga altina, bitstream'i sistem/fpga altina kopyalar.
#   vivado -mode batch -source sistem/fpga/build.tcl
source [file join [file dirname [info script]] create_project.tcl]
update_compile_order -fileset sources_1

proc run_ok {run} {
    if {[get_property PROGRESS [get_runs $run]] ne "100%"} {
        error "$run basarisiz: [get_property DIRECTORY [get_runs $run]]/runme.log"
    }
}

launch_runs synth_1 -jobs 4
wait_on_run synth_1
run_ok synth_1
launch_runs impl_1 -to_step write_bitstream -jobs 4
wait_on_run impl_1
run_ok impl_1

open_run impl_1
set rep $root/test/fpga
file mkdir $rep
report_timing_summary -max_paths 10 -file $rep/timing_summary.rpt
report_utilization -file $rep/utilization.rpt
report_drc -file $rep/drc.rpt
file copy -force [get_property DIRECTORY [get_runs synth_1]]/runme.log $rep/synth.log
file copy -force [get_property DIRECTORY [get_runs impl_1]]/runme.log $rep/impl.log
file copy -force [get_property DIRECTORY [get_runs impl_1]]/hornet_aes_top.bit $root/sistem/fpga/hornet_aes.bit

set wns [get_property SLACK [get_timing_paths -max_paths 1 -nworst 1 -setup]]
set whs [get_property SLACK [get_timing_paths -max_paths 1 -nworst 1 -hold]]
puts "### bitstream: sistem/fpga/hornet_aes.bit  WNS=$wns ns  WHS=$whs ns"
if {$wns < 0 || $whs < 0} { error "zamanlama saglanmadi" }
