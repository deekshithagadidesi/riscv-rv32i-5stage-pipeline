`timescale 1ns / 1ps
module cpu_hw_tb;
    logic clk = 0, reset;
    cpu_top #(.INIT_FILE("C:/riscv/program.hex"), .RESET_PC(32'h80000000)) dut (.clk(clk), .reset(reset));
    always #5 clk = ~clk;

    int errors = 0;
    int cycles = 0;
    task automatic check(input logic [31:0] got, input logic [31:0] expected, input string name);
        if (got === expected) $display("PASS: %s  value=%08h", name, got);
        else begin
            $display("FAIL: %s  got=%08h expected=%08h", name, got, expected);
            errors++;
        end
    endtask

    initial begin
        reset = 1; @(posedge clk); #1 reset = 0;
        while (dut.instr !== 32'h0000006F && cycles < 5000) begin @(posedge clk); cycles++; end
        repeat (2) @(posedge clk); #1;
        if (cycles >= 5000) begin $display("FAIL: program never reached its end loop"); errors++; end
        check(dut.u_rf.regs[11], 32'h0000ACA4, "x11 = CRC read back from the hardware");
        check(dut.u_rf.regs[12], 32'h00000001, "x12 = 1, checksum OK");
        $display("TB: finished after %0d cycles", cycles);
        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TESTS FAILED", errors);
        $finish;
    end
endmodule
