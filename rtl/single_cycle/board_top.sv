`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// board_top: the wrapper that connects cpu_top to a real FPGA board
//   - divides the board clock down to a speed the single-cycle core can meet
//   - turns the reset push-button into a clean reset (plus an automatic reset at power-up)
//   - passes the 16 LED outputs through to the board pins
//
//   DIV              core clock = board clock / DIV (even number, 4 or more)
//                    100 MHz board -> DIV 4 = 25 MHz     125 MHz board -> DIV 6 = 20.8 MHz
//   RESET_ACTIVE_LOW 0 if the button reads 1 when pressed, 1 if it reads 0 when pressed
//////////////////////////////////////////////////////////////////////////////////
module board_top #(
    parameter int  DIV              = 4,
    parameter bit  RESET_ACTIVE_LOW = 1'b0,
    parameter      INIT_FILE        = "C:/riscv/program.hex",
    parameter      HAS_CRC          = 1
)(
    input  logic        clk_in,       // the board's own clock
    input  logic        btn_reset,    // a push-button
    output logic [15:0] led
);

    // ---------- clock divider ----------
    localparam int HALF = DIV / 2;
    localparam int W    = $clog2(HALF) + 1;

    logic [W-1:0] div_cnt = 0;
    (* clock_buffer_type = "BUFG" *) logic clk_core = 1'b0;

    always_ff @(posedge clk_in) begin
        if (div_cnt == HALF - 1) begin
            div_cnt  <= 0;
            clk_core <= ~clk_core;
        end else begin
            div_cnt <= div_cnt + 1;
        end
    end

    // ---------- reset: button synchroniser + automatic power-up reset ----------
    logic btn_active;
    assign btn_active = RESET_ACTIVE_LOW ? ~btn_reset : btn_reset;

    logic [1:0] rst_sync = 2'b11;
    logic [3:0] por_cnt  = 4'd0;

    always_ff @(posedge clk_core) begin
        rst_sync <= {rst_sync[0], btn_active};
        if (por_cnt != 4'hF) por_cnt <= por_cnt + 4'd1;
    end

    logic reset_core;
    assign reset_core = rst_sync[1] | (por_cnt != 4'hF);

    // ---------- the processor ----------
    cpu_top #(
        .INIT_FILE(INIT_FILE),
        .RESET_PC(32'h80000000),
        .HAS_CRC(HAS_CRC)
    ) u_cpu (
        .clk(clk_core),
        .reset(reset_core),
        .led(led),
        .dbg_pc(),
        .dbg_wb()
    );

endmodule
