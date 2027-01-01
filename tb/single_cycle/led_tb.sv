`timescale 1ns / 1ps
module led_tb;
    logic clk = 0, reset;
    logic [15:0] led;
    cpu_top #(.INIT_FILE("C:/riscv/program.hex"), .RESET_PC(32'h80000000)) dut
        (.clk(clk), .reset(reset), .led(led), .dbg_pc(), .dbg_wb());
    always #5 clk = ~clk;

    int errors = 0, cycles = 0, changes = 0;
    logic [15:0] prev = 16'h0000;
    logic [15:0] seen [0:7];

    task automatic check(input logic [31:0] got, input logic [31:0] expected, input string name);
        if (got === expected) $display("PASS: %s  value=%08h", name, got);
        else begin
            $display("FAIL: %s  got=%08h expected=%08h", name, got, expected);
            errors++;
        end
    endtask

    // record every change of the LED output
    always @(posedge clk) if (!reset && led !== prev) begin
        if (changes < 8) seen[changes] = led;
        changes++;
        prev = led;
        $display("LED changed to %04h at cycle %0d", led, cycles);
    end

    initial begin
        reset = 1; @(posedge clk); #1 reset = 0;
        while (dut.instr !== 32'h0000006F && cycles < 5000) begin @(posedge clk); cycles++; end
        repeat (2) @(posedge clk); #1;
        if (cycles >= 5000) begin $display("FAIL: program never reached its end loop"); errors++; end
        check(changes, 3, "LED changed exactly 3 times");
        check(seen[0], 32'h1, "first LED value");
        check(seen[1], 32'h2, "second LED value");
        check(seen[2], 32'hA5, "third LED value");
        check(led, 32'hA5, "LEDs at the end");
        check(dut.u_rf.regs[6], 32'hA5, "x6 = value read back from the LED register");
        check(dut.u_rf.regs[7], 32'hA6, "x7 = x6 + 1");
        $display("TB: finished after %0d cycles", cycles);
        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TESTS FAILED", errors);
        $finish;
    end
endmodule
