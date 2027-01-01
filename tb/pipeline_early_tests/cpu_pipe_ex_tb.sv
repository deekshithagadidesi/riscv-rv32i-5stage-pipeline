`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// cpu_pipe_ex_tb: Part B3 test - checks the execute stage and the EX/MEM register
//   This test expects the SUM program in program.hex (run prep2.sh sum first).
//   There is no forwarding or write-back yet, so only instructions that do not
//   depend on earlier results are checked for their numeric answer.
//////////////////////////////////////////////////////////////////////////////////
module cpu_pipe_ex_tb;

    logic clk   = 1'b0;
    logic reset = 1'b1;

    logic [31:0] id_pc, id_instr;
    logic        id_valid;

    int errors = 0;

    cpu_pipe dut (
        .clk(clk), .reset(reset),
        .dbg_id_pc(id_pc), .dbg_id_instr(id_instr), .dbg_id_valid(id_valid)
    );

    always #5 clk = ~clk;

    task automatic verdict(input string what, input logic ok);
        if (ok)
            $display("PASS: %s", what);
        else begin
            errors++;
            $display("FAIL: %s", what);
            $display("      EX : instr=%08h alu=%08h target=%08h redirect=%0b taken=%0b",
                     dut.ex_instr, dut.ex_alu_result, dut.ex_target, dut.ex_redirect, dut.ex_branch_taken);
            $display("      MEM: instr=%08h alu=%08h rd=%0d pc=%08h pc+4=%08h wb_sel=%02b",
                     dut.m_instr, dut.m_alu_result, dut.m_rd, dut.m_pc, dut.m_pc_plus4, dut.m_wb_sel);
        end
    endtask

    initial begin
        // ----- during reset, EX/MEM must hold a harmless bubble -----
        repeat (3) @(posedge clk);
        @(negedge clk);
        verdict("EX/MEM holds a harmless bubble during reset",
                dut.m_valid === 1'b0 && dut.m_reg_write === 1'b0 &&
                dut.m_mem_write === 1'b0 && dut.m_mem_read === 1'b0);

        reset = 1'b0;
        repeat (14) begin
            @(negedge clk);

            // ---- what the EX stage works out, while an instruction sits in ID/EX ----
            if (dut.ex_valid) begin
                case (dut.ex_instr)
                    32'h00000093: verdict("EX: addi x1,x0,0 gives 0",
                                          dut.ex_alu_result === 32'd0 && dut.ex_redirect === 1'b0);
                    32'h00100113: verdict("EX: addi x2,x0,1 gives 1",
                                          dut.ex_alu_result === 32'd1);
                    32'h06500193: verdict("EX: addi x3,x0,101 gives 101",
                                          dut.ex_alu_result === 32'd101);
                    32'h002080b3: verdict("EX: add x1,x1,x2 adds its two inputs",
                                          dut.ex_alu_result === (dut.ex_rs1_fwd + dut.ex_rs2_fwd));
                    32'hfe311ce3: verdict("EX: bne at pc 0x14 has target 0x0c and redirects only if taken",
                                          dut.ex_target === 32'h0000000c &&
                                          dut.ex_branch_taken === (dut.ex_rs1_fwd !== dut.ex_rs2_fwd) &&
                                          dut.ex_redirect === dut.ex_branch_taken);
                    32'h0000006f: verdict("EX: jal at pc 0x18 always redirects, target 0x18",
                                          dut.ex_redirect === 1'b1 && dut.ex_target === 32'h00000018);
                    default: ;
                endcase
            end

            // ---- what arrived in the EX/MEM register one cycle later ----
            if (dut.m_valid) begin
                case (dut.m_instr)
                    32'h06500193: verdict("MEM reg: addi x3 keeps result 101, rd=3, pc=8, pc+4=0x0c",
                                          dut.m_alu_result === 32'd101 && dut.m_rd === 5'd3 &&
                                          dut.m_reg_write === 1'b1 &&
                                          dut.m_pc === 32'h00000008 && dut.m_pc_plus4 === 32'h0000000c);
                    32'h0000006f: verdict("MEM reg: jal keeps pc+4 = 0x1c and selects it for write-back",
                                          dut.m_pc_plus4 === 32'h0000001c && dut.m_wb_sel === 2'b10);
                    default: ;
                endcase
            end
        end

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TEST(S) FAILED", errors);
        $finish;
    end

endmodule
