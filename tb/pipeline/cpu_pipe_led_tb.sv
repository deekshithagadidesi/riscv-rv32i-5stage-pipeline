`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// cpu_pipe_led_tb: Part G - the LED register on the pipelined core
//   expects the led_test program:  bash /mnt/c/riscv/prep2.sh led_test
//   The program writes 1, 2 and 0xA5 to the LEDs, reads the LED register back
//   and adds 1 to it (the add comes right after the load: that needs a stall).
//////////////////////////////////////////////////////////////////////////////////
module cpu_pipe_led_tb;

    logic        clk   = 1'b0;
    logic        reset = 1'b1;
    logic [15:0] led;

    int          errors  = 0;
    int          cycles  = 0;
    int          changes = 0;
    bit          done    = 1'b0;
    logic [15:0] last_led = 16'h0000;
    logic [15:0] seen [0:3];

    cpu_pipe #(.INIT_FILE("C:/riscv/program.hex"), .RESET_PC(32'h80000000)) dut (
        .clk(clk), .reset(reset),
        .led(led), .dbg_pc(), .dbg_wb(),
        .dbg_id_pc(), .dbg_id_instr(), .dbg_id_valid()
    );

    always #5 clk = ~clk;

    task automatic check(input logic [31:0] got, input logic [31:0] expected, input string name);
        if (got === expected) $display("PASS: %s  value=%08h", name, got);
        else begin
            errors++;
            $display("FAIL: %s  got=%08h expected=%08h", name, got, expected);
        end
    endtask

    initial begin
        repeat (3) @(posedge clk);
        @(negedge clk);
        reset = 1'b0;

        while (!done && cycles < 500) begin
            @(negedge clk);
            cycles++;
            if (led !== last_led) begin
                if (changes < 4) seen[changes] = led;
                changes++;
                $display("LED changed to %04h at cycle %0d", led, cycles);
                last_led = led;
            end
            if (dut.w_valid && dut.w_instr === 32'h0000006f) done = 1'b1;
        end
        repeat (2) @(negedge clk);

        check(changes,               32'd3,       "the LEDs changed exactly 3 times");
        check({16'h0, seen[0]},      32'h00000001, "first LED value = 0x0001");
        check({16'h0, seen[1]},      32'h00000002, "second LED value = 0x0002");
        check({16'h0, seen[2]},      32'h000000A5, "third LED value = 0x00A5");
        check(dut.u_rf.regs[6],      32'h000000A5, "x6 (t1) = 0xA5, read back from the LED register");
        check(dut.u_rf.regs[7],      32'h000000A6, "x7 (t2) = 0xA6, loaded value plus 1 (after a stall)");

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TESTS FAILED", errors);
        $finish;
    end

endmodule
