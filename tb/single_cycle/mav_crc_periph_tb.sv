`timescale 1ns / 1ps
module mav_crc_periph_tb;
    logic        clk = 0, reset, we;
    logic [1:0]  reg_sel;
    logic [31:0] wdata, rdata;

    mav_crc_periph dut (.clk(clk), .reset(reset), .we(we), .reg_sel(reg_sel),
                        .wdata(wdata), .rdata(rdata));
    always #5 clk = ~clk;

    int errors = 0;
    task automatic check(input logic [31:0] got, input logic [31:0] expected, input string name);
        if (got === expected) $display("PASS: %s  value=%08h", name, got);
        else begin
            $display("FAIL: %s  got=%08h expected=%08h", name, got, expected);
            errors++;
        end
    endtask

    localparam logic [8*19-1:0] BYTES = {
        8'h09, 8'h00, 8'h00, 8'h07, 8'h01, 8'h01, 8'h00, 8'h00, 8'h00,
        8'h00, 8'h00, 8'h00, 8'h00, 8'h02, 8'h03, 8'h51, 8'h04, 8'h03, 8'h32 };
    localparam logic [16*19-1:0] EXPECTED = {
        16'h9246, 16'h27a0, 16'ha52d, 16'h8efd, 16'h3d6d, 16'ha957, 16'h2693,
        16'ha634, 16'h7701, 16'h11fe, 16'h1ee0, 16'he710, 16'h1066, 16'h2532,
        16'h202f, 16'h9ad9, 16'h0df2, 16'he60b, 16'haca4 };

    // behaves like a 'sw' to the peripheral: address offset r, data d
    task automatic store(input logic [1:0] r, input logic [31:0] d);
        we = 1; reg_sel = r; wdata = d;
        @(posedge clk); #1;
        we = 0;
    endtask

    // behaves like a 'lw' from the peripheral
    task automatic load_check(input logic [1:0] r, input logic [31:0] expected, input string name);
        reg_sel = r; #1;
        check(rdata, expected, name);
    endtask

    initial begin
        reset = 1; we = 0; reg_sel = 0; wdata = 0;
        repeat (2) @(posedge clk);
        #1 reset = 0;
        load_check(2'd2, 32'h0000FFFF, "CRC register after reset");

        store(2'd0, 32'd1);                          // sw 1, 0x0 : start a packet
        for (int i = 0; i < 19; i++) begin
            store(2'd1, {24'h000000, BYTES[8*(18-i) +: 8]});   // sw byte, 0x4
            load_check(2'd2, {16'h0000, EXPECTED[16*(18-i) +: 16]}, $sformatf("lw crc after byte %0d", i+1));
        end

        store(2'd0, 32'd0);                          // bit 0 low: must do nothing
        load_check(2'd2, 32'h0000ACA4, "writing 0 to control does nothing");

        store(2'd0, 32'd1);                          // start again
        load_check(2'd2, 32'h0000FFFF, "control write of 1 restarts the CRC");

        load_check(2'd0, 32'h0, "reading offset 0x0 gives 0");
        load_check(2'd1, 32'h0, "reading offset 0x4 gives 0");

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TESTS FAILED", errors);
        $finish;
    end
endmodule
