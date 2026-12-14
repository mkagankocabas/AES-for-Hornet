`timescale 1ns/1ps
// hornet_aes_top.v - Nexys 4 DDR: GSTL HORNET-RV32IM + gomulu yazilim AES-128
//
// GSTL-ITU/HORNET-RV32IM Vivado/src/fpga_top.v dosyasindan turetildi. Farklar:
//   1. loader_wb (UART bootloader) YOK. Sebep: loader, UART'ta art arda '-' (0x2d) ve
//      'p' (0x70) gorunce islemciyi resetler. Rastgele acik metnin son bayti 0x2d olup
//      ardindan yeni 'p' komutu gelirse (yaklasik 256 izde 1) toplama ortasinda reset olur.
//      Program zaten bitstream'e gomulu oldugu icin loader'a gerek yok.
//   2. Clocking Wizard IP yerine ayni isi yapan MMCME2_BASE (100 MHz -> 10 MHz).
//   3. UART RX girisine 2 kademeli senkronizor, tamamen senkron reset.
//   4. Bellek 64 KB, MEM_INIT ile baslatilir.
// Adres haritasi, cekirdek ve cevre birimleri orijinaliyle aynidir.
//
// 0x1000_0000  bellek (komut + veri)     0x2000_8000  mtime / mtimecmp
// 0x2000_8010  UART (115200 8N1)         0x2000_8020  GPIO bit 0 = tetik
module hornet_aes_top #(
    parameter MEM_INIT     = "aes_sca.mem",
    parameter SYS_CLK_FREQ = 10000000,
    parameter BAUD         = 115200
) (
    input  wire M100_clk_i,
    input  wire rst_ni,       // CPU_RESET dugmesi, aktif dusuk
    input  wire rx_i,
    output wire tx_o,
    output wire trigger,      // PMOD JA8 (GSTL pini)
    output wire trigger_ja1,  // ayni sinyal, PMOD JA1
    output wire led0          // ayni sinyal, gozle kontrol
);

// ---------------------------------------------------------------- saat 10 MHz
wire clk_fb, clk_mmcm, clk_i, locked;
MMCME2_BASE #(
    .CLKIN1_PERIOD(10.0), .CLKFBOUT_MULT_F(10.0), .DIVCLK_DIVIDE(1),
    .CLKOUT0_DIVIDE_F(100.0)                       // VCO 1000 MHz / 100 = 10 MHz
) u_mmcm (
    .CLKIN1(M100_clk_i), .CLKFBIN(clk_fb), .CLKFBOUT(clk_fb),
    .CLKOUT0(clk_mmcm), .LOCKED(locked), .PWRDWN(1'b0), .RST(1'b0),
    .CLKFBOUTB(), .CLKOUT0B(), .CLKOUT1(), .CLKOUT1B(), .CLKOUT2(), .CLKOUT2B(),
    .CLKOUT3(), .CLKOUT3B(), .CLKOUT4(), .CLKOUT5(), .CLKOUT6());
BUFG u_bufg (.I(clk_mmcm), .O(clk_i));

// ---------------------------------------------------------------- reset ve RX senkronizasyonu
wire arst_n = rst_ni & locked;
(* ASYNC_REG = "TRUE" *) reg [2:0] rst_sr = 3'b000;
// Tamamen senkron: dugmeye basilinca BRAM adresi saat ortasinda degisip icerigi bozmasin (DRC REQP-1839)
always @(posedge clk_i) rst_sr <= {rst_sr[1:0], arst_n};
wire reset = rst_sr[2];

(* ASYNC_REG = "TRUE" *) reg [1:0] rx_sr = 2'b11;
always @(posedge clk_i) rx_sr <= {rx_sr[0], rx_i};

// ---------------------------------------------------------------- Wishbone
localparam NS = 5;      // 0: komut, 1: veri bellegi, 2: mtime, 3: uart, 4: gpio

wire        d_cyc, d_stb, d_we;
wire [31:0] d_adr, d_dat;
wire [3:0]  d_sel;
wire        i_cyc, i_stb, i_we;
wire [31:0] i_adr, i_dat;
wire [3:0]  i_sel;

wire [NS-1:0] s_stb, s_ack, s_err, s_stall;
wire [31:0]   s_rdat [0:NS-1];

assign s_stb[0] = i_stb;
assign s_stb[1] = d_stb & (d_adr >= 32'h1000_0000) & (d_adr <= 32'h1F00_0000);
assign s_stb[2] = d_stb & (d_adr >= 32'h2000_8000) & (d_adr <= 32'h2000_800F);
assign s_stb[3] = d_stb & (d_adr >= 32'h2000_8010) & (d_adr <= 32'h2000_8013);
assign s_stb[4] = d_stb & (d_adr >= 32'h2000_8020) & (d_adr <= 32'h2000_8023);
assign s_rdat[4] = 32'b0;

reg [NS-1:0] r_stb;
always @(posedge clk_i or negedge reset)
    if (!reset) r_stb <= 0;
    else        r_stb <= s_stb;

reg [31:0] d_rdat;
always @(*)
    case (1'b1)
        r_stb[1]: d_rdat = s_rdat[1];
        r_stb[2]: d_rdat = s_rdat[2];
        r_stb[3]: d_rdat = s_rdat[3];
        default:  d_rdat = 32'b0;
    endcase
wire d_ack   = |(r_stb[NS-1:1] & s_ack[NS-1:1]);
wire d_stall = |(r_stb[NS-1:1] & s_stall[NS-1:1]);
wire d_err   = |(r_stb[NS-1:1] & s_err[NS-1:1]);

wire mtip, rx_irq;

core_wb #(.reset_vector(32'h1000_0000)) core0 (
    .rst_ni(reset), .clk_i(clk_i),
    .data_wb_cyc_o(d_cyc), .data_wb_stb_o(d_stb), .data_wb_we_o(d_we),
    .data_wb_adr_o(d_adr), .data_wb_dat_o(d_dat), .data_wb_sel_o(d_sel),
    .data_wb_stall_i(d_stall), .data_wb_ack_i(d_ack), .data_wb_dat_i(d_rdat),
    .data_wb_err_i(d_err), .data_wb_rst_ni(reset), .data_wb_clk_i(clk_i),
    .inst_wb_cyc_o(i_cyc), .inst_wb_stb_o(i_stb), .inst_wb_we_o(i_we),
    .inst_wb_adr_o(i_adr), .inst_wb_dat_o(i_dat), .inst_wb_sel_o(i_sel),
    .inst_wb_dat_i(s_rdat[0]), .inst_wb_err_i(s_err[0]),
    .meip_i(1'b0), .mtip_i(mtip), .msip_i(1'b0),
    .fast_irq_i({15'b0, rx_irq}), .irq_ack_o(),
    .tr_mem_data(), .tr_mem_addr(), .tr_reg_data(), .tr_pc(), .tr_instr(),
    .tr_reg_addr(), .tr_mem_len(), .tr_valid(), .tr_load(), .tr_store());

memory_2rw_wb #(.ADDR_WIDTH(14), .MEM_INIT(MEM_INIT)) memory (
    .port0_wb_cyc_i(i_cyc), .port0_wb_stb_i(s_stb[0]), .port0_wb_we_i(i_we),
    .port0_wb_adr_i(i_adr), .port0_wb_dat_i(i_dat), .port0_wb_sel_i(i_sel),
    .port0_wb_stall_o(s_stall[0]), .port0_wb_ack_o(s_ack[0]), .port0_wb_dat_o(s_rdat[0]),
    .port0_wb_err_o(s_err[0]), .port0_wb_rst_ni(reset), .port0_wb_clk_i(clk_i),
    .port1_wb_cyc_i(d_cyc), .port1_wb_stb_i(s_stb[1]), .port1_wb_we_i(d_we),
    .port1_wb_adr_i(d_adr), .port1_wb_dat_i(d_dat), .port1_wb_sel_i(d_sel),
    .port1_wb_stall_o(s_stall[1]), .port1_wb_ack_o(s_ack[1]), .port1_wb_dat_o(s_rdat[1]),
    .port1_wb_err_o(s_err[1]), .port1_wb_rst_ni(reset), .port1_wb_clk_i(clk_i));

mtime_registers_wb #(.mtime_adr(32'h2000_8000), .mtimecmp_adr(32'h2000_8008)) mtime_regs (
    .wb_cyc_i(d_cyc), .wb_stb_i(s_stb[2]), .wb_we_i(d_we), .wb_adr_i(d_adr),
    .wb_dat_i(d_dat), .wb_sel_i(d_sel), .wb_stall_o(s_stall[2]), .wb_ack_o(s_ack[2]),
    .wb_dat_o(s_rdat[2]), .wb_err_o(s_err[2]), .wb_rst_ni(reset), .wb_clk_i(clk_i),
    .mtip_o(mtip));

uart_wb #(.SYS_CLK_FREQ(SYS_CLK_FREQ), .BAUD(BAUD)) uart0 (
    .wb_cyc_i(d_cyc), .wb_stb_i(s_stb[3]), .wb_we_i(d_we), .wb_adr_i(d_adr),
    .wb_dat_i(d_dat), .wb_sel_i(d_sel), .wb_stall_o(s_stall[3]), .wb_ack_o(s_ack[3]),
    .wb_dat_o(s_rdat[3]), .wb_err_o(s_err[3]), .wb_rst_ni(reset), .wb_clk_i(clk_i),
    .rx_i(rx_sr[1]), .tx_o(tx_o), .rx_byte_o(), .rx_irq_o(rx_irq));

gpio_wb gpio (
    .wb_cyc_i(d_cyc), .wb_stb_i(s_stb[4]), .wb_we_i(d_we), .wb_adr_i(d_adr),
    .wb_dat_i(d_dat), .wb_sel_i(d_sel), .wb_stall_o(s_stall[4]), .wb_ack_o(s_ack[4]),
    .wb_dat_o(), .wb_err_o(s_err[4]), .wb_rst_ni(reset), .wb_clk_i(clk_i),
    .trigger_o(trigger));

assign trigger_ja1 = trigger;
assign led0        = trigger;

endmodule
