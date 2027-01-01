`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// cpu_pipe_c_tb: Part C test - forwarding
//   This test expects the pipe_c program in program.hex:
//       bash /mnt/c/riscv/prep2.sh pipe_c
//   The program has NO nops between dependent instructions, so without
//   forwarding the results are wrong. With forwarding they must all be right.
//////////////////////////////////////////////////////////////////////////////////
module cpu_pipe_c_tb;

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
            $display("FAIL: the program never reached its end loop (is pipe_c loaded in program.hex?)");
        end

        check(dut.u_rf.regs[0],  32'h00000000, "x0  stays 0");
        check(dut.u_rf.regs[5],  32'd5,        "x5  (t0) = 5");
        check(dut.u_rf.regs[6],  32'd3,        "x6  (t1) = 3");
        check(dut.u_rf.regs[7],  32'd8,        "x7  (t2) = 8,  t0+t1, inputs 2 and 1 steps old");
        check(dut.u_rf.regs[28], 32'd16,       "x28 (t3) = 16, t2+t2, both inputs 1 step old");
        check(dut.u_rf.regs[29], 32'd11,       "x29 (t4) = 11, t3-t0, 1 and 4 steps old");
        check(dut.u_rf.regs[30], 32'd19,       "x30 (t5) = 19, t4+t2, 1 and 3 steps old");
        check(dut.u_rf.regs[31], 32'd20,       "x31 (t6) = 20, t5+1");
        check(dut.u_rf.regs[10], 32'd20,       "x10 (a0) = 20, x0 still reads as 0");
        check(dut.u_rf.regs[8],  32'h80001000, "x8  (s0) = 0x80001000");
        check(dut.u_rf.regs[11], 32'd25,       "x11 (a1) = 25");
        check(dut.u_rf.regs[12], 32'd25,       "x12 (a2) = 25, stored with forwarded data, loaded back");
        check(dut.u_rf.regs[13], 32'd50,       "x13 (a3) = 50, loaded value forwarded from MEM/WB");

        $display("TB: finished after %0d cycles", cycles);
        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TEST(S) FAILED", errors);
        $finish;
    end

endmodule
