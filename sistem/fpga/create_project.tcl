catch {close_project}
set root [file normalize [file join [file dirname [info script]] .. ..]]

create_project -force hornet_aes $root/vivado -part xc7a100tcsg324-1

add_files [glob $root/sistem/rtl/hornet/*.v]
add_files $root/sistem/rtl/hornet_aes_top.v
add_files $root/sistem/firmware/aes_sca.mem
add_files -fileset constrs_1 $root/sistem/fpga/nexys4ddr.xdc
add_files -fileset sim_1 $root/test/simulasyon/tb_hornet_aes_top.sv
add_files -fileset sim_1 $root/test/simulasyon/vectors.mem

set_property top hornet_aes_top [get_filesets sources_1]
set_property top tb_hornet_aes_top [get_filesets sim_1]
set_property -name xsim.simulate.runtime -value all -objects [get_filesets sim_1]
