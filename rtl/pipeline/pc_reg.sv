`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// pc_reg: program counter with an enable, so the pipeline can freeze it (stall)
//////////////////////////////////////////////////////////////////////////////////
module pc_reg #(
    parameter [31:0] RESET_PC = 32'h00000000
)(
    input  logic        clk,
    input  logic        reset,
    input  logic        en,        // 1 = update the PC, 0 = hold (stall)
    input  logic [31:0] next_pc,
    output logic [31:0] pc
);
    always_ff @(posedge clk) begin
        if (reset)    pc <= RESET_PC;
        else if (en)  pc <= next_pc;
    end
endmodule
