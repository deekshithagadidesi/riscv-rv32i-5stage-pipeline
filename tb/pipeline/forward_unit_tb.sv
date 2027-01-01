`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// forward_unit_tb: tests the forwarding decisions on their own
//////////////////////////////////////////////////////////////////////////////////
module forward_unit_tb;

    logic [4:0] ex_rs1 = 0, ex_rs2 = 0, m_rd = 0, w_rd = 0;
    logic       m_reg_write = 0, w_reg_write = 0;
    logic [1:0] fwd_a, fwd_b;
    int errors = 0;

    forward_unit dut (
        .ex_rs1(ex_rs1), .ex_rs2(ex_rs2),
        .m_rd(m_rd), .m_reg_write(m_reg_write),
        .w_rd(w_rd), .w_reg_write(w_reg_write),
        .fwd_a(fwd_a), .fwd_b(fwd_b)
    );

    task automatic check(input string name, input logic [1:0] got_a, input logic [1:0] exp_a,
                         input logic [1:0] got_b, input logic [1:0] exp_b);
        if (got_a === exp_a && got_b === exp_b)
            $display("PASS: %s  (a=%02b b=%02b)", name, got_a, got_b);
        else begin
            errors++;
            $display("FAIL: %s  got a=%02b b=%02b, expected a=%02b b=%02b", name, got_a, got_b, exp_a, exp_b);
        end
    endtask

    initial begin
        // no instruction ahead writes anything
        ex_rs1 = 5'd5; ex_rs2 = 5'd6; m_rd = 5'd1; w_rd = 5'd2;
        m_reg_write = 0; w_reg_write = 0;
        #1 check("no match: read from the register file", fwd_a, 2'b00, fwd_b, 2'b00);

        // one step ahead (EX/MEM) matches rs1 only
        m_rd = 5'd5; m_reg_write = 1;
        #1 check("EX/MEM matches rs1", fwd_a, 2'b01, fwd_b, 2'b00);

        // one step ahead matches rs2 only
        m_rd = 5'd6;
        #1 check("EX/MEM matches rs2", fwd_a, 2'b00, fwd_b, 2'b01);

        // two steps ahead (MEM/WB) matches rs1 only
        m_reg_write = 0; w_rd = 5'd5; w_reg_write = 1;
        #1 check("MEM/WB matches rs1", fwd_a, 2'b10, fwd_b, 2'b00);

        // both match the same register: the newest (EX/MEM) wins
        m_rd = 5'd5; m_reg_write = 1; w_rd = 5'd5; w_reg_write = 1;
        #1 check("both match: the newest result wins", fwd_a, 2'b01, fwd_b, 2'b00);

        // different registers from different stages at the same time
        m_rd = 5'd6; w_rd = 5'd5;
        #1 check("rs1 from MEM/WB and rs2 from EX/MEM together", fwd_a, 2'b10, fwd_b, 2'b01);

        // x0 is never forwarded
        ex_rs1 = 5'd0; ex_rs2 = 5'd0; m_rd = 5'd0; w_rd = 5'd0; m_reg_write = 1; w_reg_write = 1;
        #1 check("x0 is never forwarded", fwd_a, 2'b00, fwd_b, 2'b00);

        // an instruction that does not write a register is never forwarded
        ex_rs1 = 5'd5; ex_rs2 = 5'd6; m_rd = 5'd5; w_rd = 5'd6; m_reg_write = 0; w_reg_write = 0;
        #1 check("reg_write = 0 means no forwarding", fwd_a, 2'b00, fwd_b, 2'b00);

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TEST(S) FAILED", errors);
        $finish;
    end

endmodule
