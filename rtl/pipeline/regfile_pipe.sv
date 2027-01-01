`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// regfile_pipe: 32 x 32-bit register file for the pipeline
//   - two read ports (asynchronous), one write port (on the clock edge)
//   - x0 always reads 0 and ignores writes
//   - BYPASS: if WB writes a register in the same cycle that ID reads it,
//     the read returns the value being written (so no stale data)
//////////////////////////////////////////////////////////////////////////////////
module regfile_pipe (
    input  logic        clk,
    input  logic        we,
    input  logic [4:0]  rs1,
    input  logic [4:0]  rs2,
    input  logic [4:0]  rd,
    input  logic [31:0] wd,
    output logic [31:0] rd1,
    output logic [31:0] rd2
);

    logic [31:0] regs [0:31];

    integer i;
    initial begin
        for (i = 0; i < 32; i = i + 1) regs[i] = 32'h0;
    end

    always @(posedge clk) begin
        if (we && (rd != 5'd0)) regs[rd] <= wd;
    end

    always_comb begin
        if (rs1 == 5'd0)               rd1 = 32'h0;
        else if (we && (rd == rs1))    rd1 = wd;          // bypass from WB
        else                           rd1 = regs[rs1];

        if (rs2 == 5'd0)               rd2 = 32'h0;
        else if (we && (rd == rs2))    rd2 = wd;          // bypass from WB
        else                           rd2 = regs[rs2];
    end

endmodule
