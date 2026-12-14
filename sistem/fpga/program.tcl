# Bitstream'i karta yukler (kart USB ile takili ve acik olmali).
#   vivado -mode batch -source sistem/fpga/program.tcl
#   vivado -mode batch -source sistem/fpga/program.tcl -tclargs baska.bit
set bit [file normalize [file join [file dirname [info script]] hornet_aes.bit]]
if {[llength $argv] > 0} { set bit [file normalize [lindex $argv 0]] }

open_hw_manager
connect_hw_server
open_hw_target
set dev [lindex [get_hw_devices xc7a100t*] 0]
if {$dev eq ""} { error "xc7a100t bulunamadi: kart takili ve acik mi?" }
current_hw_device $dev
set_property PROGRAM.FILE $bit $dev
program_hw_devices $dev
puts "### yuklendi: $bit"
close_hw_target
disconnect_hw_server
close_hw_manager
