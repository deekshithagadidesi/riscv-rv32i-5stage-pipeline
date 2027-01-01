`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// cpu_pipe_d_tb: Part D test - load-use stall
//   This test expects the pipe_d program in program.hex:
//       bash /mnt/c/riscv/prep2.sh pipe_d
//   The program uses a loaded value in the very next instruction 3 times
//   (each needs a 1-cycle stall) and has 3 look-alike cases that must NOT stall.
//////////////////////////////////////////////////////////////////////////////////
module cpu_pipe_d_tb;

    logic clk   = 1'b0;
    logic reset = 1'b1;

    logic [31:0] id_pc, id_instr;
    logic        id_valid;

    int errors = 0;
    int cycles = 0;
    int stalls = 0;

    cpu_pipe dut (
        .clk(clk), .reset(reset),
        .dbg_id_pc(id_pc), .dbg_id_instr(id_instr), .dbg_id_valid(id_valid)
    );

    always #5 clk = ~clk;

    task automatic check(input logic [31:0] got, input logic [31:0] expected, input string name);
        if (got === expected)
            $display("PASS: %s  value=%08h", name, got);
        else begin
            errors++;
            $display("FAIL: %s  got=%08h expected=%08h", name, got, expected);
        end
    endtask

    initial begin
        repeat (3) @(posedge clk);
        @(negedge clk);
        reset = 1'b0;

        // run until the final "j end" (0000006f) has been written back
        while (!(dut.w_valid && dut.w_instr === 32'h0000006f) && cycles < 200) begin
            @(negedge clk);
            cycles++;
            if (dut.load_use) stalls++;
        end
        repeat (2) @(negedge clk);

        if (cycles >= 200) begin
            errors++;
            $display("FAIL: the program never reached its end loop (is pipe_d loaded in program.hex?)");
        end

        check(dut.u_rf.regs[0],  32'h00000000, "x0  stays 0");
        check(dut.u_rf.regs[8],  32'h80001000, "x8  (s0) = 0x80001000");
        check(dut.u_rf.regs[5],  32'd42,       "x5  (t0) = 42");
        check(dut.u_rf.regs[6],  32'd42,       "x6  (t1) = 42, loaded");
        check(dut.u_rf.regs[7],  32'd43,       "x7  (t2) = 43, uses the load result at once (stall)");
        check(dut.u_rf.regs[28], 32'd42,       "x28 (t3) = 42, loaded");
        check(dut.u_rf.regs[29], 32'd42,       "x29 (t4) = 42, the store of a just-loaded value worked");
        check(dut.u_rf.regs[30], 32'd84,       "x30 (t5) = 84, both inputs from a load (stall)");
        check(dut.u_rf.regs[31], 32'd42,       "x31 (t6) = 42, loaded");
        check(dut.u_rf.regs[10], 32'd44,       "x10 (a0) = 44, load 2 steps ahead, no stall");
        check(dut.u_rf.regs[11], 32'd42,       "x11 (a1) = 42, loaded");
        check(dut.u_rf.regs[12], 32'h00058000, "x12 (a2) = 0x58000, lui next to a load");
        check(dut.u_rf.regs[13], 32'd84,       "x13 (a3) = 84, load 2 steps ahead");
        check(stalls, 32'd3, "exactly 3 stall cycles (not 4: lui must not stall)");

        $display("TB: finished after %0d cycles (22 expected: 16 instructions + 3 stalls + pipeline fill)", cycles);
        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TEST(S) FAILED", errors);
        $finish;
    end

endmodule
