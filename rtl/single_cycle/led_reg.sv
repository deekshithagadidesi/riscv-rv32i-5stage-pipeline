`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// led_reg: one 16-bit memory-mapped output register that drives the board LEDs
//   store (sw) to any address 0x5xxxxxxx  -> LEDs <= wdata[15:0]
//   load  (lw) from 0x5xxxxxxx            -> {16'h0, LEDs}
//////////////////////////////////////////////////////////////////////////////////
module led_reg (
    input  logic        clk,
    input  logic        reset,
    input  logic        we,
    input  logic [31:0] wdata,
    output logic [15:0] led,
    output logic [31:0] rdata
);
    always_ff @(posedge clk) begin
        if (reset)   led <= 16'h0000;
        else if (we) led <= wdata[15:0];
    end

    assign rdata = {16'h0000, led};
endmodule
