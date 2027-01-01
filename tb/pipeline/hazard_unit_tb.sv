`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// hazard_unit_tb: tests the load-use detection on its own
//////////////////////////////////////////////////////////////////////////////////
module hazard_unit_tb;

    logic [6:0] id_opcode = 7'b0010011;
    logic [4:0] id_rs1 = 0, id_rs2 = 0, ex_rd = 0;
    logic       id_valid = 1, ex_mem_read = 0;
    logic       load_use;
    int errors = 0;

    hazard_unit dut (
        .id_opcode(id_opcode), .id_rs1(id_rs1), .id_rs2(id_rs2), .id_valid(id_valid),
        .ex_mem_read(ex_mem_read), .ex_rd(ex_rd), .load_use(load_use)
    );

    task automatic check(input string name, input logic expected);
        #1;
        if (load_use === expected) $display("PASS: %s  (stall=%0b)", name, load_use);
        else begin
            errors++;
            $display("FAIL: %s  got stall=%0b expected %0b", name, load_use, expected);
        end
    endtask

    initial begin
        // a load into x5 is in EX
        ex_mem_read = 1; ex_rd = 5'd5;

        id_opcode = 7'b0010011; id_rs1 = 5'd5; id_rs2 = 5'd0;       // addi x?, x5, imm
        check("addi uses the loaded x5 as rs1: stall", 1'b1);

        id_opcode = 7'b0010011; id_rs1 = 5'd7; id_rs2 = 5'd5;       // addi, rs2 field is just immediate bits
        check("addi with x5 only in the rs2 field (immediate bits): no stall", 1'b0);

        id_opcode = 7'b0110011; id_rs1 = 5'd7; id_rs2 = 5'd5;       // add x?, x7, x5
        check("add uses the loaded x5 as rs2: stall", 1'b1);

        id_opcode = 7'b0100011; id_rs1 = 5'd8; id_rs2 = 5'd5;       // sw x5, off(x8)
        check("store of the loaded x5 (store data): stall", 1'b1);

        id_opcode = 7'b1100011; id_rs1 = 5'd7; id_rs2 = 5'd5;       // beq x7, x5
        check("branch compares the loaded x5: stall", 1'b1);

        id_opcode = 7'b0110111; id_rs1 = 5'd5; id_rs2 = 5'd0;       // lui, rs1 field is immediate bits
        check("lui with x5 in the rs1 field (immediate bits): no stall", 1'b0);

        id_opcode = 7'b1101111; id_rs1 = 5'd5; id_rs2 = 5'd5;       // jal
        check("jal does not read registers: no stall", 1'b0);

        id_opcode = 7'b0010011; id_rs1 = 5'd6; id_rs2 = 5'd0;
        check("different register: no stall", 1'b0);

        id_rs1 = 5'd5; ex_mem_read = 0;
        check("instruction in EX is not a load: no stall", 1'b0);

        ex_mem_read = 1; ex_rd = 5'd0; id_rs1 = 5'd0;
        check("load into x0: no stall", 1'b0);

        ex_rd = 5'd5; id_rs1 = 5'd5; id_valid = 0;
        check("ID holds a bubble: no stall", 1'b0);

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TEST(S) FAILED", errors);
        $finish;
    end

endmodule
