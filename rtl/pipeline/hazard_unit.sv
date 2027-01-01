`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// hazard_unit: detects the load-use hazard
//   A load in EX will not have its data until the end of MEM, one cycle too late
//   for an instruction in ID that needs it as an input. So that instruction has
//   to wait one cycle (a stall). Only instructions that really read rs1 / rs2
//   count: lui, auipc and jal do not read rs1, and only R-type, branch and
//   store instructions read rs2.
//////////////////////////////////////////////////////////////////////////////////
module hazard_unit (
    input  logic [6:0] id_opcode,
    input  logic [4:0] id_rs1,
    input  logic [4:0] id_rs2,
    input  logic       id_valid,
    input  logic       ex_mem_read,     // the instruction in EX is a load
    input  logic [4:0] ex_rd,           // ... and it loads into this register
    output logic       load_use         // 1 = stall one cycle
);

    logic uses_rs1, uses_rs2;

    assign uses_rs1 = !(id_opcode == 7'b0110111 ||     // lui
                        id_opcode == 7'b0010111 ||     // auipc
                        id_opcode == 7'b1101111);      // jal

    assign uses_rs2 =  (id_opcode == 7'b0110011 ||     // R-type (add, sub, ...)
                        id_opcode == 7'b1100011 ||     // branch
                        id_opcode == 7'b0100011);      // store

    assign load_use = ex_mem_read && (ex_rd != 5'd0) && id_valid &&
                      ((uses_rs1 && (id_rs1 == ex_rd)) ||
                       (uses_rs2 && (id_rs2 == ex_rd)));

endmodule
