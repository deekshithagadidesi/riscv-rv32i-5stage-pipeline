`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// cpu_pipe_trace_tb: records what every pipeline stage holds on every clock cycle
//   into C:/riscv/pipe_trace.js, for the browser pipeline viewer (viewer.html).
//   Use it after:  bash /mnt/c/riscv/prep2.sh <program>
//   then:          C:\riscv\run_pipe.bat cpu_pipe_trace_tb
//   The data comes straight from the RTL signals, nothing is modelled.
//////////////////////////////////////////////////////////////////////////////////
module cpu_pipe_trace_tb;

    parameter string PROG_NAME  = "program";
    parameter int    MAX_CYCLES = 4000;

    logic clk   = 1'b0;
    logic reset = 1'b1;

    int  fd;
    int  cycles = 0;
    bit  done   = 1'b0;

    cpu_pipe #(.INIT_FILE("C:/riscv/program.hex"), .RESET_PC(32'h80000000)) dut (
        .clk(clk), .reset(reset),
        .led(), .dbg_pc(), .dbg_wb(),
        .dbg_id_pc(), .dbg_id_instr(), .dbg_id_valid()
    );

    always #5 clk = ~clk;

    initial begin
        fd = $fopen("C:/riscv/pipe_trace.js", "w");
        $fwrite(fd, "window.TRACE = {name:\"%s\", rows:[\n", PROG_NAME);

        repeat (3) @(posedge clk);
        @(negedge clk);
        reset = 1'b0;

        while (!done && cycles < MAX_CYCLES) begin
            @(negedge clk);
            // one row per cycle:
            // [cycle, IF pc, IF instr, ID pc, ID instr, ID valid, EX pc, EX instr, EX valid,
            //  MEM pc, MEM instr, MEM valid, WB pc, WB instr, WB valid,
            //  stall, redirect, fwd_a, fwd_b, wb_we, wb_rd, wb_data, [x0..x31]]
            $fwrite(fd, "[%0d,0x%08h,0x%08h,0x%08h,0x%08h,%0d,0x%08h,0x%08h,%0d,0x%08h,0x%08h,%0d,0x%08h,0x%08h,%0d,%0d,%0d,%0d,%0d,%0d,%0d,0x%08h,[",
                cycles,
                dut.pc_f, dut.instr_f,
                dut.id_pc, dut.id_instr, dut.id_valid,
                dut.ex_pc, dut.ex_instr, dut.ex_valid,
                dut.m_pc,  dut.m_instr,  dut.m_valid,
                dut.w_pc,  dut.w_instr,  dut.w_valid,
                dut.stall_f, dut.ex_redirect, dut.fwd_a, dut.fwd_b,
                dut.wb_we, dut.wb_rd, dut.wb_data);
            for (int i = 0; i < 32; i++)
                $fwrite(fd, "0x%08h%s", dut.u_rf.regs[i], (i == 31) ? "" : ",");
            $fwrite(fd, "]],\n");

            cycles++;
            if (dut.w_valid && dut.w_instr === 32'h0000006f) done = 1'b1;
        end

        $fwrite(fd, "]};\n");
        $fclose(fd);
        $display("TB: trace written, %0d cycles (C:/riscv/pipe_trace.js)", cycles);
        $finish;
    end

endmodule
