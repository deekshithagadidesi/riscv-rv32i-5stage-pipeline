`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// cpu_pipe_hw_tb: Part G - the MAVLink CRC peripheral on the pipelined core
//   expects the crc_hw program:  bash /mnt/c/riscv/prep2.sh crc_hw
//   (Spike cannot model the CRC hardware, so this program is checked here, not by Spike)
//////////////////////////////////////////////////////////////////////////////////
module cpu_pipe_hw_tb;

    logic clk   = 1'b0;
    logic reset = 1'b1;

    int  errors  = 0;
    int  cycles  = 0;
    int  retired = 0;
    bit  done    = 1'b0;
    real cpi;

    cpu_pipe #(.INIT_FILE("C:/riscv/program.hex"), .RESET_PC(32'h80000000)) dut (
        .clk(clk), .reset(reset),
        .led(), .dbg_pc(), .dbg_wb(),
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

        while (!done && cycles < 5000) begin
            @(negedge clk);
            cycles++;
            if (dut.w_valid) begin
                retired++;
                if (dut.w_instr === 32'h0000006f) done = 1'b1;
            end
        end
        repeat (2) @(negedge clk);

        if (!done) begin
            errors++;
            $display("FAIL: the program never reached its end loop (is crc_hw loaded in program.hex?)");
        end

        check(dut.u_rf.regs[11], 32'h0000ACA4, "x11 = CRC read back from the hardware");
        check(dut.u_rf.regs[12], 32'h00000001, "x12 = 1, checksum OK");

        cpi = (retired > 0) ? (1.0 * cycles / retired) : 0.0;
        $display("TB: %0d instructions in %0d cycles (CPI = %0.2f)  [single-cycle core: 120 cycles]", retired, cycles, cpi);
        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TESTS FAILED", errors);
        $finish;
    end

endmodule
