## nexys4ddr.xdc - Nexys 4 DDR (XC7A100T-1CSG324C), GSTL HORNET-RV32IM + yazilim AES
## Pinler GSTL Vivado/constraints/Nexys-4-DDR-Master.xdc ile ayni (tetik = JA8).

set_property -dict { PACKAGE_PIN E3  IOSTANDARD LVCMOS33 } [get_ports { M100_clk_i }]
create_clock -add -name sys_clk_pin -period 10.00 -waveform {0 5} [get_ports { M100_clk_i }]
set_property -dict { PACKAGE_PIN C12 IOSTANDARD LVCMOS33 } [get_ports { rst_ni }]

## USB-UART 115200 8N1
set_property -dict { PACKAGE_PIN C4  IOSTANDARD LVCMOS33 } [get_ports { rx_i }]
set_property -dict { PACKAGE_PIN D4  IOSTANDARD LVCMOS33 } [get_ports { tx_o }]

## Tetik -> osiloskop AUX In. GND: JA5 veya JA11
set_property -dict { PACKAGE_PIN E17 IOSTANDARD LVCMOS33 } [get_ports { trigger }];     # JA8
set_property -dict { PACKAGE_PIN C17 IOSTANDARD LVCMOS33 } [get_ports { trigger_ja1 }]; # JA1 (ayna)
set_property -dict { PACKAGE_PIN H17 IOSTANDARD LVCMOS33 } [get_ports { led0 }];        # LED0 (ayna)

set_false_path -from [get_ports { rst_ni rx_i }]
set_false_path -to   [get_ports { tx_o trigger trigger_ja1 led0 }]

set_property CFGBVS VCCO [current_design]
set_property CONFIG_VOLTAGE 3.3 [current_design]
set_property BITSTREAM.GENERAL.COMPRESS TRUE [current_design]
