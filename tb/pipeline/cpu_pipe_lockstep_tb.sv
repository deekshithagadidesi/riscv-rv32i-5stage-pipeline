`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// cpu_pipe_lockstep_tb: Part F - writes a "retirement trace" of the pipelined core
//   One line per instruction that finishes (leaves the WB stage), in program order:
//       <pc> <instr>                  (no register written)
//       <pc> <instr> x<N> <value>     (register N written with value)
//   compare.py reads C:\riscv\rtl.trace and compares it line by line with Spike.
//   Bubbles (stalls and flushed wrong-path instructions) never reach this trace.
//
//   usage:  bash /mnt/c/riscv/prep2.sh <name>          (Ubuntu, from ~/riscv)
//           C:\riscv\run_pipe.bat cpu_pipe_lockstep_tb  (Command Prompt)
//           python3 /mnt/c/riscv/compare.py <name>      (Ubuntu, from ~/riscv)
//////////////////////////////////////////////////////////////////////////////////
module cpu_pipe_lockstep_tb;

    logic clk   = 1'b0;
    logic reset = 1'b1;

    logic [31:0] id_pc, id_instr;
    logic        id_valid;

    int  fd;
    int  cycles  = 0;
    int  retired = 0;
    bit  done    = 1'b0;
    real cpi;

    // Spike's programs start at 0x80000000
    cpu_pipe #(.INIT_FILE("C:/riscv/program.hex"), .RESET_PC(32'h80000000)) dut (
        .clk(clk), .reset(reset),
        .dbg_id_pc(id_pc), .dbg_id_instr(id_instr), .dbg_id_valid(id_valid)
    );

    always #5 clk = ~clk;

    initial begin
        fd = $fopen("C:/riscv/rtl.trace", "w");

        repeat (3) @(posedge clk);
        @(negedge clk);
        reset = 1'b0;

        // look at the WB stage once per cycle, in the second half of the cycle
        while (!done && cycles < 20000) begin
            @(negedge clk);
            cycles++;
            if (dut.w_valid) begin
                if (dut.w_reg_write && dut.w_rd != 5'd0)
                    $fdisplay(fd, "%08x %08x x%0d %08x", dut.w_pc, dut.w_instr, dut.w_rd, dut.wb_data);
                else
                    $fdisplay(fd, "%08x %08x", dut.w_pc, dut.w_instr);
                retired++;
                if (dut.w_instr === 32'h0000006f) done = 1'b1;    // the end-of-program loop
            end
        end

        $fclose(fd);

        if (!done) $display("ERROR: the program never reached its end loop");
        cpi = (retired > 0) ? (1.0 * cycles / retired) : 0.0;
        $display("TB: retired %0d instructions in %0d cycles (CPI = %0.2f, single-cycle core = 1.00)",
                 retired, cycles, cpi);
        $finish;
    end

endmodule
