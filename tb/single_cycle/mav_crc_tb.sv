`timescale 1ns / 1ps
module mav_crc_tb;
    logic        clk = 0, reset, init, valid;
    logic [7:0]  data;
    logic [15:0] crc;

    mav_crc dut (.clk(clk), .reset(reset), .init(init), .valid(valid), .data(data), .crc(crc));
    always #5 clk = ~clk;

    int errors = 0;
    task automatic check(input logic [15:0] got, input logic [15:0] expected, input string name);
        if (got === expected) $display("PASS: %s  crc=%04h", name, got);
        else begin
            $display("FAIL: %s  got=%04h expected=%04h", name, got, expected);
            errors++;
        end
    endtask

    // the 18 bytes the checksum covers, then the hidden byte 0x32 (= 50)
    localparam logic [8*19-1:0] BYTES = {
        8'h09, 8'h00, 8'h00, 8'h07, 8'h01, 8'h01, 8'h00, 8'h00, 8'h00,
        8'h00, 8'h00, 8'h00, 8'h00, 8'h02, 8'h03, 8'h51, 8'h04, 8'h03, 8'h32 };
    // CRC expected after each byte (from crc_trace.py)
    localparam logic [16*19-1:0] EXPECTED = {
        16'h9246, 16'h27a0, 16'ha52d, 16'h8efd, 16'h3d6d, 16'ha957, 16'h2693,
        16'ha634, 16'h7701, 16'h11fe, 16'h1ee0, 16'he710, 16'h1066, 16'h2532,
        16'h202f, 16'h9ad9, 16'h0df2, 16'he60b, 16'haca4 };

    task automatic send_byte(input logic [7:0] b);
        data = b; valid = 1;
        @(posedge clk); #1;
        valid = 0;
    endtask

    initial begin
        reset = 1; init = 0; valid = 0; data = 8'h00;
        repeat (2) @(posedge clk);
        #1 reset = 0;
        check(crc, 16'hFFFF, "after reset");

        // Test 1: the MAVLink heartbeat packet, byte by byte
        for (int i = 0; i < 19; i++) begin
            send_byte(BYTES[8*(18-i) +: 8]);
            check(crc, EXPECTED[16*(18-i) +: 16], $sformatf("heartbeat byte %0d", i+1));
        end
        check(crc, 16'haca4, "heartbeat final checksum");

        // Test 2: init restarts the CRC, then the standard test string "123456789"
        init = 1; @(posedge clk); #1 init = 0;
        check(crc, 16'hFFFF, "after init");
        send_byte("1"); send_byte("2"); send_byte("3"); send_byte("4"); send_byte("5");
        send_byte("6"); send_byte("7"); send_byte("8"); send_byte("9");
        check(crc, 16'h6F91, "standard test string 123456789");

        // Test 3: with valid low, the CRC must not change
        data = 8'hAA; valid = 0;
        repeat (3) @(posedge clk);
        #1 check(crc, 16'h6F91, "holds value when valid is low");

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TESTS FAILED", errors);
        $finish;
    end
endmodule
