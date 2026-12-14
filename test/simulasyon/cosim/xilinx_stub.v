// Sadece Verilator icin: MMCM ve BUFG yerine basit modeller.
`timescale 1ns/1ps
// Harness saati dogrudan 10 MHz kabul eder, CLKOUT0 = CLKIN1.
module MMCME2_BASE #(
    parameter real CLKIN1_PERIOD   = 10.0,
    parameter real CLKFBOUT_MULT_F = 10.0,
    parameter integer DIVCLK_DIVIDE = 1,
    parameter real CLKOUT0_DIVIDE_F = 100.0
) (
    input  CLKIN1, CLKFBIN, PWRDWN, RST,
    output CLKFBOUT, CLKFBOUTB, CLKOUT0, CLKOUT0B, CLKOUT1, CLKOUT1B,
    output CLKOUT2, CLKOUT2B, CLKOUT3, CLKOUT3B, CLKOUT4, CLKOUT5, CLKOUT6,
    output LOCKED
);
    reg [3:0] cnt = 4'd0;
    always @(posedge CLKIN1) if (cnt != 4'hF) cnt <= cnt + 4'd1;
    assign LOCKED   = (cnt == 4'hF);
    assign CLKOUT0  = CLKIN1;
    assign CLKFBOUT = 1'b0;
    assign {CLKFBOUTB, CLKOUT0B, CLKOUT1, CLKOUT1B, CLKOUT2, CLKOUT2B,
            CLKOUT3, CLKOUT3B, CLKOUT4, CLKOUT5, CLKOUT6} = 11'b0;
endmodule

module BUFG (input I, output O);
    assign O = I;
endmodule
