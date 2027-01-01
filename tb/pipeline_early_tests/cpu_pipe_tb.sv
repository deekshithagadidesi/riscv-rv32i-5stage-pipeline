`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// cpu_pipe_tb: Part B1 test - checks the fetch stage and the IF/ID register
//   1. while reset is held, IF/ID holds a bubble (valid = 0)
//   2. the first real instruction has pc = 0
//   3. the pc then goes up by 4 every cycle
//   4. the instruction in IF/ID equals the program.hex word at that pc
//////////////////////////////////////////////////////////////////////////////////
module cpu_pipe_tb;

    logic clk = 1'b0;
    logic reset = 1'b1;

    logic [31:0] id_pc, id_instr, ref_instr;
    logic        id_valid;

    int          errors = 0;
    int          checks = 0;
    logic [31:0] last_pc;
    logic        have_last = 1'b0;

    cpu_pipe dut (
        .clk(clk), .reset(reset),
        .dbg_id_pc(id_pc), .dbg_id_instr(id_instr), .dbg_id_valid(id_valid)
    );

    // a second copy of the instruction memory, used as the "answer key"
    instruction_mem #(.DEPTH(256), .INIT_FILE("C:/riscv/program.hex")) u_ref (
        .addr(id_pc), .instr(ref_instr)
    );

    always #5 clk = ~clk;

    initial begin
        // ----- reset phase -----
        repeat (3) @(posedge clk);
        @(negedge clk);
        if (id_valid !== 1'b0) begin
            errors++;
            $display("FAIL: IF/ID should hold a bubble during reset (valid=%0b)", id_valid);
        end else
            $display("PASS: IF/ID holds a bubble during reset");

        // ----- release reset, watch 12 cycles -----
        reset = 1'b0;
        repeat (12) begin
            @(negedge clk);
            $display("t=%0t  IF/ID: pc=%08h  instr=%08h  valid=%0b", $time, id_pc, id_instr, id_valid);
            if (id_valid) begin
                if (!have_last && id_pc !== 32'h0) begin
                    errors++;
                    $display("FAIL: first pc should be 00000000, got %08h", id_pc);
                end
                if (have_last && id_pc !== last_pc + 32'd4) begin
                    errors++;
                    $display("FAIL: pc should be %08h, got %08h", last_pc + 32'd4, id_pc);
                end
                if (id_instr !== ref_instr) begin
                    errors++;
                    $display("FAIL: instr at pc %08h is %08h, program.hex says %08h", id_pc, id_instr, ref_instr);
                end
                last_pc   = id_pc;
                have_last = 1'b1;
                checks++;
            end
        end

        if (checks == 12)
            $display("PASS: 12 instructions fetched, pc goes up by 4, instructions match program.hex");
        else begin
            errors++;
            $display("FAIL: expected 12 valid instructions, saw %0d", checks);
        end

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TEST(S) FAILED", errors);
        $finish;
    end

endmodule
