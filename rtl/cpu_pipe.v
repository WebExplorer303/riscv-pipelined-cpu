module cpu_pipe(input clk, reset);
 
    // ===================== IF stage =====================
    wire [31:0] if_pc, if_instr, if_pc_plus4, next_pc;
 
    assign if_pc_plus4 = if_pc + 4;
    assign next_pc     = if_pc_plus4;       // branches and jumps come later
 
    pc   u_pc   (.clk(clk), .reset(reset), .next_pc(next_pc), .pc(if_pc));
    imem u_imem (.addr(if_pc), .instr(if_instr));
 
    // ===================== IF/ID register =====================
    reg [31:0] id_instr, id_pc;
 
    always @(posedge clk) begin
        if (reset) begin
            id_instr <= 32'b0;
            id_pc    <= 32'b0;
        end else begin
            id_instr <= if_instr;
            id_pc    <= if_pc;
        end
    end
 
    // ===================== ID stage =====================
    wire [6:0] id_opcode = id_instr[6:0];
    wire [4:0] id_rd     = id_instr[11:7];
    wire [2:0] id_funct3 = id_instr[14:12];
    wire [4:0] id_rs1    = id_instr[19:15];
    wire [4:0] id_rs2    = id_instr[24:20];
    wire [6:0] id_funct7 = id_instr[31:25];
 
    wire        id_reg_write, id_alu_src, id_mem_write, id_mem_to_reg, id_branch, id_jump;
    wire [3:0]  id_alu_op;
    wire [31:0] id_rd1, id_rd2, id_imm;
 
    control u_control (.opcode(id_opcode), .funct3(id_funct3), .funct7(id_funct7),
                       .reg_write(id_reg_write), .alu_src(id_alu_src),
                       .mem_write(id_mem_write), .mem_to_reg(id_mem_to_reg),
                       .branch(id_branch), .jump(id_jump), .alu_op(id_alu_op));
 
    imm_gen u_imm_gen (.instr(id_instr), .imm(id_imm));
 
    // ===================== ID/EX register =====================
    reg [31:0] ex_pc, ex_rd1, ex_rd2, ex_imm;
    reg [4:0]  ex_rd, ex_rs1, ex_rs2;
    reg [2:0]  ex_funct3;
    reg [3:0]  ex_alu_op;
    reg        ex_alu_src, ex_branch, ex_jump;
    reg        ex_mem_write, ex_mem_to_reg, ex_reg_write;
 
    always @(posedge clk) begin
        if (reset) begin
            ex_pc <= 0;  ex_rd1 <= 0;  ex_rd2 <= 0;  ex_imm <= 0;
            ex_rd <= 0;  ex_rs1 <= 0;  ex_rs2 <= 0;  ex_funct3 <= 0;
            ex_alu_op <= 0;  ex_alu_src <= 0;  ex_branch <= 0;  ex_jump <= 0;
            ex_mem_write <= 0;  ex_mem_to_reg <= 0;  ex_reg_write <= 0;
        end else begin
            ex_pc <= id_pc;  ex_rd1 <= id_rd1;  ex_rd2 <= id_rd2;  ex_imm <= id_imm;
            ex_rd <= id_rd;  ex_rs1 <= id_rs1;  ex_rs2 <= id_rs2;  ex_funct3 <= id_funct3;
            ex_alu_op <= id_alu_op;  ex_alu_src <= id_alu_src;
            ex_branch <= id_branch;  ex_jump <= id_jump;
            ex_mem_write <= id_mem_write;  ex_mem_to_reg <= id_mem_to_reg;
            ex_reg_write <= id_reg_write;
        end
    end
 
    // ===================== EX stage =====================
    wire [31:0] ex_alu_b, ex_alu_result, ex_pc_plus4, ex_pc_target, ex_result;
    wire        ex_zero, ex_take_branch;
 
    assign ex_alu_b = ex_alu_src ? ex_imm : ex_rd2;
 
    alu u_alu (.a(ex_rd1), .b(ex_alu_b), .alu_op(ex_alu_op),
               .result(ex_alu_result), .zero(ex_zero));
 
    assign ex_pc_plus4    = ex_pc + 4;
    assign ex_pc_target   = ex_pc + ex_imm;
    assign ex_take_branch = ex_branch & (ex_funct3[0] ? ~ex_zero : ex_zero);
    assign ex_result      = ex_jump ? ex_pc_plus4 : ex_alu_result;
 
    // ===================== EX/MEM register =====================
    reg [31:0] mem_result;
    reg [31:0] mem_write_data;
    reg [4:0]  mem_rd;
    reg        mem_write;
    reg        mem_reg_write;
    reg        mem_mem_to_reg;
 
    always @(posedge clk) begin
        if (reset) begin
            mem_result     <= 0;
            mem_write_data <= 0;
            mem_rd         <= 0;
            mem_write      <= 0;
            mem_reg_write  <= 0;
            mem_mem_to_reg <= 0;
        end else begin
            mem_result     <= ex_result;
            mem_write_data <= ex_rd2;
            mem_rd         <= ex_rd;
            mem_write      <= ex_mem_write;
            mem_reg_write  <= ex_reg_write;
            mem_mem_to_reg <= ex_mem_to_reg;
        end
    end
 
    // ===================== MEM stage =====================
    wire [31:0] mem_read_data;
 
    dmem u_dmem (.clk(clk), .we(mem_write & ~reset),
                 .addr(mem_result), .wd(mem_write_data),
                 .rd(mem_read_data));
 
    // ===================== MEM/WB register =====================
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
 
    // ===================== WB stage =====================
    wire [31:0] wb_data;
 
    assign wb_data = wb_mem_to_reg ? wb_read_data : wb_result;
 
    regfile u_regfile (.clk(clk), .we(wb_reg_write & ~reset),
                       .rs1(id_rs1), .rs2(id_rs2),
                       .rd(wb_rd), .wd(wb_data),
                       .rd1(id_rd1), .rd2(id_rd2));
 
endmodule