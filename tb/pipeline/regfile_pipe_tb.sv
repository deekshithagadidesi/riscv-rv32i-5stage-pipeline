`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// regfile_pipe_tb: tests the pipeline register file on its own
//////////////////////////////////////////////////////////////////////////////////
module regfile_pipe_tb;

    logic        clk = 1'b0;
    logic        we  = 1'b0;
    logic [4:0]  rs1 = 5'd0, rs2 = 5'd0, rd = 5'd0;
    logic [31:0] wd  = 32'h0;
    logic [31:0] rd1, rd2;
    int          errors = 0;

    regfile_pipe dut (
        .clk(clk), .we(we),
        .rs1(rs1), .rs2(rs2), .rd(rd), .wd(wd),
        .rd1(rd1), .rd2(rd2)
    );

    always #5 clk = ~clk;

    task automatic check(input string name, input logic [31:0] got, input logic [31:0] expected);
        if (got === expected)
            $display("PASS: %s  value=%08h", name, got);
        else begin
            errors++;
            $display("FAIL: %s  got=%08h expected=%08h", name, got, expected);
        end
    endtask

    initial begin
        @(negedge clk);

        rs1 = 5'd5;
        #1 check("x5 starts at 0", rd1, 32'h0);

        // write x5 and read x5 in the same cycle: the bypass must give the new value
        we = 1'b1; rd = 5'd5; wd = 32'h00001234;
        #1 check("same-cycle read sees the value being written (bypass)", rd1, 32'h00001234);

        // the write happens at the next clock edge
        @(negedge clk);
        we = 1'b0; wd = 32'h0;
        #1 check("x5 keeps its value after the write", rd1, 32'h00001234);

        // x0 can never change
        rs1 = 5'd0;
        we = 1'b1; rd = 5'd0; wd = 32'h0000FFFF;
        #1 check("x0 reads 0 while a write to x0 is happening", rd1, 32'h0);
        @(negedge clk);
        we = 1'b0;
        #1 check("x0 is still 0 after the write attempt", rd1, 32'h0);

        // two read ports at once
        we = 1'b1; rd = 5'd6; wd = 32'h0000ABCD;
        @(negedge clk);
        we = 1'b0;
        rs1 = 5'd5; rs2 = 5'd6;
        #1 check("read port 1 gives x5", rd1, 32'h00001234);
        check("read port 2 gives x6", rd2, 32'h0000ABCD);

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TEST(S) FAILED", errors);
        $finish;
    end

endmodule
