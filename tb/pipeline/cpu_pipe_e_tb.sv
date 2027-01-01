`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// cpu_pipe_e_tb: Part E test - branch and jump flush
//   This test expects the pipe_e program in program.hex:
//       bash /mnt/c/riscv/prep2.sh pipe_e
//   The program has taken and not-taken branches, a loop, jal, ret (jalr) and a
//   branch that waits for a load. After every taken jump there are "wrong path"
//   instructions (some are stores) that must never have any effect.
//////////////////////////////////////////////////////////////////////////////////
module cpu_pipe_e_tb;

    logic clk   = 1'b0;
    logic reset = 1'b1;

    logic [31:0] id_pc, id_instr;
    logic        id_valid;

    int errors = 0;
    int cycles = 0;
    int stalls = 0;
    int redirects = 0;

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
            if (dut.ex_redirect && dut.ex_pc !== 32'h0000006c) redirects++;   // 0x6c = the final j end
        end
        repeat (2) @(negedge clk);

        if (cycles >= 200) begin
            errors++;
            $display("FAIL: the program never reached its end loop (is pipe_e loaded in program.hex?)");
        end

        check(dut.u_rf.regs[0],  32'h00000000, "x0  stays 0");
        check(dut.u_rf.regs[6],  32'd6,        "x6  (t1) = 6, loop summed 3+2+1 (bne taken twice, then fell through)");
        check(dut.u_rf.regs[5],  32'd0,        "x5  (t0) = 0, loop counter reached 0");
        check(dut.u_rf.regs[10], 32'd0,        "x10 (a0) = 0, wrong-path li after beq never ran");
        check(dut.u_rf.regs[11], 32'd7,        "x11 (a1) = 7, first instruction after the taken beq");
        check(dut.u_rf.regs[1],  32'h00000034, "x1  (ra) = 0x34, jal saved the return address");
        check(dut.u_rf.regs[12], 32'd17,       "x12 (a2) = 17, the function body ran");
        check(dut.u_rf.regs[13], 32'd18,       "x13 (a3) = 18, ret came back to the right place");
        check(dut.u_rf.regs[14], 32'd0,        "x14 (a4) = 0, wrong-path instruction after ret never ran");
        check(dut.u_rf.regs[7],  32'd5,        "x7  (t2) = 5");
        check(dut.u_rf.regs[28], 32'd5,        "x28 (t3) = 5, loaded");
        check(dut.u_rf.regs[15], 32'd0,        "x15 (a5) = 0, beq on a just-loaded value was taken");
        check(dut.u_rf.regs[16], 32'd1,        "x16 (a6) = 1, reached the branch target");
        check(dut.u_rf.regs[17], 32'd8,        "x17 (a7) = 8, a not-taken branch did not flush anything");
        check(dut.u_rf.regs[29], 32'd0,        "x29 (t4) = 0, the wrong-path store never wrote memory");
        check(stalls,    32'd1,        "exactly 1 stall cycle (the load before the beq)");
        check(redirects, 32'd7,        "exactly 7 taken branches/jumps before the end loop");

        $display("TB: finished after %0d cycles (about 48 expected: 30 instructions + 1 stall + 7 jumps x 2 + pipeline fill)", cycles);
        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TEST(S) FAILED", errors);
        $finish;
    end

endmodule
