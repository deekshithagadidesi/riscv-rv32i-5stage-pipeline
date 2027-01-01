`timescale 1ns / 1ps
module board_top_tb;
    logic clk_in = 0, btn_reset = 1;
    logic [15:0] led;

    board_top #(.DIV(4)) dut (.clk_in(clk_in), .btn_reset(btn_reset), .led(led));
    always #5 clk_in = ~clk_in;          // a 100 MHz board clock

    int errors = 0;
    int t;
    task automatic check(input logic [31:0] got, input logic [31:0] expected, input string name);
        if (got === expected) $display("PASS: %s  value=%08h", name, got);
        else begin
            $display("FAIL: %s  got=%08h expected=%08h", name, got, expected);
            errors++;
        end
    endtask

    initial begin
        #200 btn_reset = 0;                                   // let go of the button
        t = 0; while (led !== 16'h00A5 && t < 2000) begin #10; t++; end
        check(led, 32'h00A5, "LEDs reach 00a5 after the button is released");

        btn_reset = 1; #600;                                  // press the button again
        check(led, 32'h0000, "LEDs cleared while the button is held");

        btn_reset = 0;                                        // release: program starts over
        t = 0; while (led !== 16'h00A5 && t < 2000) begin #10; t++; end
        check(led, 32'h00A5, "program restarts and LEDs reach 00a5 again");

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TESTS FAILED", errors);
        $finish;
    end
endmodule
