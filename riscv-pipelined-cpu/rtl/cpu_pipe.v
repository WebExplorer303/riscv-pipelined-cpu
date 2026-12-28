// 5-stage pipelined RV32I core: IF, ID, EX, MEM, WB
// signal prefixes show which stage a signal belongs to (if_, id_, ex_, mem_, wb_)
module cpu_pipe (
    input clk, reset
);

    // these are used before the place they are driven, so declare them first
    wire        stall;
    wire        redirect;
    wire [31:0] ex_src_a, ex_src_b, wb_data;

    // ---------------------------------------------------------------
    // IF stage
    // ---------------------------------------------------------------
    wire [31:0] if_pc, if_instr, if_pc_plus4, next_pc;

    assign if_pc_plus4 = if_pc + 4;

    pc   u_pc   (.clk(clk), .reset(reset), .next_pc(next_pc), .pc(if_pc));
    imem u_imem (.addr(if_pc), .instr(if_instr));

    // ---------------------------------------------------------------
    // IF/ID register
    // ---------------------------------------------------------------
    reg [31:0] id_instr, id_pc;

    always @(posedge clk) begin
        if (reset || redirect) begin
            // flush: turn the fetched instruction into a nop
            id_instr <= 32'b0;
            id_pc    <= 32'b0;
        end else if (!stall) begin
            id_instr <= if_instr;
            id_pc    <= if_pc;
        end
        // on a stall the register keeps its value
    end

    // ---------------------------------------------------------------
    // ID stage
    // ---------------------------------------------------------------
    wire [6:0] id_opcode = id_instr[6:0];
    wire [4:0] id_rd     = id_instr[11:7];
    wire [2:0] id_funct3 = id_instr[14:12];
    wire [4:0] id_rs1    = id_instr[19:15];
    wire [4:0] id_rs2    = id_instr[24:20];
    wire [6:0] id_funct7 = id_instr[31:25];

    wire        id_uses_rs1, id_uses_rs2;
    wire        id_jalr;
    wire        id_auipc;
    wire        id_reg_write, id_alu_src, id_mem_write, id_mem_to_reg, id_branch, id_jump;
    wire [3:0]  id_alu_op;
    wire [31:0] id_rd1, id_rd2, id_imm, id_rf_rd1, id_rf_rd2;

    // which source registers the instruction really reads (used for the load-use check)
    assign id_uses_rs1 = (id_opcode == 7'b0110011) ||   // R-type
                         (id_opcode == 7'b0010011) ||   // I-type ALU
                         (id_opcode == 7'b0000011) ||   // load
                         (id_opcode == 7'b0100011) ||   // store
                         (id_opcode == 7'b1100011) ||   // branch
                         (id_opcode == 7'b1100111);     // jalr

    assign id_uses_rs2 = (id_opcode == 7'b0110011) ||   // R-type
                         (id_opcode == 7'b0100011) ||   // store
                         (id_opcode == 7'b1100011);     // branch

    assign id_jalr  = (id_opcode == 7'b1100111);
    assign id_auipc = (id_opcode == 7'b0010111);

    control u_control (.opcode(id_opcode), .funct3(id_funct3), .funct7(id_funct7),
                       .reg_write(id_reg_write), .alu_src(id_alu_src),
                       .mem_write(id_mem_write), .mem_to_reg(id_mem_to_reg),
                       .branch(id_branch), .jump(id_jump), .alu_op(id_alu_op));

    imm_gen u_imm_gen (.instr(id_instr), .imm(id_imm));

    // ---------------------------------------------------------------
    // ID/EX register
    // ---------------------------------------------------------------
    reg [31:0] ex_pc, ex_rd1, ex_rd2, ex_imm;
    reg [4:0]  ex_rd, ex_rs1, ex_rs2;
    reg [2:0]  ex_funct3;
    reg [3:0]  ex_alu_op;
    reg        ex_alu_src, ex_branch, ex_jump;
    reg        ex_mem_write, ex_mem_to_reg, ex_reg_write;
    reg        ex_jalr;
    reg        ex_auipc;

    // load-use hazard: the instruction in EX is a load whose result
    // is needed by the instruction in ID
    assign stall = ex_mem_to_reg &&
                   (ex_rd != 0) &&
                   ((id_uses_rs1 && ex_rd == id_rs1) ||
                    (id_uses_rs2 && ex_rd == id_rs2));

    always @(posedge clk) begin
        if (reset || redirect || stall) begin
            // flush or stall: put a bubble into EX
            ex_pc         <= 0;
            ex_rd1        <= 0;
            ex_rd2        <= 0;
            ex_imm        <= 0;
            ex_rd         <= 0;
            ex_rs1        <= 0;
            ex_rs2        <= 0;
            ex_funct3     <= 0;
            ex_alu_op     <= 0;
            ex_alu_src    <= 0;
            ex_branch     <= 0;
            ex_jump       <= 0;
            ex_jalr       <= 0;
            ex_auipc      <= 0;
            ex_mem_write  <= 0;
            ex_mem_to_reg <= 0;
            ex_reg_write  <= 0;
        end else begin
            ex_pc         <= id_pc;
            ex_rd1        <= id_rd1;
            ex_rd2        <= id_rd2;
            ex_imm        <= id_imm;
            ex_rd         <= id_rd;
            ex_rs1        <= id_rs1;
            ex_rs2        <= id_rs2;
            ex_funct3     <= id_funct3;
            ex_alu_op     <= id_alu_op;
            ex_alu_src    <= id_alu_src;
            ex_branch     <= id_branch;
            ex_jump       <= id_jump;
            ex_jalr       <= id_jalr;
            ex_auipc      <= id_auipc;
            ex_mem_write  <= id_mem_write;
            ex_mem_to_reg <= id_mem_to_reg;
            ex_reg_write  <= id_reg_write;
        end
    end

    // ---------------------------------------------------------------
    // EX stage
    // ---------------------------------------------------------------
    wire [31:0] ex_alu_b, ex_alu_result, ex_pc_plus4, ex_pc_target, ex_result;
    wire        ex_zero, ex_branch_condition, ex_take_branch;

    assign ex_alu_b = ex_alu_src ? ex_imm : ex_src_b;

    // auipc adds the immediate to the pc instead of rs1
    alu u_alu (.a(ex_auipc ? ex_pc : ex_src_a),
               .b(ex_alu_b),
               .alu_op(ex_alu_op),
               .result(ex_alu_result),
               .zero(ex_zero));

    assign ex_pc_plus4  = ex_pc + 4;

    // jalr target is rs1 + imm with bit 0 cleared, everything else is pc + imm
    assign ex_pc_target = ex_jalr ? ((ex_src_a + ex_imm) & 32'hFFFFFFFE)
                                  : (ex_pc + ex_imm);

    // branch comparison is done here instead of using the alu zero flag
    assign ex_branch_condition =
        (ex_funct3 == 3'b000) ? (ex_src_a == ex_src_b) :                    // beq
        (ex_funct3 == 3'b001) ? (ex_src_a != ex_src_b) :                    // bne
        (ex_funct3 == 3'b100) ? ($signed(ex_src_a) <  $signed(ex_src_b)) :  // blt
        (ex_funct3 == 3'b101) ? ($signed(ex_src_a) >= $signed(ex_src_b)) :  // bge
        (ex_funct3 == 3'b110) ? (ex_src_a <  ex_src_b) :                    // bltu
        (ex_funct3 == 3'b111) ? (ex_src_a >= ex_src_b) :                    // bgeu
        1'b0;

    assign ex_take_branch = ex_branch & ex_branch_condition;

    // jal and jalr write pc + 4 into rd
    assign ex_result = ex_jump ? ex_pc_plus4 : ex_alu_result;

    // ---------------------------------------------------------------
    // EX/MEM register
    // ---------------------------------------------------------------
    reg [31:0] mem_result;
    reg [31:0] mem_write_data;
    reg [4:0]  mem_rd;
    reg [2:0]  mem_funct3;
    reg        mem_write;
    reg        mem_reg_write;
    reg        mem_mem_to_reg;

    always @(posedge clk) begin
        if (reset) begin
            mem_result     <= 0;
            mem_write_data <= 0;
            mem_rd         <= 0;
            mem_funct3     <= 0;
            mem_write      <= 0;
            mem_reg_write  <= 0;
            mem_mem_to_reg <= 0;
        end else begin
            mem_result     <= ex_result;
            mem_write_data <= ex_src_b;
            mem_rd         <= ex_rd;
            mem_funct3     <= ex_funct3;
            mem_write      <= ex_mem_write;
            mem_reg_write  <= ex_reg_write;
            mem_mem_to_reg <= ex_mem_to_reg;
        end
    end

    // ---------------------------------------------------------------
    // MEM stage
    // ---------------------------------------------------------------
    wire [31:0] mem_read_data;

    dmem u_dmem (.clk(clk),
                 .we(mem_write & ~reset),
                 .addr(mem_result),
                 .wd(mem_write_data),
                 .funct3(mem_funct3),
                 .rd(mem_read_data));

    // ---------------------------------------------------------------
    // MEM/WB register
    // ---------------------------------------------------------------
    reg [31:0] wb_result;
    reg [31:0] wb_read_data;
    reg [4:0]  wb_rd;
    reg        wb_reg_write;
    reg        wb_mem_to_reg;

    always @(posedge clk) begin
        if (reset) begin
            wb_result     <= 0;
            wb_read_data  <= 0;
            wb_rd         <= 0;
            wb_reg_write  <= 0;
            wb_mem_to_reg <= 0;
        end else begin
            wb_result     <= mem_result;
            wb_read_data  <= mem_read_data;
            wb_rd         <= mem_rd;
            wb_reg_write  <= mem_reg_write;
            wb_mem_to_reg <= mem_mem_to_reg;
        end
    end

    // ---------------------------------------------------------------
    // WB stage
    // ---------------------------------------------------------------
    assign wb_data = wb_mem_to_reg ? wb_read_data : wb_result;

    regfile u_regfile (.clk(clk), .we(wb_reg_write & ~reset),
                       .rs1(id_rs1), .rs2(id_rs2),
                       .rd(wb_rd), .wd(wb_data),
                       .rd1(id_rf_rd1), .rd2(id_rf_rd2));

    // ---------------------------------------------------------------
    // bypassing and forwarding
    // ---------------------------------------------------------------

    // write-back to decode bypass: the regfile writes on the clock edge,
    // so an instruction in ID would otherwise read the old value
    assign id_rd1 = (wb_reg_write && wb_rd != 0 && wb_rd == id_rs1) ? wb_data : id_rf_rd1;
    assign id_rd2 = (wb_reg_write && wb_rd != 0 && wb_rd == id_rs2) ? wb_data : id_rf_rd2;

    // forwarding into EX, the newer result (from MEM) wins over WB
    // 2'b10 = from MEM stage, 2'b01 = from WB stage, 2'b00 = no forwarding
    wire [1:0] fwd_a = (mem_reg_write && mem_rd != 0 && mem_rd == ex_rs1) ? 2'b10 :
                       (wb_reg_write  && wb_rd  != 0 && wb_rd  == ex_rs1) ? 2'b01 : 2'b00;
    wire [1:0] fwd_b = (mem_reg_write && mem_rd != 0 && mem_rd == ex_rs2) ? 2'b10 :
                       (wb_reg_write  && wb_rd  != 0 && wb_rd  == ex_rs2) ? 2'b01 : 2'b00;

    assign ex_src_a = (fwd_a == 2'b10) ? mem_result : (fwd_a == 2'b01) ? wb_data : ex_rd1;
    assign ex_src_b = (fwd_b == 2'b10) ? mem_result : (fwd_b == 2'b01) ? wb_data : ex_rd2;

    // ---------------------------------------------------------------
    // next pc: taken branch or jump, then stall, then normal pc + 4
    // ---------------------------------------------------------------
    assign redirect = ex_take_branch | ex_jump;

    assign next_pc = redirect ? ex_pc_target :
                     stall    ? if_pc        :
                                if_pc_plus4;

endmodule
