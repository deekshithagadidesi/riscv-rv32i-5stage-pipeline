`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// cpu_pipe_b6_tb: Part B6 test - the whole skeleton runs a real program
//   This test expects the pipe_b6 program in program.hex:
//       bash /mnt/c/riscv/prep2.sh pipe_b6
//   The program has 2 nops between dependent instructions, so no forwarding,
//   stall or flush is needed yet. It uses add, sub, sw and lw.
//////////////////////////////////////////////////////////////////////////////////
module cpu_pipe_b6_tb;

    logic clk   = 1'b0;
    logic reset = 1'b1;

    logic [31:0] id_pc, id_instr;
    logic        id_valid;

    int errors = 0;
    int cycles = 0;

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
        end
        repeat (2) @(negedge clk);

        if (cycles >= 200) begin
            errors++;
            $display("FAIL: the program never reached its end loop (is pipe_b6 loaded in program.hex?)");
        end

        check(dut.u_rf.regs[0],  32'h00000000, "x0  stays 0");
        check(dut.u_rf.regs[8],  32'h80001000, "x8  (s0) = 0x80001000, from lui");
        check(dut.u_rf.regs[5],  32'd7,        "x5  (t0) = 7, from li");
        check(dut.u_rf.regs[6],  32'd5,        "x6  (t1) = 5, from li");
        check(dut.u_rf.regs[7],  32'd12,       "x7  (t2) = 12, from add");
        check(dut.u_rf.regs[28], 32'd2,        "x28 (t3) = 2, from sub");
        check(dut.u_rf.regs[29], 32'd12,       "x29 (t4) = 12, loaded back by lw");
        check(dut.u_rf.regs[30], 32'd2,        "x30 (t5) = 2, loaded back by lw");
        check(dut.u_rf.regs[31], 32'd14,       "x31 (t6) = 14, from add of two loaded values");

        $display("TB: finished after %0d cycles", cycles);
        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TEST(S) FAILED", errors);
        $finish;
    end

endmodule
