`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// cpu_pipe: 5-stage pipelined RV32I core
//   Part B1: IF stage + IF/ID register
//   Part B2: ID stage + ID/EX register
//   Part B3: EX stage + EX/MEM register
//   Part B4: MEM stage + MEM/WB register
//   Part B5: WB stage (connected to the register file)
//   Part C: forwarding (EX/MEM and MEM/WB results go straight to the ALU inputs)
//   Part D: load-use stall (freeze PC and IF/ID, insert a bubble into ID/EX)
//   Part E: branch/jump flush (taken branch, jal, jalr: 2 wrong instructions are killed)
//   Part H: timing fix, data fields of ID/EX are no longer cleared by a bubble
//   Part G: CRC peripheral (0x4xxxxxxx) and LED register (0x5xxxxxxx) in the MEM stage
//////////////////////////////////////////////////////////////////////////////////
module cpu_pipe #(
    parameter INIT_FILE = "C:/riscv/program.hex",
    parameter [31:0] RESET_PC = 32'h00000000,
    parameter        HAS_CRC  = 1           // 1 = include the CRC peripheral, 0 = leave it out
)(
    input  logic        clk,
    input  logic        reset,
    output logic [15:0] led,                // memory-mapped LED register (address 0x5xxxxxxx)
    output logic [31:0] dbg_pc,             // observation outputs, so synthesis keeps the logic
    output logic [31:0] dbg_wb,
    output logic [31:0] dbg_id_pc,          // what is sitting in the IF/ID register
    output logic [31:0] dbg_id_instr,
    output logic        dbg_id_valid
);

    localparam [31:0] NOP = 32'h00000013;   // addi x0, x0, 0

    // ---------- control hooks (driven by later steps) ----------
    logic stall_f;     // 1 = freeze PC and IF/ID           (load-use stall, step D)
    logic flush_d;     // 1 = turn IF/ID into a bubble      (branch/jump flush, step E)
    logic bubble_e;    // 1 = turn ID/EX into a bubble      (load-use stall and flush)
    logic        load_use;      // from the hazard unit (bottom of this file)
    logic        ex_redirect;   // 1 = the branch/jump in EX goes to ex_target (computed in EX)
    logic [31:0] ex_target;
    assign stall_f  = load_use & ~ex_redirect;   // a redirect always wins over a stall
    assign flush_d  = ex_redirect;               // kill the instruction being fetched
    assign bubble_e = load_use | ex_redirect;    // kill the instruction in decode

    // ---------- write-back wires (driven by the WB stage at the bottom) ----------
    logic        wb_we;
    logic [4:0]  wb_rd;
    logic [31:0] wb_data;

    // =====================  IF : instruction fetch  =====================
    logic [31:0] pc_f, pc_plus4_f, next_pc_f, instr_f;

    assign pc_plus4_f = pc_f + 32'd4;
    assign next_pc_f  = ex_redirect ? ex_target : pc_plus4_f;   // taken branch/jump: go to the target

    pc_reg #(.RESET_PC(RESET_PC)) u_pc (
        .clk(clk), .reset(reset),
        .en(~stall_f), .next_pc(next_pc_f), .pc(pc_f)
    );

    instruction_mem #(.DEPTH(256), .INIT_FILE(INIT_FILE)) u_imem (
        .addr(pc_f), .instr(instr_f)
    );

    // =====================  IF/ID pipeline register  =====================
    logic [31:0] id_pc, id_instr;
    logic        id_valid;     // 0 = this slot is a bubble, not a real instruction

    always_ff @(posedge clk) begin
        if (reset || flush_d) begin
            id_pc    <= 32'h0;
            id_instr <= NOP;
            id_valid <= 1'b0;
        end else if (!stall_f) begin
            id_pc    <= pc_f;
            id_instr <= instr_f;
            id_valid <= 1'b1;
        end
    end

    assign dbg_pc       = pc_f;
    assign dbg_wb       = wb_data;
    assign dbg_id_pc    = id_pc;
    assign dbg_id_instr = id_instr;
    assign dbg_id_valid = id_valid;

    // =====================  ID : decode  =====================
    logic [6:0] id_opcode;
    logic [4:0] id_rd, id_rs1, id_rs2;
    logic [2:0] id_funct3;
    logic       id_funct7_b5;

    assign id_opcode    = id_instr[6:0];
    assign id_rd        = id_instr[11:7];
    assign id_funct3    = id_instr[14:12];
    assign id_rs1       = id_instr[19:15];
    assign id_rs2       = id_instr[24:20];
    assign id_funct7_b5 = id_instr[30];

    // control signals made by the decoder
    logic       c_reg_write, c_alu_src_a, c_alu_src_b, c_mem_read, c_mem_write;
    logic       c_branch, c_jal, c_jalr;
    logic [1:0] c_wb_sel;
    logic [3:0] c_alu_ctrl;

    control_unit u_ctrl (
        .opcode(id_opcode), .funct3(id_funct3), .funct7_b5(id_funct7_b5),
        .reg_write(c_reg_write), .alu_src_a(c_alu_src_a), .alu_src_b(c_alu_src_b),
        .mem_read(c_mem_read), .mem_write(c_mem_write), .wb_sel(c_wb_sel),
        .branch(c_branch), .jal(c_jal), .jalr(c_jalr), .alu_ctrl(c_alu_ctrl)
    );

    logic [31:0] id_imm;
    imm_gen u_immgen (
        .instr(id_instr), .imm(id_imm)
    );

    logic [31:0] id_rs1_data, id_rs2_data;
    regfile_pipe u_rf (
        .clk(clk), .we(wb_we),
        .rs1(id_rs1), .rs2(id_rs2), .rd(wb_rd), .wd(wb_data),
        .rd1(id_rs1_data), .rd2(id_rs2_data)
    );

    // =====================  ID/EX pipeline register  =====================
    logic [31:0] ex_pc, ex_instr, ex_rs1_data, ex_rs2_data, ex_imm;
    logic [4:0]  ex_rs1, ex_rs2, ex_rd;
    logic [2:0]  ex_funct3;
    logic        ex_reg_write, ex_alu_src_a, ex_alu_src_b, ex_mem_read, ex_mem_write;
    logic        ex_branch, ex_jal, ex_jalr;
    logic [1:0]  ex_wb_sel;
    logic [3:0]  ex_alu_ctrl;
    logic        ex_valid;

    // Timing fix (part H): a bubble only has to clear the CONTROL bits (they decide whether
    // anything happens). The data fields below are don't-care in a bubble, so they are only
    // cleared by reset. That keeps the late 'bubble_e' signal off ~160 flip-flops.
    always_ff @(posedge clk) begin
        if (reset) begin
            ex_pc        <= 32'h0;
            ex_instr     <= NOP;
            ex_rs1_data  <= 32'h0;
            ex_rs2_data  <= 32'h0;
            ex_imm       <= 32'h0;
        end else begin
            ex_pc        <= id_pc;
            ex_instr     <= id_instr;
            ex_rs1_data  <= id_rs1_data;
            ex_rs2_data  <= id_rs2_data;
            ex_imm       <= id_imm;
        end
    end

    always_ff @(posedge clk) begin
        if (reset || bubble_e) begin
            // a bubble: every signal that could change something is 0
            ex_rs1       <= 5'd0;
            ex_rs2       <= 5'd0;
            ex_rd        <= 5'd0;
            ex_funct3    <= 3'b000;
            ex_reg_write <= 1'b0;
            ex_alu_src_a <= 1'b0;
            ex_alu_src_b <= 1'b0;
            ex_mem_read  <= 1'b0;
            ex_mem_write <= 1'b0;
            ex_branch    <= 1'b0;
            ex_jal       <= 1'b0;
            ex_jalr      <= 1'b0;
            ex_wb_sel    <= 2'b00;
            ex_alu_ctrl  <= 4'b0000;
            ex_valid     <= 1'b0;
        end else begin
            ex_rs1       <= id_rs1;
            ex_rs2       <= id_rs2;
            ex_rd        <= id_rd;
            ex_funct3    <= id_funct3;
            ex_reg_write <= c_reg_write & id_valid;   // a bubble in ID must stay harmless
            ex_alu_src_a <= c_alu_src_a;
            ex_alu_src_b <= c_alu_src_b;
            ex_mem_read  <= c_mem_read  & id_valid;
            ex_mem_write <= c_mem_write & id_valid;
            ex_branch    <= c_branch    & id_valid;
            ex_jal       <= c_jal       & id_valid;
            ex_jalr      <= c_jalr      & id_valid;
            ex_wb_sel    <= c_wb_sel;
            ex_alu_ctrl  <= c_alu_ctrl;
            ex_valid     <= id_valid;
        end
    end

    // =====================  EX : execute  =====================
    // The two register values after forwarding (chosen at the bottom of this file).
    logic [31:0] ex_rs1_fwd, ex_rs2_fwd;

    logic [31:0] ex_alu_a, ex_alu_b, ex_alu_result;
    logic        ex_alu_zero;

    assign ex_alu_a = ex_alu_src_a ? ex_pc  : ex_rs1_fwd;
    assign ex_alu_b = ex_alu_src_b ? ex_imm : ex_rs2_fwd;

    alu u_alu (
        .a(ex_alu_a), .b(ex_alu_b), .alu_ctrl(ex_alu_ctrl),
        .result(ex_alu_result), .zero(ex_alu_zero)
    );

    // branch decision
    logic ex_branch_taken;
    branch_cmp u_bcmp (
        .a(ex_rs1_fwd), .b(ex_rs2_fwd), .funct3(ex_funct3), .taken(ex_branch_taken)
    );

    // where a branch or jump goes, and whether it goes there
    logic [31:0] ex_pc_plus4;

    assign ex_pc_plus4 = ex_pc + 32'd4;
    assign ex_target   = ex_jalr ? ((ex_rs1_fwd + ex_imm) & 32'hFFFFFFFE)
                                 : (ex_pc + ex_imm);
    assign ex_redirect = ex_jal | ex_jalr | (ex_branch & ex_branch_taken);
    // (ex_redirect and ex_target go to the fetch stage and the flush hooks at the top)

    // =====================  EX/MEM pipeline register  =====================
    logic [31:0] m_pc, m_instr, m_alu_result, m_rs2_data, m_pc_plus4;
    logic [4:0]  m_rd;
    logic [2:0]  m_funct3;
    logic        m_reg_write, m_mem_read, m_mem_write;
    logic [1:0]  m_wb_sel;
    logic        m_valid;

    always_ff @(posedge clk) begin
        if (reset) begin
            m_pc         <= 32'h0;
            m_instr      <= NOP;
            m_alu_result <= 32'h0;
            m_rs2_data   <= 32'h0;
            m_pc_plus4   <= 32'h0;
            m_rd         <= 5'd0;
            m_funct3     <= 3'b000;
            m_reg_write  <= 1'b0;
            m_mem_read   <= 1'b0;
            m_mem_write  <= 1'b0;
            m_wb_sel     <= 2'b00;
            m_valid      <= 1'b0;
        end else begin
            m_pc         <= ex_pc;
            m_instr      <= ex_instr;
            m_alu_result <= ex_alu_result;
            m_rs2_data   <= ex_rs2_fwd;          // the data a store writes
            m_pc_plus4   <= ex_pc_plus4;
            m_rd         <= ex_rd;
            m_funct3     <= ex_funct3;
            m_reg_write  <= ex_reg_write;
            m_mem_read   <= ex_mem_read;
            m_mem_write  <= ex_mem_write;
            m_wb_sel     <= ex_wb_sel;
            m_valid      <= ex_valid;
        end
    end

    // =====================  MEM : data memory and peripherals  =====================
    //   0x4xxxxxxx = CRC peripheral, 0x5xxxxxxx = LED register, everything else = data memory
    logic        m_periph_sel, m_io_sel;
    logic [31:0] m_dmem_rdata, m_periph_rdata, m_io_rdata, m_mem_rdata;

    assign m_periph_sel = (m_alu_result[31:28] == 4'h4);
    assign m_io_sel     = (m_alu_result[31:28] == 4'h5);

    data_mem #(.DEPTH(256)) u_dmem (
        .clk(clk),
        .mem_write(m_mem_write & ~m_periph_sel & ~m_io_sel),
        .mem_read (m_mem_read  & ~m_periph_sel & ~m_io_sel),
        .funct3(m_funct3), .addr(m_alu_result), .wdata(m_rs2_data),
        .rdata(m_dmem_rdata)
    );

    generate
        if (HAS_CRC) begin : g_crc
            mav_crc_periph u_crc (
                .clk(clk), .reset(reset),
                .we(m_mem_write & m_periph_sel),
                .reg_sel(m_alu_result[3:2]),
                .wdata(m_rs2_data),
                .rdata(m_periph_rdata)
            );
        end else begin : g_nocrc
            assign m_periph_rdata = 32'h0000_0000;
        end
    endgenerate

    led_reg u_led (
        .clk(clk), .reset(reset),
        .we(m_mem_write & m_io_sel),
        .wdata(m_rs2_data),
        .led(led),
        .rdata(m_io_rdata)
    );

    assign m_mem_rdata = m_periph_sel ? m_periph_rdata :
                         m_io_sel     ? m_io_rdata     : m_dmem_rdata;

    // =====================  MEM/WB pipeline register  =====================
    logic [31:0] w_pc, w_instr, w_alu_result, w_mem_rdata, w_pc_plus4;
    logic [4:0]  w_rd;
    logic        w_reg_write;
    logic [1:0]  w_wb_sel;
    logic        w_valid;

    always_ff @(posedge clk) begin
        if (reset) begin
            w_pc         <= 32'h0;
            w_instr      <= NOP;
            w_alu_result <= 32'h0;
            w_mem_rdata  <= 32'h0;
            w_pc_plus4   <= 32'h0;
            w_rd         <= 5'd0;
            w_reg_write  <= 1'b0;
            w_wb_sel     <= 2'b00;
            w_valid      <= 1'b0;
        end else begin
            w_pc         <= m_pc;
            w_instr      <= m_instr;
            w_alu_result <= m_alu_result;
            w_mem_rdata  <= m_mem_rdata;
            w_pc_plus4   <= m_pc_plus4;
            w_rd         <= m_rd;
            w_reg_write  <= m_reg_write;
            w_wb_sel     <= m_wb_sel;
            w_valid      <= m_valid;
        end
    end

    // =====================  WB : write back  =====================
    always_comb begin
        case (w_wb_sel)
            2'b00:   wb_data = w_alu_result;
            2'b01:   wb_data = w_mem_rdata;
            2'b10:   wb_data = w_pc_plus4;
            default: wb_data = 32'h0;
        endcase
    end

    assign wb_we = w_reg_write;
    assign wb_rd = w_rd;

    // =====================  Forwarding (part C)  =====================
    // The result of the instruction in the MEM stage, if it is already known:
    // the ALU result normally, pc+4 for jal/jalr. A load's data is not known yet,
    // that is the load-use hazard, which the stall in part D takes care of.
    logic [31:0] m_fwd_data;
    logic [1:0]  fwd_a, fwd_b;

    assign m_fwd_data = (m_wb_sel == 2'b10) ? m_pc_plus4 : m_alu_result;

    forward_unit u_fwd (
        .ex_rs1(ex_rs1), .ex_rs2(ex_rs2),
        .m_rd(m_rd), .m_reg_write(m_reg_write),
        .w_rd(w_rd), .w_reg_write(w_reg_write),
        .fwd_a(fwd_a), .fwd_b(fwd_b)
    );

    always_comb begin
        case (fwd_a)
            2'b01:   ex_rs1_fwd = m_fwd_data;     // from the EX/MEM register
            2'b10:   ex_rs1_fwd = wb_data;        // from the MEM/WB register
            default: ex_rs1_fwd = ex_rs1_data;    // from the register file
        endcase

        case (fwd_b)
            2'b01:   ex_rs2_fwd = m_fwd_data;
            2'b10:   ex_rs2_fwd = wb_data;
            default: ex_rs2_fwd = ex_rs2_data;
        endcase
    end

    // =====================  Load-use stall (part D)  =====================
    hazard_unit u_haz (
        .id_opcode(id_opcode), .id_rs1(id_rs1), .id_rs2(id_rs2), .id_valid(id_valid),
        .ex_mem_read(ex_mem_read), .ex_rd(ex_rd),
        .load_use(load_use)
    );

endmodule
