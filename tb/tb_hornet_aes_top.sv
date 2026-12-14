`timescale 1ns / 1ps
// tb_hornet_aes_top.sv - GSTL HORNET-RV32IM + yazilim AES, kart tepe modulu testi
//   Gercek 115200 baud, 100 MHz kart saati. PC'nin yaptigini yapar:
//   B1 acilis 'R'   B2 'v'->'H'   B3 'k'->'K'   B4/B5 FIPS-197 ve SP800-38A vektorleri
//   B6 gecersiz komut -> 'E'
//   V* test/vectors.mem icindeki vektorler (her satir: anahtar pt ct), test/gen_vectors.py uretir.
//      Ilk vektorun acik metni 0x2d ile biter; hemen arkasindan 'p' gelir. Orijinal
//      loader_wb bu diziyi reset sanirdi, burada sifreleme surmeli.
//   Her sifrelemede: tam 1 tetik darbesi, tetik sirasinda UART hatti bosta, JA1 = JA8.
// Son satir: SIM_RESULT: PASS / FAIL
module tb_hornet_aes_top;

    localparam integer BIT_NS = 8680;        // PC tarafi: gercek 115200 baud
    localparam integer NVEC   = 10;

    reg  clk = 1'b0, resetn = 1'b0, pc_tx = 1'b1;
    wire pc_rx, trig, trig1, led0;

    always #5 clk = ~clk;

    hornet_aes_top dut (
        .M100_clk_i(clk), .rst_ni(resetn), .rx_i(pc_tx), .tx_o(pc_rx),
        .trigger(trig), .trigger_ja1(trig1), .led0(led0));

    integer errors = 0, pulses = 0, n_enc = 0, i;
    realtime t_rise = 0, width = 0, wmin = 1e12, wmax = 0;
    reg [7:0]   b;
    reg [127:0] got;
    reg [383:0] vec [0:NVEC-1];

    always @(posedge trig) begin
        t_rise = $realtime; pulses = pulses + 1;
        if (pc_rx !== 1'b1 || pc_tx !== 1'b1) begin
            $display("  [HATA] tetik basinda UART hatti bos degil"); errors = errors + 1; end
    end
    always @(negedge trig) if (t_rise > 0) begin
        width = $realtime - t_rise;
        if (width < wmin) wmin = width;
        if (width > wmax) wmax = width;
    end
    always @(pc_rx or pc_tx) if (trig === 1'b1) begin
        $display("  [HATA] tetik penceresinde UART hareketi"); errors = errors + 1; end
    always @(trig1 or trig) #1 if (trig1 !== trig) begin
        $display("  [HATA] JA1 != JA8"); errors = errors + 1; end

    task send_byte(input [7:0] d);
        integer j;
        begin
            pc_tx = 1'b0; #(BIT_NS);
            for (j = 0; j < 8; j = j + 1) begin pc_tx = d[j]; #(BIT_NS); end
            pc_tx = 1'b1; #(BIT_NS);
        end
    endtask

    task recv_byte(output [7:0] d);
        integer j;
        begin
            @(negedge pc_rx);
            #(BIT_NS + BIT_NS/2);
            for (j = 0; j < 8; j = j + 1) begin d[j] = pc_rx; #(BIT_NS); end
            if (pc_rx !== 1'b1) begin $display("  [HATA] stop biti"); errors = errors + 1; end
        end
    endtask

    task send_block(input [127:0] blk);
        integer j;
        for (j = 15; j >= 0; j = j - 1) send_byte(blk[8*j +: 8]);
    endtask

    task cmd(input [7:0] c, input [7:0] exp);
        begin
            fork send_byte(c); recv_byte(b); join
            check(c, exp);
        end
    endtask

    task check(input [7:0] c, input [7:0] exp);
        if (b !== exp) begin $display("  [HATA] '%c' -> %02h, beklenen %02h", c, b, exp); errors = errors + 1; end
        else $display("  OK  '%c' -> '%c'", c, b);
    endtask

    task set_key(input [127:0] k);
        begin
            fork begin send_byte("k"); send_block(k); end recv_byte(b); join
            check("k", "K");
        end
    endtask

    task enc(input [127:0] pt, input [127:0] exp);
        integer p0, j;
        reg [7:0] bb;
        begin
            p0 = pulses;
            fork
                begin send_byte("p"); send_block(pt); end
                for (j = 15; j >= 0; j = j - 1) begin recv_byte(bb); got[8*j +: 8] = bb; end
            join
            n_enc = n_enc + 1;
            if (got !== exp) begin $display("  [HATA] pt=%032h ct=%032h beklenen=%032h", pt, got, exp); errors = errors + 1; end
            else $display("  OK  pt=%032h ct=%032h tetik=%0.1f us", pt, got, width/1000.0);
            if (pulses != p0 + 1) begin $display("  [HATA] tetik darbesi sayisi %0d", pulses - p0); errors = errors + 1; end
        end
    endtask

    initial begin
        #200_000_000;
        $display("HATA: zaman asimi"); $display("SIM_RESULT: FAIL"); $finish;
    end

    initial begin
        $readmemh("vectors.mem", vec);
        $display("==============================================================");
        $display(" GSTL HORNET-RV32IM + yazilim AES-128, Nexys 4 DDR tepe modulu");
        $display("==============================================================");
        #1000 resetn = 1'b1;
        recv_byte(b);
        if (b !== "R") begin $display("  [HATA] acilis: %02h", b); errors = errors + 1; end
        else $display("  OK  acilis self-test 'R'");
        cmd("v", "H");
        set_key(128'h000102030405060708090a0b0c0d0e0f);
        enc(128'h00112233445566778899aabbccddeeff, 128'h69c4e0d86a7b0430d8cdb78070b4c55a);
        set_key(128'h2b7e151628aed2a6abf7158809cf4f3c);
        enc(128'hf69f2445df4f9b17ad2b417be66c3710, 128'h7b0c785e27e8ad3f8223207104725dd4);
        cmd("z", "E");
        for (i = 0; i < NVEC; i = i + 1) begin
            if (i == 0 || vec[i][383:256] !== vec[i-1][383:256]) set_key(vec[i][383:256]);
            enc(vec[i][255:128], vec[i][127:0]);
        end
        cmd("v", "H");
        $display("--------------------------------------------------------------");
        $display(" %0d sifreleme, %0d tetik, tetik genisligi %0.1f - %0.1f us", n_enc, pulses, wmin/1000.0, wmax/1000.0);
        if (errors == 0) begin $display(" TUM TESTLER BASARILI"); $display("SIM_RESULT: PASS"); end
        else begin $display(" %0d HATA", errors); $display("SIM_RESULT: FAIL"); end
        $finish;
    end
endmodule
