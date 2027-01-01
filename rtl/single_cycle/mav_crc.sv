`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// mav_crc: MAVLink CRC-16 (X.25 / MCRF4XX), one byte per clock cycle
//   init  : start a new packet, CRC <= 0xFFFF
//   valid : a new byte is on 'data', CRC is updated on the next clock edge
//////////////////////////////////////////////////////////////////////////////////
module mav_crc (
    input  logic        clk,
    input  logic        reset,
    input  logic        init,
    input  logic        valid,
    input  logic [7:0]  data,
    output logic [15:0] crc
);

    // same three steps as crc_accumulate in gen_frame.py
    function automatic logic [15:0] crc_next(input logic [15:0] c, input logic [7:0] b);
        logic [7:0] t;
        t = b ^ c[7:0];                          // step 1: byte XOR low half of the CRC
        t = t ^ {t[3:0], 4'b0000};               // step 2: t ^ (t << 4), kept to 8 bits
        crc_next = {8'h00, c[15:8]}              // step 3: (crc >> 8)
                 ^ {t, 8'h00}                    //         ^ (t << 8)
                 ^ {5'b00000, t, 3'b000}         //         ^ (t << 3)
                 ^ {12'h000, t[7:4]};            //         ^ (t >> 4)
    endfunction

    always_ff @(posedge clk) begin
        if (reset || init) crc <= 16'hFFFF;
        else if (valid)    crc <= crc_next(crc, data);
    end

endmodule
