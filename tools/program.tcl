# program.tcl - bitstream/hornet_aes.bit -> Nexys 4 DDR (USB-JTAG)
set root [file normalize [file join [file dirname [info script]] ..]]
open_hw_manager
connect_hw_server
open_hw_target
set dev [lindex [get_hw_devices xc7a100t*] 0]
if {$dev eq ""} { error "xc7a100t bulunamadi: kart takili ve acik mi?" }
set_property PROGRAM.FILE $root/bitstream/hornet_aes.bit $dev
program_hw_devices $dev
puts "### YUKLENDI: $dev"
close_hw_manager
