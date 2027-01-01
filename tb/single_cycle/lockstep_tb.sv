`timescale 1ns / 1ps
module lockstep_tb;
    logic clk = 0, reset;
    cpu_top #(.INIT_FILE("C:/riscv/program.hex"), .RESET_PC(32'h80000000)) dut (.clk(clk), .reset(reset));
    always #5 clk = ~clk;
    integer f;
    initial f = $fopen("C:/riscv/rtl.trace", "w");

    // before each clock edge: record the instruction being executed
    always @(posedge clk) if (!reset) begin
        if (dut.reg_write && dut.instr[11:7] != 0)
            $fdisplay(f, "%08x %08x x%0d %08x", dut.pc_q, dut.instr, dut.instr[11:7], dut.wb_data);
        else
            $fdisplay(f, "%08x %08x", dut.pc_q, dut.instr);
    end

    integer cycles = 0;
    initial begin
        reset = 1; @(posedge clk); #1 reset = 0;
        while (dut.instr !== 32'h0000006F && cycles < 20000) begin @(posedge clk); cycles++; end
        repeat (2) @(posedge clk);
        $fclose(f);
        if (cycles >= 20000) $display("TB: TIMEOUT");
        else $display("TB: finished after %0d cycles", cycles);
        $finish;
    end
endmodule
