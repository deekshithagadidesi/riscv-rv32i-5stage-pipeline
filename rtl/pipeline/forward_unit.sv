`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// forward_unit: decides where the two ALU inputs in EX should come from
//   00 = the value read from the register file (nothing newer exists)
//   01 = the result of the instruction one step ahead (in the EX/MEM register)
//   10 = the result of the instruction two steps ahead (in the MEM/WB register)
// The newest result wins, and x0 is never forwarded.
//////////////////////////////////////////////////////////////////////////////////
module forward_unit (
    input  logic [4:0] ex_rs1,
    input  logic [4:0] ex_rs2,
    input  logic [4:0] m_rd,
    input  logic       m_reg_write,
    input  logic [4:0] w_rd,
    input  logic       w_reg_write,
    output logic [1:0] fwd_a,
    output logic [1:0] fwd_b
);

    always_comb begin
        // ---- first ALU input (rs1) ----
        fwd_a = 2'b00;
        if      (m_reg_write && (m_rd != 5'd0) && (m_rd == ex_rs1)) fwd_a = 2'b01;
        else if (w_reg_write && (w_rd != 5'd0) && (w_rd == ex_rs1)) fwd_a = 2'b10;

        // ---- second ALU input (rs2) ----
        fwd_b = 2'b00;
        if      (m_reg_write && (m_rd != 5'd0) && (m_rd == ex_rs2)) fwd_b = 2'b01;
        else if (w_reg_write && (w_rd != 5'd0) && (w_rd == ex_rs2)) fwd_b = 2'b10;
    end

endmodule
