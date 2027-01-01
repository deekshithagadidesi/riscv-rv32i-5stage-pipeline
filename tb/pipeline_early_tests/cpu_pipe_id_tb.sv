`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// cpu_pipe_id_tb: Part B2 test - checks the decode stage and the ID/EX register
//   This test expects the SUM program in program.hex (run prep2.sh sum first).
//   It looks at the first 7 instructions as they arrive in the ID/EX register.
//////////////////////////////////////////////////////////////////////////////////
module cpu_pipe_id_tb;

    logic clk   = 1'b0;
    logic reset = 1'b1;

    logic [31:0] id_pc, id_instr;
    logic        id_valid;

    int errors = 0;
    int n      = 0;     // how many real instructions have reached ID/EX so far

    cpu_pipe dut (
        .clk(clk), .reset(reset),
        .dbg_id_pc(id_pc), .dbg_id_instr(id_instr), .dbg_id_valid(id_valid)
    );

    always #5 clk = ~clk;

    task automatic verdict(input int idx, input string what, input logic ok);
        if (ok)
            $display("PASS: instruction %0d (%s)", idx, what);
        else begin
            errors++;
            $display("FAIL: instruction %0d (%s)  instr=%08h rd=%0d rs1=%0d rs2=%0d imm=%08h",
                     idx, what, dut.ex_instr, dut.ex_rd, dut.ex_rs1, dut.ex_rs2, dut.ex_imm);
            if (idx == 0)
                $display("      (this test needs the sum program: run  bash /mnt/c/riscv/prep2.sh sum  first)");
        end
    endtask

    initial begin
        // ----- during reset, ID/EX must hold a harmless bubble -----
        repeat (3) @(posedge clk);
        @(negedge clk);
        if (dut.ex_valid === 1'b0 && dut.ex_reg_write === 1'b0 &&
            dut.ex_mem_write === 1'b0 && dut.ex_branch === 1'b0)
            $display("PASS: ID/EX holds a harmless bubble during reset");
        else begin
            errors++;
            $display("FAIL: ID/EX should hold a bubble during reset");
        end

        // ----- release reset and follow the first instructions -----
        reset = 1'b0;
        repeat (12) begin
            @(negedge clk);
            if (dut.ex_valid) begin
                case (n)
                    0: verdict(n, "addi x1,x0,0",
                        dut.ex_instr === 32'h00000093 && dut.ex_rd === 5'd1 && dut.ex_rs1 === 5'd0 &&
                        dut.ex_imm === 32'd0 && dut.ex_reg_write === 1'b1 && dut.ex_alu_src_b === 1'b1 &&
                        dut.ex_rs1_data === 32'd0 && !dut.ex_branch && !dut.ex_jal && !dut.ex_mem_write);
                    1: verdict(n, "addi x2,x0,1",
                        dut.ex_instr === 32'h00100113 && dut.ex_rd === 5'd2 && dut.ex_rs1 === 5'd0 &&
                        dut.ex_imm === 32'd1 && dut.ex_reg_write === 1'b1 && dut.ex_alu_src_b === 1'b1);
                    2: verdict(n, "addi x3,x0,101",
                        dut.ex_instr === 32'h06500193 && dut.ex_rd === 5'd3 && dut.ex_rs1 === 5'd0 &&
                        dut.ex_imm === 32'd101 && dut.ex_reg_write === 1'b1 && dut.ex_alu_src_b === 1'b1);
                    3: verdict(n, "add x1,x1,x2",
                        dut.ex_instr === 32'h002080b3 && dut.ex_rd === 5'd1 && dut.ex_rs1 === 5'd1 &&
                        dut.ex_rs2 === 5'd2 && dut.ex_reg_write === 1'b1 && dut.ex_alu_src_b === 1'b0 &&
                        !dut.ex_mem_read && !dut.ex_mem_write && !dut.ex_branch);
                    4: verdict(n, "addi x2,x2,1",
                        dut.ex_instr === 32'h00110113 && dut.ex_rd === 5'd2 && dut.ex_rs1 === 5'd2 &&
                        dut.ex_imm === 32'd1 && dut.ex_reg_write === 1'b1);
                    5: verdict(n, "bne x2,x3,-8",
                        dut.ex_instr === 32'hfe311ce3 && dut.ex_rs1 === 5'd2 && dut.ex_rs2 === 5'd3 &&
                        dut.ex_funct3 === 3'b001 && dut.ex_imm === 32'hfffffff8 &&
                        dut.ex_branch === 1'b1 && dut.ex_reg_write === 1'b0);
                    6: verdict(n, "jal x0,0",
                        dut.ex_instr === 32'h0000006f && dut.ex_rd === 5'd0 &&
                        dut.ex_imm === 32'd0 && dut.ex_jal === 1'b1 && !dut.ex_branch);
                    default: ;
                endcase
                n++;
            end
        end

        if (n < 7) begin
            errors++;
            $display("FAIL: only %0d instructions reached ID/EX, expected at least 7", n);
        end

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TEST(S) FAILED", errors);
        $finish;
    end

endmodule
