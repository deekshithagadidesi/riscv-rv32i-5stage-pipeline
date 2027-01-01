`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// mav_crc_periph: memory-mapped wrapper around mav_crc
//   reg_sel = address bits [3:2]
//     0 (offset 0x0): store with wdata[0]=1 -> start a new packet (CRC <= 0xFFFF)
//     1 (offset 0x4): store -> wdata[7:0] is fed into the CRC
//     2 (offset 0x8): load  -> {16'h0000, crc}
//////////////////////////////////////////////////////////////////////////////////
module mav_crc_periph (
    input  logic        clk,
    input  logic        reset,
    input  logic        we,         // a store to the peripheral region is happening now
    input  logic [1:0]  reg_sel,    // address bits [3:2]
    input  logic [31:0] wdata,
    output logic [31:0] rdata
);

    logic        init_p, valid_p;
    logic [15:0] crc;

    assign init_p  = we && (reg_sel == 2'd0) && wdata[0];
    assign valid_p = we && (reg_sel == 2'd1);

    mav_crc u_crc (
        .clk(clk), .reset(reset),
        .init(init_p), .valid(valid_p),
        .data(wdata[7:0]), .crc(crc)
    );

    always_comb begin
        case (reg_sel)
            2'd2:    rdata = {16'h0000, crc};
            default: rdata = 32'h0000_0000;
        endcase
    end

endmodule
